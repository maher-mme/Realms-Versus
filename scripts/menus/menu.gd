extends Node
## 🗂️ Menu de départ en quatre écrans, sur le fond dessiné par scripts/decor/fond_menu.gd.
## Écran 0 : le mode de jeu (Normal, Temps, Entraînement).
## Écran 1 : nombre de joueurs (trois pancartes). Écran 2, façon Smash : la grille des
## combattants plus une tuile « ? » (au hasard), des jetons (toi en rouge, les bots en
## bleu / vert / violet) qu'on pose sur les tuiles au clavier (flèches, Entrée pour passer
## au jeton suivant) ou à la souris (clic sur une tuile, ou glisser le jeton), et en bas
## une pancarte par combattant : ton choix, et pour chaque bot son choix et son niveau
## (flèches de la pancarte, ou Gauche / Droite quand sa pancarte est active). Par défaut
## les jetons des bots sont sur « ? ». 🎨 Sous le portrait, les huit couleurs du combattant
## (façon Smash) : clic sur une pastille, ou la touche d'attaque / de spécial quand la pancarte
## est active ; deux jetons identiques sur la même tuile prennent des couleurs différentes.
## Écran 3 : le terrain. Échap revient en arrière.
## 🎯 Sélecteur seul (Partie.selection_seule : Arcade, salon en ligne, bot d'attente) : droit à
## l'écran 2 avec ton seul jeton ; Entrée (ou « Valider ») renvoie le choix là où il doit aller.
## 🎮 La deuxième pancarte a un bouton « → Joueur 2 (manette) » : s'il y a une manette branchée,
## elle passe à un deuxième humain (jeton P2) ; sinon un message, et elle reste un bot.
## Les combattants et les terrains viennent des dossiers scenes/personnages et scenes/arenes.

const SCENE_COMBAT := "res://scenes/combat.tscn"
const SCENE_MENU_PRINCIPAL := "res://scenes/menu_principal.tscn"
const SCRIPT_DEFIS_PERSO := preload("res://scripts/menus/defis_perso.gd") ## 🎖️ pour la médaille dorée des tuiles
const DOSSIER_APERCUS := "res://interface/terrains/"
const ACCENT := Color("f2c14e")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_CARTE_ACTIVE := Color(0.13, 0.1, 0.22, 0.95)
## 🗂️ Sous-titre de chaque pancarte du nombre de joueurs
const EQUIPES := {2: "toi + 1 bot", 3: "toi + 2 bots", 4: "toi + 3 bots"}
## 🤝 À 4 joueurs : les deux modes proposés sur la pancarte (Haut / Bas ou clic)
const MODES_4 := [["Chacun pour soi", "toi + 3 bots"], ["Équipes 2 contre 2", "toi + 1 bot contre 2 bots"]]
## 🗂️ Description des cinq niveaux de bot (voir Partie.NIVEAUX)
const DESCRIPTIONS := [
	"Hésite beaucoup, frappe rarement, ne revient pas sur l'île.",
	"Lent à réagir, attaque peu, revient rarement sur l'île.",
	"Réagit vite, attaque souvent, sait revenir sur l'île.",
	"Réflexes immédiats, spéciaux en rafale, te poursuit partout.",
	"Ne rate presque rien et enchaîne les spéciaux sans répit.",
]
## 🗂️ Couleur de la jauge pour chaque niveau, du vert au violet
const TEINTES := [Color("6cc24a"), Color("b8d13a"), Color("f2c14e"), Color("e0442e"), Color("b23ae0")]
## 🎯 Jetons : toi, puis les bots 1, 2 et 3 ; en équipes, l'équipe 1 (toi + bot 1) et l'équipe 2
const COULEURS_JETONS := [Color("e0362e"), Color("3f8cff"), Color("6cc24a"), Color("b23ae0")]
const COULEURS_EQUIPES := [Color("e0362e"), Color("3f8cff")]
const RAYON_JETON := 24.0
const ALEATOIRE := "?"
## 🗂️ Au-delà de douze tuiles, elles rétrécissent (deux rangées de huit) pour laisser la place aux pancartes
var facteur_tuile := 1.0
## 🎮 Modes de jeu du premier écran : titre, explication, et le dessin de la pancarte
const MODES := [
	["Normal", "Le dernier debout gagne.", "vies"],
	["Temps", "Le plus de KO avant la fin du chrono.", "temps"],
	["Entraînement", "Un mannequin immobile, des vies sans fin\net des cristaux d'ultime à volonté.", "entrainement"],
]

@onready var page_joueurs: Control = $UI/PageJoueurs
@onready var liste_joueurs: HBoxContainer = $UI/PageJoueurs/Cadre/Colonne/Liste
@onready var page_combattants: Control = $UI/PageCombattants
@onready var grille: GridContainer = $UI/PageCombattants/Cadre/Colonne/Grille
@onready var rangee_cartes: HBoxContainer = $UI/PageCombattants/Cadre/Colonne/Niveaux
@onready var page_terrains: Control = $UI/PageTerrains
@onready var liste_terrains: GridContainer = $UI/PageTerrains/Cadre/Colonne/Liste
@onready var sous_titre: Label = $UI/SousTitre

var ids: Array[String] = []
var terrains: Array[String] = []
var pancartes_joueurs: Array = []
var tuiles: Array = [] ## 🗂️ une par combattant, plus la tuile « ? » en dernier
var couleurs: Array = []
var modeles := {} ## id -> AnimatedSprite2D modèle (hors de l'arbre), dupliqué pour chaque aperçu
var cartes: Array = [] ## 🎯 pancartes : {cadre, titre, pastille, portrait, nom, niveau, cases, moins, plus, description}
var tuiles_terrain: Array = []
var selection_joueurs := 0 ## indice dans Partie.NOMBRES_JOUEURS
var boutons_mode: Array = []
var sous_titre_4: Label = null
var selection_terrain := 0
# 🗂️ Onglets du choix du terrain : « Terrains 3D » (les arènes) et « Terrains 2D » (dessinés par code)
var onglets_terrain: Array = [] ## les deux cadres
var onglet_terrain := 0 ## 0 = 3D, 1 = 2D
var focus_onglets := false ## le clavier est sur les onglets (Haut depuis la première rangée)
var page := 0
var bouton_terrain: PanelContainer = null ## 📱 écran 2 au doigt : plaque « Terrain ▶ » en bas à droite (pas de touche Entrée)
## 🎯 Jetons posés sur la grille : {tuile (indice), pos (dessin), glisse (bool)}
var jetons: Array = []
## 🎯 Étapes de l'écran 2 au clavier : poser le jeton de chacun, et régler le niveau des bots
var etapes: Array = []
var etape := 0
var couche_jetons: Node2D = null
var temps := 0.0
var police: Font = null
## 🎮 Écran des modes (construit par code, copie du cadre de l'écran « joueurs »)
var page_mode: Control = null
var liste_modes: HBoxContainer = null
var pancartes_modes: Array = []
var selection_mode := 0
var etiquettes_equipes: Array = [] ## 🗂️ sous-titre de chaque pancarte « n joueurs »
## 🎯 Sélecteur seul : les réglages de Partie mis de côté (un seul joueur le temps du choix)
var reglages_avant := {}
const SOUS_TITRES_SELECTION := {"arcade": "Ton combattant pour l'Arcade", "survie": "Ton combattant pour la Survie", "en_ligne": "Ton combattant pour le match en ligne", "attente": "Ton combattant en attendant ton ami", "bot_public": "Ton combattant contre ton adversaire"}


func _ready() -> void:
	Partie.jouer_musique_menu() # 🎵 continue sans repartir si elle joue déjà
	police = ThemeDB.fallback_font
	ids = Partie.personnages_debloques() # 🛒 seuls les combattants offerts ou achetés sont proposés

	# 🎮 Écran des modes : une copie (encore vide) du cadre de l'écran « joueurs »
	page_mode = page_joueurs.duplicate()
	page_mode.name = "PageMode"
	$UI.add_child(page_mode)
	liste_modes = page_mode.get_node("Cadre/Colonne/Liste")
	for m in MODES.size():
		pancartes_modes.append(_pancarte_mode(m))
	selection_mode = clampi(Partie.mode_jeu, 0, MODES.size() - 1)
	_selectionner_mode(selection_mode)
	# 📐 Les cadres se réduisent s'ils dépassent de l'écran (deux rangées de tuiles + plaques des bots)
	get_viewport().size_changed.connect(_ajuster_cadres)
	for pg: Control in [page_mode, page_joueurs, page_combattants, page_terrains]:
		pg.get_node("Cadre").resized.connect(_ajuster_cadres)
	_ajuster_cadres.call_deferred()
	# 🎮 Un joueur 2 enregistré, mais plus de manette branchée : la pancarte redevient un bot
	if Partie.joueur2_actif and Input.get_connected_joypads().is_empty():
		Partie.joueur2_actif = false
		Partie.configurer_manettes()
	# 🎯 Sélecteur seul (Arcade, salon en ligne, bot d'attente) : un seul joueur, toi, le temps du choix
	if Partie.selection_seule != "":
		reglages_avant = {"mode_jeu": Partie.mode_jeu, "nombre_joueurs": Partie.nombre_joueurs, "joueur2_actif": Partie.joueur2_actif, "equipes": Partie.equipes, "en_ligne": Partie.en_ligne}
		Partie.mode_jeu = 0
		Partie.nombre_joueurs = 1
		Partie.joueur2_actif = false
		Partie.equipes = false
		Partie.en_ligne = false

	for n in Partie.NOMBRES_JOUEURS:
		pancartes_joueurs.append(_pancarte_joueurs(n))
	var depart_joueurs := Partie.NOMBRES_JOUEURS.find(Partie.nombre_joueurs)
	_selectionner_joueurs(depart_joueurs if depart_joueurs >= 0 else 0)

	# 🎯 Grille : les combattants puis « ? », sur deux lignes au plus ; le cadre de cet écran
	# est accroché sous le sous-titre (il est plus haut que les autres)
	var cadre_combattants: Control = page_combattants.get_node("Cadre")
	cadre_combattants.anchor_top = 0.0
	cadre_combattants.anchor_bottom = 0.0
	cadre_combattants.offset_top = 86.0
	cadre_combattants.offset_bottom = 86.0
	cadre_combattants.grow_vertical = Control.GROW_DIRECTION_END
	facteur_tuile = 1.0 if ids.size() + 1 <= 12 else (0.78 if ids.size() + 1 <= 16 else 0.7)
	# 🗂️ Jusqu'à huit tuiles : une seule rangée ; au-delà, deux rangées
	grille.columns = ids.size() + 1 if ids.size() + 1 <= 8 else clampi(ceili((ids.size() + 1) / 2.0), 4, 10)
	grille.add_theme_constant_override("h_separation", 10 if facteur_tuile >= 1.0 else 6)
	grille.add_theme_constant_override("v_separation", 8 if facteur_tuile >= 1.0 else 5)
	rangee_cartes.add_theme_constant_override("separation", 10)
	for id in ids:
		tuiles.append(_tuile_combattant(id))
	tuiles.append(_tuile_combattant(ALEATOIRE))
	for i in COULEURS_JETONS.size():
		cartes.append(_carte(i))
	couche_jetons = Node2D.new()
	couche_jetons.name = "Jetons"
	couche_jetons.draw.connect(_dessiner_jetons)
	page_combattants.add_child(couche_jetons)
	_preparer_jetons()

	_construire_onglets_terrain()
	onglet_terrain = 1 if (Partie.sans_3d() or Partie.est_terrain_2d(Partie.terrain)) else 0
	_remplir_terrains()

	_afficher_page(2 if Partie.selection_seule != "" else 0)


func _process(delta: float) -> void:
	temps += delta
	if page != 2:
		return
	# 🎯 Les jetons glissent doucement vers leur tuile (sauf celui qu'on tient à la souris)
	for i in jetons.size():
		var j: Dictionary = jetons[i]
		if j["glisse"]:
			continue
		var cible: Vector2 = _place_jeton(i)
		j["pos"] = cible if j["pos"] == Vector2.INF else j["pos"].lerp(cible, minf(1.0, delta * 14.0))
	couche_jetons.queue_redraw()


# 🗂️ --- Construction ---------------------------------------------------------------------

## 🗂️ Copie du sprite d'un combattant (au repos), pour les aperçus du menu. Son échelle
## est ramenée à celle du jeu, plafonnée à la hauteur des cubes (95 px) pour les grands.
func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var instance := Partie.scene_personnage(id).instantiate()
		var original: AnimatedSprite2D = instance.get_node("Sprite")
		var sprite: AnimatedSprite2D = original.duplicate()
		var hauteur_corps := 95.0
		var forme: CollisionShape2D = instance.get_node_or_null("Forme")
		if forme != null and forme.shape is RectangleShape2D:
			hauteur_corps = forme.shape.size.y
		sprite.set_meta("facteur_echelle", original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps))
		instance.free()
		modeles[id] = sprite
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


var noms := {} ## id -> nom affiché (avec ses accents), lu dans la scène du personnage
var fiches := {} ## 📝 id -> une ligne sur le combattant (style, coups, ultime), lue dans sa scène
var signature_jetons: Array = [] ## 🎯 [nombre de joueurs, humains, entraînement] des jetons en place


func _couleur_de(id: String) -> Color:
	var instance := Partie.scene_personnage(id).instantiate()
	var couleur: Color = instance.get("couleur") if instance.get("couleur") != null else Color.WHITE
	if instance.has_method("nom_affiche"):
		noms[id] = instance.nom_affiche()
	fiches[id] = String(instance.get("fiche")) if instance.get("fiche") != null else ""
	instance.free()
	return couleur


func _nom_de(id: String) -> String:
	# 🗂️ Le nom de la scène sert s'il a des espaces ou des accents (« Mère Gertrude »),
	# sinon le nom tiré de l'identifiant (« Demon Du Feu » plutôt que « DemonDuFeu »)
	var nom_scene := String(noms.get(id, ""))
	if nom_scene.contains(" ") or nom_scene.to_utf8_buffer().size() != nom_scene.length(): # (un accent pèse plus d'un octet)
		return nom_scene
	return Partie.nom_affiche(id)


## 🎮 Pancarte d'un mode de jeu : son nom, un petit dessin, une ligne d'explication
func _pancarte_mode(m: int) -> PanelContainer:
	var carte := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	carte.add_child(colonne)
	var titre := Label.new()
	titre.text = MODES[m][0]
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var image := Control.new()
	image.custom_minimum_size = Vector2(280.0, 124.0)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE # 📱 le tap sur le dessin va à la pancarte
	var genre: String = MODES[m][2]
	image.draw.connect(func() -> void: _dessiner_icone_mode(image, genre))
	colonne.add_child(image)
	var texte := Label.new()
	texte.text = MODES[m][1]
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.custom_minimum_size = Vector2(0.0, 44.0)
	texte.add_theme_font_size_override("font_size", 16)
	texte.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	colonne.add_child(texte)
	carte.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner_mode(m)
			if event.double_click or Partie.tactile_actif(): # 📱 au doigt, un tap suffit
				_valider()
	)
	carte.mouse_entered.connect(func() -> void: carte.modulate = Color.WHITE)
	carte.mouse_exited.connect(func() -> void: _selectionner_mode(selection_mode))
	liste_modes.add_child(carte)
	return carte


## 🎮 Le dessin de chaque mode : trois cœurs (les vies), une horloge, une cible
func _dessiner_icone_mode(c: Control, genre: String) -> void:
	var centre := c.size * 0.5
	var sombre := Color(0.15, 0.1, 0.2)
	match genre:
		"vies":
			var rouge := Color("e0362e")
			for k in 3:
				var o := centre + Vector2((k - 1) * 66.0, -4.0)
				c.draw_circle(o + Vector2(-11.0, -8.0), 13.0, rouge)
				c.draw_circle(o + Vector2(11.0, -8.0), 13.0, rouge)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-23.0, -2.0), o + Vector2(23.0, -2.0), o + Vector2(0.0, 26.0)]), rouge)
				c.draw_circle(o + Vector2(-14.0, -12.0), 4.0, Color(1.0, 1.0, 1.0, 0.6))
		"temps":
			c.draw_circle(centre, 46.0, Color(0.95, 0.95, 1.0))
			c.draw_arc(centre, 46.0, 0.0, TAU, 48, ACCENT, 6.0)
			for k in 12:
				var a := TAU * k / 12.0
				c.draw_line(centre + Vector2(cos(a), sin(a)) * 34.0, centre + Vector2(cos(a), sin(a)) * 40.0, sombre, 2.0)
			c.draw_line(centre, centre + Vector2(0.0, -30.0), sombre, 4.0)
			c.draw_line(centre, centre + Vector2(20.0, 10.0), Color("e0362e"), 3.0)
			c.draw_circle(centre, 4.0, sombre)
		_:
			for k in 4:
				c.draw_circle(centre, 48.0 - k * 12.0, Color("e0362e") if k % 2 == 0 else Color(0.97, 0.97, 1.0))
			c.draw_circle(centre, 5.0, ACCENT)


func _selectionner_mode(index: int) -> void:
	var cible := wrapi(index, 0, MODES.size())
	if cible != selection_mode:
		Sons.jouer("curseur")
	selection_mode = cible
	for k in pancartes_modes.size():
		var actif := k == selection_mode
		pancartes_modes[k].add_theme_stylebox_override("panel", _style(ACCENT, actif))
		pancartes_modes[k].modulate = Color.WHITE if actif else Color(0.75, 0.75, 0.75)


## 🗂️ Sous-titre des pancartes « n joueurs » : qui sont les humains, et combien de bots
func _rafraichir_sous_titres_joueurs() -> void:
	for k in etiquettes_equipes.size():
		var n: int = Partie.NOMBRES_JOUEURS[k]
		if n == 4 and Partie.equipes:
			continue # 🤝 (le sous-titre du mode équipes est tenu par _choisir_mode)
		var bots := n - Partie.nombre_humains()
		var texte := "toi + Joueur 2" if Partie.joueur2_actif else "toi"
		if bots > 0:
			texte += " + %d bot%s" % [bots, "s" if bots > 1 else ""]
		etiquettes_equipes[k].text = texte


## 🗂️ Pancarte « 2 joueurs », « 3 joueurs », « 4 joueurs » : autant de combattants dessinés
func _pancarte_joueurs(n: int) -> PanelContainer:
	var carte := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	carte.add_child(colonne)

	var titre := Label.new()
	titre.text = "%d joueurs" % n
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)

	var image := Control.new()
	image.custom_minimum_size = Vector2(320.0, 124.0)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE # 📱 le tap sur le dessin va à la pancarte
	colonne.add_child(image)
	# 🗂️ À trois ou quatre, les combattants sont plus petits et répartis sur toute la largeur
	var pas := 320.0 / (n + 1)
	var taille: float = {2: 0.42, 3: 0.34, 4: 0.29}.get(n, 0.29)
	for i in n:
		if ids.is_empty():
			break
		var sprite := _sprite_de(ids[i % ids.size()])
		sprite.position = Vector2(pas * (i + 1), 120.0)
		sprite.scale = Vector2(taille, taille) * float(sprite.get_meta("facteur_echelle", 1.0))
		Personnage.retourner_sprite(sprite, i * 2 >= n) # ceux de droite regardent vers la gauche
		image.add_child(sprite)

	var equipe := Label.new()
	equipe.text = EQUIPES.get(n, "")
	equipe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equipe.add_theme_font_size_override("font_size", 16)
	equipe.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	colonne.add_child(equipe)
	etiquettes_equipes.append(equipe)

	var index := Partie.NOMBRES_JOUEURS.find(n)
	if n == 4:
		# 🤝 Les deux modes, l'un sous l'autre
		sous_titre_4 = equipe
		var modes := VBoxContainer.new()
		modes.add_theme_constant_override("separation", 4)
		colonne.add_child(modes)
		for m in MODES_4.size():
			var bouton := PanelContainer.new()
			var etiquette := Label.new()
			etiquette.text = MODES_4[m][0]
			etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			etiquette.add_theme_font_size_override("font_size", 15)
			bouton.add_child(etiquette)
			bouton.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_selectionner_joueurs(index)
					_choisir_mode(m == 1)
			)
			modes.add_child(bouton)
			boutons_mode.append(bouton)
		_choisir_mode(Partie.equipes)
	carte.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner_joueurs(index)
			if event.double_click or Partie.tactile_actif(): # 📱 au doigt, un tap suffit
				_valider()
	)
	carte.mouse_entered.connect(func() -> void: carte.modulate = Color.WHITE)
	carte.mouse_exited.connect(func() -> void: _selectionner_joueurs(selection_joueurs))
	liste_joueurs.add_child(carte)
	return carte


## 🎯 Tuile d'un combattant : son portrait animé et son nom sur un bandeau ; la tuile « ? »
## tire un combattant au hasard au lancement
func _tuile_combattant(id: String) -> PanelContainer:
	var tuile := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	tuile.add_child(colonne)

	var apercu := Control.new()
	apercu.custom_minimum_size = Vector2(136.0, 90.0) * facteur_tuile
	apercu.mouse_filter = Control.MOUSE_FILTER_IGNORE # 📱 le tap sur le portrait va à la tuile
	colonne.add_child(apercu)
	if id == ALEATOIRE:
		couleurs.append(ACCENT)
		var point := Label.new()
		point.text = "?"
		point.add_theme_font_size_override("font_size", int(70.0 * facteur_tuile))
		point.add_theme_color_override("font_color", ACCENT)
		point.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15))
		point.add_theme_constant_override("outline_size", 10)
		point.set_anchors_preset(Control.PRESET_FULL_RECT)
		point.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		point.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		apercu.add_child(point)
	else:
		couleurs.append(_couleur_de(id))
		var sprite := _sprite_de(id)
		sprite.position = Vector2(68.0, 86.0) * facteur_tuile
		sprite.scale = Vector2(0.42, 0.42) * facteur_tuile * float(sprite.get_meta("facteur_echelle", 1.0))
		apercu.add_child(sprite)
		var rang: Dictionary = Partie.rang_de(id)
		# 🏅 Petite jauge vers le prochain rang (la même progression que les stats et les résultats)
		var fond_jauge := ColorRect.new()
		fond_jauge.color = Color(0.0, 0.0, 0.0, 0.45)
		fond_jauge.position = Vector2(4.0, 20.0 if facteur_tuile >= 1.0 else 16.0)
		fond_jauge.size = Vector2(44.0 * facteur_tuile, 4.0)
		fond_jauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		apercu.add_child(fond_jauge)
		var jauge := ColorRect.new()
		var couleur_jauge: Color = rang["couleur"] # (sans rang encore : la couleur du Bronze à venir)
		jauge.color = couleur_jauge if String(rang["nom"]) != "" else Color("d08a4a")
		jauge.position = fond_jauge.position
		jauge.size = Vector2(44.0 * facteur_tuile * Partie.rang_fraction(id), 4.0)
		jauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		apercu.add_child(jauge)
		if String(rang["nom"]) != "":
			# 🏅 Le rang gagné avec ce combattant (Bronze, Argent, Or, Diamant), en haut à gauche du portrait
			var badge := Label.new()
			badge.text = String(rang["nom"])
			badge.add_theme_font_size_override("font_size", 12 if facteur_tuile >= 1.0 else 10)
			var couleur_rang: Color = rang["couleur"]
			badge.add_theme_color_override("font_color", couleur_rang)
			badge.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
			badge.add_theme_constant_override("outline_size", 5)
			badge.position = Vector2(4.0, 2.0)
			apercu.add_child(badge)
		if Partie.defis_perso_complets(id):
			# 🎖️ Ses trois défis sont faits : la médaille dorée, en haut à droite du portrait
			var medaille := Control.new()
			var cote := 26.0 if facteur_tuile >= 1.0 else 20.0
			medaille.name = "MedailleDefis"
			medaille.size = Vector2(cote, cote)
			medaille.position = Vector2(136.0 * facteur_tuile - cote - 2.0, 1.0)
			medaille.mouse_filter = Control.MOUSE_FILTER_IGNORE
			medaille.draw.connect(func() -> void: SCRIPT_DEFIS_PERSO.dessiner_medaille(medaille, Vector2(cote, cote) * 0.5, cote * 0.5, 2, true))
			apercu.add_child(medaille)

	var bandeau := PanelContainer.new()
	var style_bandeau := StyleBoxFlat.new()
	style_bandeau.bg_color = Color(couleurs[couleurs.size() - 1], 0.55)
	style_bandeau.set_corner_radius_all(8)
	style_bandeau.content_margin_top = 2.0
	style_bandeau.content_margin_bottom = 2.0
	bandeau.add_theme_stylebox_override("panel", style_bandeau)
	colonne.add_child(bandeau)
	var nom := Label.new()
	nom.text = "Au hasard" if id == ALEATOIRE else _nom_de(id)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 16 if facteur_tuile >= 1.0 else 13)
	nom.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	nom.add_theme_constant_override("outline_size", 4)
	bandeau.add_child(nom)

	var index := tuiles.size()
	tuile.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if Partie.tactile_actif() and String(etapes[etape]["type"]) == "jeton" and int(jetons[_jeton_actif()]["tuile"]) == index:
				_etape_suivante() # 📱 un second tap sur la tuile du jeton actif : jeton suivant
			else:
				_poser_jeton(_jeton_actif(), index)
				if event.double_click:
					_etape_suivante()
	)
	tuile.mouse_entered.connect(func() -> void:
		tuile.modulate = Color.WHITE
		_montrer_fiche(id)
	)
	tuile.mouse_exited.connect(func() -> void:
		_rafraichir_tuiles()
		_cacher_fiche()
	)
	grille.add_child(tuile)
	tuile.add_theme_stylebox_override("panel", _style(couleurs[couleurs.size() - 1], false))
	if facteur_tuile < 1.0:
		tuile.add_theme_stylebox_override("panel", _style_tuile(couleurs[couleurs.size() - 1], false))
	return tuile


## 📝 Souris sur une tuile : la ligne du haut présente le combattant (style, coups, ultime)
func _montrer_fiche(id: String) -> void:
	if id == ALEATOIRE:
		sous_titre.text = "Au hasard — un combattant tiré au sort au début du match"
	else:
		var fiche := String(fiches.get(id, ""))
		sous_titre.text = _nom_de(id) + (" — " + fiche if fiche != "" else "")
	sous_titre.add_theme_font_size_override("font_size", 20)


## 🎲 Un combattant au hasard parmi ceux qu'un humain peut jouer
func _hasard_debloque() -> String:
	var possibles := Partie.personnages_debloques()
	return possibles[randi() % possibles.size()] if not possibles.is_empty() else ids[0]


func _cacher_fiche() -> void:
	sous_titre.text = "Pose les jetons sur les combattants"
	sous_titre.add_theme_font_size_override("font_size", 30)


## 🗂️ Cadre d'une petite tuile : comme _style, avec moins de marge
func _style_tuile(couleur: Color, selectionne: bool) -> StyleBoxFlat:
	var s := _style(couleur, selectionne)
	s.set_content_margin_all(5.0)
	return s


## 🎯 Pancarte d'un combattant : « Toi », « Joueur 2 » ou « Bot n », sa pastille de jeton, le
## portrait et le nom de son choix, et pour un bot ses flèches de niveau, la jauge et une ligne
## de description. La deuxième pancarte a en plus le bouton qui la donne au joueur 2 (manette).
func _carte(i: int) -> Dictionary:
	var cadre := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	cadre.add_child(colonne)

	var entete := HBoxContainer.new()
	entete.alignment = BoxContainer.ALIGNMENT_CENTER
	entete.add_theme_constant_override("separation", 8)
	colonne.add_child(entete)
	var pastille := Panel.new()
	pastille.custom_minimum_size = Vector2(18.0, 18.0)
	entete.add_child(pastille)
	var titre := Label.new()
	titre.text = "Toi" if i == 0 else "Bot %d" % i
	titre.add_theme_font_size_override("font_size", 21)
	titre.add_theme_color_override("font_color", ACCENT)
	entete.add_child(titre)

	var bloc := {"cadre": cadre, "titre": titre, "pastille": pastille, "portrait": null, "sprite": null, "nom": null, "niveau": null, "cases": [], "jauge": null, "moins": null, "plus": null, "description": null, "bascule": null, "message": null, "bloc_niveau": null, "ligne_couleurs": null, "pastilles_couleur": []}
	if i == 1:
		# 🎮 Le bouton qui donne la pancarte au joueur 2 (ou la rend au bot), et la ligne du message
		var bascule := Button.new()
		bascule.focus_mode = Control.FOCUS_NONE
		bascule.add_theme_font_size_override("font_size", 13)
		bascule.pressed.connect(_basculer_joueur2)
		colonne.add_child(bascule)
		var message := Label.new()
		message.visible = false
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message.add_theme_font_size_override("font_size", 13)
		message.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
		colonne.add_child(message)
		bloc["bascule"] = bascule
		bloc["message"] = message

	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(196.0, 54.0)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE # 📱 le tap sur le portrait va à la plaque
	colonne.add_child(portrait)
	bloc["portrait"] = portrait

	var nom := Label.new()
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 17)
	colonne.add_child(nom)
	bloc["nom"] = nom

	# 🎨 Les huit couleurs du combattant : une pastille chacune, cliquable
	var ligne_couleurs := HBoxContainer.new()
	ligne_couleurs.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne_couleurs.add_theme_constant_override("separation", 5)
	colonne.add_child(ligne_couleurs)
	var pastilles_couleur := []
	for k in Personnage.DECALAGES_VARIANTES.size():
		var p := Panel.new()
		p.custom_minimum_size = Vector2(16.0, 16.0)
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_activer_etape(_etape_de(i, "jeton"))
				_poser_couleur(i, k)
		)
		ligne_couleurs.add_child(p)
		pastilles_couleur.append(p)
	bloc["ligne_couleurs"] = ligne_couleurs
	bloc["pastilles_couleur"] = pastilles_couleur

	if i > 0:
		# 🤖 Le bloc du niveau, caché quand la pancarte est au joueur 2
		var bloc_niveau := VBoxContainer.new()
		bloc_niveau.add_theme_constant_override("separation", 4)
		colonne.add_child(bloc_niveau)
		var ligne := HBoxContainer.new()
		ligne.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_theme_constant_override("separation", 6)
		bloc_niveau.add_child(ligne)
		var moins := _fleche("<", func() -> void:
			if _bot_de(i) >= 0:
				_activer_etape(_etape_de(i, "niveau"))
				_choisir_niveau(_bot_de(i), Partie.niveaux_bots[_bot_de(i)] - 1)
		)
		ligne.add_child(moins)
		var centre := VBoxContainer.new()
		centre.custom_minimum_size = Vector2(120.0, 0.0)
		centre.alignment = BoxContainer.ALIGNMENT_CENTER
		centre.add_theme_constant_override("separation", 3)
		ligne.add_child(centre)
		var niveau := Label.new()
		niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		niveau.add_theme_font_size_override("font_size", 17)
		niveau.add_theme_color_override("font_color", ACCENT)
		centre.add_child(niveau)
		var jauge := HBoxContainer.new()
		jauge.alignment = BoxContainer.ALIGNMENT_CENTER
		jauge.add_theme_constant_override("separation", 4)
		centre.add_child(jauge)
		var cases := []
		for k in Partie.NIVEAUX.size():
			var case_jauge := Panel.new()
			case_jauge.custom_minimum_size = Vector2(20.0, 9.0)
			jauge.add_child(case_jauge)
			cases.append(case_jauge)
		var plus := _fleche(">", func() -> void:
			if _bot_de(i) >= 0:
				_activer_etape(_etape_de(i, "niveau"))
				_choisir_niveau(_bot_de(i), Partie.niveaux_bots[_bot_de(i)] + 1)
		)
		ligne.add_child(plus)
		var description := Label.new()
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size = Vector2(196.0, 0.0)
		description.add_theme_font_size_override("font_size", 11)
		description.add_theme_color_override("font_color", Color(0.8, 0.8, 0.88))
		bloc_niveau.add_child(description)
		bloc["niveau"] = niveau
		bloc["cases"] = cases
		bloc["jauge"] = jauge
		bloc["moins"] = moins
		bloc["plus"] = plus
		bloc["description"] = description
		bloc["bloc_niveau"] = bloc_niveau

	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_activer_etape(_etape_de(i, "jeton"))
	)
	rangee_cartes.add_child(cadre)
	return bloc


func _fleche(texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(34.0, 34.0)
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.add_theme_font_size_override("font_size", 20)
	bouton.pressed.connect(action)
	return bouton


## 🗂️ La barre des deux onglets, au-dessus de la grille des terrains
func _construire_onglets_terrain() -> void:
	var barre := HBoxContainer.new()
	barre.name = "Onglets"
	barre.alignment = BoxContainer.ALIGNMENT_CENTER
	barre.add_theme_constant_override("separation", 14)
	var colonne: Node = liste_terrains.get_parent()
	colonne.add_child(barre)
	colonne.move_child(barre, liste_terrains.get_index())
	for k in 2:
		var cadre := PanelContainer.new()
		var etiquette := Label.new()
		etiquette.text = ["Terrains 3D", "Terrains 2D"][k]
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.custom_minimum_size = Vector2(200.0, 0.0)
		etiquette.add_theme_font_size_override("font_size", 22)
		cadre.add_child(etiquette)
		cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cadre.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_choisir_onglet_terrain(k)
		)
		barre.add_child(cadre)
		onglets_terrain.append(cadre)
	barre.visible = not Partie.sans_3d() # 🌐 (un seul onglet possible : pas de barre)


func _choisir_onglet_terrain(k: int) -> void:
	var nouveau := 1 if Partie.sans_3d() else wrapi(k, 0, 2) # 🌐 (navigateur : seulement la 2D)
	if nouveau != onglet_terrain:
		Sons.jouer("curseur")
		onglet_terrain = nouveau
		_remplir_terrains()
	else:
		_rafraichir_onglets_terrain()


## 🗂️ Remplit la grille avec les terrains de l'onglet courant
func _remplir_terrains() -> void:
	for t in tuiles_terrain:
		liste_terrains.remove_child(t)
		t.queue_free()
	tuiles_terrain = []
	terrains = []
	for id in Partie.terrains_disponibles():
		if Partie.est_terrain_2d(id) == (onglet_terrain == 1):
			terrains.append(id)
	# 🗂️ Plus de huit terrains : cinq colonnes de tuiles plus petites, pour que tout tienne
	var serre := terrains.size() > 8
	liste_terrains.columns = 5 if serre else 4
	for id in terrains:
		tuiles_terrain.append(_tuile_terrain(id, serre))
	var terrain_depart := terrains.find(Partie.terrain)
	selection_terrain = -1
	_selectionner_terrain(terrain_depart if terrain_depart >= 0 else 0)
	_rafraichir_onglets_terrain()


func _rafraichir_onglets_terrain() -> void:
	for k in onglets_terrain.size():
		var actif := k == onglet_terrain
		onglets_terrain[k].add_theme_stylebox_override("panel", _style(ACCENT, actif and focus_onglets))
		onglets_terrain[k].modulate = Color.WHITE if actif else Color(0.65, 0.65, 0.65)
	for k in tuiles_terrain.size():
		if focus_onglets:
			tuiles_terrain[k].modulate = Color(0.72, 0.72, 0.72)
			tuiles_terrain[k].scale = Vector2.ONE
		elif k == selection_terrain:
			tuiles_terrain[k].modulate = Color.WHITE
			tuiles_terrain[k].scale = Vector2(1.06, 1.06)


func _tuile_terrain(id: String, serre := false) -> PanelContainer:
	var tuile := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	tuile.add_child(colonne)

	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(176.0, 99.0) if serre else Vector2(220.0, 124.0)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var chemin := DOSSIER_APERCUS + id + ".png"
	if ResourceLoader.exists(chemin):
		image.texture = load(chemin)
	colonne.add_child(image)

	var nom := Label.new()
	nom.text = Partie.nom_terrain(id)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 15 if serre else 17)
	nom.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	nom.add_theme_constant_override("outline_size", 4)
	colonne.add_child(nom)

	tuile.pivot_offset = Vector2(96.0, 66.0) if serre else Vector2(118.0, 80.0)
	tuile.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner_terrain(terrains.find(id))
			if event.double_click or Partie.tactile_actif(): # 📱 au doigt, un tap suffit
				_valider()
	)
	tuile.mouse_entered.connect(func() -> void: tuile.modulate = Color.WHITE)
	tuile.mouse_exited.connect(func() -> void: _selectionner_terrain(selection_terrain))
	liste_terrains.add_child(tuile)
	return tuile


## 🗂️ Cadre d'une tuile ou d'une pancarte : sombre, bord de sa couleur ; sélectionné, bord
## blanc épais et halo de sa couleur
func _style(couleur: Color, selectionne: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = FOND_CARTE_ACTIVE if selectionne else FOND_CARTE
	s.border_color = Color.WHITE if selectionne else Color(couleur, 0.8)
	s.set_border_width_all(4 if selectionne else 2)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(8.0)
	s.shadow_color = Color(couleur, 0.45) if selectionne else Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 14 if selectionne else 6
	s.shadow_offset = Vector2(0.0, 3.0)
	return s


# 🎯 --- Jetons -------------------------------------------------------------------------

## 🎯 Un jeton par combattant de la partie : le tien sur ton dernier choix, celui du joueur 2
## sur le sien, ceux des bots sur leur choix enregistré (« ? » = au hasard, le réglage de départ)
func _preparer_jetons() -> void:
	signature_jetons = [Partie.nombre_joueurs, Partie.nombre_humains(), Partie.en_entrainement()]
	jetons.clear()
	var indice_hasard := tuiles.size() - 1
	var humains := Partie.nombre_humains()
	for i in Partie.nombre_joueurs:
		var tuile := indice_hasard
		if i == 0:
			tuile = ids.find(Partie.joueur1)
		elif i < humains:
			tuile = ids.find(Partie.joueur2)
		elif i - humains < Partie.choix_bots.size():
			tuile = ids.find(Partie.choix_bots[i - humains])
		if tuile < 0:
			tuile = indice_hasard
		jetons.append({"tuile": tuile, "pos": Vector2.INF, "glisse": false})
	# 🎯 Étapes au clavier : le jeton de chacun, et pour un vrai bot son niveau
	etapes.clear()
	for i in Partie.nombre_joueurs:
		etapes.append({"type": "jeton", "i": i})
		if i >= humains and not Partie.en_entrainement():
			etapes.append({"type": "niveau", "i": i})
	etape = 0
	for i in jetons.size():
		_separer_couleur(i, true) # 🎨 deux jetons identiques enregistrés dans la même couleur
	_rafraichir_tuiles()
	_rafraichir_cartes()


## 🎯 Les jetons ne sont refaits que si le nombre de joueurs (ou d'humains, ou le mode) a changé :
## revenir d'une page en arrière puis avancer ne défait pas ce qu'on a posé
func _preparer_jetons_si_besoin() -> void:
	if signature_jetons != [Partie.nombre_joueurs, Partie.nombre_humains(), Partie.en_entrainement()]:
		_preparer_jetons()


func _exit_tree() -> void:
	if Partie.selection_seule != "":
		_restaurer_reglages() # 🎯 (sélecteur quitté autrement : Partie retrouve ses réglages)
	for m in modeles.values():
		m.free() # 🖼️ (les modèles de sprites ne sont jamais dans l'arbre)


## 🤖 Numéro du bot (à partir de 0) de la pancarte i ; négatif si c'est un humain
func _bot_de(i: int) -> int:
	return i - Partie.nombre_humains()


## 🎯 Ce qui est écrit sur le jeton i : P1, P2 pour le joueur 2, B1, B2… pour les bots
func _nom_jeton(i: int) -> String:
	var b := _bot_de(i)
	return "P%d" % (i + 1) if b < 0 else "B%d" % (b + 1)


## 🎮 La deuxième pancarte passe de « Bot 1 » à « Joueur 2 » (à la manette), et retour. Sans
## manette branchée (une manette Bluetooth doit être connectée avant), un message s'affiche
## et la pancarte reste un bot.
func _basculer_joueur2() -> void:
	if Partie.joueur2_actif:
		Partie.joueur2_actif = false
	elif Input.get_connected_joypads().is_empty():
		Sons.jouer("retour")
		_message_carte(1, "Aucune manette détectée")
		return
	else:
		Partie.joueur2_actif = true
	Sons.jouer("valider")
	Partie.configurer_manettes()
	# 🎯 Les jetons et les étapes changent (B1 devient P2, ou l'inverse), mais chacun garde sa tuile
	var anciennes: Array = jetons.map(func(j: Dictionary) -> int: return int(j["tuile"]))
	_preparer_jetons()
	for i in mini(anciennes.size(), jetons.size()):
		jetons[i]["tuile"] = anciennes[i]
	for i in jetons.size():
		_separer_couleur(i, true)
	_choisir_mode(Partie.equipes) # 🤝 (les sous-titres citent le joueur 2)
	_rafraichir_sous_titres_joueurs()
	_activer_etape(_etape_de(1, "jeton"))


## 🎮 Petit message rouge sur une pancarte, qui disparaît tout seul
func _message_carte(i: int, texte: String) -> void:
	var message: Label = cartes[i]["message"]
	if message == null:
		return
	message.text = texte
	message.visible = true
	# 🎮 (une animation attachée au message : elle s'arrête d'elle-même si on quitte le menu)
	var attente := message.create_tween()
	attente.tween_interval(2.5)
	attente.tween_callback(message.hide)


func _jeton_actif() -> int:
	return int(etapes[etape]["i"]) if etape < etapes.size() else 0


func _etape_de(i: int, type: String) -> int:
	for k in etapes.size():
		if int(etapes[k]["i"]) == i and String(etapes[k]["type"]) == type:
			return k
	return 0


func _activer_etape(k: int) -> void:
	etape = clampi(k, 0, etapes.size() - 1)
	_rafraichir_tuiles()
	_rafraichir_cartes()


func _etape_suivante() -> void:
	if etape >= etapes.size() - 1:
		_valider()
		return
	Sons.jouer("valider")
	_activer_etape(etape + 1)


func _poser_jeton(i: int, tuile: int) -> void:
	if i < 0 or i >= jetons.size():
		return
	var cible := wrapi(tuile, 0, tuiles.size())
	if int(jetons[i]["tuile"]) != cible:
		Sons.jouer("curseur")
	jetons[i]["tuile"] = cible
	# 🎯 Un clic sur une tuile pendant le réglage d'un niveau : on repasse au jeton de ce bot
	if String(etapes[etape]["type"]) != "jeton" or _jeton_actif() != i:
		etape = _etape_de(i, "jeton")
	_separer_couleur(i)
	_rafraichir_tuiles()
	_rafraichir_cartes()


## 🎯 Où se dessine le jeton i : en bas à droite de sa tuile, décalé si d'autres y sont déjà
func _place_jeton(i: int) -> Vector2:
	var tuile: int = jetons[i]["tuile"]
	var rect: Rect2 = tuiles[tuile].get_global_rect()
	var rang := 0
	for k in i:
		if int(jetons[k]["tuile"]) == tuile:
			rang += 1
	var rayon := RAYON_JETON * (1.0 if facteur_tuile >= 1.0 else 0.85)
	return Vector2(rect.end.x - rayon - 4.0 - rang * (rayon * 1.6), rect.end.y - rayon - 26.0 * facteur_tuile)


func _couleur_jeton(i: int) -> Color:
	if Partie.en_equipes():
		return COULEURS_EQUIPES[0 if i < 2 else 1]
	return COULEURS_JETONS[i]


func _dessiner_jetons() -> void:
	var actif := _jeton_actif()
	for i in jetons.size():
		var j: Dictionary = jetons[i]
		if j["pos"] == Vector2.INF:
			continue
		var pos: Vector2 = j["pos"]
		var couleur := _couleur_jeton(i)
		var rayon := RAYON_JETON * (1.0 if facteur_tuile >= 1.0 else 0.85) * (1.15 if i == actif or j["glisse"] else 1.0)
		if i == actif and String(etapes[etape]["type"]) == "jeton":
			# 🎯 Anneau qui respire autour du jeton qu'on déplace
			couche_jetons.draw_arc(pos, rayon + 6.0 + sin(temps * 6.0) * 2.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.8), 3.0)
		couche_jetons.draw_circle(pos + Vector2(2.0, 4.0), rayon, Color(0.0, 0.0, 0.0, 0.4))
		couche_jetons.draw_circle(pos, rayon, couleur)
		couche_jetons.draw_arc(pos, rayon - 1.5, 0.0, TAU, 40, Color.WHITE, 3.0)
		couche_jetons.draw_arc(pos, rayon * 0.68, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.35), 1.5)
		couche_jetons.draw_string(police, pos + Vector2(-rayon, 6.0), _nom_jeton(i), HORIZONTAL_ALIGNMENT_CENTER, rayon * 2.0, 15, Color.WHITE)


## 🎯 Le jeton sous la souris, ou -1
func _jeton_sous(point: Vector2) -> int:
	for i in range(jetons.size() - 1, -1, -1):
		var pos: Vector2 = jetons[i]["pos"]
		if pos != Vector2.INF and pos.distance_to(point) <= RAYON_JETON * 1.2:
			return i
	return -1


func _tuile_sous(point: Vector2) -> int:
	for k in tuiles.size():
		if tuiles[k].get_global_rect().has_point(point):
			return k
	return -1


# 🗂️ --- Sélection ----------------------------------------------------------------------

func _selectionner_joueurs(index: int) -> void:
	if wrapi(index, 0, Partie.NOMBRES_JOUEURS.size()) != selection_joueurs:
		Sons.jouer("curseur")
	selection_joueurs = wrapi(index, 0, Partie.NOMBRES_JOUEURS.size())
	for k in pancartes_joueurs.size():
		var actif := k == selection_joueurs
		pancartes_joueurs[k].add_theme_stylebox_override("panel", _style(ACCENT, actif))
		pancartes_joueurs[k].modulate = Color.WHITE if actif else Color(0.75, 0.75, 0.75)


## 🤝 Mode de la partie à 4 : chacun pour soi, ou équipes 2 contre 2
func _choisir_mode(equipes: bool) -> void:
	Partie.equipes = equipes
	for m in boutons_mode.size():
		var actif := (m == 1) == equipes
		var s := StyleBoxFlat.new()
		s.bg_color = ACCENT if actif else Color(0.05, 0.04, 0.1, 0.72)
		s.border_color = Color.WHITE if actif else Color(1.0, 1.0, 1.0, 0.25)
		s.set_border_width_all(2)
		s.set_corner_radius_all(10)
		s.set_content_margin_all(6.0)
		boutons_mode[m].add_theme_stylebox_override("panel", s)
		var etiquette: Label = boutons_mode[m].get_child(0)
		etiquette.add_theme_color_override("font_color", Color(0.1, 0.08, 0.14) if actif else Color.WHITE)
	if sous_titre_4 != null:
		# 🤝 Le sous-titre tient compte d'un joueur 2 humain
		var allie := "Joueur 2" if Partie.joueur2_actif else "1 bot"
		sous_titre_4.text = ("toi + %s contre 2 bots" % allie) if equipes else ("toi + Joueur 2 + 2 bots" if Partie.joueur2_actif else MODES_4[0][1])


## 🎯 Les tuiles : celle du jeton actif en avant, les autres un peu éteintes
func _rafraichir_tuiles() -> void:
	var actif := _jeton_actif()
	var tuile_active: int = jetons[actif]["tuile"] if actif < jetons.size() else -1
	for k in tuiles.size():
		var choisie := k == tuile_active and String(etapes[etape]["type"]) == "jeton"
		tuiles[k].add_theme_stylebox_override("panel", _style_tuile(couleurs[k], choisie) if facteur_tuile < 1.0 else _style(couleurs[k], choisie))
		tuiles[k].modulate = Color.WHITE if choisie else Color(0.8, 0.8, 0.8)


## 🎨 Couleur choisie sur la pancarte i, lue dans Partie selon que c'est toi, le joueur 2 ou un bot
func _couleur_choisie(i: int) -> int:
	var b := _bot_de(i)
	if i == 0:
		return Partie.couleur_joueur1
	if b < 0:
		return Partie.couleur_joueur2
	return Partie.couleurs_bots[b] if b < Partie.couleurs_bots.size() else 0


## 🎨 Pose la couleur n sur la pancarte i (en boucle sur les huit)
func _poser_couleur(i: int, n: int, silencieux := false) -> void:
	var b := _bot_de(i)
	var cible := wrapi(n, 0, Personnage.DECALAGES_VARIANTES.size())
	if cible != _couleur_choisie(i) and not silencieux:
		Sons.jouer("curseur")
	if i == 0:
		Partie.couleur_joueur1 = cible
	elif b < 0:
		Partie.couleur_joueur2 = cible
	elif b < Partie.couleurs_bots.size():
		Partie.couleurs_bots[b] = cible
	_rafraichir_cartes()


## 🎨 Deux jetons sur le même combattant dans la même couleur : le jeton i prend la première
## couleur libre, comme dans Smash (seulement_avant : ne compte que les jetons placés avant lui,
## pour qu'à l'ouverture les premiers gardent leur couleur)
func _separer_couleur(i: int, seulement_avant := false) -> void:
	var tuile: int = jetons[i]["tuile"]
	if tuile >= ids.size():
		return
	var prises := []
	for k in (i if seulement_avant else jetons.size()):
		if k != i and int(jetons[k]["tuile"]) == tuile:
			prises.append(_couleur_choisie(k))
	var n := _couleur_choisie(i)
	var essais := 0
	while prises.has(n) and essais < Personnage.DECALAGES_VARIANTES.size():
		n = (n + 1) % Personnage.DECALAGES_VARIANTES.size()
		essais += 1
	_poser_couleur(i, n, seulement_avant) # (silencieux à l'ouverture de l'écran)


func _choisir_niveau(b: int, index: int) -> void:
	if b < 0 or b >= Partie.niveaux_bots.size():
		return
	if clampi(index, 0, Partie.NIVEAUX.size() - 1) != Partie.niveaux_bots[b]:
		Sons.jouer("curseur")
	Partie.niveaux_bots[b] = clampi(index, 0, Partie.NIVEAUX.size() - 1)
	_rafraichir_cartes()


## 🎯 Les pancartes : autant que de combattants, le choix de chacun (portrait et nom), le
## niveau des bots (ou « Mannequin » à l'entraînement), la couleur du jeton (ou de l'équipe),
## et la pancarte active en avant
func _rafraichir_cartes() -> void:
	var type_actif := String(etapes[etape]["type"]) if etape < etapes.size() else ""
	var actif := _jeton_actif()
	var entrainement := Partie.en_entrainement()
	for i in cartes.size():
		var carte: Dictionary = cartes[i]
		carte["cadre"].visible = i < Partie.nombre_joueurs
		if i >= jetons.size():
			continue
		var b := _bot_de(i) # 🤖 numéro du bot à partir de 0 ; négatif pour un humain
		var couleur := _couleur_jeton(i)
		var tuile: int = jetons[i]["tuile"]
		var id := ids[tuile] if tuile < ids.size() else ALEATOIRE
		var portrait: Control = carte["portrait"]
		if String(portrait.get_meta("id", "")) != id:
			portrait.set_meta("id", id)
			for enfant in portrait.get_children():
				enfant.queue_free()
			if id == ALEATOIRE:
				var point := Label.new()
				point.text = "?"
				point.add_theme_font_size_override("font_size", 40)
				point.add_theme_color_override("font_color", ACCENT)
				point.set_anchors_preset(Control.PRESET_FULL_RECT)
				point.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				point.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				portrait.add_child(point)
			else:
				var sprite := _sprite_de(id)
				sprite.position = Vector2(98.0, 52.0)
				sprite.scale = Vector2(0.27, 0.27) * float(sprite.get_meta("facteur_echelle", 1.0))
				portrait.add_child(sprite)
				carte["sprite"] = sprite
			if id == ALEATOIRE:
				carte["sprite"] = null
		carte["nom"].text = "Au hasard" if id == ALEATOIRE else _nom_de(id)
		# 🎨 Le portrait dans la couleur choisie, et la pastille de cette couleur entourée de blanc
		var choix_couleur := _couleur_choisie(i)
		var sprite_carte: AnimatedSprite2D = carte["sprite"]
		if sprite_carte != null and int(sprite_carte.get_meta("couleur", 0)) != choix_couleur:
			sprite_carte.set_meta("couleur", choix_couleur)
			sprite_carte.material = Personnage.materiau_variante(choix_couleur)
		carte["ligne_couleurs"].visible = id != ALEATOIRE
		if id != ALEATOIRE:
			var base: Color = couleurs[tuile]
			# 🎨 (pastilles avivées pour qu'on voie la nuance même sur un combattant sombre)
			var vive := Color.from_hsv(base.h, maxf(base.s, 0.6), maxf(base.v, 0.75))
			for k in carte["pastilles_couleur"].size():
				var s := StyleBoxFlat.new()
				s.bg_color = Personnage.couleur_variante(vive, k)
				s.set_corner_radius_all(8)
				s.border_color = Color.WHITE if k == choix_couleur else Color(0.0, 0.0, 0.0, 0.35)
				s.set_border_width_all(2 if k == choix_couleur else 1)
				carte["pastilles_couleur"][k].add_theme_stylebox_override("panel", s)
		var pastille := StyleBoxFlat.new()
		pastille.bg_color = couleur
		pastille.set_corner_radius_all(9)
		pastille.border_color = Color.WHITE
		pastille.set_border_width_all(2)
		carte["pastille"].add_theme_stylebox_override("panel", pastille)
		var titre_texte := "Toi" if i == 0 else ("Joueur 2" if b < 0 else "Bot %d" % (b + 1))
		if Partie.en_equipes():
			titre_texte += " · équipe %d" % (1 if i < 2 else 2)
		carte["titre"].text = titre_texte
		if carte["bascule"] != null:
			carte["bascule"].text = "→ Bot" if Partie.joueur2_actif else "→ Joueur 2 (manette)"
		if carte["bloc_niveau"] != null:
			carte["bloc_niveau"].visible = b >= 0
		if b >= 0 and carte["niveau"] != null:
			var niveau: int = Partie.niveaux_bots[b]
			carte["niveau"].text = "Mannequin" if entrainement else Partie.nom_du_niveau(niveau)
			carte["description"].text = "Il encaisse sans bouger, pour t'exercer." if entrainement else DESCRIPTIONS[niveau]
			for k in carte["cases"].size():
				var s := StyleBoxFlat.new()
				s.bg_color = TEINTES[niveau] if k <= niveau else Color(1.0, 1.0, 1.0, 0.12)
				s.set_corner_radius_all(4)
				carte["cases"][k].add_theme_stylebox_override("panel", s)
			carte["jauge"].visible = not entrainement
			carte["moins"].visible = not entrainement
			carte["plus"].visible = not entrainement
			carte["moins"].disabled = niveau == 0
			carte["plus"].disabled = niveau == Partie.NIVEAUX.size() - 1
		var active := i == actif
		carte["cadre"].add_theme_stylebox_override("panel", _style(couleur, active))
		carte["titre"].add_theme_color_override("font_color", Color.WHITE if active and type_actif == "niveau" else ACCENT)
		carte["cadre"].modulate = Color.WHITE if active else Color(0.85, 0.85, 0.85)


func _selectionner_terrain(index: int) -> void:
	if terrains.is_empty():
		return
	if wrapi(index, 0, terrains.size()) != selection_terrain:
		Sons.jouer("curseur")
	selection_terrain = wrapi(index, 0, terrains.size())
	for k in tuiles_terrain.size():
		var actif := k == selection_terrain
		tuiles_terrain[k].add_theme_stylebox_override("panel", _style(ACCENT, actif))
		tuiles_terrain[k].modulate = Color.WHITE if actif else Color(0.72, 0.72, 0.72)
		tuiles_terrain[k].scale = Vector2(1.06, 1.06) if actif else Vector2.ONE
		tuiles_terrain[k].z_index = 1 if actif else 0


## 📐 Réduit un cadre trop haut pour l'écran (pivot en haut pour celui des combattants, accroché
## sous le sous-titre ; au centre pour les autres, centrés), sans jamais l'agrandir
func _ajuster_cadres() -> void:
	if not is_inside_tree():
		return # 📐 (appel différé arrivé après le départ vers le combat)
	var hauteur := get_viewport().get_visible_rect().size.y
	for pg: Control in [page_mode, page_joueurs, page_combattants, page_terrains]:
		var cadre: Control = pg.get_node("Cadre")
		var en_haut: bool = pg == page_combattants
		var place := hauteur - (86.0 + 12.0 if en_haut else 150.0)
		var facteur := clampf(place / maxf(cadre.size.y, 1.0), 0.5, 1.0)
		cadre.pivot_offset = Vector2(cadre.size.x * 0.5, 0.0 if en_haut else cadre.size.y * 0.5)
		cadre.scale = Vector2(facteur, facteur)


func _afficher_page(numero: int) -> void:
	page = numero
	_ajuster_cadres.call_deferred()
	page_mode.visible = page == 0
	page_joueurs.visible = page == 1
	page_combattants.visible = page == 2
	page_terrains.visible = page == 3
	sous_titre.add_theme_font_size_override("font_size", 30)
	match page:
		0:
			sous_titre.text = "Quel mode de jeu ?"
		1:
			sous_titre.text = "Combien de joueurs ?"
			_rafraichir_sous_titres_joueurs()
		2:
			_cacher_fiche()
			if Partie.selection_seule != "":
				sous_titre.text = String(SOUS_TITRES_SELECTION.get(Partie.selection_seule, "Choisis ton combattant"))
			_montrer_bouton_terrain()
		3:
			sous_titre.text = "Choisis le terrain"
			focus_onglets = false
			_rafraichir_onglets_terrain()


## 📱 Au doigt, pas de touche Entrée pour passer au terrain : une plaque « Terrain ▶ » en bas à
## droite de l'écran des combattants (les jetons se posent en touchant les tuiles)
func _montrer_bouton_terrain() -> void:
	if bouton_terrain == null:
		bouton_terrain = PanelContainer.new()
		bouton_terrain.add_theme_stylebox_override("panel", _style(Color("f2c14e"), true))
		bouton_terrain.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var etiquette := Label.new()
		etiquette.text = "Terrain  ▶"
		etiquette.add_theme_font_size_override("font_size", 22)
		bouton_terrain.add_child(etiquette)
		bouton_terrain.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
		bouton_terrain.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		bouton_terrain.grow_vertical = Control.GROW_DIRECTION_BEGIN
		bouton_terrain.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_valider()
		)
		page_combattants.add_child(bouton_terrain)
	var etiquette_bouton: Label = bouton_terrain.get_child(0)
	etiquette_bouton.text = "Valider  ▶" if Partie.selection_seule != "" else "Terrain  ▶"
	bouton_terrain.visible = Partie.tactile_actif()


# 🗂️ --- Entrées ------------------------------------------------------------------------

## 🎯 Souris sur l'écran 2 : attraper un jeton, le faire glisser, le lâcher sur une tuile
func _input(event: InputEvent) -> void:
	if page != 2:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var i := _jeton_sous(event.position)
			if i >= 0:
				jetons[i]["glisse"] = true
				_activer_etape(_etape_de(i, "jeton"))
				Partie.evenement_traite()
		else:
			for i in jetons.size():
				if jetons[i]["glisse"]:
					jetons[i]["glisse"] = false
					var tuile := _tuile_sous(event.position)
					if tuile >= 0:
						_poser_jeton(i, tuile)
					Partie.evenement_traite()
	elif event is InputEventMouseMotion:
		for i in jetons.size():
			if jetons[i]["glisse"]:
				jetons[i]["pos"] = event.position


func _unhandled_input(event: InputEvent) -> void:
	match page:
		0:
			if Partie.action_pressee(event, "ui_left"):
				_selectionner_mode(selection_mode - 1)
			elif Partie.action_pressee(event, "ui_right"):
				_selectionner_mode(selection_mode + 1)
			elif Partie.action_pressee(event, "ui_accept"):
				_valider()
			elif Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)
		1:
			if Partie.action_pressee(event, "ui_left"):
				_selectionner_joueurs(selection_joueurs - 1)
			elif Partie.action_pressee(event, "ui_right"):
				_selectionner_joueurs(selection_joueurs + 1)
			elif Partie.action_pressee(event, "ui_down") or Partie.action_pressee(event, "ui_up"):
				# 🤝 Sur la pancarte 4 joueurs, Haut / Bas change le mode
				if Partie.NOMBRES_JOUEURS[selection_joueurs] == 4:
					_choisir_mode(not Partie.equipes)
					_rafraichir_sous_titres_joueurs()
			elif Partie.action_pressee(event, "ui_accept"):
				_valider()
			elif Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				_afficher_page(0)
		2:
			var type := String(etapes[etape]["type"])
			var i := _jeton_actif()
			if Partie.action_pressee(event, "ui_left"):
				if type == "jeton":
					_poser_jeton(i, int(jetons[i]["tuile"]) - 1)
				else:
					_choisir_niveau(_bot_de(i), Partie.niveaux_bots[_bot_de(i)] - 1)
			elif Partie.action_pressee(event, "ui_right"):
				if type == "jeton":
					_poser_jeton(i, int(jetons[i]["tuile"]) + 1)
				else:
					_choisir_niveau(_bot_de(i), Partie.niveaux_bots[_bot_de(i)] + 1)
			elif Partie.action_pressee(event, "ui_down"):
				if type == "jeton":
					_poser_jeton(i, int(jetons[i]["tuile"]) + grille.columns)
			elif Partie.action_pressee(event, "ui_up"):
				if type == "jeton":
					_poser_jeton(i, int(jetons[i]["tuile"]) - grille.columns)
			elif Partie.action_pressee(event, "ui_accept"):
				_etape_suivante()
			elif type == "jeton" and (Partie.action_pressee(event, "p1_attaque") or Partie.action_pressee(event, "p2_attaque")):
				_poser_couleur(i, _couleur_choisie(i) + 1) # 🎨 couleur suivante
			elif type == "jeton" and (Partie.action_pressee(event, "p1_special") or Partie.action_pressee(event, "p2_special")):
				_poser_couleur(i, _couleur_choisie(i) - 1)
			elif Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				if etape > 0:
					_activer_etape(etape - 1)
				elif Partie.selection_seule != "":
					_annuler_selection() # 🎯 retour au panneau qui a ouvert le sélecteur
				else:
					_afficher_page(0 if Partie.en_entrainement() else 1) # 🎯 (l'entraînement n'a pas l'écran du nombre)
		3:
			if focus_onglets:
				# 🗂️ Sur les onglets : Gauche / Droite changent d'onglet, Bas ou Entrée reviennent aux tuiles
				if Partie.action_pressee(event, "ui_left") or Partie.action_pressee(event, "ui_right"):
					_choisir_onglet_terrain(onglet_terrain + (1 if Partie.action_pressee(event, "ui_right") else -1))
				elif Partie.action_pressee(event, "ui_down") or Partie.action_pressee(event, "ui_accept"):
					focus_onglets = false
					_selectionner_terrain(selection_terrain)
					_rafraichir_onglets_terrain()
				elif Partie.action_pressee(event, "ui_cancel"):
					Sons.jouer("retour")
					_afficher_page(2)
			elif Partie.action_pressee(event, "ui_left"):
				_selectionner_terrain(selection_terrain - 1)
			elif Partie.action_pressee(event, "ui_right"):
				_selectionner_terrain(selection_terrain + 1)
			elif Partie.action_pressee(event, "ui_down"):
				_selectionner_terrain(selection_terrain + liste_terrains.columns)
			elif Partie.action_pressee(event, "ui_up"):
				if selection_terrain < liste_terrains.columns and not Partie.sans_3d():
					focus_onglets = true # 🗂️ depuis la première rangée, Haut monte sur les onglets
					Sons.jouer("curseur")
					_rafraichir_onglets_terrain()
				else:
					_selectionner_terrain(selection_terrain - liste_terrains.columns)
			elif Partie.action_pressee(event, "ui_accept"):
				_valider()
			elif Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				_afficher_page(2)


func _valider() -> void:
	Sons.jouer("valider")
	match page:
		0:
			Partie.mode_jeu = selection_mode
			if Partie.en_entrainement():
				# 🎯 Entraînement : toi face à un mannequin (ou au joueur 2), sans l'écran du nombre
				Partie.nombre_joueurs = 2
				_preparer_jetons_si_besoin()
				_afficher_page(2)
			else:
				_afficher_page(1)
		1:
			Partie.nombre_joueurs = Partie.NOMBRES_JOUEURS[selection_joueurs]
			_preparer_jetons_si_besoin()
			_afficher_page(2)
		2:
			if ids.is_empty():
				return
			# 🎯 Un jeton d'humain sur « ? » : un combattant au hasard, tiré maintenant ; les bots sur
			# « ? » sont tirés à chaque match par Partie.choisir_pnjs
			var humains := Partie.nombre_humains()
			var tuile_toi: int = jetons[0]["tuile"]
			Partie.joueur1 = ids[tuile_toi] if tuile_toi < ids.size() else _hasard_debloque()
			if humains >= 2:
				var tuile_p2: int = jetons[1]["tuile"]
				Partie.joueur2 = ids[tuile_p2] if tuile_p2 < ids.size() else _hasard_debloque()
			for b in Partie.nombre_bots():
				var tuile_bot: int = jetons[humains + b]["tuile"]
				Partie.choix_bots[b] = ids[tuile_bot] if tuile_bot < ids.size() else ALEATOIRE
			if Partie.selection_seule != "":
				_terminer_selection() # 🎯 Arcade, salon en ligne ou bot d'attente : pas d'écran du terrain
				return
			_afficher_page(3)
		3:
			if terrains.is_empty():
				return
			Partie.terrain = terrains[selection_terrain]
			Partie.choisir_pnjs()
			Partie.enregistrer_choix()
			Partie.lancer(SCENE_COMBAT) # ⏳ écran de chargement, puis le combat


# 🎯 --- Sélecteur seul (Arcade, salon en ligne, bot d'attente) ---------------------------------

## 🎯 Partie retrouve les réglages mis de côté à l'ouverture du sélecteur
func _restaurer_reglages() -> void:
	Partie.selection_seule = ""
	if reglages_avant.is_empty():
		return
	Partie.mode_jeu = int(reglages_avant["mode_jeu"])
	Partie.nombre_joueurs = int(reglages_avant["nombre_joueurs"])
	Partie.joueur2_actif = bool(reglages_avant["joueur2_actif"])
	Partie.equipes = bool(reglages_avant["equipes"])
	Partie.en_ligne = bool(reglages_avant["en_ligne"])
	reglages_avant = {}


## 🎯 Combattant et couleur choisis : l'Arcade démarre, ou le choix part dans le salon en ligne
## (puis le combat d'attente contre un bot démarre si l'ami n'est pas encore là)
func _terminer_selection() -> void:
	var mode := Partie.selection_seule
	_restaurer_reglages()
	Partie.enregistrer_choix()
	var reseau: Node = Partie.reseau
	match mode:
		"arcade":
			Partie.arcade_commencer(Partie.joueur1)
		"survie":
			Partie.survie_commencer(Partie.joueur1)
		"bot_public":
			# 🤖 Partie publique sans personne : le bot prend la place du joueur (sauf si un joueur
			# est arrivé pendant le choix : alors droit au salon, comme d'habitude)
			if not reseau.multiplayer.get_peers().is_empty():
				reseau.choisir("couleur", Partie.couleur_joueur1)
				reseau.choisir("perso", Partie.joueur1)
				reseau.choisir("pret", false)
				reseau.salon_a_rouvrir = true
				get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)
			else:
				reseau.jouer_bot_a_la_place()
		"en_ligne", "attente":
			reseau.choisir("couleur", Partie.couleur_joueur1)
			reseau.choisir("perso", Partie.joueur1)
			reseau.choisir("pret", false)
			if mode == "attente" and reseau.attente_bot_possible() and reseau.multiplayer.get_peers().is_empty():
				reseau.combat_en_attendant()
			else:
				reseau.salon_a_rouvrir = true # 🛋️ (ou l'ami est arrivé pendant le choix : droit au salon)
				get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)
		_:
			get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)


## 🎯 Échap dans le sélecteur : retour au panneau qui l'a ouvert, sans rien changer
func _annuler_selection() -> void:
	var mode := Partie.selection_seule
	_restaurer_reglages()
	if mode == "arcade":
		Partie.arcade_a_rouvrir = true
	elif mode == "survie":
		Partie.survie_a_rouvrir = true
	else:
		Partie.reseau.salon_a_rouvrir = true
	get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)
