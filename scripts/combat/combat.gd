extends Node
## 🎮 Scène de combat : charge le terrain choisi et fabrique ses collisions 2D d'après les
## repères enregistrés dans la scène du terrain (profil de l'île, plateformes, lac,
## échelle), place le personnage choisi dans le menu (joueur 1, clavier) face au PNJ
## tiré au hasard (IA), lance la musique du terrain si elle existe, et gère la fin du match.
## Lancée directement depuis l'éditeur, elle utilise les valeurs par défaut de Partie.

const SCENE_MENU := "res://scenes/menu_principal.tscn"
## 🎮 Combien de pixels 2D vaut une unité du monde 3D (voir aussi camera_combat.gd)
const PIXELS_PAR_UNITE := 32.0
## 🎮 Profil de l'île de base, en unités du générateur, si le terrain n'en fournit pas
const PROFIL_DEFAUT := [[-12.0, 0.0], [12.0, 0.0], [12.0, -0.6], [10.6, -2.6], [8.4, -4.6], [5.6, -6.6], [2.6, -8.2], [0.0, -9.6], [-2.6, -8.2], [-5.6, -6.6], [-8.4, -4.6], [-10.6, -2.6], [-12.0, -0.6]]

const SCRIPT_OBJET := preload("res://scripts/combat/objet.gd")
const SCRIPT_PAUSE := preload("res://scripts/menus/menu_pause.gd")
const SCRIPT_EVENEMENTS := preload("res://scripts/combat/evenements.gd")
## 🎮 Objets qui tombent du ciel : premier délai, puis intervalle aléatoire, et nombre maximum posés
const PREMIER_OBJET := 8.0
const INTERVALLE_OBJETS := Vector2(14.0, 22.0)
const OBJETS_MAX := 2

@onready var monde: Node2D = $Monde2D
@onready var hud: CanvasLayer = $HUD
@onready var camera: Camera2D = $Monde2D/Camera2D

var echelle := 1.0 ## agrandissement du terrain
var k := PIXELS_PAR_UNITE ## pixels par unité du générateur, échelle comprise
var bord := 384.0 ## demi-largeur du plateau, en pixels
var zone_eau := Rect2() ## lac, en pixels (vide s'il n'y en a pas)
var zones_glace: Array[Rect2] = [] ## ❄️ parties verglacées du plateau, en pixels
## 🕳️ Réglages optionnels d'un terrain (unités du générateur, y vers le haut) :
## zone de jeu [x, y_bas, largeur, hauteur], point de réapparition [x, y], hauteur
## d'où tombent les objets (20,3 unités = au-dessus des îles ; plus bas dans une grotte)
var zone_terrain: Array = []
var reapparition_terrain: Array = []
var hauteur_objets := 20.3
## 🏛️ Terrain en îlots : les vides entre eux, Vector2(x gauche, x droit) en pixels (vide
## ailleurs), et les plateformes qui montent et descendent [{corps, noeud_3d, y, amplitude,
## periode, phase}] (y et amplitude en unités du générateur)
var trous: Array[Vector2] = []
var plateformes_mobiles: Array = []
var temps_mobiles := 0.0
var combat_lance := false ## 🏁 vrai à partir de « Partez ! » : les plateformes mobiles attendent le signal
## 🌴 Terrain à plusieurs niveaux : la ligne du sol en pixels (vide ailleurs), et la zone de
## la cascade avec sa poussée vers le bas en px/s² (zone vide ailleurs)
var relief := PackedVector2Array()
var courant := Rect2()
var force_courant := 0.0
var prochain_objet := PREMIER_OBJET
## 💎 Cristaux d'ultime encore à faire tomber dans ce match (nombre de joueurs × 2)
var cristaux_restants := 0
var prochain_cristal := 24.0 ## 💎 premier cristal ; ensuite 35 à 50 s après la disparition du précédent
var pause: CanvasLayer ## ⏸️ menu pause (Échap), voir scripts/menus/menu_pause.gd
var combattants: Array = [] ## ⚔️ les combattants du match, dans l'ordre (humains puis bots)


## 🎮 Places de départ selon le nombre de combattants, en fractions de la demi-largeur du plateau
const PLACES := {2: [-0.7, 0.7], 3: [-0.75, 0.0, 0.75], 4: [-0.8, -0.27, 0.27, 0.8]}
## 🎮 Agrandissement du terrain selon le nombre de combattants (×1,25 à 3, ×1,5 à 4)
const AGRANDISSEMENTS := {2: 1.0, 3: 1.25, 4: 1.5}

var agrandir_selon_joueurs := true ## le tutoriel garde la taille normale


func _ready() -> void:
	_charger_terrain()
	# 🎮 Les humains d'abord (joueur 1, puis joueur 2 au même clavier), puis les bots avec
	# chacun son niveau ; si les bots n'ont pas été tirés par le menu, on les tire ici
	if Partie.pnjs.size() < Partie.nombre_bots():
		Partie.choisir_pnjs()
	var places: Array = PLACES.get(Partie.nombre_joueurs, PLACES[2])
	combattants = []
	var ids_humains := [Partie.joueur1, Partie.joueur2]
	for h in Partie.nombre_humains():
		combattants.append(_creer(ids_humains[h], h + 1, Vector2(places[combattants.size()] * bord, -40.0), false))
	for b in Partie.nombre_bots():
		# 🎯 À l'entraînement, les bots sont des mannequins : ni IA ni clavier
		var entrainement := Partie.en_entrainement()
		var bot := _creer(Partie.pnjs[b], combattants.size() + 1, Vector2(places[combattants.size()] * bord, -40.0), not entrainement, Partie.niveaux_bots[b], entrainement)
		bot.numero_bot = b + 1 # 🤖 le même numéro que sa pancarte dans le menu
		combattants.append(bot)
		if not entrainement and not Partie.reseau.en_attente_bot:
			Partie.noter_niveau_joue(Partie.niveaux_bots[b]) # 🤖 (le bot d'attente prendra le niveau le plus joué)
	# 🎨 La couleur choisie sur chaque pancarte du menu (en ligne : celles du salon, que l'hôte
	# envoie aux deux) ; deux fois le même combattant dans la même couleur : le suivant prend la
	# première couleur libre
	var humains := Partie.nombre_humains()
	var couleurs_prises := {} ## id -> [numéros de couleur déjà pris]
	for i in combattants.size():
		var c: Personnage = combattants[i]
		var voulue := 0
		if i == 0:
			voulue = Partie.couleur_joueur1
		elif i < humains:
			voulue = Partie.couleur_joueur2
		elif i - humains < Partie.couleurs_bots.size():
			voulue = Partie.couleurs_bots[i - humains]
		var prises: Array = couleurs_prises.get(c.id_personnage, [])
		var n := wrapi(voulue, 0, Personnage.DECALAGES_VARIANTES.size())
		while prises.has(n) and prises.size() < Personnage.DECALAGES_VARIANTES.size():
			n = (n + 1) % Personnage.DECALAGES_VARIANTES.size()
		prises.append(n)
		couleurs_prises[c.id_personnage] = prises
		if n > 0:
			c.poser_variante(n)
	if Partie.en_equipes():
		# 🤝 2 contre 2 : toi et le bot 1 à gauche (équipe 1), les bots 2 et 3 à droite (équipe 2)
		for i in combattants.size():
			combattants[i].equipe = 1 if i < 2 else 2
	for c in combattants:
		c.position.y -= _hauteur_relief(c.position.x) # 🌴 (0 sur un terrain plat)
		c.regard = 1 if c.position.x <= 0.0 else -1
		c.point_reapparition = Vector2(c.position.x * 0.85, -350.0 * echelle)
		if reapparition_terrain.size() >= 2:
			# 🕳️ Le terrain impose son point de réapparition (la plaque de la grotte)
			c.point_reapparition = Vector2(float(reapparition_terrain[0]) * k, -float(reapparition_terrain[1]) * k)
	if Partie.reseau.en_match:
		Partie.reseau.lier_combat(self) # 🌐 l'hôte pilote le 2e à distance, l'invité n'a que des miroirs
		for i in mini(2, combattants.size()):
			combattants[i].poser_pseudo(Partie.reseau.pseudo_de(i)) # 🏷️ les pseudos au-dessus des deux joueurs
	if Partie.survie_actif:
		# ❤️ Survie : les trois bots font équipe contre toi (ils ne se tapent pas entre eux)
		for i in range(1, combattants.size()):
			combattants[i].equipe = 2
		hud.bot_a_remplacer.connect(_survie_remplacer)
		_survie_charger_reserve()
	hud.lier(combattants)
	_creer_evenement()
	hud.rejouer.connect(_rejouer)
	hud.retour_menu.connect(_retour_menu)
	pause = SCRIPT_PAUSE.new()
	pause.name = "Pause"
	pause.combattant = combattants[0]
	add_child(pause)
	pause.quitter.connect(_retour_menu)
	prochain_objet = PREMIER_OBJET * minf(Partie.facteur_delai_objets(), 2.0)
	cristaux_restants = Partie.nombre_joueurs * 2 if agrandir_selon_joueurs else 0 # (pas dans le tutoriel)
	if Partie.en_entrainement() and agrandir_selon_joueurs:
		cristaux_restants = 99 # 🎯 à volonté et plus souvent, pour s'exercer à l'ultime
		prochain_cristal = 12.0
	_lancer_musique()
	# 🏁 Prêt ? Partez ! : personne ne bouge avant le signal
	for c in combattants:
		c.set_physics_process(false)
	hud.depart.connect(func() -> void:
		combat_lance = true
		for c in combattants:
			if is_instance_valid(c):
				c.set_physics_process(true)
	)
	hud.compte_a_rebours()


## 🎮 Remplace l'arène posée dans la scène par celle du terrain choisi, puis construit
## les collisions qui correspondent à sa forme.
## 🌄 Occlusion ambiante des terrains 3D (les creux s'assombrissent) : seulement sur le moteur
## Forward+ (PC). Sur mobile (apk) et dans le navigateur, elle n'existe pas : on n'en parle pas.
func _occlusion_ambiante(arene: Node) -> void:
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	for ciel in arene.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (ciel as WorldEnvironment).environment
		if env != null:
			env.ssao_enabled = true
			env.ssao_radius = 2.0
			env.ssao_intensity = 1.6


func _charger_terrain() -> void:
	var arene: Node = get_node_or_null("Arene")
	var scene := Partie.scene_terrain(Partie.terrain)
	if scene != null:
		if arene != null:
			arene.name = "AncienneArene"
			remove_child(arene)
			arene.queue_free()
		arene = scene.instantiate()
		arene.name = "Arene"
		add_child(arene)
		move_child(arene, 0)
		_occlusion_ambiante(arene)
	var profil: PackedVector2Array = PackedVector2Array()
	var plateformes: Array = [[-7.0, 4.0, 7.0], [7.0, 4.0, 7.0]]
	var lac: Dictionary = {}
	var glace: Array = [] # ❄️ [[x_min, x_max]] en unités du générateur, sur le plateau
	var rampes: Array = [] # 🏰 polygones pleins (escaliers), en unités du générateur, y vers le haut
	var demi_largeur := 12.0 # 🕳️ demi-largeur du plateau en unités (île élargie : plus)
	if arene != null:
		echelle = float(arene.get_meta("echelle", 1.0))
		# 🎮 Plus de combattants, plus grand terrain : l'arène 3D et ses collisions grandissent ensemble
		var agrandissement: float = AGRANDISSEMENTS.get(Partie.nombre_joueurs, 1.0) if agrandir_selon_joueurs else 1.0
		if agrandissement != 1.0:
			if arene is Node2D:
				arene.scale = Vector2.ONE * agrandissement # 🖼️ terrain 2D dessiné par code
			else:
				arene.scale = Vector3.ONE * agrandissement
			echelle *= agrandissement
		profil = arene.get_meta("profil", PackedVector2Array())
		plateformes = arene.get_meta("plateformes", plateformes)
		lac = arene.get_meta("lac", {})
		glace = arene.get_meta("glace", [])
		rampes = arene.get_meta("rampes", [])
		demi_largeur = float(arene.get_meta("bord", 12.0))
		zone_terrain = arene.get_meta("zone_de_jeu", [])
		reapparition_terrain = arene.get_meta("reapparition", [])
		hauteur_objets = float(arene.get_meta("hauteur_objets", 20.3))
		relief = PackedVector2Array()
		for p in arene.get_meta("relief", PackedVector2Array()):
			relief.append(Vector2(p.x, -p.y) * PIXELS_PAR_UNITE * echelle)
		var zone_courant: Array = arene.get_meta("courant", [])
		if zone_courant.size() >= 5:
			var u := PIXELS_PAR_UNITE * echelle
			courant = Rect2(float(zone_courant[0]) * u, -float(zone_courant[2]) * u, (float(zone_courant[1]) - float(zone_courant[0])) * u, (float(zone_courant[2]) - float(zone_courant[3])) * u)
			force_courant = float(zone_courant[4])
		trous = []
		for t in arene.get_meta("trous", []):
			trous.append(Vector2(float(t[0]), float(t[1])) * PIXELS_PAR_UNITE * echelle)
	if profil.is_empty():
		for p in PROFIL_DEFAUT:
			profil.append(Vector2(p[0], p[1]))
	k = PIXELS_PAR_UNITE * echelle
	bord = demi_largeur * k
	zones_glace = []
	for g in glace:
		# ❄️ Une bande autour du niveau du plateau : les pieds y sont entre -40 et +20 px
		zones_glace.append(Rect2(float(g[0]) * k, -40.0, (float(g[1]) - float(g[0])) * k, 60.0))
	_construire_collisions(profil, plateformes, lac, rampes)
	camera.limites = Rect2(-1000.0 * echelle, -1000.0 * echelle, 2000.0 * echelle, 1600.0 * echelle)
	camera.zoom_min = 0.55 / echelle


## 🎮 Collisions 2D : le sol suit le profil de l'île (lac compris), les plateformes sont
## traversables par en dessous (glissantes si leur 4e valeur est true), les rampes sont
## des polygones pleins (escaliers), et la zone d'eau est mémorisée pour la natation.
func _construire_collisions(profil: PackedVector2Array, plateformes: Array, lac: Dictionary, rampes: Array = []) -> void:
	for nom in ["Sol", "PlateformeG", "PlateformeD"]:
		var ancien := monde.get_node_or_null(nom)
		if ancien != null:
			monde.remove_child(ancien)
			ancien.queue_free()

	# 🏰 Rampes pleines : on marche dessus comme sur une pente
	var numero_rampe := 1
	for r in rampes:
		var rampe := StaticBody2D.new()
		rampe.name = "Rampe_%d" % numero_rampe
		var forme_rampe := CollisionPolygon2D.new()
		forme_rampe.name = "Forme"
		var pts := PackedVector2Array()
		for p in r:
			pts.append(Vector2(float(p[0]) * k, -float(p[1]) * k))
		forme_rampe.polygon = pts
		rampe.add_child(forme_rampe)
		monde.add_child(rampe)
		numero_rampe += 1

	var sol := StaticBody2D.new()
	sol.name = "Sol"
	var forme := CollisionPolygon2D.new()
	forme.name = "Forme"
	var points := PackedVector2Array()
	for p in profil:
		points.append(Vector2(p.x * k, -p.y * k))
	forme.polygon = points
	sol.add_child(forme)
	monde.add_child(sol)
	monde.move_child(sol, 0)

	var numero := 1
	plateformes_mobiles = []
	for pf in plateformes:
		var corps: PhysicsBody2D = StaticBody2D.new()
		if pf.size() > 6 and float(pf[4]) != 0.0:
			# 🏛️ Plateforme qui monte et descend : [x, y, largeur, glissante, amplitude, période, phase]
			corps = AnimatableBody2D.new()
			var arene_3d := get_node_or_null("Arene")
			plateformes_mobiles.append({"corps": corps, "noeud_3d": arene_3d.get_node_or_null("IleVolante/Plateforme_%d" % numero) if arene_3d != null else null, "y": float(pf[1]), "amplitude": float(pf[4]), "periode": float(pf[5]), "phase": float(pf[6])})
		corps.name = "Plateforme_%d" % numero
		corps.add_to_group("plateforme")
		if pf.size() > 3 and pf[3]:
			corps.add_to_group("glissant") # ❄️ plateforme de glace
		corps.collision_layer = 2
		corps.position = Vector2(float(pf[0]) * k, -float(pf[1]) * k)
		var rect := CollisionShape2D.new()
		rect.name = "Forme"
		var boite := RectangleShape2D.new()
		boite.size = Vector2(float(pf[2]) * k, 16.0)
		rect.shape = boite
		rect.position = Vector2(0.0, 8.0)
		rect.one_way_collision = true
		corps.add_child(rect)
		monde.add_child(corps)
		monde.move_child(corps, numero)
		numero += 1

	zone_eau = Rect2()
	if not lac.is_empty():
		var rx: float = float(lac["rayon_x"]) * k
		var surface := float(lac.get("surface", 0.3)) * k # la surface de l'eau, un peu sous l'herbe (ou la mer, plus bas)
		var fond: float = float(lac["profondeur"]) * k
		zone_eau = Rect2(-rx, surface, 2.0 * rx, fond - surface)


## 🏛️ Les plateformes mobiles suivent une sinusoïde : la collision 2D et la dalle 3D bougent ensemble
func _physics_process(delta: float) -> void:
	if courant.has_area():
		# 🌊 Dans la cascade, on est poussé vers le bas (sauf accroché au bord)
		for c in combattants:
			if is_instance_valid(c):
				c.poussee = Vector2(0.0, force_courant) if courant.has_point(c.position) and c.etat != "bord" else Vector2.ZERO
	if plateformes_mobiles.is_empty() or not combat_lance:
		return # 🏁 (avant « Partez ! », les combattants sont figés : une dalle les traverserait)
	temps_mobiles += delta
	for pm in plateformes_mobiles:
		var y: float = pm["y"] + pm["amplitude"] * sin(TAU * temps_mobiles / pm["periode"] + pm["phase"])
		(pm["corps"] as Node2D).position.y = -y * k
		if pm["noeud_3d"] != null:
			# 🏛️ (la boîte de la dalle est centrée 0,14 unité sous son dessus, voir ile_volante.gd)
			(pm["noeud_3d"] as Node3D).position.y = y - 0.14


func _process(delta: float) -> void:
	if Partie.survie_actif and hud.chrono_actif and not hud.fini:
		Partie.survie_temps += delta # ❤️ le temps tenu : du « Partez ! » à ta chute (la pause fige tout)
		_survie_suivre_chargement()
	if Partie.arcade_actif and hud.chrono_actif and not hud.fini:
		Partie.arcade_temps += delta # 🕹️ le chrono de l'Arcade : du « Partez ! » à la fin (la pause fige tout)
	if hud.fini or Partie.reseau.invite_en_match():
		return # 🌐 (en ligne, seul l'hôte fait tomber objets et cristaux)
	# 💎 Les cristaux d'ultime tombent même si les objets sont désactivés, mais jamais deux à la
	# fois : l'attente ne court que lorsqu'il n'y en a plus un seul en jeu (au sol ou en main)
	if cristaux_restants > 0 and not _cristal_en_jeu():
		prochain_cristal -= delta
		if prochain_cristal <= 0.0:
			cristaux_restants -= 1
			prochain_cristal = randf_range(20.0, 30.0) if Partie.en_entrainement() else randf_range(35.0, 50.0)
			apparaitre_objet("cristal_ultime", NAN, true)
	if Partie.frequence_objets == 0:
		return # ⚙️ Objets désactivés dans les paramètres
	prochain_objet -= delta
	if prochain_objet <= 0.0:
		# ⚙️ La fréquence choisie dans les paramètres allonge ou raccourcit l'attente
		prochain_objet = randf_range(INTERVALLE_OBJETS.x, INTERVALLE_OBJETS.y) * Partie.facteur_delai_objets()
		apparaitre_objet()


## 💎 Y a-t-il déjà un cristal d'ultime quelque part (au sol, en l'air ou tenu) ?
func _cristal_en_jeu() -> bool:
	for o in get_tree().get_nodes_in_group("objets"):
		if o.type == "cristal_ultime":
			return true
	return false


## 🌴 Hauteur du sol (en pixels au-dessus de y = 0) à l'abscisse x, sur un terrain à relief
func _hauteur_relief(x: float) -> float:
	for i in range(relief.size() - 1):
		if x >= relief[i].x and x <= relief[i + 1].x:
			return -lerpf(relief[i].y, relief[i + 1].y, (x - relief[i].x) / maxf(1.0, relief[i + 1].x - relief[i].x))
	return 0.0


## 🎮 Fait descendre un objet du ciel, quelque part au-dessus du plateau
## (type tiré au hasard parmi Objet.TYPES si on n'en donne pas).
func apparaitre_objet(type := "", x := NAN, force := false) -> Node2D:
	# ⚙️ Un objet posé de plus quand ils sont fréquents (un cristal tombe quoi qu'il en soit)
	var maximum := OBJETS_MAX + (1 if Partie.frequence_objets >= 3 else 0)
	if not force and get_tree().get_nodes_in_group("objets").size() >= maximum:
		return null
	var objet: Node2D = SCRIPT_OBJET.new()
	objet.name = "Objet"
	objet.type = type if type != "" else Objet.type_aleatoire()
	objet.position = Vector2(randf_range(-0.65 * bord, 0.65 * bord) if is_nan(x) else x, -hauteur_objets * k)
	if is_nan(x):
		# 🏛️ Jamais au-dessus d'un vide entre deux îlots : il serait perdu (on le pousse sur l'îlot voisin)
		for t in trous:
			if objet.position.x > t.x - 30.0 and objet.position.x < t.y + 30.0:
				objet.position.x = t.x - 40.0 if objet.position.x < (t.x + t.y) * 0.5 else t.y + 40.0
	monde.add_child(objet)
	Partie.reseau.enregistrer(objet, "objet", {"type": objet.type, "x": objet.position.x, "y": objet.position.y}) # 🌐 (rien hors ligne)
	Sons.jouer("objet_tombe")
	return objet


## 🌋 L'événement du terrain (stalactites, vague, rafale, lustre), s'il en a un
func _creer_evenement() -> void:
	if not SCRIPT_EVENEMENTS.TYPES.has(Partie.terrain) or not agrandir_selon_joueurs:
		return # (le tutoriel n'en a pas)
	if Partie.reseau.en_match:
		return # 🌐 pas encore d'événements de terrain en ligne
	var evenement: Node2D = SCRIPT_EVENEMENTS.new()
	evenement.name = "Evenement"
	evenement.type = SCRIPT_EVENEMENTS.TYPES[Partie.terrain]
	evenement.combat = self
	monde.add_child(evenement)


func _lancer_musique() -> void:
	Partie.arreter_musique_menu() # 🎵 la musique des menus laisse place à celle du terrain
	var flux := Partie.musique_du_terrain(Partie.terrain)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.name = "Musique"
	lecteur.stream = flux
	lecteur.volume_db = -2.0 # 🎵 la musique reste devant les bruitages
	lecteur.bus = Partie.BUS_MUSIQUE # ⚙️ volume réglable dans les paramètres
	lecteur.process_mode = Node.PROCESS_MODE_ALWAYS # continue pendant l'écran de résultats
	add_child(lecteur)
	lecteur.play()


func _creer(id: String, numero: int, pos: Vector2, avec_ia: bool, niveau := 2, mannequin := false) -> Personnage:
	var scene := Partie.scene_personnage(id)
	var perso: Personnage = scene.instantiate()
	perso.name = "Joueur%d" % numero
	perso.id_personnage = id
	perso.joueur = numero
	perso.ia = avec_ia
	perso.niveau_ia = niveau
	perso.mannequin = mannequin # 🎯 ni clavier ni IA (entraînement, tutoriel)
	# ⚙️ Vies réglées dans les paramètres ; ⏱️ 🎯 pas de limite en mode temps ni à l'entraînement
	perso.vies = 99 if (Partie.en_mode_temps() or Partie.en_entrainement()) else Partie.vies
	perso.position = pos
	perso.bord_terrain = bord
	perso.pixels_par_unite = k # 📏 pour la hauteur du spécial haut
	perso.zone_eau = zone_eau
	perso.zones_glace = zones_glace
	perso.trous = trous
	perso.zone_de_jeu = Rect2(-1100.0 * echelle, -1300.0 * echelle, 2200.0 * echelle, 2100.0 * echelle)
	if zone_terrain.size() >= 4:
		# 🕳️ Zone propre au terrain : au-delà, on perd une vie (la sortie de la grotte)
		perso.zone_de_jeu = Rect2(float(zone_terrain[0]) * k, -(float(zone_terrain[1]) + float(zone_terrain[3])) * k, float(zone_terrain[2]) * k, float(zone_terrain[3]) * k)
	monde.add_child(perso)
	return perso


## 💥 Un arrêt sur image en cours ne doit pas survivre à la scène
func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Personnage.vitesse_temps = 1.0


func _rejouer() -> void:
	if Partie.reseau.en_match:
		Partie.reseau.retour_salon() # 🌐 en ligne : retour au salon pour les deux, on s'y remet « prêt »
		return
	get_tree().paused = false
	if Partie.arcade_actif:
		# 🕹️ Arcade : l'étape suivante ; une Arcade finie ou perdue repart du premier combat
		if bool(hud.arcade_bilan.get("fini", false)) or bool(hud.arcade_bilan.get("perdu", false)):
			Partie.arcade_commencer(Partie.joueur1)
		else:
			Partie.arcade_etape_suivante()
		return
	if Partie.survie_actif:
		Partie.survie_commencer(Partie.joueur1) # ❤️ Survie : on repart de zéro, autre terrain, autres bots
		return
	Partie.choisir_pnjs()
	Partie.lancer(scene_file_path) # ⏳ écran de chargement, puis la même scène (combat ou tutoriel)


func _retour_menu() -> void:
	if Partie.arcade_actif:
		# 🕹️ Fin ou abandon de l'Arcade : tes réglages sont rendus, le menu rouvre le panneau Arcade
		Partie.arcade_terminer()
		Partie.arcade_a_rouvrir = true
	if Partie.survie_actif:
		# ❤️ Fin ou abandon de la Survie : réglages rendus, le menu rouvre le panneau Survie
		Partie.survie_terminer()
		Partie.survie_a_rouvrir = true
	if Partie.reseau.en_attente_bot:
		# 🤖 Fin du combat d'attente : retour à l'écran du code, sans fermer le salon
		Partie.reseau.fin_attente_bot()
		Partie.reseau.salon_a_rouvrir = true
		get_tree().paused = false
		get_tree().change_scene_to_file(SCENE_MENU)
		return
	if Partie.reseau.en_match:
		Partie.reseau.retour_salon() # 🌐 en ligne : retour au salon (on quitte depuis le salon)
		return
	if Partie.reseau.actif:
		Partie.reseau.quitter("") # 🌐 coupe la liaison et ramène au menu principal
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MENU)


func _unhandled_input(event: InputEvent) -> void:
	# ⏸️ Pendant le combat, Échap ouvre le menu pause ; à la fin, c'est le HUD qui écoute
	if event.is_action_pressed("ui_cancel") and not hud.fini and not pause.ouvert:
		pause.ouvrir()
		Partie.evenement_traite()


# ❤️ --- Mode Survie : un bot tombé est remplacé trois secondes plus tard -----------------------

var survie_scenes := {} ## ❤️ id -> scène d'un combattant de la réserve, déjà chargée
var survie_file: Array[String] = [] ## ❤️ les chemins de la réserve encore à charger
var survie_en_charge := "" ## ❤️ le chemin en cours de chargement en arrière-plan (un seul à la fois)


## ❤️ La réserve des remplaçants se charge pendant le combat, une scène à la fois (dans le
## navigateur : tout de suite, derrière l'écran de chargement), pour qu'un bot arrive sans à-coup
func _survie_charger_reserve() -> void:
	for id in Partie.survie_reserve:
		var chemin: String = Partie.DOSSIER_PERSONNAGES + id + ".tscn"
		if not ResourceLoader.exists(chemin):
			continue
		if OS.has_feature("web"):
			survie_scenes[id] = load(chemin)
		else:
			survie_file.append(chemin)


func _survie_suivre_chargement() -> void:
	if survie_en_charge == "":
		if survie_file.is_empty():
			return
		survie_en_charge = survie_file.pop_front()
		ResourceLoader.load_threaded_request(survie_en_charge, "", false)
		return
	var etat := ResourceLoader.load_threaded_get_status(survie_en_charge)
	if etat == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if etat == ResourceLoader.THREAD_LOAD_LOADED:
		survie_scenes[survie_en_charge.get_file().get_basename()] = ResourceLoader.load_threaded_get(survie_en_charge)
	survie_en_charge = ""


## ❤️ Trois secondes après la chute d'un bot, un autre prend sa place (dans la liste des
## combattants et sur sa pancarte) : il tombe du ciel au point de réapparition, protégé un instant.
## Son combattant vient de la réserve déjà chargée ; si rien n'est prêt, c'est le même qui revient.
func _survie_remplacer(ancien: Personnage) -> void:
	await get_tree().create_timer(Partie.SURVIE_DELAI, false).timeout
	if not is_inside_tree() or hud.fini or not is_instance_valid(ancien):
		return
	var place := combattants.find(ancien)
	if place < 1:
		return
	var presents: Array[String] = []
	for c: Personnage in combattants:
		if c != ancien:
			presents.append(c.id_personnage)
	var possibles: Array[String] = []
	possibles.assign(survie_scenes.keys())
	var id: String = Partie.survie_tirer_remplacant(possibles, presents)
	if id == "":
		id = ancien.id_personnage # (sa scène est déjà en mémoire ; celles de la réserve aussi, gardées dans survie_scenes)
	# ❤️ L'ancien quitte la scène pour de bon (il était déjà caché et sans corps)
	ancien.remove_from_group("joueurs")
	ancien.set_physics_process(false)
	ancien.set_process(false)
	ancien.name = "BotTombe%d" % Partie.survie_elimines
	var bot := _creer(id, place + 1, ancien.point_reapparition, true, Partie.survie_tirer_niveau())
	bot.numero_bot = ancien.numero_bot
	bot.equipe = 2
	bot.point_reapparition = ancien.point_reapparition
	bot.regard = 1 if bot.position.x <= combattants[0].position.x else -1
	bot.invulnerable = 2.0
	combattants[place] = bot
	hud.survie_changer_pancarte(ancien, bot)
