extends Node
## 🏠 Menu principal : Jouer en local, Stats (victoires et défaites), Paramètres
## (voir scripts/parametres.gd), tout en bas le Tutoriel pour le refaire, et en bas à
## droite « Du même créateur » : l'image de Cuberra Isles, qui ouvre sa page quand on
## clique dessus.
## Haut / Bas pour choisir, Entrée pour valider, ou clic.
## Au tout premier lancement, le tutoriel démarre à la place du menu.

const SCENE_SELECTION := "res://scenes/menu.tscn"
const SCENE_TUTORIEL := "res://scenes/tutoriel.tscn"
const ACCENT := Color("f2c14e")
## 🏠 Le jeu d'où viennent les combattants, et son image dans le dossier autre_jeu
const LIEN_AUTRE_JEU := "https://maher-mme.github.io/cuberra-isles/"
const IMAGE_AUTRE_JEU := "res://interface/cuberra_isles.png"
## 🏠 [texte, action, emplacement] dans l'ordre de navigation :
## liste (au milieu), bas (bouton du bas) ou coin (petit bouton en bas à droite)
const ENTREES := [
	["Jouer en local", "jouer", "liste"],
	["Arcade", "arcade", "liste"],
	["Jouer en ligne", "en_ligne", "liste"],
	["Boutique", "boutique", "droite"],
	["Stats", "stats", "droite"],
	["Paramètres", "parametres", "liste"],
	["Tutoriel", "tutoriel", "bas"],
	["Signaler un problème", "signaler", "coin"],
	["Du même créateur", "autre_jeu", "coin"],
]
const SCRIPT_BOUTIQUE := preload("res://scripts/boutique.gd")
const SCRIPT_EN_LIGNE := preload("res://en_ligne/en_ligne.gd")
const SCRIPT_ARCADE := preload("res://scripts/arcade.gd")
## 🏠 Taille de police et largeur des boutons selon l'emplacement (droite : au bord droit,
## à mi-hauteur, pour laisser la colonne de droite à ce qui viendra)
const TAILLES := {"liste": [34, 380.0], "bas": [22, 220.0], "coin": [16, 190.0], "droite": [26, 200.0]}
## 🏠 Navigation au clavier, dans le sens de l'écran : Haut / Bas dans la colonne du milieu
## (Jouer, Arcade, En ligne, Paramètres, Tutoriel), Droite vers Boutique / Stats, Bas depuis
## Stats vers « Signaler un problème » puis « Du même créateur », Gauche pour revenir ;
## indices dans ENTREES (0 jouer, 1 arcade, 2 en ligne, 3 boutique, 4 stats, 5 paramètres,
## 6 tutoriel, 7 signaler, 8 autre jeu)
const VOISINS := {
	0: {"haut": 6, "bas": 1, "gauche": 3, "droite": 3},
	1: {"haut": 0, "bas": 2, "gauche": 3, "droite": 3},
	2: {"haut": 1, "bas": 5, "gauche": 4, "droite": 4},
	5: {"haut": 2, "bas": 6, "gauche": 4, "droite": 4},
	6: {"haut": 5, "bas": 0, "gauche": 7, "droite": 7},
	3: {"haut": 8, "bas": 4, "gauche": 0, "droite": 0},
	4: {"haut": 3, "bas": 7, "gauche": 2, "droite": 2},
	7: {"haut": 4, "bas": 8, "gauche": 6, "droite": 6},
	8: {"haut": 7, "bas": 3, "gauche": 6, "droite": 6},
}

@onready var titre: Label = $UI/Titre
@onready var liste: VBoxContainer = $UI/Liste
@onready var bas: Control = $UI/Bas
@onready var coin: Control = $UI/Coin
@onready var panneau_stats: PanelContainer = $UI/Stats
@onready var texte_stats: Label = $UI/Stats/Colonne/Texte
@onready var panneau_parametres: PanelContainer = $UI/Parametres

var boutons: Array = []
var selection := 0
var stats_ouvertes := false
var panneau_autre_jeu: PanelContainer = null
var autre_jeu_ouvert := false
var temps := 0.0
var mascotte: AnimatedSprite2D = null ## 🏠 le dernier combattant ajouté, qui attend à gauche du menu
var socle: Node2D = null
var titre_y := 0.0
var droite: VBoxContainer = null ## 🏠 boutons du bord droit (Boutique, Stats)
var ornement: Control = null ## 🎨 trait orné sous le titre, qui flotte avec lui
var ornement_y := 0.0
var version: Label = null ## 🎨 petite ligne en bas à gauche
var panneau_boutique: PanelContainer = null ## 🛒 voir scripts/boutique.gd
var panneau_en_ligne: PanelContainer = null ## 🌐 voir en_ligne/en_ligne.gd
var panneau_arcade: PanelContainer = null ## 🕹️ voir scripts/arcade.gd
var cadre_niveau: VBoxContainer = null ## 🏅 niveau, titre et barre d'XP sous les pièces
var texte_niveau: Label = null
var barre_xp: ColorRect = null
var compteur_pieces: Label = null ## 🪙 solde affiché en haut à droite
var cadre_pieces: HBoxContainer = null ## 🪙 la pièce dessinée + le solde
var panneau_mise_a_jour: PanelContainer = null ## 🔄 voir scripts/mise_a_jour.gd
const SCRIPT_MISE_A_JOUR := preload("res://scripts/mise_a_jour.gd")


func _ready() -> void:
	if not Partie.tutoriel_fait:
		# 🏠 Tout premier lancement : le tutoriel d'abord, une seule fois
		Partie.lancer.call_deferred(SCENE_TUTORIEL)
		return
	Partie.jouer_musique_menu() # 🎵 musique/menu.mp3, commune au menu principal et à la sélection
	droite = VBoxContainer.new()
	droite.name = "Droite"
	droite.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	droite.offset_left = -260.0
	droite.offset_right = -30.0
	droite.offset_top = -30.0
	droite.offset_bottom = 30.0
	droite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	droite.grow_vertical = Control.GROW_DIRECTION_BOTH
	$UI.add_child(droite)
	var parents := {"liste": liste, "bas": bas, "coin": coin, "droite": droite}
	coin.grow_vertical = Control.GROW_DIRECTION_BEGIN # 📣 deux boutons dans le coin : la pile monte
	for i in ENTREES.size():
		boutons.append(_bouton(ENTREES[i][0], i, parents[ENTREES[i][2]], ENTREES[i][2]))
	_selectionner(0)
	panneau_stats.visible = false
	panneau_parametres.visible = false
	panneau_parametres.ferme.connect(_fermer_parametres)
	_construire_autre_jeu()
	_construire_boutique()
	_construire_en_ligne()
	_construire_arcade()
	# 🔄 Version Windows : un petit panneau en bas à droite si une nouvelle Release existe
	panneau_mise_a_jour = SCRIPT_MISE_A_JOUR.new()
	panneau_mise_a_jour.name = "MiseAJour"
	$UI.add_child(panneau_mise_a_jour)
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
		_ouvrir_arcade.call_deferred()


func _process(delta: float) -> void:
	temps += delta
	# 🏠 Le titre flotte doucement, la mascotte respire
	titre.position.y = titre_y + sin(temps * 1.6) * 5.0
	if ornement != null:
		ornement.position.y = ornement_y + sin(temps * 1.6) * 5.0
	if mascotte != null:
		mascotte.position.y = socle.position.y - 2.0 + sin(temps * 2.2) * 1.5
	for k in boutons.size():
		if k == selection and ENTREES[k][2] == "liste":
			boutons[k].pivot_offset = boutons[k].size * 0.5 # (la taille n'est connue qu'après la mise en page)
			boutons[k].scale = Vector2.ONE * (1.0 + 0.012 * sin(temps * 5.0))


## 🎨 Icônes des boutons, dessinées par code dans la couleur donnée (« fond » sert aux creux)
func _dessiner_icone(c: CanvasItem, genre: String, t: float, couleur: Color, fond: Color) -> void:
	var centre := Vector2(t * 0.5, t * 0.5)
	var r := t * 0.42
	match genre:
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
		"autre_jeu":
			# ⭐ Étoile
			var etoile := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				etoile.append(centre + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
			c.draw_colored_polygon(etoile, couleur)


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
	liste.offset_top = bas_titre + 42.0
	liste.offset_bottom = liste.offset_top
	var hauteur := get_viewport().get_visible_rect().size.y
	var place := hauteur - liste.offset_top - 110.0 # 📐 (110 : le bouton Tutoriel et sa marge)
	var facteur := clampf(place / maxf(liste.size.y, 1.0), 0.6, 1.0)
	liste.pivot_offset = Vector2(liste.size.x * 0.5, 0.0)
	liste.scale = Vector2(facteur, facteur)


## 📐 Le texte des stats grandit avec le nombre de combattants joués : la police descend
## jusqu'à ce que la ligne la plus longue et toutes les lignes tiennent dans la fenêtre
func _ajuster_police_stats() -> void:
	var lignes := texte_stats.text.split("\n")
	var police := texte_stats.get_theme_font("font")
	var vue := get_viewport().get_visible_rect().size
	var taille := 24
	while taille > 13:
		var largeur := 0.0
		for l in lignes:
			largeur = maxf(largeur, police.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, taille).x)
		var hauteur := float(lignes.size()) * police.get_height(taille) * 1.15 + 140.0
		if largeur <= vue.x - 120.0 and hauteur <= vue.y - 40.0:
			break
		taille -= 1
	texte_stats.add_theme_font_size_override("font_size", taille)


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


## 🏠 Les panneaux (paramètres, autre jeu) remplacent le titre et les boutons
func _montrer_menu(visible_menu: bool) -> void:
	titre.visible = visible_menu
	liste.visible = visible_menu
	bas.visible = visible_menu
	coin.visible = visible_menu
	if droite != null:
		droite.visible = visible_menu
	if mascotte != null:
		mascotte.visible = visible_menu
		socle.visible = visible_menu
	if cadre_pieces != null:
		cadre_pieces.visible = visible_menu
	if cadre_niveau != null:
		cadre_niveau.visible = visible_menu
	if ornement != null:
		ornement.visible = visible_menu
		version.visible = visible_menu


## 🛒 Panneau Boutique (scripts/boutique.gd), et le solde de pièces en haut à droite du menu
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
	# 🏅 Niveau et titre sous les pièces, avec une petite barre d'XP
	cadre_niveau = VBoxContainer.new()
	cadre_niveau.name = "Niveau"
	cadre_niveau.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cadre_niveau.offset_left = -360.0
	cadre_niveau.offset_right = -24.0
	cadre_niveau.offset_top = 54.0
	cadre_niveau.offset_bottom = 90.0
	cadre_niveau.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cadre_niveau.add_theme_constant_override("separation", 3)
	texte_niveau = Label.new()
	texte_niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texte_niveau.add_theme_font_size_override("font_size", 17)
	texte_niveau.add_theme_color_override("font_color", Color(0.93, 0.91, 0.97))
	texte_niveau.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
	texte_niveau.add_theme_constant_override("outline_size", 6)
	cadre_niveau.add_child(texte_niveau)
	var porte := HBoxContainer.new()
	porte.alignment = BoxContainer.ALIGNMENT_END
	var zone := Control.new()
	zone.custom_minimum_size = Vector2(160.0, 6.0)
	var fond_xp := ColorRect.new()
	fond_xp.color = Color(1.0, 1.0, 1.0, 0.18)
	fond_xp.size = Vector2(160.0, 6.0)
	zone.add_child(fond_xp)
	barre_xp = ColorRect.new()
	barre_xp.color = ACCENT
	barre_xp.size = Vector2(0.0, 6.0)
	zone.add_child(barre_xp)
	porte.add_child(zone)
	cadre_niveau.add_child(porte)
	$UI.add_child(cadre_niveau)
	_rafraichir_pieces()


func _rafraichir_pieces() -> void:
	var n: int = Partie.pieces
	compteur_pieces.text = "%d pièce%s" % [n, "" if n == 1 else "s"]
	if texte_niveau != null:
		# 🏅 « Niveau 3  ·  Bagarreur  ·  2 étoiles » et la barre d'XP du niveau en cours
		var progres: Array[int] = Partie.progres_niveau()
		var etoiles := ""
		if Partie.etoiles > 0:
			etoiles = "  ·  %d étoile%s" % [Partie.etoiles, "" if Partie.etoiles == 1 else "s"]
		texte_niveau.text = "Niveau %d  ·  %s%s" % [Partie.niveau(), Partie.titre(), etoiles]
		barre_xp.size.x = 160.0 * float(progres[0]) / float(maxi(progres[1], 1))


func _ouvrir_boutique() -> void:
	_montrer_menu(false)
	panneau_boutique.ouvrir()


func _fermer_boutique() -> void:
	panneau_boutique.visible = false
	_montrer_menu(true)
	_rafraichir_pieces()


## 🕹️ Panneau Arcade (scripts/arcade.gd)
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
	bouton.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			_valider()
	)
	bouton.mouse_entered.connect(func() -> void: _selectionner(index)) # 🏠 survol = sélection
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
		style.border_width_left = 10 if ENTREES[k][2] == "liste" else 4
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.set_corner_radius_all(16)
		style.set_content_margin_all(12.0)
		style.shadow_color = Color(ACCENT, 0.5) if actif else Color(0.0, 0.0, 0.0, 0.4)
		style.shadow_size = 16 if actif else 6
		style.shadow_offset = Vector2(0.0, 4.0)
		boutons[k].add_theme_stylebox_override("panel", style)
		boutons[k].pivot_offset = boutons[k].size * 0.5
		if not actif:
			boutons[k].scale = Vector2.ONE
		var etiquette: Label = boutons[k].get_meta("etiquette")
		etiquette.add_theme_color_override("font_color", Color(0.1, 0.08, 0.14) if actif else Color.WHITE)
		var icone: Control = boutons[k].get_meta("icone")
		icone.set_meta("actif", actif)
		icone.queue_redraw()


## 📱 Quelque chose peut se fermer (un panneau, les stats, l'autre jeu) : sinon le bouton Retour
## des commandes tactiles n'a rien à faire sur le menu principal, et il est caché
func retour_possible() -> bool:
	return panneau_parametres.visible or (panneau_boutique != null and panneau_boutique.visible) or (panneau_en_ligne != null and panneau_en_ligne.visible) or (panneau_arcade != null and panneau_arcade.visible) or autre_jeu_ouvert or stats_ouvertes


func _unhandled_input(event: InputEvent) -> void:
	if panneau_parametres.visible or (panneau_boutique != null and panneau_boutique.visible) or (panneau_en_ligne != null and panneau_en_ligne.visible) or (panneau_arcade != null and panneau_arcade.visible):
		return # ⚙️ c'est le panneau ouvert (paramètres, boutique, en ligne, arcade) qui écoute
	if autre_jeu_ouvert:
		if Partie.action_pressee(event, "ui_cancel"):
			Sons.jouer("retour")
			_fermer_autre_jeu()
		elif Partie.action_pressee(event, "ui_accept"):
			_ouvrir_lien_autre_jeu()
		return
	if stats_ouvertes:
		if Partie.action_pressee(event, "ui_cancel") or Partie.action_pressee(event, "ui_accept"):
			Sons.jouer("retour")
			stats_ouvertes = false
			panneau_stats.visible = false
			_montrer_menu(true)
		return
	var voisins: Dictionary = VOISINS.get(selection, {})
	if Partie.action_pressee(event, "ui_down"):
		_selectionner(int(voisins.get("bas", selection + 1)))
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(int(voisins.get("haut", selection - 1)))
	elif Partie.action_pressee(event, "ui_right"):
		_selectionner(int(voisins.get("droite", selection)))
	elif Partie.action_pressee(event, "ui_left"):
		_selectionner(int(voisins.get("gauche", selection)))
	elif Partie.action_pressee(event, "ui_accept"):
		_valider()


func _valider() -> void:
	Sons.jouer("valider")
	match ENTREES[selection][1]:
		"jouer":
			get_tree().change_scene_to_file(SCENE_SELECTION)
		"arcade":
			_ouvrir_arcade()
		"stats":
			var parties := Partie.victoires + Partie.defaites
			var taux := int(round(100.0 * Partie.victoires / parties)) if parties > 0 else 0
			# 🏅 D'abord la progression : niveau, titre, XP, étoiles de la semaine, Arcade
			var progres: Array[int] = Partie.progres_niveau()
			texte_stats.text = "Niveau %d  ·  %s        (%d / %d XP vers le niveau %d)" % [Partie.niveau(), Partie.titre(), progres[0], progres[1], Partie.niveau() + 1]
			texte_stats.text += "\nÉtoiles de la semaine : %d        Arcades terminées : %d" % [Partie.etoiles, Partie.arcade_finies]
			if not Partie.arcade_records.is_empty():
				texte_stats.text += "        Meilleur temps : %s" % Partie.temps_texte(float(Partie.arcade_records[0]["temps"]))
			texte_stats.text += "\n\nVictoires : %d\nDéfaites : %d\nParties jouées : %d\nTaux de victoire : %d %%" % [Partie.victoires, Partie.defaites, parties, taux]
			# 📊 Le bilan de chaque combattant que tu as joué, les plus joués d'abord
			var ids: Array = Partie.stats_persos.keys()
			ids.sort_custom(func(a: String, b: String) -> bool: return int(Partie.stats_persos[a]["parties"]) > int(Partie.stats_persos[b]["parties"]))
			texte_stats.text += "\n\nPar combattant :" if not ids.is_empty() else "\n\nPar combattant : joue un match !"
			for id in ids:
				var s: Dictionary = Partie.stats_persos[id]
				# 🏅 Le rang gagné avec lui, ou ce qu'il manque pour le premier
				var mention := "  ·  rang : " + Partie.rang_texte(String(id))
				texte_stats.text += "\n%s : %d parties, %d victoires, %d KO donnés, %d reçus%s" % [Partie.nom_affiche(String(id)), int(s.get("parties", 0)), int(s.get("victoires", 0)), int(s.get("ko_donnes", 0)), int(s.get("ko_recus", 0)), mention]
			_ajuster_police_stats()
			_montrer_menu(false)
			panneau_stats.visible = true
			stats_ouvertes = true
		"parametres":
			_ouvrir_parametres()
		"signaler":
			_ouvrir_parametres()
			panneau_parametres._montrer_page("signaler") # 📣 directement sur la page du signalement
		"boutique":
			_ouvrir_boutique()
		"en_ligne":
			_ouvrir_en_ligne()
		"autre_jeu":
			_ouvrir_autre_jeu()
		"tutoriel":
			Partie.lancer(SCENE_TUTORIEL)
