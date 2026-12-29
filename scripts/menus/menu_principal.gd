extends Node
## 🏠 Menu principal : quatre gros boutons (Jouer, Boutique, Stats, Paramètres) et, tout en
## bas, un petit Tutoriel pour le refaire et « Inviter un ami » (scripts/menus/panneau_inviter.gd). « Jouer » ouvre un sous-menu à sa place : Jouer en
## local, Jouer en ligne, Défis ; « Jouer en local » ouvre un second niveau : Combat libre, Arcade,
## Survie (scripts/menus/survie.gd). Échap remonte d'un niveau à la fois. « Signaler un problème » et « Du même créateur » (l'image de
## Cuberra Isles, qui ouvre sa page) vivent dans les Paramètres (voir scripts/menus/parametres.gd).
## En haut à gauche, la carte « Quoi de neuf » (scripts/menus/nouveautes.gd) fait tourner les nouveautés
## de la version et ouvre leur panneau.
## Haut / Bas pour choisir, Entrée pour valider, Échap pour quitter le sous-menu, ou clic.
## Au tout premier lancement, le tutoriel démarre à la place du menu.

const SCENE_SELECTION := "res://scenes/menu.tscn"
const SCENE_TUTORIEL := "res://scenes/tutoriel.tscn"
const ACCENT := Color("f2c14e")
## 🏠 Le jeu d'où viennent les combattants, et son image dans le dossier autre_jeu
const LIEN_AUTRE_JEU := "https://maher-mme.github.io/cuberra-isles/"
const IMAGE_AUTRE_JEU := "res://interface/cuberra_isles.png"
## 🏠 [texte, action, emplacement] dans l'ordre de navigation : liste (le menu), bas (les petits
## boutons du bas, côte à côte), sous (le sous-menu « Jouer », qui remplace la liste) ou local
## (le second niveau, « Jouer en local », qui remplace le sous-menu)
const ENTREES := [
	["Jouer", "jouer", "liste"],
	["Boutique", "boutique", "liste"],
	["Stats", "stats", "liste"],
	["Paramètres", "parametres", "liste"],
	["Tutoriel", "tutoriel", "bas"],
	["Inviter un ami", "inviter", "bas"],
	["Nouveautés", "nouveautes", "carte"],
	["Ligues", "ligues", "carte"],
	["Jouer en local", "local", "sous"],
	["Jouer en ligne", "en_ligne", "sous"],
	["Défis", "defis", "sous"],
	["Combat libre", "combat_libre", "local"],
	["Arcade", "arcade", "local"],
	["Survie", "survie", "local"],
]
## 🏠 Les niveaux de sous-menu : [petit titre, niveau du dessus ("" = la liste), action du bouton qui l'ouvre]
const NIVEAUX_SOUS := {"sous": ["Comment veux-tu jouer ?", "", "jouer"], "local": ["En local : quel mode ?", "sous", "local"]}
const SCRIPT_BOUTIQUE := preload("res://scripts/menus/boutique.gd")
const SCRIPT_EN_LIGNE := preload("res://en_ligne/en_ligne.gd")
const SCRIPT_ARCADE := preload("res://scripts/menus/arcade.gd")
const SCRIPT_SURVIE := preload("res://scripts/menus/survie.gd")
const SCRIPT_DEFIS_PERSO := preload("res://scripts/menus/defis_perso.gd")
const SCRIPT_STATS := preload("res://scripts/menus/panneau_stats.gd")
const SCRIPT_LIGUES := preload("res://scripts/menus/panneau_ligues.gd")
const SCRIPT_INVITER := preload("res://scripts/menus/panneau_inviter.gd")
const ECUSSON := preload("res://scripts/menus/ecusson_ligue.gd")
const SCRIPT_NOUVEAUTES := preload("res://scripts/menus/nouveautes.gd")
## 🏠 Taille de police et largeur des boutons selon l'emplacement
const LARGEUR_CARTE_LIGUE := 250.0
const TAILLES := {"liste": [34, 380.0], "bas": [22, 220.0], "sous": [30, 380.0], "local": [30, 380.0]}

@onready var titre: Label = $UI/Titre
@onready var liste: VBoxContainer = $UI/Liste
@onready var bas: Control = $UI/Bas
@onready var panneau_stats: PanelContainer = $UI/Stats ## 📊 (l'ancien panneau : il ne donne plus que le cadre des autres)
@onready var panneau_parametres: PanelContainer = $UI/Parametres

var boutons: Array = []
var selection := 0
var ecran_stats: PanelContainer = null ## 📊 voir scripts/menus/panneau_stats.gd
var panneau_autre_jeu: PanelContainer = null
var autre_jeu_ouvert := false
var temps := 0.0
var mascotte: AnimatedSprite2D = null ## 🏠 le dernier combattant ajouté, qui attend à gauche du menu
var socle: Node2D = null
var titre_y := 0.0
var sous_menu: VBoxContainer = null ## 🏠 le sous-menu « Jouer », à la place de la liste
var carte_nouveautes: PanelContainer = null ## 📰 la carte en haut à gauche
var panneau_nouveautes: PanelContainer = null ## 📰 voir scripts/menus/nouveautes.gd
var nouveautes_ouvertes := false
var sous_menu_ouvert := false
var niveau_sous := "sous" ## 🏠 le niveau affiché quand un sous-menu est ouvert : "sous" (Jouer) ou "local" (Jouer en local)
var sous_menus := {} ## 🏠 niveau -> sa colonne de boutons (VBoxContainer)
var message_bientot: Label = null ## 🎯 « Défis : bientôt ! », qui s'efface tout seul
var ornement: Control = null ## 🎨 trait orné sous le titre, qui flotte avec lui
var ornement_y := 0.0
var version: Label = null ## 🎨 petite ligne en bas à gauche
var panneau_boutique: PanelContainer = null ## 🛒 voir scripts/menus/boutique.gd
var panneau_en_ligne: PanelContainer = null ## 🌐 voir en_ligne/en_ligne.gd
var panneau_arcade: PanelContainer = null ## 🕹️ voir scripts/menus/arcade.gd
var panneau_survie: PanelContainer = null ## ❤️ voir scripts/menus/survie.gd
var panneau_defis: PanelContainer = null ## 🎖️ voir scripts/menus/defis_perso.gd
var panneau_ligues: PanelContainer = null ## 🏆 voir scripts/menus/panneau_ligues.gd
var panneau_inviter: PanelContainer = null ## 🤝 voir scripts/menus/panneau_inviter.gd
var carte_ligue: PanelContainer = null ## 🏆 la carte en haut à droite : écusson, ligue, points
var texte_ligue: Label = null
var sous_texte_ligue: Label = null
var dessin_ligue: Control = null
var barre_ligue: ColorRect = null
var message_podium: PanelContainer = null ## 🏆 « 2e de la semaine passée : +40 pièces »
var compteur_pieces: Label = null ## 🪙 solde affiché en haut à droite
var cadre_pieces: HBoxContainer = null ## 🪙 la pièce dessinée + le solde


func _ready() -> void:
	if not Partie.tutoriel_fait:
		# 🏠 Tout premier lancement : le tutoriel d'abord, une seule fois
		Partie.lancer.call_deferred(SCENE_TUTORIEL)
		return
	Partie.jouer_musique_menu() # 🎵 musique/menu.mp3, commune au menu principal et à la sélection
	Partie.prechauffer_personnages() # ⏳ le sélecteur de « Jouer en local » s'ouvrira sans gel
	_construire_sous_menu()
	# 🏠 Les petits boutons du bas (Tutoriel, Inviter un ami) tiennent côte à côte
	var rangee_bas := HBoxContainer.new()
	rangee_bas.name = "Rangee"
	rangee_bas.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee_bas.add_theme_constant_override("separation", 18)
	bas.add_child(rangee_bas)
	var parents := {"liste": liste, "bas": rangee_bas}
	parents.merge(sous_menus)
	for i in ENTREES.size():
		if ENTREES[i][2] == "carte":
			boutons.append(_carte_nouveautes(i) if ENTREES[i][1] == "nouveautes" else _carte_ligue(i))
		else:
			boutons.append(_bouton(ENTREES[i][0], i, parents[ENTREES[i][2]], ENTREES[i][2]))
	# 🏠 L'aide de chaque sous-menu, après ses boutons
	for colonne: VBoxContainer in sous_menus.values():
		var aide := Label.new()
		aide.name = "Aide"
		aide.text = Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)
		aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aide.add_theme_font_size_override("font_size", 16)
		aide.add_theme_color_override("font_color", Color(0.93, 0.91, 0.97))
		aide.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
		aide.add_theme_constant_override("outline_size", 6)
		colonne.add_child(aide)
	_selectionner(0)
	panneau_stats.visible = false
	panneau_parametres.visible = false
	panneau_parametres.ferme.connect(_fermer_parametres)
	panneau_parametres.autre_jeu.connect(func() -> void:
		_fermer_parametres()
		_ouvrir_autre_jeu()
	)
	_construire_autre_jeu()
	_construire_boutique()
	_construire_en_ligne()
	_construire_arcade()
	_construire_survie()
	_construire_defis()
	_construire_ligues()
	_construire_inviter()
	_construire_stats()
	_construire_nouveautes()
	_styliser_titre()
	_disposer()
	get_viewport().size_changed.connect(_disposer)
	_construire_mascotte()
	# 🌐 De retour d'un match en ligne coupé : le panneau s'ouvre avec la raison
	if Partie.reseau.message != "":
		var raison: String = Partie.reseau.message
		Partie.reseau.message = ""
		_ouvrir_en_ligne.call_deferred(raison)
	elif Partie.reseau.salon_a_rouvrir:
		# 🏷️ Retour du combat d'attente (ou un joueur est arrivé pendant) : le panneau se rouvre où il faut
		Partie.reseau.salon_a_rouvrir = false
		_ouvrir_en_ligne.call_deferred()
	elif Partie.arcade_a_rouvrir:
		# 🕹️ Retour d'une Arcade (finie, perdue ou abandonnée) : le panneau Arcade et ses records
		Partie.arcade_a_rouvrir = false
		_aller_au_niveau("local", "arcade") # 🏠 (Échap fermera le panneau, puis remontera niveau par niveau)
		_ouvrir_arcade.call_deferred()
	elif Partie.survie_a_rouvrir:
		# ❤️ Retour d'une Survie (finie ou abandonnée) : le panneau Survie et ses records
		Partie.survie_a_rouvrir = false
		_aller_au_niveau("local", "survie")
		_ouvrir_survie.call_deferred()


## ⏳ Le sélecteur s'ouvre dès que les combattants préchargés sont prêts ; en attendant, une ligne
## le dit (avant, il les chargeait tous d'un coup et l'écran restait figé 2 à 4 s)
var selection_demandee := false
var etiquette_attente: Label = null


func _ouvrir_selection_locale() -> void:
	if Partie.prechargement_fini():
		get_tree().change_scene_to_packed(Partie.scene_selecteur())
		return
	selection_demandee = true
	if etiquette_attente == null:
		etiquette_attente = Label.new()
		etiquette_attente.text = "Chargement des combattants…"
		etiquette_attente.add_theme_font_size_override("font_size", 22)
		etiquette_attente.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		etiquette_attente.add_theme_constant_override("outline_size", 6)
		etiquette_attente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette_attente.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		etiquette_attente.position.y -= 70.0
		$UI.add_child(etiquette_attente)


func _process(delta: float) -> void:
	if selection_demandee and Partie.prechargement_fini():
		selection_demandee = false
		get_tree().change_scene_to_packed(Partie.scene_selecteur())
	temps += delta
	# 🏠 Le titre flotte doucement, la mascotte respire
	titre.position.y = titre_y + sin(temps * 1.6) * 5.0
	if ornement != null:
		ornement.position.y = ornement_y + sin(temps * 1.6) * 5.0
	if mascotte != null:
		mascotte.position.y = socle.position.y - 2.0 + sin(temps * 2.2) * 1.5
	for k in boutons.size():
		if k == selection and ENTREES[k][2] != "bas":
			boutons[k].pivot_offset = boutons[k].size * 0.5 # (la taille n'est connue qu'après la mise en page)
			boutons[k].scale = Vector2.ONE * (1.0 + 0.012 * sin(temps * 5.0))
	if carte_nouveautes != null and carte_nouveautes.visible:
		SCRIPT_NOUVEAUTES.animer_carte(carte_nouveautes, delta)


## 🎨 Icônes des boutons, dessinées par code dans la couleur donnée (« fond » sert aux creux)
func _dessiner_icone(c: CanvasItem, genre: String, t: float, couleur: Color, fond: Color) -> void:
	var centre := Vector2(t * 0.5, t * 0.5)
	var r := t * 0.42
	match genre:
		"local":
			# 👥 Deux joueurs côte à côte : deux têtes, deux bustes
			for sens in [-1.0, 1.0]:
				var x: float = centre.x + sens * r * 0.5
				c.draw_circle(Vector2(x, centre.y - r * 0.45), r * 0.36, couleur)
				c.draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.5, centre.y + r), Vector2(x + r * 0.5, centre.y + r), Vector2(x + r * 0.4, centre.y + r * 0.1), Vector2(x - r * 0.4, centre.y + r * 0.1)]), couleur)
		"jouer":
			# ⚔️ Deux épées croisées
			for sens in [1.0, -1.0]:
				var pied := centre + Vector2(-r * sens, r)
				var haut := centre + Vector2(r * sens, -r)
				c.draw_line(pied, haut, couleur, t * 0.13, true)
				var dir := (haut - pied).normalized()
				var garde := pied + dir * r * 0.55
				c.draw_line(garde - dir.orthogonal() * r * 0.3, garde + dir.orthogonal() * r * 0.3, couleur, t * 0.1, true)
				c.draw_circle(pied, t * 0.09, couleur)
		"arcade":
			# 🕹️ Manette d'arcade : socle, manche penché, boule, bouton
			c.draw_rect(Rect2(centre.x - r, centre.y + r * 0.25, r * 2.0, r * 0.75), couleur)
			c.draw_line(centre + Vector2(0.0, r * 0.3), centre + Vector2(r * 0.25, -r * 0.4), couleur, t * 0.11, true)
			c.draw_circle(centre + Vector2(r * 0.32, -r * 0.6), r * 0.36, couleur)
			c.draw_circle(centre + Vector2(-r * 0.55, r * 0.62), r * 0.15, fond)
		"combat_libre":
			# 🥊 Gant de boxe : le poing arrondi, le pouce sur le côté, puis la manchette
			c.draw_circle(centre + Vector2(-r * 0.42, -r * 0.42), r * 0.5, couleur)
			c.draw_circle(centre + Vector2(r * 0.12, -r * 0.42), r * 0.5, couleur)
			c.draw_rect(Rect2(centre.x - r * 0.92, centre.y - r * 0.42, r * 1.54, r * 0.72), couleur)
			c.draw_circle(centre + Vector2(r * 0.72, r * 0.0), r * 0.32, couleur)
			c.draw_rect(Rect2(centre.x - r * 0.8, centre.y + r * 0.5, r * 1.3, r * 0.48), couleur)
		"survie":
			# ❤️ Une seule vie : un cœur, traversé par un battement
			c.draw_circle(centre + Vector2(-r * 0.46, -r * 0.32), r * 0.52, couleur)
			c.draw_circle(centre + Vector2(r * 0.46, -r * 0.32), r * 0.52, couleur)
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-r * 0.95, -r * 0.1), centre + Vector2(r * 0.95, -r * 0.1), centre + Vector2(0.0, r * 1.02)]), couleur)
			c.draw_polyline(PackedVector2Array([centre + Vector2(-r * 1.0, r * 0.0), centre + Vector2(-r * 0.38, r * 0.0), centre + Vector2(-r * 0.14, -r * 0.44), centre + Vector2(r * 0.14, r * 0.42), centre + Vector2(r * 0.36, r * 0.0), centre + Vector2(r * 1.0, r * 0.0)]), fond, t * 0.075, true)
		"defis":
			# 🎯 Cible : trois anneaux, et la flèche plantée au centre
			c.draw_circle(centre, r, couleur)
			c.draw_circle(centre, r * 0.74, fond)
			c.draw_circle(centre, r * 0.5, couleur)
			c.draw_circle(centre, r * 0.22, fond)
			c.draw_line(centre, centre + Vector2(r * 0.95, -r * 0.95), fond, t * 0.16, true)
			c.draw_line(centre, centre + Vector2(r * 0.95, -r * 0.95), couleur, t * 0.08, true)
			c.draw_circle(centre + Vector2(r * 0.95, -r * 0.95), t * 0.08, couleur)
		"en_ligne":
			# 🌐 Globe : cercle, méridien, équateur
			c.draw_arc(centre, r, 0.0, TAU, 32, couleur, t * 0.09, true)
			var meridien := PackedVector2Array()
			for i in 25:
				var a := TAU * i / 24.0
				meridien.append(centre + Vector2(cos(a) * r * 0.45, sin(a) * r))
			c.draw_polyline(meridien, couleur, t * 0.07, true)
			c.draw_line(centre + Vector2(-r, 0.0), centre + Vector2(r, 0.0), couleur, t * 0.07, true)
			c.draw_arc(centre + Vector2(0.0, r * 1.1), r * 1.05, PI * 1.25, PI * 1.75, 10, couleur, t * 0.06, true)
		"boutique":
			SCRIPT_BOUTIQUE.dessiner_piece(c, centre, r * 0.95)
		"stats":
			# 📊 Trois barres
			for i in 3:
				var h: float = [0.9, 1.7, 1.25][i] * r
				c.draw_rect(Rect2(centre.x - r + i * r * 0.72, centre.y + r * 0.85 - h, r * 0.55, h), couleur)
		"parametres":
			# ⚙️ Engrenage : couronne, huit dents, trou
			c.draw_arc(centre, r * 0.62, 0.0, TAU, 32, couleur, r * 0.5, true)
			for i in 8:
				var a := TAU * i / 8.0
				c.draw_line(centre + Vector2(cos(a), sin(a)) * r * 0.6, centre + Vector2(cos(a), sin(a)) * r * 1.0, couleur, r * 0.42, false)
			c.draw_circle(centre, r * 0.3, fond)
		"tutoriel":
			# 🎓 Chapeau de diplômé : plateau en losange, calotte, pompon
			var losange := PackedVector2Array([centre + Vector2(0.0, -r * 0.9), centre + Vector2(r * 1.05, -r * 0.35), centre + Vector2(0.0, r * 0.2), centre + Vector2(-r * 1.05, -r * 0.35)])
			c.draw_colored_polygon(losange, couleur)
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-r * 0.55, -r * 0.1), centre + Vector2(r * 0.55, -r * 0.1), centre + Vector2(r * 0.45, r * 0.7), centre + Vector2(-r * 0.45, r * 0.7)]), couleur)
			c.draw_line(centre + Vector2(r * 1.05, -r * 0.35), centre + Vector2(r * 1.05, r * 0.5), couleur, t * 0.06, true)
			c.draw_circle(centre + Vector2(r * 1.05, r * 0.55), t * 0.07, couleur)
		"inviter":
			# 🤝 Un ami de plus : une tête, un buste, et un « + » à côté
			var x: float = centre.x - r * 0.38
			c.draw_circle(Vector2(x, centre.y - r * 0.42), r * 0.4, couleur)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.62, centre.y + r), Vector2(x + r * 0.62, centre.y + r), Vector2(x + r * 0.48, centre.y + r * 0.12), Vector2(x - r * 0.48, centre.y + r * 0.12)]), couleur)
			var plus := centre + Vector2(r * 0.72, -r * 0.3)
			c.draw_line(plus + Vector2(-r * 0.36, 0.0), plus + Vector2(r * 0.36, 0.0), couleur, t * 0.11)
			c.draw_line(plus + Vector2(0.0, -r * 0.36), plus + Vector2(0.0, r * 0.36), couleur, t * 0.11)


## 🏠 Les sous-menus (« Jouer », puis « Jouer en local ») : même place que la liste, un petit
## titre au-dessus de leurs boutons
func _construire_sous_menu() -> void:
	for niveau: String in NIVEAUX_SOUS:
		var colonne := VBoxContainer.new()
		colonne.name = "SousMenu" if niveau == "sous" else "SousMenuLocal"
		colonne.visible = false
		colonne.set_anchors_preset(Control.PRESET_CENTER_TOP)
		colonne.offset_top = liste.offset_top
		colonne.offset_bottom = liste.offset_top
		colonne.grow_horizontal = Control.GROW_DIRECTION_BOTH
		colonne.add_theme_constant_override("separation", 18)
		$UI.add_child(colonne)
		var entete := Label.new()
		entete.name = "Entete"
		entete.text = String(NIVEAUX_SOUS[niveau][0])
		entete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entete.add_theme_font_size_override("font_size", 22)
		entete.add_theme_color_override("font_color", ACCENT)
		entete.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
		entete.add_theme_constant_override("outline_size", 8)
		colonne.add_child(entete)
		sous_menus[niveau] = colonne
	sous_menu = sous_menus["sous"]


## 🏠 Ouvre un niveau de sous-menu ("sous" : Jouer, "local" : Jouer en local), sur son premier bouton
func _ouvrir_sous_menu(niveau := "sous") -> void:
	sous_menu_ouvert = true
	niveau_sous = niveau
	_effacer_bientot()
	_montrer_menu(true)
	_selectionner(_premier(niveau))


## 🏠 Échap : on remonte d'un seul niveau, sur le bouton par lequel on était entré
func _fermer_sous_menu() -> void:
	var dessus := String(NIVEAUX_SOUS[niveau_sous][1])
	var bouton_ouvreur := String(NIVEAUX_SOUS[niveau_sous][2])
	sous_menu_ouvert = dessus != ""
	niveau_sous = dessus if dessus != "" else "sous"
	_effacer_bientot()
	_montrer_menu(true)
	_selectionner(_indice_de(bouton_ouvreur))


## 🏠 Place le menu sur ce niveau et ce bouton, sans rien afficher de plus (retour d'une Arcade
## ou d'une Survie : le panneau se rouvre par-dessus, et Échap remonte ensuite niveau par niveau)
func _aller_au_niveau(niveau: String, action: String) -> void:
	sous_menu_ouvert = true
	niveau_sous = niveau
	selection = _indice_de(action) # (posé d'abord : pas de bruit de curseur à l'arrivée)
	_selectionner(selection)
	_montrer_menu(false) # 🖱️ (tout de suite : la souris posée sur un bouton de la liste ne doit pas le choisir)


## 🏠 Les boutons entre lesquels on navigue en ce moment : ceux du sous-menu ouvert, ou la liste,
## les cartes et les petits boutons du bas
func _indices_actifs() -> Array[int]:
	var actifs: Array[int] = []
	for k in ENTREES.size():
		var emplacement := String(ENTREES[k][2])
		if (emplacement == niveau_sous) if sous_menu_ouvert else not NIVEAUX_SOUS.has(emplacement):
			actifs.append(k)
	return actifs


## 🏠 L'indice du bouton qui fait cette action (0 si aucun)
func _indice_de(action: String) -> int:
	for k in ENTREES.size():
		if ENTREES[k][1] == action:
			return k
	return 0


func _premier(emplacement: String) -> int:
	for k in ENTREES.size():
		if ENTREES[k][2] == emplacement:
			return k
	return 0


## 🏠 Haut / Bas : le bouton suivant parmi ceux qu'on voit
func _deplacer(sens: int) -> void:
	var actifs := _indices_actifs()
	var pos := actifs.find(selection)
	_selectionner(actifs[wrapi(pos + sens, 0, actifs.size())])


## 📐 La liste des boutons est accrochée sous le titre (et plus centrée : sur une fenêtre très
## large, la zone utile est basse et la liste remontait dans le trait orné). S'il manque de la
## place en bas, la liste rétrécit pour laisser le bouton Tutoriel tranquille.
func _disposer() -> void:
	# 📐 Le trait orné et la liste se placent d'après la hauteur réelle du titre (les lettres
	# dépassent la boîte du Label en police 88), quelle que soit la police ou la fenêtre
	var bas_titre := titre.offset_top + titre.get_line_height() + 6.0
	if ornement != null:
		ornement.offset_top = bas_titre
		ornement.offset_bottom = bas_titre + 44.0
		ornement_y = bas_titre
	var vue := get_viewport().get_visible_rect().size
	var hauteur := vue.y
	if socle != null:
		socle.position = Vector2(vue.x * 0.18, vue.y * 0.72) # 🏠 la mascotte suit la fenêtre
		if mascotte != null:
			mascotte.position = socle.position
	# 📰 La carte des nouveautés ne doit pas mordre sur le titre : si la fenêtre est étroite,
	# elle rétrécit pour s'arrêter avant la première lettre
	if carte_nouveautes != null:
		var police := titre.get_theme_font("font")
		var largeur_titre := police.get_string_size(titre.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, titre.get_theme_font_size("font_size")).x
		var gauche_titre := (vue.x - largeur_titre) * 0.5
		var facteur_carte := clampf((gauche_titre - 60.0) / 270.0, 0.5, 1.0)
		carte_nouveautes.scale = Vector2(facteur_carte, facteur_carte)
		if carte_ligue != null:
			# 🏆 Pareil à droite : la carte de la ligue rétrécit vers le coin
			var facteur_ligue := clampf((gauche_titre - 44.0) / LARGEUR_CARTE_LIGUE, 0.5, 1.0)
			carte_ligue.pivot_offset = Vector2(LARGEUR_CARTE_LIGUE, 0.0)
			carte_ligue.scale = Vector2(facteur_ligue, facteur_ligue)
	var colonnes: Array = [liste]
	colonnes.append_array(sous_menus.values())
	for colonne: VBoxContainer in colonnes:
		colonne.offset_top = bas_titre + 42.0
		colonne.offset_bottom = colonne.offset_top
		var place := hauteur - colonne.offset_top - 110.0 # 📐 (110 : le bouton Tutoriel et sa marge)
		var facteur := clampf(place / maxf(colonne.size.y, 1.0), 0.6, 1.0)
		colonne.pivot_offset = Vector2(colonne.size.x * 0.5, 0.0)
		colonne.scale = Vector2(facteur, facteur)


## 🏠 Gros titre doré avec contour sombre et ombre portée, trait orné dessous, version en bas
func _styliser_titre() -> void:
	titre_y = titre.position.y
	ornement = Control.new()
	ornement.name = "Ornement"
	ornement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornement.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ornement.offset_left = -200.0
	ornement.offset_right = 200.0
	ornement.offset_top = 176.0
	ornement.offset_bottom = 220.0
	ornement.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ornement.draw.connect(func() -> void:
		var y := 12.0
		var ombre := Color(0.0, 0.0, 0.0, 0.45)
		for decal in [Vector2(0.0, 3.0), Vector2.ZERO]:
			var couleur: Color = ombre if decal != Vector2.ZERO else Color(ACCENT, 0.9)
			ornement.draw_line(Vector2(30.0, y) + decal, Vector2(370.0, y) + decal, couleur, 2.5, true)
			for x in [30.0, 370.0]:
				ornement.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 5.0) + decal, Vector2(x + 5.0, y) + decal, Vector2(x, y + 5.0) + decal, Vector2(x - 5.0, y) + decal]), couleur)
			ornement.draw_colored_polygon(PackedVector2Array([Vector2(200.0, y - 10.0) + decal, Vector2(210.0, y) + decal, Vector2(200.0, y + 10.0) + decal, Vector2(190.0, y) + decal]), couleur)
	)
	$UI.add_child(ornement)
	ornement_y = ornement.position.y
	version = Label.new()
	version.name = "Version"
	version.text = "Realms Versus  ·  version %s" % Partie.reseau.VERSION_JEU
	version.add_theme_font_size_override("font_size", 13)
	version.add_theme_color_override("font_color", Color(0.08, 0.1, 0.3, 0.65)) # 🎨 lisible sur le ciel bleu
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = 16.0
	version.offset_top = -26.0
	version.offset_bottom = -8.0
	version.offset_right = 400.0
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	$UI.add_child(version)
	titre.add_theme_font_size_override("font_size", 88)
	titre.add_theme_color_override("font_color", ACCENT)
	titre.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
	titre.add_theme_constant_override("outline_size", 16)
	titre.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	titre.add_theme_constant_override("shadow_offset_x", 0)
	titre.add_theme_constant_override("shadow_offset_y", 8)


## 🔤 « 1 partie », « 3 parties »
func _compte(n: int, mot: String) -> String:
	return "%d %s%s" % [n, mot, _pluriel(n)]


func _pluriel(n: int) -> String:
	return "s" if n > 1 else ""


## 🏠 Mascotte : le combattant de ton dernier match, au repos sur un petit socle dessiné,
## à gauche du menu
func _construire_mascotte() -> void:
	var ids := Partie.personnages_disponibles()
	if ids.is_empty():
		return
	# 🏠 Le combattant de ton dernier match (enregistré), sinon le petit dernier du jeu
	var id: String = Partie.joueur1 if ids.has(Partie.joueur1) else (Partie.NOUVEAU_PERSONNAGE if ids.has(Partie.NOUVEAU_PERSONNAGE) else ids[0])
	var instance := Partie.scene_personnage(id).instantiate()
	var original: AnimatedSprite2D = instance.get_node("Sprite")
	mascotte = original.duplicate()
	var hauteur_corps := 95.0
	var forme: CollisionShape2D = instance.get_node_or_null("Forme")
	if forme != null and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	var facteur: float = original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps)
	instance.free()
	var taille := get_viewport().get_visible_rect().size
	socle = Node2D.new()
	socle.name = "Socle"
	socle.position = Vector2(taille.x * 0.18, taille.y * 0.72)
	socle.draw.connect(func() -> void:
		socle.draw_circle(Vector2(0.0, 6.0), 70.0, Color(0.0, 0.0, 0.0, 0.25))
		var points := PackedVector2Array()
		for k in 24:
			var a := TAU * k / 24.0
			points.append(Vector2(cos(a) * 78.0, 8.0 + sin(a) * 20.0))
		socle.draw_colored_polygon(points, Color("4f9a37"))
		var corps := PackedVector2Array([Vector2(-78.0, 8.0), Vector2(78.0, 8.0), Vector2(60.0, 30.0), Vector2(20.0, 50.0), Vector2(-20.0, 48.0), Vector2(-62.0, 28.0)])
		socle.draw_colored_polygon(corps, Color("8a5a35"))
	)
	$UI.add_child(socle)
	mascotte.position = socle.position
	mascotte.scale = Vector2(1.0, 1.0) * facteur
	mascotte.play("repos") # il regarde vers les boutons, à sa droite
	$UI.add_child(mascotte)


## 🏠 Les panneaux (paramètres, boutique, stats…) remplacent le titre et les boutons ; quand
## le menu revient, c'est la liste ou le sous-menu « Jouer », selon où on en était
func _montrer_menu(visible_menu: bool) -> void:
	titre.visible = visible_menu
	if carte_nouveautes != null:
		carte_nouveautes.visible = visible_menu and not sous_menu_ouvert
	liste.visible = visible_menu and not sous_menu_ouvert
	for niveau: String in sous_menus:
		(sous_menus[niveau] as Control).visible = visible_menu and sous_menu_ouvert and niveau == niveau_sous
	if message_bientot != null:
		message_bientot.visible = visible_menu and sous_menu_ouvert
	bas.visible = visible_menu and not sous_menu_ouvert
	if mascotte != null:
		mascotte.visible = visible_menu
		socle.visible = visible_menu
	if cadre_pieces != null:
		cadre_pieces.visible = visible_menu
	if carte_ligue != null:
		carte_ligue.visible = visible_menu and not sous_menu_ouvert
	if message_podium != null:
		message_podium.visible = visible_menu
	if ornement != null:
		ornement.visible = visible_menu
		version.visible = visible_menu


## 📰 La carte « Quoi de neuf » en haut à gauche (scripts/menus/nouveautes.gd) ; elle se choisit et se
## valide comme un bouton du menu
func _carte_nouveautes(index: int) -> PanelContainer:
	carte_nouveautes = SCRIPT_NOUVEAUTES.construire_carte()
	carte_nouveautes.set_anchors_preset(Control.PRESET_TOP_LEFT)
	carte_nouveautes.offset_left = 20.0
	carte_nouveautes.offset_top = 20.0
	carte_nouveautes.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			_valider()
	)
	carte_nouveautes.mouse_entered.connect(func() -> void: _selectionner(index))
	$UI.add_child(carte_nouveautes)
	return carte_nouveautes


func _construire_nouveautes() -> void:
	panneau_nouveautes = SCRIPT_NOUVEAUTES.new()
	panneau_nouveautes.name = "QuoiDeNeuf"
	panneau_nouveautes.visible = false
	panneau_nouveautes.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_nouveautes.set_anchors_preset(Control.PRESET_CENTER)
	panneau_nouveautes.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_nouveautes.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_nouveautes)


func _ouvrir_nouveautes() -> void:
	_montrer_menu(false)
	panneau_nouveautes.ouvrir()
	nouveautes_ouvertes = true
	var ruban: Label = carte_nouveautes.get_meta("ruban")
	ruban.visible = false


func _fermer_nouveautes() -> void:
	panneau_nouveautes.visible = false
	nouveautes_ouvertes = false
	_montrer_menu(true)


## 🛒 Panneau Boutique (scripts/menus/boutique.gd), et le solde de pièces en haut à droite du menu
func _construire_boutique() -> void:
	panneau_boutique = SCRIPT_BOUTIQUE.new()
	panneau_boutique.name = "Boutique"
	panneau_boutique.visible = false
	panneau_boutique.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_boutique.set_anchors_preset(Control.PRESET_CENTER)
	panneau_boutique.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_boutique.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_boutique)
	panneau_boutique.ferme.connect(_fermer_boutique)
	# 🪙 Pièce dessinée + solde, en haut à droite
	cadre_pieces = SCRIPT_BOUTIQUE.ligne_pieces("", 22, ACCENT)
	cadre_pieces.name = "Pieces"
	cadre_pieces.alignment = BoxContainer.ALIGNMENT_END
	cadre_pieces.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cadre_pieces.offset_left = -320.0
	cadre_pieces.offset_right = -24.0
	cadre_pieces.offset_top = 18.0
	cadre_pieces.offset_bottom = 52.0
	cadre_pieces.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	compteur_pieces = cadre_pieces.get_meta("etiquette")
	compteur_pieces.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
	compteur_pieces.add_theme_constant_override("outline_size", 8)
	$UI.add_child(cadre_pieces)
	_rafraichir_pieces()


func _rafraichir_pieces() -> void:
	var n: int = Partie.pieces
	compteur_pieces.text = "%d pièce%s" % [n, "" if n == 1 else "s"]
	if carte_ligue != null:
		# 🏆 « Marée II », « 120 / 200 points » et la barre de la division en cours
		var progres: Array[int] = Partie.progres_palier()
		texte_ligue.text = "Ligue %s" % Partie.nom_ligue()
		sous_texte_ligue.text = Partie.texte_points()
		barre_ligue.color = Partie.Ligues.couleur(Partie.palier())
		barre_ligue.size.x = 150.0 * float(progres[0]) / float(maxi(progres[1], 1))
		dessin_ligue.queue_redraw()


func _ouvrir_boutique() -> void:
	_montrer_menu(false)
	panneau_boutique.ouvrir()


func _fermer_boutique() -> void:
	panneau_boutique.visible = false
	_montrer_menu(true)
	_rafraichir_pieces()


## 🕹️ Panneau Arcade (scripts/menus/arcade.gd)
func _construire_arcade() -> void:
	panneau_arcade = SCRIPT_ARCADE.new()
	panneau_arcade.name = "Arcade"
	panneau_arcade.visible = false
	panneau_arcade.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_arcade.set_anchors_preset(Control.PRESET_CENTER)
	panneau_arcade.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_arcade.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_arcade)
	panneau_arcade.ferme.connect(_fermer_arcade)


func _ouvrir_arcade() -> void:
	_montrer_menu(false)
	panneau_arcade.ouvrir()


func _fermer_arcade() -> void:
	panneau_arcade.visible = false
	_montrer_menu(true)
	_rafraichir_pieces()


## ❤️ Panneau Survie (scripts/menus/survie.gd)
func _construire_survie() -> void:
	panneau_survie = SCRIPT_SURVIE.new()
	panneau_survie.name = "Survie"
	panneau_survie.visible = false
	panneau_survie.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_survie.set_anchors_preset(Control.PRESET_CENTER)
	panneau_survie.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_survie.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_survie)
	panneau_survie.ferme.connect(_fermer_survie)


func _ouvrir_survie() -> void:
	_montrer_menu(false)
	panneau_survie.ouvrir()


func _fermer_survie() -> void:
	panneau_survie.visible = false
	_montrer_menu(true)
	_rafraichir_pieces()


## 🎖️ Défis par combattant (scripts/menus/defis_perso.gd). Si DEFIS_PRETS repasse à faux, le bouton
## dit seulement « Bientôt ».
const DEFIS_PRETS := true


func _construire_defis() -> void:
	panneau_defis = SCRIPT_DEFIS_PERSO.new()
	panneau_defis.name = "Defis"
	panneau_defis.visible = false
	panneau_defis.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_defis.set_anchors_preset(Control.PRESET_CENTER)
	panneau_defis.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_defis.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_defis)
	panneau_defis.ferme.connect(_fermer_defis)


func _ouvrir_defis() -> void:
	if not DEFIS_PRETS:
		_dire_bientot("Les défis arrivent bientôt !")
		return
	_montrer_menu(false)
	panneau_defis.ouvrir()


func _fermer_defis() -> void:
	panneau_defis.visible = false
	_montrer_menu(true)


## 🎯 Une ligne sous le sous-menu, qui s'efface toute seule
func _dire_bientot(texte: String) -> void:
	if message_bientot == null:
		message_bientot = Label.new()
		message_bientot.name = "Bientot"
		message_bientot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_bientot.add_theme_font_size_override("font_size", 22)
		message_bientot.add_theme_color_override("font_color", Color.WHITE)
		message_bientot.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
		message_bientot.add_theme_constant_override("outline_size", 8)
		message_bientot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		message_bientot.grow_horizontal = Control.GROW_DIRECTION_BOTH
		message_bientot.offset_top = -96.0
		message_bientot.offset_bottom = -64.0
		message_bientot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$UI.add_child(message_bientot)
	message_bientot.text = texte
	message_bientot.modulate.a = 1.0
	if message_bientot.has_meta("tween"):
		(message_bientot.get_meta("tween") as Tween).kill()
	var tween := create_tween()
	tween.tween_property(message_bientot, "modulate:a", 0.0, 0.5).set_delay(1.8)
	message_bientot.set_meta("tween", tween)


## 🎯 Le message ne suit pas dans un autre niveau du menu
func _effacer_bientot() -> void:
	if message_bientot == null:
		return
	if message_bientot.has_meta("tween"):
		(message_bientot.get_meta("tween") as Tween).kill()
	message_bientot.modulate.a = 0.0


## 🏆 La carte de ta ligue, sous les pièces : elle se choisit et se valide comme un bouton du menu
func _carte_ligue(index: int) -> PanelContainer:
	carte_ligue = PanelContainer.new()
	carte_ligue.name = "CarteLigue"
	carte_ligue.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	carte_ligue.custom_minimum_size = Vector2(LARGEUR_CARTE_LIGUE, 0.0)
	carte_ligue.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	carte_ligue.offset_left = -20.0 - LARGEUR_CARTE_LIGUE
	carte_ligue.offset_right = -20.0
	carte_ligue.offset_top = 60.0
	carte_ligue.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 12)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte_ligue.add_child(rangee)
	dessin_ligue = Control.new()
	dessin_ligue.custom_minimum_size = Vector2(56.0, 60.0)
	dessin_ligue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin_ligue.draw.connect(func() -> void: ECUSSON.dessiner(dessin_ligue, Vector2(28.0, 30.0), 26.0, Partie.palier()))
	rangee.add_child(dessin_ligue)
	var colonne := VBoxContainer.new()
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 2)
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rangee.add_child(colonne)
	texte_ligue = Label.new()
	texte_ligue.add_theme_font_size_override("font_size", 18)
	colonne.add_child(texte_ligue)
	var zone := Control.new()
	zone.custom_minimum_size = Vector2(150.0, 7.0)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.add_child(zone)
	var fond := ColorRect.new()
	fond.color = Color(1.0, 1.0, 1.0, 0.18)
	fond.size = Vector2(150.0, 7.0)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(fond)
	barre_ligue = ColorRect.new()
	barre_ligue.size = Vector2(0.0, 7.0)
	barre_ligue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(barre_ligue)
	sous_texte_ligue = Label.new()
	sous_texte_ligue.add_theme_font_size_override("font_size", 14)
	sous_texte_ligue.add_theme_color_override("font_color", Color(0.8, 0.8, 0.86))
	colonne.add_child(sous_texte_ligue)
	carte_ligue.set_meta("etiquette", texte_ligue)
	carte_ligue.set_meta("icone", dessin_ligue)
	carte_ligue.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			_valider()
	)
	carte_ligue.mouse_entered.connect(func() -> void: _selectionner(index))
	$UI.add_child(carte_ligue)
	return carte_ligue


## 📊 Écran des stats (scripts/menus/panneau_stats.gd) : il lit lui-même la progression à l'ouverture
func _construire_stats() -> void:
	ecran_stats = SCRIPT_STATS.new()
	ecran_stats.name = "EcranStats"
	ecran_stats.visible = false
	ecran_stats.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	ecran_stats.set_anchors_preset(Control.PRESET_CENTER)
	ecran_stats.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ecran_stats.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(ecran_stats)
	ecran_stats.ferme.connect(func() -> void:
		ecran_stats.visible = false
		_montrer_menu(true)
	)


## 🏆 Panneau des ligues (scripts/menus/panneau_ligues.gd), nourri par le classement (en_ligne/classement.gd)
func _construire_ligues() -> void:
	panneau_ligues = SCRIPT_LIGUES.new()
	panneau_ligues.name = "Ligues"
	panneau_ligues.visible = false
	panneau_ligues.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_ligues.set_anchors_preset(Control.PRESET_CENTER)
	panneau_ligues.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_ligues.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_ligues)
	panneau_ligues.ferme.connect(_fermer_ligues)
	panneau_ligues.demande_donnees.connect(func() -> void: Partie.classement.demander())
	Partie.classement.change.connect(_classement_recu)
	Partie.classement.podium.connect(_annoncer_podium)
	Partie.classement.verifier_podium()
	_annoncer_podium()


func _classement_recu() -> void:
	if panneau_ligues.visible:
		panneau_ligues.afficher(Partie.classement.donnees())


func _ouvrir_ligues() -> void:
	_montrer_menu(false)
	panneau_ligues.ouvrir()


func _fermer_ligues() -> void:
	panneau_ligues.visible = false
	_montrer_menu(true)
	_rafraichir_pieces()


## 🤝 Panneau « Inviter un ami » (scripts/menus/panneau_inviter.gd) : le lien du joueur, ses amis invités
func _construire_inviter() -> void:
	panneau_inviter = SCRIPT_INVITER.new()
	panneau_inviter.name = "Inviter"
	panneau_inviter.visible = false
	panneau_inviter.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_inviter.set_anchors_preset(Control.PRESET_CENTER)
	panneau_inviter.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_inviter.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_inviter)
	panneau_inviter.ferme.connect(_fermer_inviter)
	# 🏷️ Pas encore de pseudo : « Jouer en ligne » s'ouvre à la place, il le demande tout de suite
	panneau_inviter.demande_pseudo.connect(func() -> void:
		panneau_inviter.visible = false
		_ouvrir_en_ligne()
	)


func _ouvrir_inviter() -> void:
	_montrer_menu(false)
	panneau_inviter.ouvrir()


func _fermer_inviter() -> void:
	panneau_inviter.visible = false
	_montrer_menu(true)


## 🏆 Sur le podium de la semaine passée : une plaque tout en haut, au-dessus du titre, quelques secondes
func _annoncer_podium() -> void:
	var annonce: Dictionary = Partie.classement.annonce
	if annonce.is_empty():
		return
	Partie.classement.annonce = {}
	_rafraichir_pieces()
	message_podium = PanelContainer.new()
	message_podium.name = "Podium"
	message_podium.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	message_podium.add_theme_stylebox_override("panel", style)
	message_podium.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_podium.offset_top = 8.0
	message_podium.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var texte := Label.new()
	var place := int(annonce["place"])
	texte.text = "Bravo ! %s du classement de la semaine passée : +%d pièces" % ["1re place" if place == 1 else "%de place" % place, int(annonce["pieces"])]
	texte.add_theme_font_size_override("font_size", 18)
	texte.add_theme_color_override("font_color", ACCENT)
	message_podium.add_child(texte)
	$UI.add_child(message_podium)
	message_podium.visible = titre.visible
	Sons.jouer("valider")
	var anim := message_podium.create_tween()
	anim.tween_interval(7.0)
	anim.tween_property(message_podium, "modulate:a", 0.0, 0.6)
	anim.tween_callback(func() -> void:
		message_podium.queue_free()
		message_podium = null
	)


## 🌐 Panneau « Jouer en ligne » (en_ligne/en_ligne.gd)
func _construire_en_ligne() -> void:
	panneau_en_ligne = SCRIPT_EN_LIGNE.new()
	panneau_en_ligne.name = "EnLigne"
	panneau_en_ligne.visible = false
	panneau_en_ligne.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_en_ligne.set_anchors_preset(Control.PRESET_CENTER)
	panneau_en_ligne.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_en_ligne.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(panneau_en_ligne)
	panneau_en_ligne.ferme.connect(_fermer_en_ligne)


func _ouvrir_en_ligne(texte := "") -> void:
	_montrer_menu(false)
	panneau_en_ligne.ouvrir(texte)


func _fermer_en_ligne() -> void:
	panneau_en_ligne.visible = false
	_montrer_menu(true)


func _ouvrir_parametres() -> void:
	_montrer_menu(false)
	panneau_parametres.visible = true


func _fermer_parametres() -> void:
	panneau_parametres.visible = false
	_montrer_menu(true)


## 🏠 Panneau « Du même créateur » : l'image de l'autre jeu, cliquable, et une légende
func _construire_autre_jeu() -> void:
	panneau_autre_jeu = PanelContainer.new()
	panneau_autre_jeu.name = "AutreJeu"
	panneau_autre_jeu.visible = false
	panneau_autre_jeu.add_theme_stylebox_override("panel", panneau_stats.get_theme_stylebox("panel"))
	panneau_autre_jeu.set_anchors_preset(Control.PRESET_CENTER)
	panneau_autre_jeu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau_autre_jeu.grow_vertical = Control.GROW_DIRECTION_BOTH
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	panneau_autre_jeu.add_child(colonne)
	var entete := Label.new()
	entete.text = "Du même créateur : Cuberra Isles"
	entete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	entete.add_theme_font_size_override("font_size", 28)
	entete.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(entete)
	var image := TextureRect.new()
	image.name = "Image"
	if ResourceLoader.exists(IMAGE_AUTRE_JEU):
		image.texture = load(IMAGE_AUTRE_JEU)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var largeur := 720.0
	var rapport := 9.0 / 16.0
	if image.texture != null and image.texture.get_width() > 0:
		rapport = float(image.texture.get_height()) / float(image.texture.get_width())
	image.custom_minimum_size = Vector2(largeur, largeur * rapport)
	image.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	image.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_ouvrir_lien_autre_jeu()
	)
	colonne.add_child(image)
	var legende := Label.new()
	legende.text = Partie.aide("Clique sur l'image pour ouvrir le jeu.", "Touche l'image pour ouvrir le jeu.")
	legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legende.add_theme_font_size_override("font_size", 18)
	colonne.add_child(legende)
	var retour := Label.new()
	retour.text = Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)
	retour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retour.add_theme_font_size_override("font_size", 16)
	retour.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	colonne.add_child(retour)
	$UI.add_child(panneau_autre_jeu)


## 🌐 Ouvre la page de l'autre jeu. Dans le navigateur, window.open est souvent bloqué sur
## tablette et téléphone (le clic est traité un peu après le geste) : on va alors à la page dans
## le même onglet.
func _ouvrir_lien_autre_jeu() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (!window.open('%s', '_blank')) { window.location.href = '%s'; }" % [LIEN_AUTRE_JEU, LIEN_AUTRE_JEU])
	else:
		OS.shell_open(LIEN_AUTRE_JEU)


func _ouvrir_autre_jeu() -> void:
	_montrer_menu(false)
	panneau_autre_jeu.visible = true
	autre_jeu_ouvert = true


func _fermer_autre_jeu() -> void:
	panneau_autre_jeu.visible = false
	autre_jeu_ouvert = false
	_montrer_menu(true)


func _bouton(texte: String, index: int, parent: Node, emplacement: String) -> PanelContainer:
	var bouton := PanelContainer.new()
	# 🎨 Une icône dessinée par code à gauche du texte (épées, globe, pièce, barres, engrenage…)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", int(TAILLES[emplacement][0] * 0.4))
	rangee.custom_minimum_size = Vector2(TAILLES[emplacement][1], 0.0)
	bouton.add_child(rangee)
	var taille_icone: float = TAILLES[emplacement][0] * 1.05
	var icone := Control.new()
	icone.custom_minimum_size = Vector2(taille_icone, taille_icone)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.set_meta("genre", ENTREES[index][1])
	icone.set_meta("actif", false)
	icone.draw.connect(func() -> void:
		var actif: bool = icone.get_meta("actif")
		_dessiner_icone(icone, String(icone.get_meta("genre")), taille_icone, Color(0.1, 0.08, 0.14) if actif else ACCENT, ACCENT if actif else Color(0.06, 0.04, 0.12))
	)
	rangee.add_child(icone)
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", TAILLES[emplacement][0])
	rangee.add_child(etiquette)
	bouton.set_meta("etiquette", etiquette)
	bouton.set_meta("icone", icone)
	if ENTREES[index][1] == "inviter":
		# 🪙 Ce qu'on y gagne, dit dès le menu : « +20 » et une pièce
		var prime: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("+%d" % Partie.PIECES_PARRAINAGE, 18, ACCENT)
		prime.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var piece: Control = prime.get_meta("icone")
		piece.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(prime)
		bouton.set_meta("prime", prime.get_meta("etiquette"))
	bouton.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			_valider()
	)
	bouton.mouse_entered.connect(func() -> void:
		if _indices_actifs().has(index): # 🖱️ (jamais un bouton d'un autre niveau du menu)
			_selectionner(index) # 🏠 survol = sélection
	)
	parent.add_child(bouton)
	return bouton


func _selectionner(index: int) -> void:
	if wrapi(index, 0, boutons.size()) != selection:
		Sons.jouer("curseur")
	selection = wrapi(index, 0, boutons.size())
	for k in boutons.size():
		var actif := k == selection
		var style := StyleBoxFlat.new()
		# 🏠 Plaque sombre avec une barre dorée à gauche ; la plaque choisie devient dorée avec un halo
		style.bg_color = ACCENT if actif else Color(0.06, 0.04, 0.12, 0.8)
		style.border_color = Color.WHITE if actif else ACCENT
		style.border_width_left = 10 if ENTREES[k][2] != "bas" else 4
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.set_corner_radius_all(16)
		style.set_content_margin_all(12.0)
		if ENTREES[k][2] == "carte":
			# 📰 La carte des nouveautés garde son fond sombre (son dessin et son texte restent lisibles) :
			# choisie, son cadre devient blanc et brille
			style.bg_color = Color(0.06, 0.04, 0.12, 0.9)
			style.set_border_width_all(3)
		style.shadow_color = Color(ACCENT, 0.5) if actif else Color(0.0, 0.0, 0.0, 0.4)
		style.shadow_size = 16 if actif else 6
		style.shadow_offset = Vector2(0.0, 4.0)
		boutons[k].add_theme_stylebox_override("panel", style)
		boutons[k].pivot_offset = boutons[k].size * 0.5
		if not actif:
			boutons[k].scale = Vector2.ONE
		var etiquette: Label = boutons[k].get_meta("etiquette")
		etiquette.add_theme_color_override("font_color", Color(0.1, 0.08, 0.14) if actif and ENTREES[k][2] != "carte" else Color.WHITE)
		if boutons[k].has_meta("prime"):
			var prime: Label = boutons[k].get_meta("prime")
			prime.add_theme_color_override("font_color", Color(0.1, 0.08, 0.14) if actif else ACCENT)
		var icone: Control = boutons[k].get_meta("icone")
		icone.set_meta("actif", actif)
		icone.queue_redraw()


## 📱 Quelque chose peut se fermer (un panneau, les stats, l'autre jeu) : sinon le bouton Retour
## des commandes tactiles n'a rien à faire sur le menu principal, et il est caché
func retour_possible() -> bool:
	return panneau_parametres.visible or (panneau_boutique != null and panneau_boutique.visible) or (panneau_en_ligne != null and panneau_en_ligne.visible) or (panneau_arcade != null and panneau_arcade.visible) or (panneau_survie != null and panneau_survie.visible) or (panneau_defis != null and panneau_defis.visible) or (panneau_ligues != null and panneau_ligues.visible) or (panneau_inviter != null and panneau_inviter.visible) or (ecran_stats != null and ecran_stats.visible) or autre_jeu_ouvert or sous_menu_ouvert or nouveautes_ouvertes


func _unhandled_input(event: InputEvent) -> void:
	if panneau_parametres.visible or (panneau_boutique != null and panneau_boutique.visible) or (panneau_en_ligne != null and panneau_en_ligne.visible) or (panneau_arcade != null and panneau_arcade.visible) or (panneau_survie != null and panneau_survie.visible) or (panneau_defis != null and panneau_defis.visible) or (panneau_ligues != null and panneau_ligues.visible) or (panneau_inviter != null and panneau_inviter.visible) or (ecran_stats != null and ecran_stats.visible):
		return # ⚙️ c'est le panneau ouvert (paramètres, boutique, en ligne, arcade) qui écoute
	if autre_jeu_ouvert:
		if Partie.action_pressee(event, "ui_cancel"):
			Sons.jouer("retour")
			_fermer_autre_jeu()
		elif Partie.action_pressee(event, "ui_accept"):
			_ouvrir_lien_autre_jeu()
		return
	if nouveautes_ouvertes:
		if Partie.action_pressee(event, "ui_cancel") or Partie.action_pressee(event, "ui_accept"):
			Sons.jouer("retour")
			_fermer_nouveautes()
		return
	if Partie.action_pressee(event, "ui_down"):
		_deplacer(1)
	elif Partie.action_pressee(event, "ui_up"):
		_deplacer(-1)
	elif Partie.action_pressee(event, "ui_accept"):
		_valider()
	elif Partie.action_pressee(event, "ui_cancel") and sous_menu_ouvert:
		Sons.jouer("retour")
		_fermer_sous_menu()


func _valider() -> void:
	Sons.jouer("valider")
	match ENTREES[selection][1]:
		"jouer":
			_ouvrir_sous_menu("sous")
		"local":
			_ouvrir_sous_menu("local")
		"combat_libre":
			_ouvrir_selection_locale()
		"arcade":
			_ouvrir_arcade()
		"survie":
			_ouvrir_survie()
		"defis":
			_ouvrir_defis()
		"stats":
			_montrer_menu(false)
			ecran_stats.ouvrir()
		"parametres":
			_ouvrir_parametres()
		"nouveautes":
			_ouvrir_nouveautes()
		"ligues":
			_ouvrir_ligues()
		"inviter":
			_ouvrir_inviter()
		"boutique":
			_ouvrir_boutique()
		"en_ligne":
			_ouvrir_en_ligne()
		"tutoriel":
			Partie.lancer(SCENE_TUTORIEL)
