extends Node
## 🤖 PNJ simple : s'approche de l'adversaire, frappe à portée, saute vers lui et
## revient sur l'île quand il en est éjecté. Il remplit le dictionnaire « entrees »
## du personnage exactement comme le ferait un clavier.
##
## 🤖 Le niveau (perso.niveau_ia, indice dans Partie.NIVEAUX) règle son temps de réaction,
## sa fréquence d'attaque, sa variété de coups et sa capacité à revenir sur l'île.

## 🧪 Chance qu'un objet qui tombe intéresse le bot
const CHANCE_OBJET := 0.5
## 💎 Énergie (jauge d'ultime) à partir de laquelle un bot s'intéresse au cristal
const ENERGIE_POUR_CRISTAL := 30.0
## 🤖 Réglages des cinq niveaux : réaction (min, max), chance d'attaquer à portée, part de
## spéciaux, chance de poursuivre en l'air, sait revenir sur l'île, portée des coups, chance
## de se mettre en garde quand la cible frappe tout près
const NIVEAUX_IA := [
	{"reaction": [0.7, 1.3], "attaque": 0.3, "special": 0.1, "poursuite": 0.15, "revenir": false, "portee": 90.0, "garde": 0.0}, # Très facile
	{"reaction": [0.5, 1.0], "attaque": 0.4, "special": 0.15, "poursuite": 0.2, "revenir": false, "portee": 95.0, "garde": 0.1}, # Facile
	{"reaction": [0.15, 0.45], "attaque": 0.75, "special": 0.3, "poursuite": 0.5, "revenir": true, "portee": 110.0, "garde": 0.25}, # Normal
	{"reaction": [0.06, 0.18], "attaque": 0.95, "special": 0.45, "poursuite": 0.85, "revenir": true, "portee": 125.0, "garde": 0.4}, # Difficile
	{"reaction": [0.03, 0.1], "attaque": 1.0, "special": 0.55, "poursuite": 0.95, "revenir": true, "portee": 135.0, "garde": 0.5}, # Expert
]

var perso: Personnage
var rng := RandomNumberGenerator.new()
var reflexion := 0.0 ## secondes avant la prochaine décision
var deplacement := 0.0
var envies_objets := {} ## identifiant d'objet → le bot veut le ramasser ou non
var patience_cristal := {} ## 💎 identifiant du cristal → instant (ms) à partir duquel le bot s'y intéresse

# 🤖 Réglages selon le niveau
var reaction_min := 0.15
var reaction_max := 0.45
var chance_attaque := 0.75 ## probabilité d'attaquer quand la cible est à portée
var chance_special := 0.3 ## part des attaques qui sont des spéciaux
var chance_poursuite := 0.5 ## probabilité de sauter vers une cible en hauteur
var sait_revenir := true ## utilise le spécial haut pour remonter sur l'île
var portee := 110.0
var chance_garde := 0.25 ## 🛡️ probabilité de se mettre en garde quand la cible frappe tout près
var garde_restante := 0.0 ## 🛡️ secondes pendant lesquelles la garde reste tenue


func _ready() -> void:
	perso = get_parent()
	rng.randomize()
	var reglages: Dictionary = NIVEAUX_IA[clampi(perso.niveau_ia, 0, NIVEAUX_IA.size() - 1)]
	reaction_min = reglages["reaction"][0]
	reaction_max = reglages["reaction"][1]
	chance_attaque = reglages["attaque"]
	chance_special = reglages["special"]
	chance_poursuite = reglages["poursuite"]
	sait_revenir = reglages["revenir"]
	portee = reglages["portee"]
	chance_garde = float(reglages.get("garde", 0.0))


func decider(e: Dictionary, delta: float) -> void:
	# 🤖 Les appuis ne durent qu'une frame, les directions tenues sont reposées à chaque décision
	for cle in ["saut", "bas_appui", "attaque", "special", "ultime", "gauche_appui", "droite_appui"]:
		e[cle] = false
	e["haut"] = perso.dans_eau # 🏊 dans l'eau, on remonte à chaque tic (pas seulement à la décision)
	e["bas"] = false

	reflexion -= delta
	if reflexion <= 0.0:
		reflexion = rng.randf_range(reaction_min, reaction_max)
		_reflechir(e)

	# 🛡️ La garde est une touche tenue : elle dure le temps décidé
	garde_restante -= delta
	e["garde"] = garde_restante > 0.0
	if not perso.trous.is_empty():
		_franchir_trous(e)
	e["axe"] = deplacement


## 🏛️ Terrain en îlots : le bot saute au bord d'un vide au lieu d'y marcher ; au-dessus du
## vide, quand il retombe au niveau du sol, il se sert de son saut en l'air pour atteindre
## l'autre bord ; et tombé plus bas que le sol, il remonte par le milieu d'un vide (ou par
## l'extérieur) au lieu de se coincer sous un îlot
func _franchir_trous(e: Dictionary) -> void:
	if perso.etat == "bord" or perso.etat == "ejecte" or perso.dans_eau:
		return
	var ici := perso.global_position
	if not perso.is_on_floor() and ici.y > 24.0 and absf(ici.x) < perso.bord_terrain + 16.0:
		# 🏛️ Sous le niveau du sol, entre les bords du terrain : viser l'ouverture la plus proche
		# (le milieu d'un vide, ou juste dehors) et y monter
		var cote := 1.0 if ici.x >= 0.0 else -1.0
		var sortie := cote * (perso.bord_terrain + 60.0)
		for t in perso.trous:
			var milieu := (t.x + t.y) * 0.5
			if absf(milieu - ici.x) < absf(sortie - ici.x):
				sortie = milieu
		deplacement = signf(sortie - ici.x) if absf(sortie - ici.x) > 18.0 else 0.0
		if perso.velocity.y > 0.0 and absf(sortie - ici.x) < 70.0:
			if perso.sauts_restants > 0:
				e["saut"] = true
			elif sait_revenir and not e["special"]:
				e["haut"] = true
				e["special"] = true
		return
	if not perso.is_on_floor() and ici.y <= -50.0 and perso.velocity.y > 0.0 and perso.sauts_restants <= 0:
		# 🏛️ En train de retomber de haut sans saut en réserve (après une réapparition par
		# exemple) : si la chute mène dans un vide, on se rabat vers l'îlot du côté où l'on est
		var arrivee := ici.x + perso.velocity.x * clampf(-ici.y / maxf(perso.velocity.y, 300.0), 0.0, 1.0)
		for t in perso.trous:
			if arrivee > t.x - 14.0 and arrivee < t.y + 14.0:
				deplacement = -1.0 if ici.x < (t.x + t.y) * 0.5 else 1.0
		return
	for t in perso.trous:
		if perso.is_on_floor():
			if ici.y < -30.0:
				continue # sur une plateforme : rien à franchir
			var vers_droite := deplacement > 0.0 and ici.x <= t.x + 4.0 and t.x - ici.x < 46.0
			var vers_gauche := deplacement < 0.0 and ici.x >= t.y - 4.0 and ici.x - t.y < 46.0
			if vers_droite or vers_gauche:
				e["saut"] = true
		elif ici.x > t.x - 8.0 and ici.x < t.y + 8.0 and ici.y > -200.0 and ici.y <= -50.0:
			# 🏛️ En l'air au-dessus du vide : pas de coup qui figerait le bot là (il frappera arrivé)
			for cle in ["attaque", "special", "ultime"]:
				e[cle] = false
		elif ici.x > t.x - 8.0 and ici.x < t.y + 8.0 and ici.y > -50.0:
			for cle in ["attaque", "special", "ultime"]:
				e[cle] = false
			# 🏛️ En l'air au-dessus du vide, à hauteur du sol : on ne s'arrête pas là
			if deplacement == 0.0:
				deplacement = -1.0 if ici.x < (t.x + t.y) * 0.5 else 1.0
			if perso.velocity.y > 0.0 and perso.sauts_restants > 0:
				e["saut"] = true


func _regarder(dx: float) -> void:
	if perso.etat in Personnage.ACTIONS or perso.etat == "ejecte":
		return
	perso.regard = 1 if dx >= 0.0 else -1


func _reflechir(e: Dictionary) -> void:
	var cible := _adversaire()
	if cible == null:
		deplacement = 0.0
		return
	var ici := perso.global_position
	var d := cible.global_position - ici

	# 🧗 Accroché au bord : on remonte
	if perso.etat == "bord":
		deplacement = 0.0
		e["saut"] = true
		return

	# 🤖 Dans le lac : on nage vers la rive la plus proche en remontant, et on saute pour
	# sortir dès qu'on est à la surface
	if perso.dans_eau:
		deplacement = signf(ici.x) if ici.x != 0.0 else 1.0
		e["haut"] = true
		var a_la_surface := ici.y - 24.0 < perso.zone_eau.position.y + 12.0
		if a_la_surface or rng.randf() < 0.2:
			e["saut"] = true
		return

	# 🤖 Un lac entre nous et la cible : on le franchit en sautant plutôt que d'y tomber
	if perso.zone_eau.has_area():
		var lac := perso.zone_eau
		var cible_x := cible.global_position.x
		var lac_devant := (ici.x < lac.position.x and cible_x > lac.position.x) or (ici.x > lac.end.x and cible_x < lac.end.x)
		var distance_au_lac := minf(absf(ici.x - lac.position.x), absf(ici.x - lac.end.x))
		if lac_devant and perso.is_on_floor() and distance_au_lac < 60.0:
			deplacement = signf(cible_x - ici.x)
			e["saut"] = true
			return
		if not perso.is_on_floor() and ici.x > lac.position.x - 20.0 and ici.x < lac.end.x + 20.0 and perso.velocity.y > 0.0 and perso.sauts_restants > 0:
			deplacement = signf(cible_x - ici.x) if cible_x != ici.x else 1.0
			e["saut"] = true
			return

	# 🤖 Hors de l'île ou en train de tomber à côté : revenir vers le centre
	var hors_ile := absf(ici.x) > perso.bord_terrain + 16.0
	if hors_ile or (not perso.is_on_floor() and ici.y > 60.0):
		deplacement = -signf(ici.x) if ici.x != 0.0 else 1.0
		if perso.sauts_restants > 0 and rng.randf() < 0.7:
			e["saut"] = true
		elif sait_revenir and rng.randf() < 0.8:
			e["haut"] = true
			e["special"] = true
		return

	# 💥 Jauge pleine et cible à portée de l'ultime (selon son type) : ultime (pas au niveau Très facile)
	var portee_ultime := _portee_ultime()
	if perso.niveau_ia >= 1 and perso.ultime_pret and absf(d.x) < portee_ultime.x and absf(d.y) < portee_ultime.y:
		deplacement = 0.0
		_regarder(d.x) # 💥 face à la cible pour les ultimes « devant »
		e["ultime"] = true
		return

	# 🧪 Un objet dans la main : la potion attend d'être abîmé, les objets à lancer ou à
	# poser attendent que la cible soit devant et pas trop loin, le reste sert tout de suite
	if perso.objet_tenu != null:
		var objet: Node = perso.objet_tenu
		var pret := false
		match objet.usage():
			"charge":
				pret = false # 💎 le cristal se charge tout seul : on continue à se battre avec
			"soi":
				if objet.type == "potion_slime":
					pret = perso.degats >= 25.0
				elif objet.type == "sablier":
					pret = absf(d.x) < 500.0
				elif objet.type == "aimant":
					pret = absf(d.x) > 140.0 and absf(d.x) < 520.0 # 🧲 pour ramener une cible qui s'éloigne
				else:
					pret = true
			"lancer":
				pret = absf(d.x) < 380.0 and absf(d.y) < 120.0 and perso.is_on_floor()
			"poser":
				pret = absf(d.x) < 250.0 and absf(d.y) < 80.0 and perso.is_on_floor()
		if pret:
			deplacement = 0.0
			_regarder(d.x)
			e["attaque"] = true
			return

	# 🧪 Un objet qui l'intéresse pas trop loin : on va le chercher sans s'acharner
	# (chaque objet n'a qu'une chance sur deux de l'intéresser, décidé une fois pour toutes)
	if perso.objet_tenu == null and perso.is_on_floor():
		var objet := _objet_proche(ici, 520.0)
		if objet != null and perso.zone_eau.has_area():
			# 🤖 De l'autre côté du lac : pas la peine d'aller s'y noyer
			var lac := perso.zone_eau
			var ox: float = objet.global_position.x
			if (ici.x < lac.position.x and ox > lac.position.x) or (ici.x > lac.end.x and ox < lac.end.x):
				objet = null
		if objet != null:
			var dx := objet.global_position.x - ici.x
			if absf(dx) < 40.0:
				deplacement = 0.0
				e["attaque"] = true
			else:
				deplacement = signf(dx)
			return

	# 🛡️ La cible frappe tout près : parfois on se met en garde un instant (selon le niveau)
	var cible_frappe: bool = cible.etat in Personnage.ACTIONS and cible.etat != "atterrissage"
	if cible_frappe and absf(d.x) < portee * 1.6 and absf(d.y) < 80.0 and perso.is_on_floor() and perso.endurance_garde > 0.4 and rng.randf() < chance_garde:
		deplacement = 0.0
		garde_restante = rng.randf_range(0.35, 0.8)
		return

	if absf(d.x) > portee:
		# 🏹 Un projectile neutre, la cible à bonne distance et au même niveau : on tire parfois
		if perso.projectiles.has("neutre") and absf(d.x) < 460.0 and absf(d.y) < 90.0 and perso.is_on_floor() and rng.randf() < chance_special * 1.2:
			deplacement = 0.0
			_regarder(d.x)
			e["special"] = true
			return
		# 🤖 Trop loin : on s'approche
		deplacement = signf(d.x)
		if absf(ici.x + deplacement * 70.0) > perso.bord_terrain - 14.0:
			deplacement = 0.0 # ne pas foncer dans le vide
		if d.y < -120.0 and rng.randf() < chance_poursuite:
			e["saut"] = true
		return

	# 🤖 À portée : on se tourne vers la cible et on choisit un coup
	deplacement = 0.0
	_regarder(d.x)
	if rng.randf() > chance_attaque:
		# 🤖 Hésitation : parfois un petit recul ou un saut
		var r := rng.randf()
		if r < 0.3:
			deplacement = -signf(d.x)
		elif r < 0.45:
			e["saut"] = true
		return

	var special := rng.randf() < chance_special
	var touche := "special" if special else "attaque"
	if d.y < -70.0:
		e["haut"] = true
	elif rng.randf() < 0.25:
		e["bas"] = true
	elif special and rng.randf() < 0.5:
		deplacement = signf(d.x) # spécial côté
	if special and touche == "special" and perso.projectiles.has("neutre") and not e["haut"] and not e["bas"] and deplacement == 0.0 and absf(d.x) < 90.0:
		touche = "attaque" # 🏹 un projectile à bout portant rate souvent : un coup direct à la place
	e[touche] = true


## 💥 Jusqu'où l'ultime porte (en x, en y), d'après sa description : « autour » son rayon (un peu
## moins, pour toucher à coup sûr), « devant » sa zone depuis les pieds, et les ultimes qui
## couvrent tout le terrain ou poursuivent la cible (racines, essaim, projectiles) de loin
func _portee_ultime() -> Vector2:
	var cfg: Dictionary = perso.ultime_config
	match String(cfg.get("type", "autour")):
		"autour":
			var r := float(cfg.get("rayon", 230.0))
			return Vector2(r * 0.85, r * 0.6)
		"devant":
			var zone: Array = cfg.get("zone", [])
			if zone.size() == 4:
				return Vector2(float(zone[0]) + float(zone[2]) - 20.0, maxf(absf(float(zone[1])), float(zone[3])))
		"racines", "essaim", "projectiles":
			return Vector2(520.0, 260.0)
		"orbite", "bulle":
			return Vector2(200.0, 120.0)
	return Vector2(230.0, 130.0)


## 🧪 Le bot tire à pile ou face, une seule fois par objet, s'il a envie de le ramasser.
## 💎 Le cristal, lui, ne l'intéresse que s'il a de l'énergie à y verser, et pas tout de suite :
## il finit d'abord ce qu'il fait (2 à 6 s, un peu moins aux niveaux élevés).
func _veut_objet(objet: Node) -> bool:
	var id := objet.get_instance_id()
	if objet.type == "cristal_ultime":
		if not patience_cristal.has(id):
			var facteur := 1.3 - 0.15 * float(clampi(perso.niveau_ia, 0, 4))
			patience_cristal[id] = Time.get_ticks_msec() + int(rng.randf_range(2000.0, 6000.0) * facteur)
		return not perso.ultime_pret and perso.ultime >= ENERGIE_POUR_CRISTAL and Time.get_ticks_msec() >= int(patience_cristal[id])
	if not envies_objets.has(id):
		envies_objets[id] = rng.randf() < CHANCE_OBJET
	return envies_objets[id]


func _objet_proche(ici: Vector2, rayon: float) -> Node2D:
	var meilleur: Node2D = null
	var distance := rayon
	for o in get_tree().get_nodes_in_group("objets"):
		if not o.est_libre() or not o.is_on_floor() or not _veut_objet(o):
			continue
		var dist: float = o.global_position.distance_to(ici)
		if dist < distance and absf(o.global_position.y - ici.y) < 80.0:
			distance = dist
			meilleur = o
	return meilleur


func _adversaire() -> Personnage:
	var meilleur: Personnage = null
	var distance := INF
	for n in get_tree().get_nodes_in_group("joueurs"):
		if n == perso or not (n is Personnage) or n.est_elimine or perso.est_allie(n):
			continue # 🤝 jamais un coéquipier
		var dist: float = perso.global_position.distance_to(n.global_position)
		if dist < distance:
			distance = dist
			meilleur = n
	return meilleur
