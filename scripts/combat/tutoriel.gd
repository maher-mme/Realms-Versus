extends "res://scripts/combat/combat.gd"
## 🎓 Tutoriel : une partie guidée sur le terrain de base, étape par étape (déplacement,
## sauts, plateformes, attaques, spéciaux, objets, éjection), face à un adversaire
## immobile. Lancé tout seul au tout premier démarrage, puis seulement depuis le bouton
## Tutoriel du menu principal. Joué ou passé avec Échap, il est noté comme fait.

const SCENE_MENU_PRINCIPAL := "res://scenes/menu_principal.tscn"
const ACCENT := Color("f2c14e")
## 🎓 Chaque étape : son texte au clavier, et le même au doigt ("tactile" : joystick et boutons de l'écran)
const ETAPES := [
	{"titre": "Se déplacer", "texte": "{p1_gauche} et {p1_droite} pour marcher.",
		"tactile": "Pousse le joystick (en bas à gauche) vers la gauche ou la droite pour marcher."},
	{"titre": "Sauter", "texte": "{p1_saut} pour sauter. Appuie encore en l'air pour un second saut.",
		"tactile": "Pousse le joystick vers le haut pour sauter. Ramène le pouce et repousse vers le haut en l'air pour un second saut."},
	{"titre": "Les plateformes", "texte": "Monte sur une plateforme, puis appuie sur {p1_bas} pour redescendre à travers.",
		"tactile": "Monte sur une plateforme, puis pousse le joystick vers le bas pour redescendre à travers."},
	{"titre": "Attaquer", "texte": "{p1_attaque} pour attaquer. {p1_haut} + {p1_attaque} et {p1_bas} + {p1_attaque} pour frapper vers le haut ou le bas. Essaie-en deux.",
		"tactile": "Le bouton impact (rouge) attaque. Joystick vers le haut ou le bas + impact pour frapper vers le haut ou le bas. Essaie-en deux."},
	{"titre": "Les spéciaux", "texte": "{p1_special} pour un spécial. Avec {p1_haut}, {p1_bas} ou une direction, c'est un autre spécial. Essaie-en deux.",
		"tactile": "Le bouton étoile (bleu) lance un spécial. Avec le joystick vers le haut, le bas ou de côté, c'est un autre spécial. Essaie-en deux."},
	{"titre": "Remonter sur l'île", "texte": "Te voilà au-dessus du vide ! Pour revenir, fais {p1_haut} + {p1_special} : ton spécial vers le haut te propulse dans les airs. Puis {p1_droite} pour revenir au-dessus de l'île.",
		"tactile": "Te voilà au-dessus du vide ! Pour revenir, joystick vers le haut + bouton étoile : ton spécial vers le haut te propulse dans les airs. Puis pousse le joystick vers l'île."},
	{"titre": "La garde", "texte": "{p1_garde} pour te mettre en garde : tant que tu tiens la touche, les coups ne font presque rien et ne t'éjectent pas. Mais elle s'use, alors relâche à temps. Tiens-la une seconde.",
		"tactile": "Le bouton bouclier te met en garde : tant que tu le tiens, les coups ne font presque rien et ne t'éjectent pas. Mais elle s'use, alors relâche à temps. Tiens-le une seconde."},
	{"titre": "Les objets", "texte": "Une potion descend du ciel. {p1_attaque} à côté pour la ramasser, {p1_attaque} encore pour la boire.",
		"tactile": "Une potion descend du ciel. Le bouton impact à côté pour la ramasser, impact encore pour la boire."},
	{"titre": "L'ultime", "texte": "Tes coups remplissent la jauge d'énergie sous tes vies. Pendant un match, des cristaux d'ultime tombent du ciel : garde-en un en main pour y verser ton énergie, et celui qui finit de le remplir a son ultime. Ici il est déjà prêt : {p1_ultime} pour le déclencher !",
		"tactile": "Tes coups remplissent la jauge d'énergie sous tes vies. Pendant un match, des cristaux d'ultime tombent du ciel : garde-en un en main pour y verser ton énergie, et celui qui finit de le remplir a son ultime. Ici il est déjà prêt : le bouton cristal (violet) pour le déclencher !"},
	{"titre": "Éjecter l'adversaire", "texte": "Frappe ton adversaire pour faire monter ses dégâts, puis éjecte-le hors de l'île.",
		"tactile": "Frappe ton adversaire pour faire monter ses dégâts, puis éjecte-le hors de l'île."},
]

var etape := -1
var joueur: Personnage
var mannequin: Personnage
var x_depart := 0.0
var attaques_vues := {}
var speciaux_vus := {}
var garde_tenue := 0.0 ## 🛡️ secondes de garde cumulées pendant l'étape de la garde
var potion: Node2D = null
var termine := false
var en_transition := false
var parti := false ## 🎓 le retour au menu est lancé (un tap donne aussi un clic : une seule fois)
var suspendu := false ## 🪂 étape « Remonter » : le joueur flotte au-dessus du vide en attendant son spécial vers le haut
var point_vide := Vector2.ZERO
var ko_depart := 0 ## 🎓 KO du joueur au début de l'étape de la potion (tomber ne doit pas la valider)
# 🎓 Ce que le tutoriel change dans Partie, rendu en partant
var ancien_mode := 0
var ancien_terrain := ""
var ancien_joueur2 := false
var progression: Label
var titre: Label
var consigne: Label
var fin: Label


func _ready() -> void:
	ancien_mode = Partie.mode_jeu
	ancien_terrain = Partie.terrain
	ancien_joueur2 = Partie.joueur2_actif
	Partie.joueur2_actif = false # 🎓 la manette revient au joueur 1 le temps du tutoriel
	Partie.configurer_manettes()
	Partie.terrain = Partie.terrain_jouable("terrain_de_base") # 🌐 (la forêt dans le navigateur : mêmes plateformes)
	Partie.mode_jeu = 0 # 🎓 règles normales : ni chrono ni entraînement
	agrandir_selon_joueurs = false # 🎓 taille normale, quel que soit le nombre de joueurs choisi
	_charger_terrain()
	joueur = _creer(Partie.joueur1, 1, Vector2(-0.45 * bord, -40.0), false)
	joueur.point_reapparition = Vector2(-0.45 * bord, -350.0 * echelle)
	var id_mannequin: String = Partie.mannequin_du_tutoriel()
	mannequin = _creer(id_mannequin, 2, Vector2(0.45 * bord, -40.0), false, 2, true) # 🎯 ni clavier ni IA
	mannequin.regard = -1
	mannequin.point_reapparition = Vector2(0.45 * bord, -350.0 * echelle)
	hud.lier([joueur, mannequin])
	mannequin.vies = 99 # 🎓 il ne doit pas disparaître avant la dernière étape (après lier : sinon 99 icônes de vies)
	# 🎓 La fin du tutoriel est gérée ici, pas par l'écran de résultats du HUD
	mannequin.elimine.disconnect(hud._sur_elimination)
	prochain_objet = INF # pas d'objets au hasard pendant le tutoriel
	_construire_guide()
	_lancer_etape(0)


func _process(delta: float) -> void:
	# 🎓 Pendant tout le tutoriel (même une fois fini), tomber ne coûte rien : les vies restent à 3
	if joueur != null:
		joueur.vies = maxi(joueur.vies, 3)
	if termine or en_transition or etape < 0:
		return
	var reussi := false
	match etape:
		0:
			reussi = absf(joueur.position.x - x_depart) > 150.0
		1:
			reussi = not joueur.is_on_floor() and joueur.sauts_restants < joueur.sauts_en_air and joueur.velocity.y < 0.0
		2:
			reussi = joueur.traverse > 0.0
		3:
			if joueur.etat in ["attaque", "attaque_haut", "attaque_bas"]:
				attaques_vues[joueur.etat] = true
			reussi = attaques_vues.size() >= 2
		4:
			if joueur.etat.begins_with("special_"):
				speciaux_vus[joueur.etat] = true
			reussi = speciaux_vus.size() >= 2
		5:
			# 🪂 Suspendu au-dessus du vide jusqu'au spécial vers le haut ; tombé : on recommence
			if joueur.ko_recus != ko_depart:
				ko_depart = joueur.ko_recus
				_suspendre()
			if suspendu:
				if joueur.etat == "special_haut":
					suspendu = false
				else:
					joueur.position = point_vide
					joueur.velocity = Vector2.ZERO
					joueur.sauts_restants = 0 # 🪂 pas de saut pour s'en sortir : seulement le spécial
					joueur.special_haut_dispo = true
			reussi = not suspendu and joueur.is_on_floor() and absf(joueur.position.x) < bord
		6:
			# 🛡️ Une seconde de garde tenue, en une ou plusieurs fois
			if joueur.etat == "garde":
				garde_tenue += delta
			reussi = garde_tenue >= 1.0
		7:
			if joueur.ko_recus != ko_depart:
				ko_depart = joueur.ko_recus
				joueur.degats = 40.0 # 🎓 tomber ne soigne pas : il faut boire la potion
			reussi = joueur.degats < 35.0
			if not reussi and not is_instance_valid(potion) and joueur.objet_tenu == null:
				potion = apparaitre_objet("potion_slime", joueur.position.x + 60.0) # elle a disparu : une autre
		8:
			# 💥 Validé dès que l'ultime part (la jauge a été remplie au début de l'étape)
			reussi = joueur.onde_temps >= 0.0 or joueur.etat == "ultime"
			if not reussi and not joueur.ultime_pret:
				joueur.preparer_ultime() # au cas où il aurait été dépensé
		9:
			reussi = mannequin.est_elimine
	if reussi:
		_valider()


func _lancer_etape(numero: int) -> void:
	etape = numero
	var info: Dictionary = ETAPES[etape]
	progression.text = "Étape %d sur %d" % [etape + 1, ETAPES.size()]
	titre.text = info["titre"]
	titre.add_theme_color_override("font_color", Color.WHITE)
	consigne.text = String(info["tactile"]) if Partie.tactile_actif() else _avec_touches(String(info["texte"])) # 📱 consignes au doigt
	match etape:
		0:
			x_depart = joueur.position.x
		5:
			ko_depart = joueur.ko_recus
			_suspendre()
		6:
			garde_tenue = 0.0
		7:
			joueur.degats = 40.0
			ko_depart = joueur.ko_recus
			potion = apparaitre_objet("potion_slime", joueur.position.x + 60.0)
		8:
			# 💥 Jauge pleine d'office, et le mannequin remis devant pour encaisser l'ultime
			joueur.preparer_ultime()
			mannequin.position = Vector2(joueur.position.x + 170.0, -40.0)
			mannequin.regard = -1
		9:
			mannequin.vies = 1
			mannequin.est_elimine = false # 🎓 (au cas où l'ultime l'aurait sorti plus tôt)
			mannequin.visible = true
			mannequin.collision_layer = 4
			mannequin.degats = 100.0
			mannequin.position = Vector2(0.3 * bord, -40.0)


## 🪂 Le joueur flotte juste à gauche de l'île, un peu sous son niveau : sans le spécial vers le haut, il tombe
func _suspendre() -> void:
	point_vide = Vector2(-bord - 80.0, 200.0)
	suspendu = true
	joueur.position = point_vide
	joueur.velocity = Vector2.ZERO
	joueur.regard = 1


## 🎮 Les touches du joueur à la place des {actions} (il a pu les changer dans Paramètres → Commandes)
func _avec_touches(texte: String) -> String:
	var noms := {}
	for a in Partie.ACTIONS_JOUEUR:
		noms[String(a[0])] = Partie.nom_touche(String(a[0]), "clavier")
	return texte.format(noms)


func _valider() -> void:
	en_transition = true
	titre.text = "Bravo !"
	titre.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	await get_tree().create_timer(0.9, false).timeout
	if not is_inside_tree():
		return # (Échap pendant le « Bravo ! »)
	if etape + 1 < ETAPES.size():
		_lancer_etape(etape + 1)
		en_transition = false
	else:
		_terminer()


func _terminer() -> void:
	termine = true
	Partie.marquer_tutoriel_fait()
	progression.text = ""
	titre.text = "Tutoriel terminé !"
	titre.add_theme_color_override("font_color", ACCENT)
	consigne.text = "Tu connais tout l'essentiel."
	fin.text = Partie.aide("Entrée : aller au menu", "Touche l'écran : aller au menu")
	fin.visible = true


## 🎓 En partant, on rend à Partie ce que le tutoriel avait changé (mode, terrain, manette)
func _exit_tree() -> void:
	super()
	Partie.mode_jeu = ancien_mode
	Partie.terrain = ancien_terrain
	Partie.joueur2_actif = ancien_joueur2
	Partie.configurer_manettes()
	Partie._sauver_reglages()


func _unhandled_input(event: InputEvent) -> void:
	if parti:
		return
	# 📱 Une fois fini, un tap (ou un clic) n'importe où ramène aussi au menu
	var tape := (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed()
	if event.is_action_pressed("ui_cancel"):
		parti = true
		Partie.marquer_tutoriel_fait()
		get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)
	elif termine and (event.is_action_pressed("ui_accept") or tape):
		parti = true
		get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)


## 🎓 Encadré de consignes en haut de l'écran, et rappel discret pour passer.
func _construire_guide() -> void:
	var calque := CanvasLayer.new()
	calque.name = "Guide"
	add_child(calque)

	var cadre := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.08, 0.72)
	style.border_color = Color(ACCENT, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16.0)
	cadre.add_theme_stylebox_override("panel", style)
	cadre.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cadre.position.y = 18.0
	cadre.custom_minimum_size = Vector2(720.0, 0.0)
	calque.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	cadre.add_child(colonne)

	progression = Label.new()
	progression.add_theme_font_size_override("font_size", 15)
	progression.add_theme_color_override("font_color", ACCENT)
	progression.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(progression)
	titre = Label.new()
	titre.add_theme_font_size_override("font_size", 30)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(titre)
	consigne = Label.new()
	consigne.add_theme_font_size_override("font_size", 20)
	consigne.add_theme_color_override("font_color", Color(0.93, 0.93, 0.96))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	consigne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	consigne.custom_minimum_size = Vector2(680.0, 0.0)
	colonne.add_child(consigne)

	fin = Label.new()
	fin.visible = false
	fin.add_theme_font_size_override("font_size", 26)
	fin.add_theme_color_override("font_color", ACCENT)
	fin.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	fin.add_theme_constant_override("shadow_offset_x", 2)
	fin.add_theme_constant_override("shadow_offset_y", 2)
	fin.set_anchors_preset(Control.PRESET_CENTER)
	fin.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fin.grow_vertical = Control.GROW_DIRECTION_BOTH
	calque.add_child(fin)

	var passer := Label.new()
	passer.text = Partie.aide("Échap : passer le tutoriel", "Bouton pause (en haut à droite) : passer le tutoriel")
	passer.add_theme_font_size_override("font_size", 15)
	passer.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.6))
	passer.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	passer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	passer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	passer.position += Vector2(-16.0, -10.0)
	calque.add_child(passer)
