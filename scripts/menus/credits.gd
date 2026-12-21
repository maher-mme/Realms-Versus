extends VBoxContainer
## 🎬 Page « Crédits » des Paramètres : qui a fait quoi, à la façon d'un générique (le rôle à
## gauche, le nom à droite), puis les licences des outils embarqués, repliées derrière des
## lignes qui se déplient (une seule ouverte à la fois).
## Le panneau Paramètres ajoute ce bloc dans son contenu, lui donne son ScrollContainer
## (defilement), appelle ouvrir() quand la page s'affiche et touche(event) pour le clavier
## et la manette. À la souris et au doigt, la page se débrouille seule.
## 📄 Les textes de licence sont énormes (surtout les composants de Godot) : ils ne sont préparés
## qu'au dépliage, paragraphe par paragraphe, quelques millisecondes par image, pour ne pas figer
## le jeu ; et seuls les paragraphes à l'écran sont dessinés (des centaines d'étiquettes dans
## la page faisaient saccader le jeu à chaque ajout).

const ACCENT := Color("f2c14e")
const GRIS := Color(0.8, 0.8, 0.86)
const ENCRE_LICENCE := Color(0.86, 0.87, 0.92)
const TEXTES := preload("res://scripts/coeur/textes_licences.gd")
const LARGEUR := 600.0
const MARGE_GAUCHE := 6
const LARGEUR_ROLE := 212.0
const ECART_COLONNES := 18
const PAS_DEFILEMENT := 110 ## ⌨️ pixels par appui sur Haut / Bas
const TAILLE_LICENCE := 16
const LARGEUR_LICENCE := 566.0 ## 📄 largeur du texte dans son cadre
const ECART_PARAGRAPHES := 14.0
const INTERLIGNE := 3.0
const TEMPS_PAR_IMAGE := 5000 ## 📄 microsecondes de préparation de texte par image, pas plus
const GLISSEMENT_MAX := 14.0 ## 📱 au-delà, le doigt faisait défiler : ce n'est pas un appui

## 🎵 Les musiques : [où on l'entend, auteur, titre]. Auteur pas encore noté : laisser "" (la
## page écrit « Pixabay »). Titre inconnu : laisser "". Pour compléter, il suffit d'écrire ici.
const MUSIQUES := [
	["Menu", "roalteck", ""],
	["Terrain de base", "Osynthw", ""],
	["Arbre Monde", "Lux-aeterna", ""],
	["L'île inondée", "GeoffHarvey", "Wonders of the Ocean"],
	["Désert", "hitslab", ""],
	["L'île rougeante", "TheMountain", "Autumn"],
	["Neige", "marlowemusic", "Snowfall"],
	["Château noir", "", ""],
	["Grotte", "", ""],
	["Le Cœur de silicium", "roalteck", "Éclat Électrique"],
	["Jardin des cerisiers", "roalteck", "Kyoto"],
]
## 🔗 Auteurs dont le nom ouvre une page quand on clique dessus (crédits et « Quoi de neuf »)
const LIENS_AUTEURS := {"roalteck": "https://scratch.mit.edu/users/roalteck", "Obstinate": "https://scratch.mit.edu/users/-Obstinate-"}
const NOTE_MUSIQUES := "Les musiques des terrains viennent de Pixabay (licence de contenu Pixabay), sauf celles de roalteck (Le Cœur de silicium et le Jardin des cerisiers)."

## 📄 Les lignes dépliables : nom, précision, d'où vient le texte, et s'il faut recoller ses
## lignes coupées à 80 colonnes (sinon elles se recoupent n'importe où dans 600 px)
const LICENCES := [
	{"nom": "Godot Engine", "detail": "licence MIT", "source": "godot", "recoller": true},
	{"nom": "Composants inclus dans Godot", "detail": "auteurs", "source": "composants", "recoller": false},
	{"nom": "Composants inclus dans Godot", "detail": "licences", "source": "licences_composants", "recoller": true},
	{"nom": "webrtc-native et ses bibliothèques", "detail": "", "source": "webrtc", "recoller": true},
	{"nom": "DejaVu Sans", "detail": "police", "source": "dejavu", "recoller": true},
]

var defilement: ScrollContainer ## ⚙️ donné par le panneau (sinon trouvé parmi les parents)
var selection := -1 ## ligne dépliable choisie au clavier (-1 : aucune)
var ouverte := -1 ## ligne dépliée (-1 : aucune)
var lignes: Array[Dictionary] = [] ## {cadre, nom, detail, etat, chevron, corps, zone}
var survol := -1
var colonne: VBoxContainer ## 🎬 toute la page, large de 600 px
var appui_en := Vector2.INF ## 📱 où le bouton (ou le doigt) s'est posé
# 📄 Le texte de la ligne dépliée : ses paragraphes bruts, puis mis en forme au fil des images
var paragraphes: PackedStringArray = []
var prochain := 0
var recoller_en_cours := false
var blocs: Array[TextParagraph] = [] ## paragraphes prêts à dessiner
var hauts: PackedFloat32Array = [] ## où commence chacun, dans la zone de texte
var hauteur_texte := 0.0


func _ready() -> void:
	set_process(false)
	_construire()
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_tout_replier() # 📄 page quittée : les milliers de lignes de licence sont libérées
	)
	if defilement == null:
		var parent := get_parent()
		while parent != null and not parent is ScrollContainer:
			parent = parent.get_parent()
		defilement = parent as ScrollContainer
	if defilement != null:
		# 📄 Le texte déplié ne dessine que ce qui est à l'écran : à redessiner quand ça défile
		defilement.get_v_scroll_bar().value_changed.connect(func(_valeur: float) -> void:
			if ouverte >= 0:
				var zone: Control = lignes[ouverte]["zone"]
				zone.queue_redraw()
		)


# 🎬 --- Ce que le panneau appelle --------------------------------------------------------

## 🎬 À l'ouverture de la page : tout replié, rien de choisi, retour en haut
func ouvrir() -> void:
	_tout_replier()
	_selectionner(-1)
	if defilement != null:
		defilement.scroll_vertical = 0


## ⌨️ Clavier et manette. Haut / Bas : passe à la ligne dépliable voisine si elle est à l'écran,
## sinon fait défiler. Entrée : déplie ou replie la ligne choisie. Rend vrai si l'événement a servi.
func touche(event: InputEvent) -> bool:
	if not is_visible_in_tree():
		return false
	for sens: int in [1, -1]:
		var action := "ui_down" if sens > 0 else "ui_up"
		if Partie.action_pressee(event, action):
			_avancer(sens)
			return true
		# ⌨️ Touche tenue : on continue de défiler (les textes de licence sont très longs)
		if event.is_echo() and event.is_action_pressed(action, true):
			_defiler(sens * PAS_DEFILEMENT)
			return true
	if Partie.action_pressee(event, "ui_accept") and selection >= 0:
		_basculer(selection)
		return true
	return false


## ⌨️ L'aide à écrire en bas du panneau
static func texte_aide() -> String:
	return Partie.aide("Haut / Bas : parcourir  ·  Entrée : déplier une licence  ·  Échap : retour", "Touche une licence pour la lire  ·  " + Partie.AIDE_RETOUR_TACTILE)


# 🎬 --- Construction ---------------------------------------------------------------------

func _construire() -> void:
	# 🎬 Tout tient dans une colonne de 600 px, à 6 px du bord gauche : elle s'arrête ainsi
	# avant la barre de défilement, même la large (26 px) des écrans tactiles
	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", MARGE_GAUCHE)
	marge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marge)
	colonne = VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(LARGEUR, 0.0)
	colonne.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	colonne.add_theme_constant_override("separation", 6)
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marge.add_child(colonne)
	# 🎬 L'ouverture du générique : le nom du créateur, en grand
	var ouverture := VBoxContainer.new()
	ouverture.add_theme_constant_override("separation", 0)
	ouverture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.add_child(ouverture)
	ouverture.add_child(_espace(6.0))
	ouverture.add_child(_texte("Création, idées, code et réglages", 16, GRIS, HORIZONTAL_ALIGNMENT_CENTER))
	var createur := _lien("Obstinate", 40)
	createur.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ouverture.add_child(createur)
	ouverture.add_child(_texte("avec l'aide de Claude (Anthropic)", 18, GRIS, HORIZONTAL_ALIGNMENT_CENTER))

	colonne.add_child(_rubrique("Images"))
	colonne.add_child(_paire("Combattants en dessin animé et planches", "Générés avec ChatGPT, puis découpés et animés pour le jeu"))
	colonne.add_child(_paire("Personnages carrés", "Venus de Cuberra Isles, l'autre jeu d'Obstinate"))
	colonne.add_child(_paire("Terrains", "Dessinés par le code"))
	colonne.add_child(_paire("Fond du « Cœur de silicium »", "Généré avec Recraft"))

	colonne.add_child(_rubrique("Musiques"))
	for m: Array in MUSIQUES:
		var auteur := String(m[1])
		var titre := String(m[2])
		colonne.add_child(_paire(String(m[0]), auteur if auteur != "" else "Pixabay", "« %s »" % titre if titre != "" else ""))
	var note := _texte(NOTE_MUSIQUES, 16, GRIS, HORIZONTAL_ALIGNMENT_CENTER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_espace(2.0))
	colonne.add_child(note)

	colonne.add_child(_rubrique("Bruitages"))
	colonne.add_child(_paire("Sons", "Pixabay, et sons fabriqués par le code du jeu"))

	colonne.add_child(_rubrique("Outils"))
	colonne.add_child(_paire("Moteur du jeu", "Godot Engine", "licence MIT"))
	colonne.add_child(_paire("Jeu en ligne", "webrtc-native", "licence MIT"))
	colonne.add_child(_paire("Police", "DejaVu Sans"))

	colonne.add_child(_rubrique("Licences"))
	var consigne := _texte(Partie.aide("Choisis une ligne et appuie sur Entrée pour lire le texte complet.", "Touche une ligne pour lire le texte complet."), 16, GRIS, HORIZONTAL_ALIGNMENT_CENTER)
	consigne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(consigne)
	for k in LICENCES.size():
		_ajouter_licence(k)
	colonne.add_child(_espace(8.0))
	_selectionner(-1)


func _texte(texte: String, taille: int, couleur: Color, alignement := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = alignement
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 🔗 Un nom d'auteur cliquable (souligné, couleur d'accent) qui ouvre sa page
static func _lien(nom: String, taille: int) -> LinkButton:
	var l := LinkButton.new()
	l.text = nom
	l.uri = String(LIENS_AUTEURS[nom])
	l.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	l.focus_mode = Control.FOCUS_NONE
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", Color("8fd0ff"))
	l.add_theme_color_override("font_hover_color", Color("c4e6ff"))
	l.add_theme_color_override("font_pressed_color", Color("c4e6ff"))
	return l


## 🔗 Un texte où chaque auteur de LIENS_AUTEURS devient un lien souligné (crédits, « Quoi de neuf »)
static func texte_avec_liens(brut: String, taille: int, couleur: Color, largeur := 0.0) -> RichTextLabel:
	var riche := RichTextLabel.new()
	riche.bbcode_enabled = true
	riche.fit_content = true
	riche.scroll_active = false
	riche.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riche.custom_minimum_size = Vector2(largeur, 0.0)
	riche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riche.add_theme_font_size_override("normal_font_size", taille)
	riche.add_theme_color_override("default_color", couleur)
	var bb := brut.replace("[", "[lb]")
	for nom: String in LIENS_AUTEURS:
		bb = bb.replace(nom, "[url=%s][color=#8fd0ff][u]%s[/u][/color][/url]" % [String(LIENS_AUTEURS[nom]), nom])
	riche.text = bb
	riche.meta_clicked.connect(func(lien: Variant) -> void: OS.shell_open(String(lien)))
	return riche


func _espace(hauteur: float) -> Control:
	var e := Control.new()
	e.custom_minimum_size = Vector2(0.0, hauteur)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


## 🎬 Un titre de rubrique : le mot en doré entre deux traits fins qui s'effacent
func _rubrique(texte: String) -> Control:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 6)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc.add_child(_espace(12.0))
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 14)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc.add_child(rangee)
	rangee.add_child(_trait(true))
	rangee.add_child(_texte(texte, 20, ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	rangee.add_child(_trait(false))
	return bloc


func _trait(vers_la_droite: bool) -> Control:
	var filet := Control.new()
	filet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filet.draw.connect(func() -> void:
		var y := filet.size.y * 0.5 + 1.0
		var clair := Color(ACCENT, 0.0)
		var plein := Color(ACCENT, 0.6)
		var points := PackedVector2Array([Vector2(0.0, y), Vector2(filet.size.x, y)])
		var couleurs := PackedColorArray([clair, plein] if vers_la_droite else [plein, clair])
		filet.draw_polyline_colors(points, couleurs, 2.0, true)
		# ◆ Un petit losange au bout, côté titre
		var x := filet.size.x - 3.0 if vers_la_droite else 3.0
		filet.draw_colored_polygon(PackedVector2Array([Vector2(x - 4.0, y), Vector2(x, y - 4.0), Vector2(x + 4.0, y), Vector2(x, y + 4.0)]), ACCENT)
	)
	return filet


## 🎬 Une ligne du générique : le rôle en gris, calé à droite ; le nom en blanc ; une précision
## éventuelle en gris derrière le nom (titre du morceau, licence)
func _paire(role: String, nom: String, precision := "") -> Control:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", ECART_COLONNES)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gauche := _texte(role, 16, GRIS, HORIZONTAL_ALIGNMENT_RIGHT)
	gauche.custom_minimum_size = Vector2(LARGEUR_ROLE, 0.0)
	gauche.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauche.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rangee.add_child(gauche)
	var droite := HFlowContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	droite.add_theme_constant_override("h_separation", 10)
	droite.add_theme_constant_override("v_separation", 0)
	droite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rangee.add_child(droite)
	if LIENS_AUTEURS.has(nom):
		droite.add_child(_lien(nom, 18))
		if precision != "":
			var suite_lien := _texte(precision, 16, GRIS)
			suite_lien.size_flags_vertical = Control.SIZE_SHRINK_END
			droite.add_child(suite_lien)
		return rangee
	for auteur: String in LIENS_AUTEURS:
		if nom.contains(auteur):
			# 🔗 Un auteur cité dans la phrase : texte riche, son nom devient un lien
			droite.add_child(texte_avec_liens(nom, 18, Color.WHITE, LARGEUR - LARGEUR_ROLE - float(ECART_COLONNES) - 20.0))
			return rangee
	var valeur := _texte(nom, 18, Color.WHITE)
	if precision == "":
		# (seule sur sa ligne, elle peut aller à la ligne dans toute la colonne)
		valeur.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		valeur.custom_minimum_size = Vector2(LARGEUR - LARGEUR_ROLE - float(ECART_COLONNES) - 20.0, 0.0)
	droite.add_child(valeur)
	if precision != "":
		var suite := _texte(precision, 16, GRIS)
		suite.size_flags_vertical = Control.SIZE_SHRINK_END
		droite.add_child(suite)
	return rangee


# 📄 --- Lignes dépliables ----------------------------------------------------------------

func _ajouter_licence(index: int) -> void:
	var info: Dictionary = LICENCES[index]
	var cadre := PanelContainer.new()
	cadre.mouse_filter = Control.MOUSE_FILTER_PASS # (la molette et le doigt font défiler la page)
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(rangee)
	var chevron := Control.new()
	chevron.custom_minimum_size = Vector2(22.0, 26.0)
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.draw.connect(_dessiner_chevron.bind(chevron, index))
	rangee.add_child(chevron)
	var nom := _texte(String(info["nom"]), 19, Color.WHITE)
	rangee.add_child(nom)
	var detail := _texte(String(info["detail"]), 16, GRIS)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rangee.add_child(detail)
	var etat := _texte("Lire", 16, GRIS, HORIZONTAL_ALIGNMENT_RIGHT)
	rangee.add_child(etat)
	cadre.gui_input.connect(_sur_ligne.bind(index))
	cadre.mouse_entered.connect(func() -> void:
		survol = index
		_habiller()
	)
	cadre.mouse_exited.connect(func() -> void:
		if survol == index:
			survol = -1
			_habiller()
	)
	colonne.add_child(cadre)
	# 📄 Le corps : vide et caché tant que la ligne est repliée
	var corps := PanelContainer.new()
	corps.visible = false
	corps.mouse_filter = Control.MOUSE_FILTER_PASS
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.0, 0.0, 0.0, 0.28)
	fond.border_color = Color(ACCENT, 0.55)
	fond.border_width_left = 3
	fond.set_corner_radius_all(6)
	fond.content_margin_left = 16.0
	fond.content_margin_right = 12.0
	fond.content_margin_top = 10.0
	fond.content_margin_bottom = 12.0
	corps.add_theme_stylebox_override("panel", fond)
	var zone := Control.new()
	zone.custom_minimum_size = Vector2(LARGEUR_LICENCE, 0.0)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.draw.connect(_dessiner_texte.bind(zone))
	corps.add_child(zone)
	colonne.add_child(corps)
	lignes.append({"cadre": cadre, "nom": nom, "detail": detail, "etat": etat, "chevron": chevron, "corps": corps, "zone": zone})


## ▸ Le chevron : pointe à droite quand c'est replié, vers le bas quand c'est déplié
func _dessiner_chevron(c: Control, index: int) -> void:
	var milieu := c.size * 0.5
	var couleur := ACCENT if (index == selection or index == ouverte) else GRIS
	var points := PackedVector2Array([Vector2(-4.0, -7.0), Vector2(4.0, 0.0), Vector2(-4.0, 7.0)])
	if index == ouverte:
		points = PackedVector2Array([Vector2(-7.0, -4.0), Vector2(0.0, 4.0), Vector2(7.0, -4.0)])
	for k in points.size():
		points[k] += milieu
	c.draw_polyline(points, couleur, 3.0, true)


## 🖱️ Souris et doigt : un appui sans glisser (sinon c'était un défilement) déplie la ligne
func _sur_ligne(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		appui_en = event.global_position
	elif appui_en != Vector2.INF:
		var glisse: float = appui_en.distance_to(event.global_position)
		appui_en = Vector2.INF
		if glisse <= GLISSEMENT_MAX:
			_selectionner(index)
			_basculer(index)


func _style_ligne(actif: bool, survolee: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.1) if actif else Color(1.0, 1.0, 1.0, 0.07 if survolee else 0.035)
	style.border_color = ACCENT if actif else Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8.0)
	style.content_margin_right = 14.0
	return style


## 📄 Couleurs, textes et chevrons d'après la sélection, le survol et la ligne dépliée
func _habiller() -> void:
	for k in lignes.size():
		var ligne: Dictionary = lignes[k]
		var actif := k == selection
		var cadre: PanelContainer = ligne["cadre"]
		cadre.add_theme_stylebox_override("panel", _style_ligne(actif, k == survol))
		var nom: Label = ligne["nom"]
		nom.add_theme_color_override("font_color", ACCENT if actif else Color.WHITE)
		var etat: Label = ligne["etat"]
		etat.text = "Replier" if k == ouverte else "Lire"
		etat.add_theme_color_override("font_color", ACCENT if actif else GRIS)
		var chevron: Control = ligne["chevron"]
		chevron.queue_redraw()


func _selectionner(index: int) -> void:
	selection = clampi(index, -1, lignes.size() - 1)
	_habiller()


func _basculer(index: int) -> void:
	if index == ouverte:
		_tout_replier()
		Sons.jouer("retour")
	else:
		_deplier(index)
		Sons.jouer("valider")
	_montrer(index, true)


func _tout_replier() -> void:
	set_process(false)
	paragraphes = PackedStringArray()
	prochain = 0
	blocs.clear()
	hauts.clear()
	hauteur_texte = 0.0
	if ouverte >= 0:
		var corps: PanelContainer = lignes[ouverte]["corps"]
		var zone: Control = lignes[ouverte]["zone"]
		corps.visible = false
		zone.custom_minimum_size.y = 0.0
	ouverte = -1
	_habiller()


func _deplier(index: int) -> void:
	_tout_replier()
	ouverte = index
	var info: Dictionary = LICENCES[index]
	var texte := _texte_licence(String(info["source"])).replace("\r", "").strip_edges()
	if texte == "":
		texte = "Ce texte n'a pas pu être chargé dans cette version du jeu."
	paragraphes = texte.split("\n\n", false)
	prochain = 0
	recoller_en_cours = bool(info["recoller"])
	var corps: PanelContainer = lignes[index]["corps"]
	corps.visible = true
	_preparer_texte() # 📄 le début tout de suite, la suite au fil des images
	set_process(prochain < paragraphes.size())
	_habiller()


func _process(_delta: float) -> void:
	_preparer_texte()
	if prochain >= paragraphes.size():
		set_process(false)


## 📄 Met en forme les paragraphes suivants de la licence dépliée, pendant quelques
## millisecondes au plus, et agrandit la zone de texte d'autant
func _preparer_texte() -> void:
	if ouverte < 0:
		return
	var zone: Control = lignes[ouverte]["zone"]
	var police := zone.get_theme_default_font()
	var debut := Time.get_ticks_usec()
	while prochain < paragraphes.size() and Time.get_ticks_usec() - debut < TEMPS_PAR_IMAGE:
		var paragraphe := paragraphes[prochain]
		prochain += 1
		paragraphe = _recoller(paragraphe) if recoller_en_cours else paragraphe.strip_edges()
		if paragraphe == "":
			continue
		var bloc := TextParagraph.new()
		bloc.width = LARGEUR_LICENCE
		bloc.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		bloc.line_spacing = INTERLIGNE
		bloc.add_string(paragraphe, police, TAILLE_LICENCE)
		if not blocs.is_empty():
			hauteur_texte += ECART_PARAGRAPHES
		blocs.append(bloc)
		hauts.append(hauteur_texte)
		hauteur_texte += bloc.get_size().y # (c'est ce calcul qui coûte : la mise en lignes)
	zone.custom_minimum_size.y = hauteur_texte
	zone.queue_redraw()


## 📄 Dessine les paragraphes de la licence qui sont à l'écran, et seulement ceux-là
func _dessiner_texte(zone: Control) -> void:
	if blocs.is_empty():
		return
	var haut_visible := -INF
	var bas_visible := INF
	if defilement != null:
		haut_visible = defilement.global_position.y - zone.global_position.y
		bas_visible = haut_visible + defilement.size.y
	for k in blocs.size():
		if hauts[k] > bas_visible:
			break
		var bloc := blocs[k]
		if hauts[k] + bloc.get_size().y >= haut_visible:
			bloc.draw(zone.get_canvas_item(), Vector2(0.0, hauts[k]), ENCRE_LICENCE)


## 📄 Les licences sont écrites en lignes de 80 colonnes : on recolle celles d'un même
## paragraphe pour que le texte remplisse la largeur du jeu. Une ligne courte, une puce ou un
## numéro gardent leur retour à la ligne. Aucun mot n'est retiré ni changé.
static func _recoller(paragraphe: String) -> String:
	var sortie := ""
	var precedente := 0 ## longueur de la ligne d'avant, telle qu'elle était écrite
	for brute in paragraphe.split("\n"):
		var ligne := brute.strip_edges()
		if ligne == "":
			continue
		# ✂️ Les décors en caractères (traits de 70 étoiles, cadres) débordaient et se recoupaient
		var decor := ligne.length() >= 3 and ligne.left(1) in ["*", "-", "=", "_", "~"] and ligne.count(ligne.left(1)) == ligne.length()
		if decor:
			ligne = ligne.left(40)
		elif ligne.length() > 1 and ligne.begins_with("*") and ligne.ends_with("*"):
			ligne = ligne.substr(1, ligne.length() - 2).strip_edges()
			if ligne == "":
				precedente = 0 # (ligne vide d'un cadre : la suivante commence une nouvelle ligne)
				continue
		var debut := ligne.left(1)
		var puce := debut in ["-", "*", "•", "(", "=", "#"] or (debut.is_valid_int() and ligne.find(".") in [1, 2])
		if sortie == "" or puce or decor or precedente < 56:
			sortie += ("\n" if sortie != "" else "") + ligne
		else:
			sortie += " " + ligne
		precedente = 0 if decor else brute.strip_edges(false, true).length()
	return sortie


## 📄 Le texte d'une licence, fabriqué seulement quand on le demande
func _texte_licence(source: String) -> String:
	match source:
		"godot":
			return Engine.get_license_text()
		"composants":
			return _texte_composants()
		"licences_composants":
			var info := Engine.get_license_info()
			var noms := info.keys()
			noms.sort()
			var morceaux := PackedStringArray()
			for nom: String in noms:
				morceaux.append("===== %s =====\n\n%s" % [nom, String(info[nom]).strip_edges()])
			return "\n\n".join(morceaux)
		"webrtc":
			return String(TEXTES.WEBRTC)
		"dejavu":
			return String(TEXTES.DEJAVU)
	return ""


## 📄 Les composants tiers de Godot : nom, auteurs et nom de la licence (les textes de ces
## licences sont dans la ligne suivante)
func _texte_composants() -> String:
	var morceaux := PackedStringArray(["Godot Engine contient les composants suivants. Le texte de chaque licence citée se lit dans la ligne « Composants inclus dans Godot, licences »."])
	for composant: Dictionary in Engine.get_copyright_info():
		var bloc := String(composant.get("name", ""))
		var parties: Array = composant.get("parts", [])
		for partie: Dictionary in parties:
			for auteur: String in partie.get("copyright", []):
				bloc += "\n© " + auteur
			bloc += "\nLicence : " + String(partie.get("license", ""))
		morceaux.append(bloc)
	return "\n\n".join(morceaux)


# ⌨️ --- Défilement -----------------------------------------------------------------------

## ⌨️ Haut / Bas : la ligne dépliable voisine si elle est entièrement à l'écran, sinon on défile ;
## en bout de course, la voisine est choisie quand même
func _avancer(sens: int) -> void:
	var candidat := selection + sens
	var existe := candidat >= 0 and candidat < lignes.size()
	if existe and _a_l_ecran(candidat):
		_selectionner(candidat)
		Sons.jouer("curseur")
	elif not _defiler(sens * PAS_DEFILEMENT) and existe:
		_selectionner(candidat)
		Sons.jouer("curseur")
		_montrer(candidat, false)


func _a_l_ecran(index: int) -> bool:
	if defilement == null:
		return true
	var cadre: PanelContainer = lignes[index]["cadre"]
	var haut := cadre.global_position.y - defilement.global_position.y
	return haut >= -1.0 and haut + cadre.size.y <= defilement.size.y + 1.0


## ⌨️ Fait défiler ; rend faux si la page était déjà au bout
func _defiler(pixels: int) -> bool:
	if defilement == null:
		return false
	var avant := defilement.scroll_vertical
	defilement.scroll_vertical = avant + pixels
	return defilement.scroll_vertical != avant


## ⌨️ Amène une ligne à l'écran, une fois la mise en page refaite. en_haut : tout en haut du
## cadre (on vient de la déplier ou de la replier, son texte se lit dessous)
func _montrer(index: int, en_haut: bool) -> void:
	for _k in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if defilement == null or index < 0 or index >= lignes.size() or not is_visible_in_tree():
		return
	var cadre: PanelContainer = lignes[index]["cadre"]
	var haut := cadre.global_position.y - defilement.global_position.y
	if en_haut and index == ouverte:
		defilement.scroll_vertical += int(haut - 6.0)
	elif haut < 0.0:
		defilement.scroll_vertical += int(haut - 6.0)
	elif haut + cadre.size.y > defilement.size.y:
		defilement.scroll_vertical += int(haut + cadre.size.y - defilement.size.y + 6.0)
