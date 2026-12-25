class_name Objet
extends CharacterBody2D
## 🧪 Objet qui descend du ciel, se pose sur le terrain, se ramasse avec le bouton
## d'attaque et s'utilise avec le même bouton. Tout est dessiné par code, en 2D.
##
## 🧪 Trois usages : « soi » (effet immédiat sur celui qui l'utilise, ou sur ses
## adversaires pour le sablier), « lancer » (part en cloche devant soi et agit à
## l'impact), « poser » (reste au sol et agit tout seul un moment). Les effets sur les
## combattants passent par Personnage.appliquer_effet (voir scripts/combat/personnage.gd et
## scripts/combat/effets_personnage.gd pour leur dessin).

const TYPES := {
	"potion_slime": {"nom": "Potion de slime", "usage": "soi", "poids": 3},
	"bouclier_cristal": {"nom": "Bouclier de cristal", "usage": "soi", "poids": 2},
	"bombe_slime": {"nom": "Bombe de slime", "usage": "lancer", "poids": 2},
	"plume_vent": {"nom": "Plume de vent", "usage": "soi", "poids": 2},
	"ancre": {"nom": "Ancre", "usage": "soi", "poids": 2},
	"pierre_glace": {"nom": "Pierre de glace", "usage": "lancer", "poids": 2},
	"lanterne_anguille": {"nom": "Lanterne d'anguille", "usage": "poser", "poids": 2},
	"sablier": {"nom": "Sablier", "usage": "soi", "poids": 2},
	# 🔨 Marteau de forge : lancé en cloche, il assomme celui qu'il touche, et son choc au sol secoue tout autour
	"marteau": {"nom": "Marteau de forge", "usage": "lancer", "poids": 2},
	# 🪃 Boomerang : part droit, revient dans la main, et frappe à l'aller comme au retour
	"boomerang": {"nom": "Boomerang", "usage": "lancer", "poids": 2},
	# 🍄 Champignon bondissant : posé au sol, il catapulte en l'air quiconque marche dessus
	"champignon": {"nom": "Champignon bondissant", "usage": "poser", "poids": 2},
	# 🧪 Potion de géant : plus grand, coups plus forts, dur à éjecter, un moment
	"potion_geant": {"nom": "Potion de géant", "usage": "soi", "poids": 1},
	# 🧲 Aimant d'ombre : attire tous les adversaires vers soi pendant un instant
	"aimant": {"nom": "Aimant d'ombre", "usage": "soi", "poids": 2},
	# 💎 Cristal d'ultime : jamais tiré au hasard (poids 0), c'est le combat qui en fait tomber
	# « nombre de joueurs × 2 » par match. Celui qui le tient y verse l'énergie de sa jauge ;
	# le cristal garde son niveau s'il est lâché, et celui qui finit de le remplir a son
	# ultime prêt
	"cristal_ultime": {"nom": "Cristal d'ultime", "usage": "charge", "poids": 0},
}
const VITESSE_CHARGE_CRISTAL := 0.45 ## 💎 part du cristal remplie par seconde (jauge pleine : 2,2 s)
const DUREE_AU_SOL := 25.0 ## secondes avant qu'un objet non ramassé disparaisse
const LIMITE_CHUTE := 1600.0 ## 🕳️ en dessous (tombé à côté de l'île), l'objet disparaît
const SOIN_POTION := 30.0
const DUREE_BOUCLIER := 20.0 ## le bouclier tient jusqu'au prochain coup, au plus ce temps
const DUREE_PLUME := 10.0
const DUREE_ANCRE := 8.0
const DUREE_COLLE := 2.5
const RAYON_COLLE := 110.0 ## autour de l'impact de la bombe de slime
const DUREE_GEL := 1.5
const DUREE_LENTEUR := 4.0
const DUREE_LANTERNE := 12.0
const PORTEE_LANTERNE := 130.0
const CADENCE_LANTERNE := 1.2
const DEGATS_LANTERNE := 5.0
const DEGATS_MARTEAU := 14.0
const DEGATS_CHOC_MARTEAU := 8.0
const RAYON_CHOC_MARTEAU := 95.0
const DEGATS_BOOMERANG := 6.0
const VITESSE_BOOMERANG := 740.0
const DUREE_CHAMPIGNON := 12.0
const BOND_CHAMPIGNON := 1050.0
const DUREE_GEANT := 8.0
const DUREE_AIMANT := 1.1

var type := "potion_slime"
## 🧪 tombe (du ciel), pose (au sol, ramassable), tenu, lance (en vol), actif (posé et
## en marche : la lanterne), eclat (reste visuel après un impact)
var etat := "tombe"
var tenu_par: Node2D = null
var lanceur: Node2D = null ## qui l'a lancé ou posé : jamais touché par son propre objet
var temps := 0.0
var main_posee := false ## ✋ l'objet a déjà rejoint la main une fois (ensuite il la suit en douceur)
static var mains_cache := {} ## ✋ point de la main trouvé sur chaque image de combattant (clé : texture)
var miroir := false ## 🌐 invité : copie affichée, écrite par les états reçus (pas de physique)
var duree_vie := DUREE_AU_SOL
var forme: CollisionShape2D
var prochain_eclair := 0.0
var eclair_vers := Vector2.ZERO ## cible (locale) du dernier éclair de la lanterne
var eclair_temps := 0.0
var charge := 0.0 ## 💎 avancement de la charge du cristal, de 0 à 1
var sens_lancer := 1 ## 🪃 direction du lancer du boomerang
var retour := false ## 🪃 le boomerang revient vers son lanceur
var touches: Array = [] ## 🪃 déjà touchés sur ce passage
var rebond_temps := 0.0 ## 🍄 délai avant le prochain bond, et écrasement du chapeau
var ecrasement := 0.0


## 🧪 Tire un type au hasard selon les poids de TYPES
static func type_aleatoire() -> String:
	var total := 0
	for t in TYPES:
		total += int(TYPES[t]["poids"])
	var tirage := randi() % total
	for t in TYPES:
		tirage -= int(TYPES[t]["poids"])
		if tirage < 0:
			return t
	return "potion_slime"


func _ready() -> void:
	add_to_group("objets")
	collision_layer = 0 # ne gêne personne
	collision_mask = 3 # se pose sur le sol et les plateformes, passe au travers des combattants
	z_index = -1
	forme = CollisionShape2D.new()
	forme.name = "Forme"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22.0, 30.0)
	forme.shape = rect
	forme.position = Vector2(0.0, -15.0)
	add_child(forme)


func nom() -> String:
	return TYPES[type]["nom"]


func usage() -> String:
	return TYPES[type]["usage"]


func _physics_process(delta: float) -> void:
	temps += delta
	if miroir:
		queue_redraw()
		return
	match etat:
		"tenu":
			# 🧪 Dans la main du personnage, du côté où il regarde
			var cible := point_main(tenu_par)
			if main_posee:
				position = position.lerp(cible, 1.0 - exp(-28.0 * delta))
			else:
				position = cible
				main_posee = true
			if type == "cristal_ultime":
				_charger_cristal(delta)
		"tombe", "pose":
			if is_on_floor():
				etat = "pose"
				velocity = Vector2.ZERO
				duree_vie -= delta
				if duree_vie <= 0.0:
					queue_free()
			else:
				etat = "tombe"
				# 🧪 Descente lente, comme sous un petit parachute
				velocity.y = minf(velocity.y + 600.0 * delta, 320.0)
				velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
				if global_position.y > LIMITE_CHUTE:
					queue_free() # 🕳️ tombé à côté de l'île : il ne compte plus
					return
			move_and_slide()
		"lance":
			_en_vol(delta)
		"boomerang":
			_boomerang(delta)
		"actif":
			if type == "champignon":
				_champignon(delta)
			else:
				_lanterne(delta)
		"eclat":
			duree_vie -= delta
			if duree_vie <= 0.0:
				queue_free()
	queue_redraw()


func est_libre() -> bool:
	return etat == "tombe" or etat == "pose"


## 💎 Celui qui tient le cristal y verse l'énergie de sa jauge (même incomplète) ; quand le
## cristal est plein, il éclate en étincelles de toutes les couleurs et l'ultime de celui qui
## l'a fini est prêt
func _charger_cristal(delta: float) -> void:
	if tenu_par == null or not (tenu_par is Personnage):
		return
	var perso: Personnage = tenu_par
	if perso.ultime_pret:
		# 💎 Un ultime déjà prêt : le cristal ne sert à rien en main, on le lâche pour les autres
		perso.objet_tenu = null
		lacher()
		return
	if perso.ultime <= 0.0:
		return # 💎 plus d'énergie à verser pour l'instant
	var versement: float = minf(delta * VITESSE_CHARGE_CRISTAL, minf(1.0 - charge, perso.ultime / perso.ULTIME_MAX))
	charge += versement
	perso.ultime = maxf(0.0, perso.ultime - versement * perso.ULTIME_MAX)
	if charge >= 0.999:
		perso.objet_tenu = null
		perso.preparer_ultime()
		for i in 4:
			_particules(Color.from_hsv(i * 0.25, 0.75, 1.0, 0.95), 10, 320.0)
		queue_free()


func ramasser(perso: Node2D) -> void:
	tenu_par = perso
	etat = "tenu"
	main_posee = false
	var monde := get_parent()
	monde.remove_child(self)
	perso.add_child(self)
	z_index = 1
	forme.disabled = true


func lacher() -> void:
	var perso := tenu_par
	tenu_par = null
	etat = "tombe"
	# 💎 Un cristal lâché garde son niveau : un autre peut finir de le remplir
	# 🧪 Souvent appelé pendant un contact physique (coup reçu) : le changement de parent
	# et la collision attendent la fin du calcul de physique, sinon Godot refuse
	_lacher_differe.call_deferred(perso)


func _lacher_differe(perso: Node2D) -> void:
	if not is_instance_valid(perso) or not is_inside_tree():
		return
	if get_parent() != perso or etat != "tombe":
		return # 🧪 (déjà ramassé par quelqu'un d'autre entre-temps)
	_detacher(perso)
	global_position = perso.global_position + Vector2(0.0, -40.0)
	velocity = Vector2(-float(perso.get("regard")) * 140.0, -280.0)
	z_index = -1
	forme.disabled = false
	duree_vie = DUREE_AU_SOL


func utiliser(perso: Node) -> void:
	match usage():
		"charge":
			return # 💎 rien à faire : il se charge tout seul en main
		"soi":
			_effet_immediat(perso)
			queue_free()
		"lancer":
			_lancer(perso)
		"poser":
			_poser(perso)


# 🧪 --- Les usages --------------------------------------------------------------------

func _effet_immediat(perso: Node) -> void:
	match type:
		"potion_slime":
			perso.soigner(SOIN_POTION)
		"bouclier_cristal":
			perso.appliquer_effet("bouclier", DUREE_BOUCLIER)
		"plume_vent":
			perso.appliquer_effet("plume", DUREE_PLUME)
		"ancre":
			perso.appliquer_effet("ancre", DUREE_ANCRE)
		"sablier":
			# ⏳ Ralentit tous les adversaires (pas les coéquipiers)
			Sons.jouer("sablier")
			for p in get_tree().get_nodes_in_group("joueurs"):
				if p != perso and p is Personnage and not p.est_elimine and not perso.est_allie(p):
					p.appliquer_effet("lent", DUREE_LENTEUR)
		"potion_geant":
			perso.appliquer_effet("geant", DUREE_GEANT)
		"aimant":
			# 🧲 Tous les adversaires sont aspirés vers celui qui l'utilise
			Sons.jouer_ou("aimant", "sablier")
			_particules(Color(0.6, 0.4, 0.9, 0.9), 20, 240.0)
			perso.trou_noir = DUREE_AIMANT # 🕳️ le trou noir se dessine autour de lui le temps de l'aspiration
			for p in get_tree().get_nodes_in_group("joueurs"):
				if p != perso and p is Personnage and not p.est_elimine and not perso.est_allie(p):
					p.attire_vers = perso
					p.appliquer_effet("attire", DUREE_AIMANT)


## 🧪 Part en cloche devant celui qui le lance ; voir _en_vol pour l'impact
func _lancer(perso: Node2D) -> void:
	tenu_par = null
	lanceur = perso
	etat = "lance"
	collision_mask = 7 # 🧪 en vol, il peut toucher les combattants (couche 3)
	Sons.jouer("lancer")
	_detacher(perso)
	var regard := float(perso.get("regard"))
	global_position = perso.global_position + Vector2(22.0 * regard, -52.0)
	velocity = Vector2(regard * 560.0, -380.0)
	add_collision_exception_with(perso)
	z_index = 1
	forme.disabled = false
	duree_vie = 3.0 # au cas où il s'envole dans le vide
	match type:
		"marteau":
			velocity = Vector2(regard * 500.0, -330.0) # 🔨 lourd : moins loin
		"boomerang":
			# 🪃 Vol droit sans gravité, puis demi-tour : il ne heurte pas le décor
			etat = "boomerang"
			collision_mask = 0
			forme.disabled = true
			sens_lancer = int(regard)
			retour = false
			touches.clear()
			velocity = Vector2(regard * VITESSE_BOOMERANG, 0.0)
			global_position = perso.global_position + Vector2(22.0 * regard, -46.0)


## 🏮 Posé aux pieds de celui qui l'utilise, il reste en marche un moment
func _poser(perso: Node2D) -> void:
	tenu_par = null
	lanceur = perso
	etat = "actif"
	Sons.jouer("poser")
	_detacher(perso)
	global_position = perso.global_position + Vector2(36.0 * float(perso.get("regard")), 0.0)
	velocity = Vector2.ZERO
	add_collision_exception_with(perso)
	z_index = -1
	forme.disabled = false
	duree_vie = DUREE_CHAMPIGNON if type == "champignon" else DUREE_LANTERNE
	prochain_eclair = 0.4


## 🧪 Quitte la main du personnage pour retourner dans le monde, à la même place
## 💎 Lâché d'office (KO de celui qui le tenait) : le cristal garde sa charge et retombe
## doucement depuis le point donné, au lieu de disparaître
func relacher_au_dessus(ou: Vector2) -> void:
	var perso := tenu_par
	tenu_par = null
	etat = "tombe"
	_relacher_differe.call_deferred(perso, ou)


func _relacher_differe(perso: Node2D, ou: Vector2) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(perso) and get_parent() == perso:
		_detacher(perso)
	global_position = ou
	velocity = Vector2.ZERO
	z_index = -1
	forme.disabled = false
	duree_vie = DUREE_AU_SOL


func _detacher(perso: Node2D) -> void:
	var monde := perso.get_parent()
	var ou := global_position
	perso.remove_child(self)
	monde.add_child(self)
	global_position = ou


func _en_vol(delta: float) -> void:
	velocity.y += 1500.0 * delta
	move_and_slide()
	duree_vie -= delta
	var touche: Node = null
	for i in get_slide_collision_count():
		var autre := get_slide_collision(i).get_collider()
		if autre is Personnage and autre != lanceur and not autre.est_elimine:
			touche = autre
	if touche != null or get_slide_collision_count() > 0 or is_on_floor():
		_impact(touche)
	elif duree_vie <= 0.0 or global_position.y > LIMITE_CHUTE:
		queue_free()


## 🧪 Impact d'un objet lancé : la bombe colle tout le monde autour sauf son lanceur,
## la pierre de glace gèle celui qu'elle touche
func _impact(touche: Node) -> void:
	var point := global_position
	match type:
		"bombe_slime":
			for p in get_tree().get_nodes_in_group("joueurs"):
				if p == lanceur or not (p is Personnage) or p.est_elimine or _allie_du_lanceur(p):
					continue
				if p == touche or p.global_position.distance_to(point) < RAYON_COLLE:
					p.appliquer_effet("colle", DUREE_COLLE)
			_particules(Color(0.45, 0.85, 0.3, 0.95), 26, 260.0)
			Sons.jouer("splash") # 🔊 « splash » de la bombe gluante
			duree_vie = 0.9
		"pierre_glace":
			if touche != null and not _allie_du_lanceur(touche):
				touche.appliquer_effet("gele", DUREE_GEL)
			_particules(Color(0.8, 0.95, 1.0, 0.95), 18, 220.0)
			Sons.jouer("eclat_glace") # 🔊 la pierre vole en éclats (le « gling » vient du gel)
			duree_vie = 0.5
		"marteau":
			# 🔨 Sur quelqu'un : un gros coup ; au sol : un choc qui secoue tout le monde autour
			if touche != null and not _allie_du_lanceur(touche):
				touche.subir_coup(DEGATS_MARTEAU, 1 if touche.global_position.x >= point.x - 1.0 else -1, 45.0, 1.3, lanceur)
			else:
				for p in get_tree().get_nodes_in_group("joueurs"):
					if p == lanceur or not (p is Personnage) or p.est_elimine or _allie_du_lanceur(p):
						continue
					if p.global_position.distance_to(point) < RAYON_CHOC_MARTEAU:
						p.subir_coup(DEGATS_CHOC_MARTEAU, 1 if p.global_position.x >= point.x else -1, 70.0, 0.9, lanceur)
			_particules(Color(0.75, 0.7, 0.6, 0.95), 16, 260.0)
			Sons.jouer("coup_fort")
			duree_vie = 0.5
	etat = "eclat"
	velocity = Vector2.ZERO
	collision_mask = 3
	forme.set_deferred("disabled", true)


## 🪃 Le boomerang file droit, ralentit, fait demi-tour et revient dans la main de son
## lanceur (s'il a les mains libres, sinon il tombe à ses pieds) ; il frappe à l'aller et au retour
func _boomerang(delta: float) -> void:
	duree_vie -= delta
	if not retour:
		velocity.x -= float(sens_lancer) * 650.0 * delta # 🪃 il porte à environ 420 px avant le demi-tour
		if signf(velocity.x) != float(sens_lancer):
			retour = true
			touches.clear() # 🪃 au retour, il peut retoucher les mêmes
	elif is_instance_valid(lanceur) and not lanceur.get("est_elimine"):
		var vers: Vector2 = lanceur.global_position + point_main(lanceur) - global_position # ✋ il revient vers la main
		if vers.length() < 36.0:
			_rattraper()
			return
		velocity = vers.normalized() * (VITESSE_BOOMERANG * 1.05)
	else:
		queue_free()
		return
	position += velocity * delta
	var ici := global_position + Vector2(0.0, -14.0)
	for p in get_tree().get_nodes_in_group("joueurs"):
		if p == lanceur or not (p is Personnage) or p.est_elimine or _allie_du_lanceur(p) or p in touches:
			continue
		if p.rect_corps().has_point(ici):
			p.subir_coup(DEGATS_BOOMERANG, 1 if velocity.x >= 0.0 else -1, 35.0, 0.8, lanceur)
			touches.append(p)
	if duree_vie <= 0.0:
		queue_free()


## 🪃 Retour dans la main du lanceur, ou à ses pieds s'il tient déjà autre chose
func _rattraper() -> void:
	collision_mask = 3
	forme.disabled = false
	touches.clear()
	duree_vie = DUREE_AU_SOL
	if lanceur.get("objet_tenu") == null and lanceur.etat != "ejecte":
		lanceur.objet_tenu = self
		ramasser(lanceur)
		Sons.jouer("ramasser")
	else:
		etat = "tombe"
		velocity = Vector2(0.0, -120.0)
		z_index = -1


## 🍄 Le champignon catapulte en l'air quiconque marche dessus (même celui qui l'a posé)
func _champignon(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + 900.0 * delta, 600.0)
		move_and_slide()
	else:
		velocity = Vector2.ZERO
	duree_vie -= delta
	if duree_vie <= 0.0:
		queue_free()
		return
	rebond_temps -= delta
	ecrasement = maxf(0.0, ecrasement - delta * 4.0)
	if rebond_temps > 0.0:
		return
	for p in get_tree().get_nodes_in_group("joueurs"):
		if not (p is Personnage) or p.est_elimine or p.etat == "ejecte":
			continue
		var ecart: Vector2 = p.global_position - global_position
		if absf(ecart.x) < 30.0 and absf(ecart.y) < 14.0 and p.velocity.y >= -10.0:
			p.velocity.y = -BOND_CHAMPIGNON
			p.sauts_restants = p.sauts_en_air
			if not p.etat in p.ACTIONS:
				p.etat = "saut"
				p.frame = 0
				p.sprite.play("saut")
			rebond_temps = 0.45
			ecrasement = 1.0
			Sons.jouer_ou("rebond", "saut")
			_particules(Color(0.95, 0.75, 0.95, 0.9), 10, 160.0)
			return


## 🏮 La lanterne électrocute l'adversaire le plus proche à intervalles réguliers
func _lanterne(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + 900.0 * delta, 600.0)
		move_and_slide()
	else:
		velocity = Vector2.ZERO
	duree_vie -= delta
	if duree_vie <= 0.0:
		queue_free()
		return
	eclair_temps -= delta
	if eclair_temps <= 0.0:
		eclair_vers = Vector2.ZERO
	prochain_eclair -= delta
	if prochain_eclair > 0.0:
		return
	var cible: Personnage = null
	var distance := PORTEE_LANTERNE
	var centre := global_position + Vector2(0.0, -16.0)
	for p in get_tree().get_nodes_in_group("joueurs"):
		if p == lanceur or not (p is Personnage) or p.est_elimine or _allie_du_lanceur(p):
			continue
		var d: float = p.global_position.distance_to(centre)
		if d < distance:
			distance = d
			cible = p
	if cible == null:
		prochain_eclair = 0.2
		return
	prochain_eclair = CADENCE_LANTERNE
	var direction := 1 if cible.global_position.x >= global_position.x else -1
	cible.subir_coup(DEGATS_LANTERNE, direction, 80.0, 0.5, lanceur)
	eclair_vers = to_local(cible.global_position + Vector2(0.0, -40.0))
	eclair_temps = 0.18
	Sons.jouer("zap")


## 🤝 Coéquipier de celui qui a lancé ou posé l'objet : il n'est jamais touché
func _allie_du_lanceur(p: Node) -> bool:
	return lanceur != null and lanceur.has_method("est_allie") and lanceur.est_allie(p)


## 🌐 Hôte : ce que l'invité doit savoir pour afficher cet objet (voir appliquer_etat_reseau)
func etat_reseau() -> Array:
	return [global_position, etat, charge, ecrasement, visible, duree_vie, eclair_vers]


func appliquer_etat_reseau(t: Array) -> void:
	if t.size() < 5:
		return
	global_position = t[0]
	etat = t[1]
	charge = t[2]
	ecrasement = t[3]
	visible = t[4]
	if t.size() > 6:
		duree_vie = t[5] # 🧪 (les restes d'un impact s'effacent)
		eclair_vers = t[6] # 🏮 (l'éclair de la lanterne)


func _particules(couleur: Color, nombre: int, vitesse: float) -> void:
	# ✨ Toujours dans le monde : tenu, l'objet est enfant du personnage et la position serait fausse
	var monde: Node = tenu_par.get_parent() if tenu_par != null and is_instance_valid(tenu_par) else get_parent()
	Partie.reseau.effet("particules", [global_position, couleur, nombre, vitesse]) # 🌐 (rien hors ligne)
	particules_a(monde, global_position, couleur, nombre, vitesse)


## ✨ Petites particules à une position du monde (aussi rejouées chez l'invité en ligne)
static func particules_a(monde: Node, ou: Vector2, couleur: Color, nombre: int, vitesse: float) -> void:
	if monde == null:
		return
	var p := CPUParticles2D.new()
	p.position = ou + Vector2(0.0, -12.0)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = nombre
	p.lifetime = 0.7
	p.direction = Vector2(0.0, -1.0)
	p.spread = 80.0
	p.initial_velocity_min = vitesse * 0.4
	p.initial_velocity_max = vitesse
	p.gravity = Vector2(0.0, 700.0)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = couleur
	monde.add_child(p)
	monde.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


# 🎨 --- Dessins ---------------------------------------------------------------------

func _draw() -> void:
	match etat:
		"eclat":
			_dessiner_eclat()
			return
		"actif":
			if type == "champignon":
				_dessiner_champignon(Vector2.ZERO, true)
			else:
				_dessiner_lanterne(Vector2.ZERO, true)
				_dessiner_eclair()
			return
		"boomerang":
			# 🪃 Il tourne sur lui-même en volant
			draw_set_transform(Vector2(0.0, -14.0), temps * 22.0, Vector2.ONE)
			_dessiner_boomerang(Vector2(0.0, 14.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
	var flottement := 0.0
	if etat == "pose":
		flottement = sin(temps * 3.0) * 3.0
		# 🧪 Halo discret pour repérer l'objet, et son ombre au sol (qui rétrécit quand il flotte haut)
		draw_circle(Vector2(0.0, -14.0), 26.0 + sin(temps * 4.0) * 2.0, Color(0.5, 0.8, 1.0, 0.12))
		draw_colored_polygon(_ellipse(Vector2(0.0, 2.0), Vector2(15.0 + flottement * 0.8, 4.5)), Color(0.0, 0.0, 0.0, 0.3))
	var d := Vector2(0.0, flottement)
	match type:
		"potion_slime":
			_dessiner_potion(d)
		"bouclier_cristal":
			_dessiner_bouclier(d)
		"bombe_slime":
			_dessiner_bombe(d)
		"plume_vent":
			_dessiner_plume(d)
		"ancre":
			_dessiner_ancre(d)
		"pierre_glace":
			_dessiner_pierre(d)
		"lanterne_anguille":
			_dessiner_lanterne(d, false)
		"sablier":
			_dessiner_sablier(d)
		"cristal_ultime":
			_dessiner_cristal(d)
		"marteau":
			_dessiner_marteau(d)
		"boomerang":
			_dessiner_boomerang(d)
		"champignon":
			_dessiner_champignon(d, false)
		"potion_geant":
			_dessiner_potion_geant(d)
		"aimant":
			_dessiner_aimant(d)


# 🎨 --- Dessins des objets ---------------------------------------------------------------
# Tous partagent le même trait sombre (ENCRE), une face éclairée en haut à gauche, une face
# dans l'ombre en bas à droite et un petit reflet blanc. L'origine est aux pieds de l'objet,
# qui monte jusqu'à environ y = -40.

const ENCRE := Color(0.13, 0.1, 0.17)


## 🎨 Polygone plein avec son contour
func _forme(points: PackedVector2Array, couleur: Color, bord: Color = ENCRE, epaisseur := 2.0) -> void:
	draw_colored_polygon(points, couleur)
	draw_polyline(points + PackedVector2Array([points[0]]), bord, epaisseur, true)


## 🎨 Disque plein avec son contour
func _disque(centre: Vector2, rayon: float, couleur: Color, bord: Color = ENCRE, epaisseur := 2.0) -> void:
	draw_circle(centre, rayon, couleur)
	draw_arc(centre, rayon, 0.0, TAU, 36, bord, epaisseur, true)


## 🎨 Points d'une ellipse
func _ellipse(centre: Vector2, rayons: Vector2, n := 24) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		points.append(centre + Vector2(cos(a) * rayons.x, sin(a) * rayons.y))
	return points


## 🎨 Points d'un rectangle aux coins arrondis
func _arrondi(rect: Rect2, rayon: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var coins := [rect.position + Vector2(rect.size.x - rayon, rayon), rect.position + Vector2(rect.size.x - rayon, rect.size.y - rayon), rect.position + Vector2(rayon, rect.size.y - rayon), rect.position + Vector2(rayon, rayon)]
	for k in 4:
		for i in 5:
			var a := -PI / 2.0 + PI / 2.0 * k + PI / 2.0 * i / 4.0
			points.append(coins[k] + Vector2(cos(a), sin(a)) * rayon)
	return points


## 🎨 Trait épais avec contour (tiges, anneaux)
func _trait(a: Vector2, b: Vector2, couleur: Color, epaisseur: float) -> void:
	draw_line(a, b, ENCRE, epaisseur + 3.0, true)
	draw_line(a, b, couleur, epaisseur, true)


## 🎨 Petit reflet blanc
func _reflet(centre: Vector2, rayons: Vector2, alpha := 0.8) -> void:
	draw_colored_polygon(_ellipse(centre, rayons, 12), Color(1.0, 1.0, 1.0, alpha))


## 🔨 Marteau de forge : tête de fer biseautée (face claire dessus), manche de bois cerclé de cuir
func _dessiner_marteau(d: Vector2) -> void:
	var bois := Color("9a6534")
	var bois_clair := Color("c38a4b")
	var fer := Color("7c8491")
	var fer_clair := Color("b3bbc6")
	var fer_sombre := Color("4e545e")
	# manche
	_forme(_arrondi(Rect2(d.x - 3.5, d.y - 30.0, 7.0, 30.0), 2.5), bois)
	draw_line(d + Vector2(-1.5, -27.0), d + Vector2(-1.5, -4.0), bois_clair, 1.5, true)
	for y in [-8.0, -12.0, -16.0]:
		draw_line(d + Vector2(-3.5, y), d + Vector2(3.5, y), Color("5a3415"), 1.6, true)
	# tête : face avant, dessus clair, dessous sombre
	var tete := Rect2(d.x - 15.0, d.y - 40.0, 30.0, 15.0)
	_forme(_arrondi(tete, 2.0), fer)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-13.0, -39.0), d + Vector2(13.0, -39.0), d + Vector2(10.0, -34.0), d + Vector2(-10.0, -34.0)]), fer_clair)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-13.0, -26.0), d + Vector2(13.0, -26.0), d + Vector2(10.0, -30.0), d + Vector2(-10.0, -30.0)]), fer_sombre)
	draw_rect(Rect2(d.x - 3.0, d.y - 38.0, 6.0, 11.0), fer_sombre)
	draw_rect(Rect2(d.x - 15.0, d.y - 40.0, 30.0, 15.0), ENCRE, false, 2.0)
	_reflet(d + Vector2(-9.0, -36.5), Vector2(2.5, 1.2))


## 🪃 Boomerang de bois clair : deux bras épais aux bouts ronds, joints au coude ; bande sombre
## le long du bord intérieur et cerclages aux pointes
func _dessiner_boomerang(d: Vector2) -> void:
	var bois := Color("dca85e")
	var bois_sombre := Color("8c5a2a")
	var coude := d + Vector2(0.0, -7.0)
	var bras: Array = []
	for angle in [deg_to_rad(-38.0), deg_to_rad(38.0)]:
		var points := PackedVector2Array()
		for pt in _arrondi(Rect2(-4.8, -35.0, 9.6, 40.0), 4.5):
			points.append(coude + pt.rotated(angle))
		bras.append(points)
	for points in bras:
		draw_polyline(points + PackedVector2Array([points[0]]), ENCRE, 5.0, true)
	for points in bras:
		draw_colored_polygon(points, bois)
	for angle in [deg_to_rad(-38.0), deg_to_rad(38.0)]:
		var sens := -1.0 if angle < 0.0 else 1.0
		# bande sombre côté intérieur, et cerclage de la pointe
		draw_line(coude + Vector2(sens * 2.5, -4.0).rotated(angle), coude + Vector2(sens * 2.5, -30.0).rotated(angle), bois_sombre, 2.2, true)
		draw_line(coude + Vector2(-4.8, -27.0).rotated(angle), coude + Vector2(4.8, -27.0).rotated(angle), bois_sombre, 3.0, true)
	_reflet(coude + Vector2(-2.0, -18.0).rotated(deg_to_rad(-38.0)), Vector2(1.6, 3.0), 0.55)


## 🍄 Champignon bondissant : chapeau violet bombé à pois, bord plus sombre, lamelles claires,
## pied crème qui s'évase ; le chapeau s'écrase au bond
func _dessiner_champignon(d: Vector2, pose: bool) -> void:
	var pied := Color("f3e6cc")
	var pied_ombre := Color("d4bf96")
	var chapeau := Color("a74fd6")
	var chapeau_sombre := Color("6f2f96")
	var lamelles := Color("e9d6f6")
	var tasse := 1.0 - 0.35 * ecrasement if pose else 1.0
	if pose:
		draw_circle(d + Vector2(0.0, -10.0), 30.0 + sin(temps * 5.0) * 2.0, Color(0.8, 0.5, 1.0, 0.1))
	# pied
	var pied_forme := PackedVector2Array([d + Vector2(-5.0, -16.0), d + Vector2(5.0, -16.0), d + Vector2(8.0, -1.0), d + Vector2(-8.0, -1.0)])
	_forme(pied_forme, pied)
	draw_colored_polygon(PackedVector2Array([d + Vector2(2.0, -15.0), d + Vector2(5.0, -16.0), d + Vector2(8.0, -2.0), d + Vector2(4.0, -2.0)]), pied_ombre)
	# lamelles : ellipse plate sous le chapeau
	var bas := -16.0
	draw_colored_polygon(_ellipse(d + Vector2(0.0, bas), Vector2(20.0, 4.0 * tasse)), lamelles)
	# dôme
	var dome := PackedVector2Array()
	for i in 19:
		var a := PI + PI * i / 18.0
		dome.append(d + Vector2(cos(a) * 20.0, bas + sin(a) * 19.0 * tasse))
	_forme(dome, chapeau)
	# bord sombre du chapeau (bande basse) et pois
	var bande := PackedVector2Array()
	for i in 19:
		var a := PI + PI * i / 18.0
		bande.append(d + Vector2(cos(a) * 20.0, bas + sin(a) * 19.0 * tasse))
	for i in range(18, -1, -1):
		var a := PI + PI * i / 18.0
		bande.append(d + Vector2(cos(a) * 20.0, bas + sin(a) * 19.0 * tasse * 0.3))
	draw_colored_polygon(bande, Color(chapeau_sombre, 0.55))
	for pos in [Vector2(-10.0, -8.0), Vector2(3.0, -14.0), Vector2(12.0, -5.0), Vector2(-3.0, -3.0)]:
		var centre := d + Vector2(pos.x, bas + pos.y * tasse)
		var rayon := 3.2 if pos.y < -10.0 else 2.6
		_disque(centre, rayon, lamelles, chapeau_sombre, 1.2)
	_reflet(d + Vector2(-9.0, bas - 13.0 * tasse), Vector2(4.0, 2.0), 0.55)
	draw_arc(d + Vector2(0.0, bas), 20.0, PI, TAU, 24, ENCRE, 2.0, true)


## 🧪 Potion de géant : fiole évasée, liquide orange qui bouillonne, étiquette à la flèche
func _dessiner_potion_geant(d: Vector2) -> void:
	var verre := Color(0.93, 0.9, 0.97, 0.75)
	var orange := Color("ff8c2a")
	var orange_sombre := Color("d8641a")
	# corps évasé (trapèze aux coins bas arrondis)
	var corps := PackedVector2Array([d + Vector2(-6.0, -28.0), d + Vector2(6.0, -28.0), d + Vector2(13.0, -8.0), d + Vector2(11.0, -2.0), d + Vector2(6.0, 0.0), d + Vector2(-6.0, 0.0), d + Vector2(-11.0, -2.0), d + Vector2(-13.0, -8.0)])
	draw_colored_polygon(corps, verre)
	# liquide : la moitié basse du trapèze, surface ondulée
	var vague := sin(temps * 4.0) * 1.0
	var liquide := PackedVector2Array([d + Vector2(-10.5, -15.0 + vague), d + Vector2(0.0, -16.0 - vague), d + Vector2(10.5, -15.0 + vague), d + Vector2(13.0, -8.0), d + Vector2(11.0, -2.0), d + Vector2(6.0, 0.0), d + Vector2(-6.0, 0.0), d + Vector2(-11.0, -2.0), d + Vector2(-13.0, -8.0)])
	draw_colored_polygon(liquide, orange)
	draw_colored_polygon(PackedVector2Array([d + Vector2(4.0, -14.0), d + Vector2(10.5, -15.0), d + Vector2(13.0, -8.0), d + Vector2(11.0, -2.0), d + Vector2(6.0, 0.0)]), orange_sombre)
	draw_circle(d + Vector2(-3.0, -5.0 - fmod(temps * 9.0, 9.0)), 1.8, Color(1.0, 0.95, 0.7, 0.9))
	draw_circle(d + Vector2(4.0, -3.0 - fmod(temps * 7.0 + 3.0, 9.0)), 1.4, Color(1.0, 0.95, 0.7, 0.9))
	# goulot, bouchon, contour
	draw_rect(Rect2(d.x - 6.0, d.y - 34.0, 12.0, 7.0), verre)
	_forme(_arrondi(Rect2(d.x - 5.0, d.y - 40.0, 10.0, 7.0), 2.0), Color("9a6534"))
	draw_polyline(corps + PackedVector2Array([corps[0]]), ENCRE, 2.0, true)
	draw_line(d + Vector2(-6.0, -34.0), d + Vector2(-6.0, -28.0), ENCRE, 2.0, true)
	draw_line(d + Vector2(6.0, -34.0), d + Vector2(6.0, -28.0), ENCRE, 2.0, true)
	# étiquette : parchemin avec une flèche vers le haut (grandir)
	draw_rect(Rect2(d.x - 6.0, d.y - 13.0, 12.0, 8.0), Color("fff2cc"))
	draw_rect(Rect2(d.x - 6.0, d.y - 13.0, 12.0, 8.0), Color("b48a4a"), false, 1.0)
	draw_line(d + Vector2(0.0, -6.5), d + Vector2(0.0, -11.5), orange_sombre, 1.6, true)
	draw_line(d + Vector2(-2.5, -9.0), d + Vector2(0.0, -11.5), orange_sombre, 1.6, true)
	draw_line(d + Vector2(2.5, -9.0), d + Vector2(0.0, -11.5), orange_sombre, 1.6, true)
	_reflet(d + Vector2(-7.5, -22.0), Vector2(1.5, 4.0), 0.7)


## 🧲 Aimant d'ombre : fer à cheval violet sombre, arête claire, pôles pâles, ondes qui aspirent
func _dessiner_aimant(d: Vector2) -> void:
	var corps := Color("4b2a6b")
	var arete := Color("7a52a6")
	var bout := Color("e2d6f3")
	var centre := d + Vector2(0.0, -22.0)
	draw_arc(centre, 12.0, PI, TAU, 20, ENCRE, 12.5, true)
	draw_line(centre + Vector2(-12.0, -0.5), centre + Vector2(-12.0, 16.0), ENCRE, 12.5, true)
	draw_line(centre + Vector2(12.0, -0.5), centre + Vector2(12.0, 16.0), ENCRE, 12.5, true)
	draw_arc(centre, 12.0, PI, TAU, 20, corps, 9.0, true)
	draw_line(centre + Vector2(-12.0, -0.5), centre + Vector2(-12.0, 16.0), corps, 9.0, true)
	draw_line(centre + Vector2(12.0, -0.5), centre + Vector2(12.0, 16.0), corps, 9.0, true)
	draw_arc(centre, 14.5, PI * 1.1, PI * 1.6, 10, arete, 1.8, true)
	draw_line(centre + Vector2(-14.5, 0.0), centre + Vector2(-14.5, 8.0), arete, 1.8, true)
	# pôles
	for signe in [-1.0, 1.0]:
		var pole := Rect2(centre.x + signe * 12.0 - 4.5, centre.y + 9.0, 9.0, 7.5)
		draw_rect(pole, bout)
		draw_rect(pole, ENCRE, false, 1.6)
	# ondes aspirées vers l'entrée du fer
	for i in 2:
		var r := 20.0 + fmod(temps * 14.0 + i * 8.0, 16.0)
		draw_arc(centre + Vector2(0.0, 12.0), r, PI * 0.15, PI * 0.85, 12, Color(0.8, 0.6, 1.0, 0.5 * (1.0 - (r - 20.0) / 16.0)), 2.0, true)


## 💎 Cristal à facettes dont les couleurs tournent ; en main, un anneau blanc se remplit
## avec la charge et la lueur grandit
func _dessiner_cristal(d: Vector2) -> void:
	var centre := d + Vector2(0.0, -18.0)
	var lueur := 0.18 + 0.3 * charge + 0.06 * sin(temps * 6.0)
	draw_circle(centre, 30.0 + 8.0 * charge, Color.from_hsv(fmod(temps * 0.15, 1.0), 0.6, 1.0, lueur))
	var sommets := PackedVector2Array([Vector2(0.0, -20.0), Vector2(12.0, -8.0), Vector2(10.0, 12.0), Vector2(0.0, 20.0), Vector2(-10.0, 12.0), Vector2(-12.0, -8.0)])
	var contour := PackedVector2Array()
	for s_ in sommets:
		contour.append(centre + s_)
	draw_polyline(contour + PackedVector2Array([contour[0]]), ENCRE, 4.0, true)
	for i in sommets.size():
		var teinte := Color.from_hsv(fmod(temps * 0.25 + i / 6.0, 1.0), 0.7, 1.0)
		draw_colored_polygon(PackedVector2Array([centre, centre + sommets[i], centre + sommets[(i + 1) % sommets.size()]]), teinte)
	for s_ in sommets:
		draw_line(centre, centre + s_, Color(1.0, 1.0, 1.0, 0.35), 1.0, true)
	draw_polyline(contour + PackedVector2Array([contour[0]]), Color(1.0, 1.0, 1.0, 0.9), 2.0, true)
	draw_line(centre + Vector2(-4.0, -12.0), centre + Vector2(2.0, 4.0), Color(1.0, 1.0, 1.0, 0.55), 2.0, true)
	# 💎 Anneau de niveau : visible au sol comme en main, pour savoir ce qu'il reste à remplir
	draw_arc(centre, 26.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.25), 2.0, true)
	draw_arc(centre, 26.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(charge, 0.001), 40, Color.WHITE, 4.0, true)
	# 💎 Étincelle qui tourne autour
	var a := temps * 4.0
	draw_circle(centre + Vector2(cos(a), sin(a) * 0.5) * 24.0, 2.5, Color(1.0, 1.0, 1.0, 0.9))


## 🧪 Potion de slime : fiole ronde au liquide bleu (fond plus sombre), col et bouchon de liège,
## grand reflet de verre
func _dessiner_potion(d: Vector2) -> void:
	var verre := Color(0.88, 0.95, 1.0, 0.75)
	var bleu := Color("3f8cff")
	var bleu_sombre := Color("2a63c9")
	var centre := d + Vector2(0.0, -13.0)
	# col et bouchon
	draw_rect(Rect2(d.x - 6.0, d.y - 31.0, 12.0, 9.0), verre)
	_forme(_arrondi(Rect2(d.x - 5.0, d.y - 38.0, 10.0, 8.0), 2.0), Color("9a6534"))
	draw_line(d + Vector2(-3.0, -36.0), d + Vector2(-3.0, -32.0), Color("c38a4b"), 1.5, true)
	# corps
	draw_circle(centre, 13.5, verre)
	var liquide := PackedVector2Array()
	for i in 19:
		var angle := deg_to_rad(12.0 + 156.0 * i / 18.0)
		liquide.append(centre + Vector2(cos(angle), sin(angle)) * 12.0)
	draw_colored_polygon(liquide, bleu)
	var fond := PackedVector2Array()
	for i in 13:
		var angle := deg_to_rad(40.0 + 100.0 * i / 12.0)
		fond.append(centre + Vector2(cos(angle), sin(angle)) * 12.0)
	fond.append(centre + Vector2(-6.0, 6.0))
	fond.append(centre + Vector2(6.0, 6.0))
	draw_colored_polygon(fond, bleu_sombre)
	draw_line(liquide[0], liquide[liquide.size() - 1], Color(0.7, 0.9, 1.0, 0.95), 1.5, true)
	draw_circle(centre + Vector2(3.0, 4.0 + sin(temps * 5.0) * 1.5), 1.6, Color(0.75, 0.92, 1.0, 0.9))
	draw_circle(centre + Vector2(-2.0, 7.0 + sin(temps * 4.0 + 1.0) * 1.0), 1.1, Color(0.75, 0.92, 1.0, 0.9))
	# contours et reflet
	draw_arc(centre, 13.5, 0.0, TAU, 36, ENCRE, 2.0, true)
	draw_line(d + Vector2(-6.0, -31.0), d + Vector2(-6.0, -25.0), ENCRE, 2.0, true)
	draw_line(d + Vector2(6.0, -31.0), d + Vector2(6.0, -25.0), ENCRE, 2.0, true)
	_reflet(centre + Vector2(-5.5, -5.5), Vector2(2.6, 3.6), 0.85)


## 🛡️ Bouclier de cristal : écu bordé d'argent, cœur de cristal bleu à facettes, gemme centrale
func _dessiner_bouclier(d: Vector2) -> void:
	var argent := Color("c3ccd9")
	var argent_sombre := Color("7d8794")
	var cristal := Color("6fd8ff")
	var cristal_sombre := Color("3aa6dd")
	var cristal_clair := Color("c9f2ff")
	var ecu := PackedVector2Array([d + Vector2(-15.0, -36.0), d + Vector2(15.0, -36.0), d + Vector2(15.0, -20.0), d + Vector2(0.0, -2.0), d + Vector2(-15.0, -20.0)])
	_forme(ecu, argent)
	draw_colored_polygon(PackedVector2Array([d + Vector2(2.0, -36.0), d + Vector2(15.0, -36.0), d + Vector2(15.0, -20.0), d + Vector2(0.0, -2.0), d + Vector2(0.0, -6.0), d + Vector2(11.0, -20.0), d + Vector2(11.0, -32.0), d + Vector2(2.0, -32.0)]), argent_sombre)
	var coeur := PackedVector2Array([d + Vector2(-11.0, -32.0), d + Vector2(11.0, -32.0), d + Vector2(11.0, -20.0), d + Vector2(0.0, -7.0), d + Vector2(-11.0, -20.0)])
	draw_colored_polygon(coeur, cristal)
	draw_colored_polygon(PackedVector2Array([d + Vector2(0.0, -32.0), d + Vector2(11.0, -32.0), d + Vector2(11.0, -20.0), d + Vector2(0.0, -7.0)]), cristal_sombre)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-6.0, -28.0), d + Vector2(0.0, -31.0), d + Vector2(6.0, -28.0), d + Vector2(0.0, -12.0)]), cristal_clair)
	draw_polyline(coeur + PackedVector2Array([coeur[0]]), ENCRE, 1.5, true)
	_disque(d + Vector2(0.0, -22.0), 3.0, Color.WHITE, cristal_sombre, 1.2)
	_reflet(d + Vector2(-7.0, -28.0), Vector2(1.6, 2.6), 0.75)


## 🟢 Bombe de slime : boule verte brillante (dessous plus sombre), bouchon, deux gouttes
func _dessiner_bombe(d: Vector2) -> void:
	var c := d + Vector2(0.0, -15.0)
	var vert := Color("56c24a")
	var vert_sombre := Color("2f8a2a")
	_forme(_arrondi(Rect2(d.x - 4.0, d.y - 35.0, 8.0, 7.0), 2.0), Color("9a6534"))
	draw_circle(c, 14.0, vert_sombre)
	draw_circle(c + Vector2(-2.0, -2.5), 11.5, vert)
	draw_arc(c, 14.0, 0.0, TAU, 36, ENCRE, 2.0, true)
	# gouttes qui coulent
	var goutte := c + Vector2(9.0, 10.0 + sin(temps * 4.0) * 1.5)
	draw_colored_polygon(PackedVector2Array([goutte + Vector2(-3.0, -4.0), goutte + Vector2(3.0, -4.0), goutte + Vector2(0.0, 5.0)]), vert)
	_disque(goutte, 3.0, vert, ENCRE, 1.2)
	_disque(c + Vector2(-11.0, 7.0), 2.2, vert, ENCRE, 1.2)
	_reflet(c + Vector2(-5.0, -6.0), Vector2(3.6, 2.4), 0.75)
	draw_arc(c, 9.5, deg_to_rad(20.0), deg_to_rad(100.0), 8, Color(0.85, 1.0, 0.7, 0.6), 1.5, true)


## 🪶 Plume de vent : plume blanche courbée, barbes fines, tuyau doré, deux souffles qui tournent
func _dessiner_plume(d: Vector2) -> void:
	var blanc := Color("f6f9ff")
	var ombre := Color("cfdeee")
	var base := d + Vector2(-10.0, -2.0)
	var pointe := d + Vector2(10.0, -37.0)
	var direction := (pointe - base).normalized()
	var normale := direction.orthogonal()
	var contour := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		contour.append(base + (pointe - base) * t + normale * sin(t * PI) * 8.0 * (1.0 - t * 0.2))
	for i in range(10, -1, -1):
		var t := i / 10.0
		contour.append(base + (pointe - base) * t - normale * sin(t * PI) * 6.0 * (1.0 - t * 0.2))
	_forme(contour, blanc, ENCRE, 1.6)
	# côté dans l'ombre (droite) et barbes
	var moitie := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		moitie.append(base + (pointe - base) * t - normale * sin(t * PI) * 6.0 * (1.0 - t * 0.2))
	for i in range(10, -1, -1):
		var t := i / 10.0
		moitie.append(base + (pointe - base) * t)
	draw_colored_polygon(moitie, ombre)
	for i in range(2, 9):
		var t := i / 10.0
		var sur := base + (pointe - base) * t
		draw_line(sur, sur + normale * sin(t * PI) * 6.5 + direction * 3.0, Color(0.75, 0.82, 0.92, 0.9), 1.0, true)
		draw_line(sur, sur - normale * sin(t * PI) * 4.5 + direction * 3.0, Color(0.7, 0.78, 0.9, 0.9), 1.0, true)
	draw_line(base, pointe, Color("d9b25f"), 2.0, true)
	draw_line(base + Vector2(-1.0, 2.0), base + direction * 5.0, ENCRE, 2.5, true)
	var souffle := Color(1.0, 1.0, 1.0, 0.6)
	draw_arc(d + Vector2(-16.0, -22.0), 8.0, temps * 2.0, temps * 2.0 + PI * 0.9, 10, souffle, 1.5, true)
	draw_arc(d + Vector2(16.0, -12.0), 6.0, -temps * 2.5, -temps * 2.5 + PI * 0.8, 8, souffle, 1.5, true)


## ⚓ Ancre de fer : anneau, tige à arête claire, jas, bras recourbés et pattes larges
func _dessiner_ancre(d: Vector2) -> void:
	var fer := Color("8a9099")
	var fer_clair := Color("c0c6cf")
	# anneau
	draw_arc(d + Vector2(0.0, -34.0), 4.5, 0.0, TAU, 14, ENCRE, 6.0, true)
	draw_arc(d + Vector2(0.0, -34.0), 4.5, 0.0, TAU, 14, fer, 3.0, true)
	# tige et jas
	_trait(d + Vector2(0.0, -29.0), d + Vector2(0.0, -4.0), fer, 5.0)
	draw_line(d + Vector2(-1.2, -28.0), d + Vector2(-1.2, -8.0), fer_clair, 1.2, true)
	_trait(d + Vector2(-11.0, -24.0), d + Vector2(11.0, -24.0), fer, 4.0)
	# bras
	draw_arc(d + Vector2(0.0, -15.0), 13.0, deg_to_rad(10.0), deg_to_rad(170.0), 16, ENCRE, 8.0, true)
	draw_arc(d + Vector2(0.0, -15.0), 13.0, deg_to_rad(10.0), deg_to_rad(170.0), 16, fer, 5.0, true)
	draw_arc(d + Vector2(0.0, -15.0), 11.5, deg_to_rad(60.0), deg_to_rad(120.0), 8, fer_clair, 1.2, true)
	# pattes
	_forme(PackedVector2Array([d + Vector2(13.0, -8.0), d + Vector2(19.0, -17.0), d + Vector2(9.0, -15.0)]), fer, ENCRE, 1.8)
	_forme(PackedVector2Array([d + Vector2(-13.0, -8.0), d + Vector2(-19.0, -17.0), d + Vector2(-9.0, -15.0)]), fer, ENCRE, 1.8)
	# pointe du bas
	_forme(PackedVector2Array([d + Vector2(-3.0, -5.0), d + Vector2(3.0, -5.0), d + Vector2(0.0, 0.0)]), fer, ENCRE, 1.5)


## 🧊 Pierre de glace : gemme taillée (facette gauche sombre, droite claire, table en haut), éclat
func _dessiner_pierre(d: Vector2) -> void:
	var glace := Color("a9e4ff")
	var glace_sombre := Color("6fc0ea")
	var glace_claire := Color("e3f7ff")
	var gemme := PackedVector2Array([d + Vector2(-6.0, -36.0), d + Vector2(6.0, -36.0), d + Vector2(13.0, -24.0), d + Vector2(7.0, -3.0), d + Vector2(-7.0, -3.0), d + Vector2(-13.0, -24.0)])
	_forme(gemme, glace)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-13.0, -24.0), d + Vector2(-6.0, -36.0), d + Vector2(-3.0, -24.0), d + Vector2(-7.0, -3.0)]), glace_sombre)
	draw_colored_polygon(PackedVector2Array([d + Vector2(6.0, -36.0), d + Vector2(13.0, -24.0), d + Vector2(7.0, -3.0), d + Vector2(3.0, -24.0)]), glace_claire)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-6.0, -36.0), d + Vector2(6.0, -36.0), d + Vector2(3.0, -24.0), d + Vector2(-3.0, -24.0)]), Color("c9efff"))
	for ligne in [[Vector2(-13.0, -24.0), Vector2(-3.0, -24.0)], [Vector2(13.0, -24.0), Vector2(3.0, -24.0)], [Vector2(-3.0, -24.0), Vector2(-7.0, -3.0)], [Vector2(3.0, -24.0), Vector2(7.0, -3.0)], [Vector2(-6.0, -36.0), Vector2(-3.0, -24.0)], [Vector2(6.0, -36.0), Vector2(3.0, -24.0)]]:
		draw_line(d + ligne[0], d + ligne[1], Color(0.25, 0.55, 0.75, 0.8), 1.0, true)
	draw_polyline(gemme + PackedVector2Array([gemme[0]]), ENCRE, 2.0, true)
	var eclat := 1.0 + sin(temps * 6.0) * 0.4
	draw_line(d + Vector2(-5.0 - 3.5 * eclat, -28.0), d + Vector2(-5.0 + 3.5 * eclat, -28.0), Color.WHITE, 1.3, true)
	draw_line(d + Vector2(-5.0, -28.0 - 3.5 * eclat), d + Vector2(-5.0, -28.0 + 3.5 * eclat), Color.WHITE, 1.3, true)


## 🏮 Lanterne d'anguille : cadre de fer aux coins rivetés, anse, verre turquoise dégradé, pieds,
## et la petite anguille qui ondule dedans
func _dessiner_lanterne(d: Vector2, allumee: bool) -> void:
	var cadre := Color("2f3342")
	var cadre_clair := Color("596075")
	var coeur := d + Vector2(0.0, -18.0)
	if allumee:
		draw_circle(coeur, 40.0 + sin(temps * 5.0) * 4.0, Color(0.3, 1.0, 0.9, 0.1))
		draw_circle(coeur, 22.0 + sin(temps * 7.0) * 2.0, Color(0.3, 1.0, 0.9, 0.16))
	# anse et chapeau
	draw_arc(d + Vector2(0.0, -35.0), 6.0, PI, TAU, 10, ENCRE, 4.5, true)
	draw_arc(d + Vector2(0.0, -35.0), 6.0, PI, TAU, 10, cadre_clair, 2.0, true)
	_forme(PackedVector2Array([d + Vector2(-8.0, -36.0), d + Vector2(8.0, -36.0), d + Vector2(11.0, -31.0), d + Vector2(-11.0, -31.0)]), cadre)
	# corps et verre
	_forme(PackedVector2Array([d + Vector2(-10.0, -31.0), d + Vector2(10.0, -31.0), d + Vector2(10.0, -4.0), d + Vector2(-10.0, -4.0)]), cadre)
	var alpha := 0.7 if allumee else 0.5
	draw_rect(Rect2(d.x - 7.5, d.y - 28.0, 15.0, 21.0), Color(0.18, 0.75, 0.8, alpha))
	draw_rect(Rect2(d.x - 7.5, d.y - 17.0, 15.0, 10.0), Color(0.1, 0.5, 0.6, alpha * 0.8))
	draw_line(d + Vector2(0.0, -28.0), d + Vector2(0.0, -7.0), cadre, 1.5, true)
	for coin in [Vector2(-8.5, -29.5), Vector2(8.5, -29.5), Vector2(-8.5, -5.5), Vector2(8.5, -5.5)]:
		draw_circle(d + coin, 1.3, cadre_clair)
	# pieds
	draw_rect(Rect2(d.x - 9.0, d.y - 4.0, 4.0, 4.0), cadre)
	draw_rect(Rect2(d.x + 5.0, d.y - 4.0, 4.0, 4.0), cadre)
	draw_line(d + Vector2(-9.0, -30.0), d + Vector2(-9.0, -5.0), cadre_clair, 1.0, true)
	# ⚡ L'anguille
	var corps := PackedVector2Array()
	for i in 7:
		var x := -5.0 + 10.0 * i / 6.0
		corps.append(coeur + Vector2(x, sin(temps * 6.0 + x * 0.8) * 3.0))
	draw_polyline(corps, Color("d8ffb0"), 2.2, true)
	draw_circle(corps[6], 1.9, Color("f4ffe0"))
	_reflet(d + Vector2(-5.0, -24.0), Vector2(1.2, 3.0), 0.5)


## ⚡ Éclair en zigzag de la lanterne vers sa cible
func _dessiner_eclair() -> void:
	if eclair_vers == Vector2.ZERO:
		return
	var depart := Vector2(0.0, -17.0)
	var points := PackedVector2Array([depart])
	for i in range(1, 6):
		var t := i / 6.0
		var p := depart.lerp(eclair_vers, t)
		var normale := (eclair_vers - depart).normalized().orthogonal()
		points.append(p + normale * sin(temps * 60.0 + i * 2.3) * 9.0)
	points.append(eclair_vers)
	draw_polyline(points, Color(0.5, 1.0, 1.0, 0.35), 7.0)
	draw_polyline(points, Color(0.85, 1.0, 1.0, 0.95), 2.5)


## ⏳ Sablier : deux plaques de bois arrondies reliées par des montants, ampoules de verre,
## sable orange qui coule du haut vers le tas du bas
func _dessiner_sablier(d: Vector2) -> void:
	var bois := Color("9a6534")
	var bois_clair := Color("c38a4b")
	var verre := Color(0.88, 0.95, 1.0, 0.4)
	var verre_bord := Color("dfe9f3")
	var sable := Color("e8a43a")
	var sable_sombre := Color("c47d22")
	var centre := d + Vector2(0.0, -19.0)
	# montants
	for x in [-11.0, 11.0]:
		draw_line(d + Vector2(x, -33.0), d + Vector2(x, -5.0), ENCRE, 4.0, true)
		draw_line(d + Vector2(x, -33.0), d + Vector2(x, -5.0), bois, 2.0, true)
	# ampoules : deux cloches aux flancs courbes
	var haut := PackedVector2Array()
	var bas := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var largeur := 9.0 * (1.0 - t * t)
		haut.append(centre + Vector2(-largeur, -14.0 + 14.0 * t))
	for i in range(8, -1, -1):
		var t := i / 8.0
		var largeur := 9.0 * (1.0 - t * t)
		haut.append(centre + Vector2(largeur, -14.0 + 14.0 * t))
	for pt in haut:
		bas.append(Vector2(pt.x, 2.0 * centre.y - pt.y))
	draw_colored_polygon(haut, verre)
	draw_colored_polygon(bas, verre)
	# sable : tas du haut qui baisse, filet, tas du bas qui monte
	var niveau := 0.5 + sin(temps * 1.5) * 0.3
	var h := 9.0 * niveau
	draw_colored_polygon(PackedVector2Array([centre + Vector2(-9.0 * (1.0 - pow(1.0 - h / 14.0, 2.0)) * 0.9, -h), centre + Vector2(9.0 * (1.0 - pow(1.0 - h / 14.0, 2.0)) * 0.9, -h), centre + Vector2(1.5, 0.0), centre + Vector2(-1.5, 0.0)]), sable)
	var tas := 4.0 + 6.0 * (1.0 - niveau)
	draw_colored_polygon(PackedVector2Array([centre + Vector2(-8.0, 13.0), centre + Vector2(8.0, 13.0), centre + Vector2(0.0, 13.0 - tas)]), sable)
	draw_colored_polygon(PackedVector2Array([centre + Vector2(0.0, 13.0), centre + Vector2(8.0, 13.0), centre + Vector2(0.0, 13.0 - tas)]), sable_sombre)
	draw_line(centre, centre + Vector2(0.0, 13.0 - tas), sable, 1.5, true)
	draw_circle(centre + Vector2(0.0, 3.0 + fmod(temps * 20.0, 9.0)), 1.0, Color("ffd27a"))
	draw_polyline(haut + PackedVector2Array([haut[0]]), verre_bord, 1.5, true)
	draw_polyline(bas + PackedVector2Array([bas[0]]), verre_bord, 1.5, true)
	# plaques
	_forme(_arrondi(Rect2(d.x - 13.0, d.y - 38.0, 26.0, 6.0), 2.5), bois)
	_forme(_arrondi(Rect2(d.x - 13.0, d.y - 6.0, 26.0, 6.0), 2.5), bois)
	draw_line(d + Vector2(-10.0, -36.0), d + Vector2(10.0, -36.0), bois_clair, 1.2, true)
	_reflet(centre + Vector2(-4.0, -9.0), Vector2(1.2, 2.6), 0.6)


## 🧪 Reste visuel d'un impact : flaque de slime ou éclats de glace, qui s'effacent
func _dessiner_eclat() -> void:
	match type:
		"bombe_slime":
			var alpha := clampf(duree_vie / 0.9, 0.0, 1.0)
			var flaque := PackedVector2Array()
			for i in 22:
				var a := TAU * i / 22.0
				flaque.append(Vector2(cos(a) * (42.0 + sin(a * 3.0 + temps * 4.0) * 4.0), sin(a) * 10.0 - 2.0))
			draw_colored_polygon(flaque, Color(0.3, 0.72, 0.25, 0.85 * alpha))
			draw_circle(Vector2(-18.0, -8.0), 5.0, Color(0.45, 0.85, 0.3, alpha))
			draw_circle(Vector2(22.0, -6.0), 4.0, Color(0.45, 0.85, 0.3, alpha))
			draw_circle(Vector2(4.0, -14.0), 3.0, Color(0.45, 0.85, 0.3, alpha))
		"marteau":
			# 🔨 Fissures dans le sol et le marteau planté
			var alpha := clampf(duree_vie / 0.5, 0.0, 1.0)
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a) * 0.35) * (30.0 + i * 6.0), Color(0.2, 0.15, 0.1, alpha), 2.0)
			_dessiner_marteau(Vector2(0.0, 4.0))
		"pierre_glace":
			var alpha := clampf(duree_vie / 0.5, 0.0, 1.0)
			var ecart := (1.0 - alpha) * 30.0
			for i in 6:
				var a := TAU * i / 6.0 + 0.4
				var c := Vector2(0.0, -14.0) + Vector2(cos(a), sin(a)) * (8.0 + ecart)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -5.0), c + Vector2(4.0, 3.0), c + Vector2(-4.0, 3.0)]), Color(0.8, 0.95, 1.0, alpha))


## ✋ Où est la main du combattant, sur l'image qu'il montre en ce moment (repère du
## combattant, pieds à l'origine). La main est la pointe la plus en avant de la bande des
## bras, hors lames fines ; si elle tombe à un endroit peu plausible (tête, bout d'arme,
## effet), on garde un point devant le ventre, à l'échelle de sa taille.
static func point_main(perso: Node2D) -> Vector2:
	var regard := float(perso.get("regard")) if perso.get("regard") != null else 1.0
	var taille := Vector2(56.0, 66.0)
	var centre_y := -33.0
	var forme_perso = perso.get_node_or_null("Forme")
	if forme_perso is CollisionShape2D and forme_perso.shape is RectangleShape2D:
		taille = forme_perso.shape.size * forme_perso.scale
		centre_y = forme_perso.position.y
	var defaut := Vector2(regard * taille.x * 0.42, centre_y + taille.y * 0.08)
	var sprite = perso.get_node_or_null("Sprite")
	if not (sprite is AnimatedSprite2D) or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return defaut
	if String(sprite.animation).ends_with("_gauche"):
		return defaut # 🧊 (dessin déjà tourné à gauche, cubes : le point devant le ventre suffit)
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return defaut
	var cle := texture.get_instance_id()
	if not mains_cache.has(cle):
		mains_cache[cle] = _chercher_main(texture)
	var trouve = mains_cache[cle]
	if trouve == null:
		return defaut
	# ✋ Du dessin (regard à droite) au repère du combattant, puis miroir s'il regarde à gauche
	var offset_droite: Vector2 = sprite.get_meta("offset_droite", sprite.offset)
	var point: Vector2 = sprite.transform * (offset_droite + Vector2(trouve))
	if regard < 0.0:
		point.x = -point.x
	# ✋ Plausible : devant l'axe du corps, sans partir loin (bout d'arme, effet)
	if point.x * regard < 0.0 or point.x * regard > taille.x * 0.5 + 70.0:
		return defaut
	return point + Vector2(0.0, 12.0) # ✋ l'objet est dessiné au-dessus de son origine : son milieu tombe dans la main


## ✋ Cherche la main sur une image (regard à droite) : renvoie un Vector2i dans le cadre
## de l'image (marges comprises), ou null
static func _chercher_main(texture: Texture2D):
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		if image.decompress() != OK:
			return null
	var marge := Vector2.ZERO
	if texture is AtlasTexture:
		marge = texture.margin.position
	var l := image.get_width()
	var h := image.get_height()
	var haut := -1
	var bas := -1
	for y in range(0, h, 2):
		for x in range(0, l, 3):
			if image.get_pixel(x, y).a > 0.78:
				if haut < 0:
					haut = y
				bas = y
				break
	if haut < 0:
		return null
	var hauteur := float(bas - haut)
	var meilleur := Vector2i(-1, -1)
	# ✋ Bande des mains : sous la tête (qui dépasse souvent en avant), au-dessus des genoux
	for y in range(int(haut + 0.5 * hauteur), int(haut + 0.8 * hauteur)):
		var x := l - 1
		while x >= 0 and image.get_pixel(x, y).a <= 0.78:
			x -= 1
		if x < 0:
			continue
		# ✋ assez épais (pas une lame ou une ficelle)
		if x < 3 or image.get_pixel(x - 3, y).a <= 0.78:
			continue
		if x > meilleur.x + 1:
			meilleur = Vector2i(x, y)
	if meilleur.x < 0:
		# ✋ Rien d'épais : le devant du dessin aux deux tiers de sa hauteur
		var y_secours := int(haut + 0.62 * hauteur)
		var x_secours := l - 1
		while x_secours >= 0 and image.get_pixel(x_secours, y_secours).a <= 0.78:
			x_secours -= 1
		if x_secours < 0:
			return null
		meilleur = Vector2i(x_secours - 4, y_secours)
	return Vector2i(meilleur.x - 5 + int(marge.x), meilleur.y + int(marge.y))
