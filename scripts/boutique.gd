extends PanelContainer
## 🛒 Boutique du menu principal, façon vitrine : à gauche, le combattant choisi est mis en scène
## en grand sur son île, devant un bandeau à sa couleur (éteint tant qu'il est verrouillé), avec
## sa fiche et le bouton d'achat ; à droite, tous les combattants en tuiles (offerts d'abord,
## puis du moins cher au plus cher) ; dessous, les défis qui rapportent des pièces.
## Gauche / Droite / Haut / Bas (ou survol) pour choisir, Entrée (ou clic) pour acheter, Échap
## pour revenir. Au doigt : toucher une tuile la choisit, le bouton (ou un second appui) achète.
## Les combattants offerts et les prix sont dans Partie (GRATUITS, PRIX) ; les pièces se gagnent
## en match (voir Partie.calculer_gain). De la même famille que panneau_stats.gd.

signal ferme

const ACCENT := Color("f2c14e") ## 🪙 l'or du jeu : solde, prix, bouton d'achat
const OR_CLAIR := Color("ffe9a3")
const OR_FONCE := Color("b8791e")
const ENCRE := Color("2a1606") ## ✒️ le texte posé sur l'or
const VERT := Color("9bffd0") ## ✅ ce qui est déjà à soi
const ROUGE := Color("ff6b5e") ## ⛔ ce qui manque
const GRIS := Color(0.8, 0.8, 0.86)
const GRIS_ETEINT := Color(0.62, 0.62, 0.72)
const NUIT := Color(0.03, 0.02, 0.08)
const FOND_CARTE := Color(0.09, 0.07, 0.16)
const SANS_COULEUR := Color(0.45, 0.42, 0.6)
const COLONNES := 6
const RANGEES_VISIBLES := 3
const L_TUILE := 80.0
const H_TUILE := 108.0
const ECART_TUILES := 6
const MARGE_GRILLE := 5 ## 📐 la place de la tuile choisie, qui grossit un peu
const L_VEDETTE := 310.0
const H_SCENE := 176.0
const H_FICHE := 82.0
const H_BOUTON := 48.0
const ECHELLE_VEDETTE := 0.7
const ECHELLE_TUILE := 0.33
enum Etat { OFFERT, ACHETE, ABORDABLE, TROP_CHER }

var ids: Array[String] = [] ## 🛒 tous les combattants : les offerts, puis les payants du moins cher au plus cher
var cartes: Array = [] ## 🛒 les tuiles des combattants payants : {id, cadre, corps, devant, sprite, apercu, choisie}
var tuiles: Array = [] ## 🛒 toutes les tuiles, dans l'ordre de ids (celles de cartes y sont aussi)
var selection := 0
var solde: Label
var message: Label
var grille: GridContainer ## 🛒 les tuiles, six par rangée
var defilement: ScrollContainer ## 🛒 ne défile que s'il y a un jour plus de trois rangées
var modeles := {} ## id -> sprite modèle (dupliqué pour chaque tuile et pour la vedette)
var noms := {} ## id -> nom affiché (avec ses accents)
var teintes := {} ## id -> couleur du combattant
var fiches := {} ## id -> sa fiche (« style · coups · Ultime : … »)
var animation_message: Tween = null
var lignes_defis: Array[Label] = [] ## 🗓️ les trois défis du jour
var coches_defis: Array[Control] = []
var cadres_defis: Array[PanelContainer] = []
var ligne_semaine: Label = null ## 📅 le défi de la semaine, sous ceux du jour
var etat_semaine: Label = null
var coche_semaine: Control = null
var compteur: Label ## 🛒 « 6 / 18 combattants »
var icone_solde: Control
var scene_vedette: Control ## ⭐ le décor de la vitrine (bandeau, île, éclat)
var sprite_vedette: AnimatedSprite2D = null
var id_vedette := ""
var nom_vedette: Label
var lignes_fiche: Array[Label] = [] ## 📝 style, coups, ultime
var rangee_ultime: HBoxContainer
var bouton: Control ## 🛒 le bouton d'achat, dessiné selon l'état du combattant choisi
var calque: Control ## 🪙 par-dessus tout : les pièces qui volent à l'achat
var lumiere := 1.0 ## ⭐ 0 : vitrine éteinte (verrouillé) ; 1 : allumée (à soi)
var eclat := 1.0 ## ✨ avancée de l'éclat d'achat (1 : fini)
var secousse := 0.0 ## ⛔ décalage du bouton quand l'achat est refusé
var survol_bouton := false
var temps := 0.0
var instant_selection := 0 ## 📱 (ms) pour distinguer « je choisis » de « j'achète » au doigt
var animation_achat: Tween = null
var animation_solde: Tween = null
var animation_vedette: Tween = null
var animation_secousse: Tween = null


func _ready() -> void:
	# 🖼️ Le cadre des panneaux du menu (nuit, filet doré), aux marges un peu plus serrées
	var cadre := StyleBoxFlat.new()
	cadre.bg_color = Color(NUIT, 0.93)
	cadre.border_color = Color(0.95, 0.76, 0.31, 0.9)
	cadre.set_border_width_all(2)
	cadre.set_corner_radius_all(18)
	cadre.content_margin_left = 24.0
	cadre.content_margin_right = 24.0
	cadre.content_margin_top = 14.0
	cadre.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	add_child(colonne)
	colonne.add_child(_entete())
	# 🛒 Les combattants : les offerts, puis les payants du moins cher au plus cher
	var tous := Partie.personnages_disponibles()
	var payants: Array[String] = []
	for id in tous:
		if Partie.GRATUITS.has(id):
			ids.append(id)
		else:
			payants.append(id)
	payants.sort_custom(func(a: String, b: String) -> bool:
		if Partie.prix_de(a) != Partie.prix_de(b):
			return Partie.prix_de(a) < Partie.prix_de(b)
		return tous.find(a) < tous.find(b)
	)
	ids.append_array(payants)
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", 16)
	colonne.add_child(corps)
	corps.add_child(_vitrine())
	corps.add_child(_rayon())
	message = _etiquette(16, GRIS)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.custom_minimum_size = Vector2(0.0, 23.0)
	colonne.add_child(message)
	colonne.add_child(_bloc_defis())
	var retour := _etiquette(14, GRIS_ETEINT)
	retour.text = Partie.aide("Flèches : choisir        Entrée : acheter        Échap : retour", "Touche un combattant, puis le bouton pour l'acheter        " + Partie.AIDE_RETOUR_TACTILE)
	retour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(retour)
	# 🪙 Le calque des pièces qui volent, par-dessus tout le reste
	calque = Control.new()
	calque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(calque)
	_rafraichir()


## 🛒 Ouvre la vitrine (appelé par le menu principal) : elle se met à jour et montre d'abord le
## premier combattant qu'on peut s'offrir (à défaut, le premier encore verrouillé)
func ouvrir() -> void:
	visible = true
	message.text = ""
	var premier := -1
	var abordable := -1
	for k in ids.size():
		var e := _etat(ids[k])
		if e == Etat.ABORDABLE and abordable < 0:
			abordable = k
		if (e == Etat.ABORDABLE or e == Etat.TROP_CHER) and premier < 0:
			premier = k
	if abordable >= 0:
		selection = abordable
	elif premier >= 0:
		selection = premier
	_rafraichir()
	if not tuiles.is_empty():
		_montrer_carte.call_deferred(tuiles[selection]["cadre"])


# 🧱 --- Construction ---------------------------------------------------------------------

## 🪙 En haut : le titre à gauche, le solde dans sa bourse à droite
func _entete() -> HBoxContainer:
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 14)
	var titre := _etiquette(30, ACCENT)
	titre.text = "Boutique"
	entete.add_child(titre)
	compteur = _etiquette(15, GRIS_ETEINT)
	compteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compteur.size_flags_vertical = Control.SIZE_SHRINK_END
	entete.add_child(compteur)
	var bourse := PanelContainer.new()
	bourse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.04, 0.9)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(21)
	style.content_margin_left = 10.0
	style.content_margin_right = 18.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	bourse.add_theme_stylebox_override("panel", style)
	var ligne := ligne_pieces("", 24, Color.WHITE)
	ligne.add_theme_constant_override("separation", 8)
	bourse.add_child(ligne)
	solde = ligne.get_meta("etiquette")
	icone_solde = ligne.get_meta("icone")
	var unite := _etiquette(15, OR_CLAIR)
	unite.text = "pièces"
	ligne.add_child(unite)
	entete.add_child(bourse)
	return entete


## ⭐ À gauche : la scène du combattant choisi, son nom, sa fiche et le bouton d'achat
func _vitrine() -> VBoxContainer:
	var vitrine := VBoxContainer.new()
	vitrine.custom_minimum_size = Vector2(L_VEDETTE, 0.0)
	vitrine.add_theme_constant_override("separation", 4)
	scene_vedette = Control.new()
	scene_vedette.custom_minimum_size = Vector2(L_VEDETTE, H_SCENE)
	scene_vedette.clip_contents = true
	scene_vedette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_vedette.draw.connect(_dessiner_scene)
	vitrine.add_child(scene_vedette)
	nom_vedette = _etiquette(25, Color.WHITE)
	nom_vedette.clip_text = true
	vitrine.add_child(nom_vedette)
	# 📝 La fiche, en trois lignes : son style, ses coups, son ultime (hauteur fixe : rien ne saute)
	var bloc := Control.new()
	bloc.custom_minimum_size = Vector2(L_VEDETTE, H_FICHE)
	bloc.clip_contents = true
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitrine.add_child(bloc)
	var fiche := VBoxContainer.new()
	fiche.add_theme_constant_override("separation", 1)
	fiche.size = Vector2(L_VEDETTE, H_FICHE)
	bloc.add_child(fiche)
	var couleurs := [Color.WHITE, GRIS, OR_CLAIR]
	for k in 3:
		var l := _etiquette(13, couleurs[k])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(L_VEDETTE, 0.0)
		lignes_fiche.append(l)
		if k < 2:
			fiche.add_child(l)
	# 💥 L'ultime : une petite étiquette dorée, puis ce qu'il fait
	rangee_ultime = HBoxContainer.new()
	rangee_ultime.add_theme_constant_override("separation", 7)
	fiche.add_child(rangee_ultime)
	var marque := PanelContainer.new()
	marque.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style_marque := StyleBoxFlat.new()
	style_marque.bg_color = Color(ACCENT, 0.16)
	style_marque.border_color = Color(ACCENT, 0.8)
	style_marque.set_border_width_all(1)
	style_marque.set_corner_radius_all(5)
	style_marque.content_margin_left = 6.0
	style_marque.content_margin_right = 6.0
	marque.add_theme_stylebox_override("panel", style_marque)
	var mot := _etiquette(11, ACCENT)
	mot.text = "ULTIME"
	marque.add_child(mot)
	rangee_ultime.add_child(marque)
	lignes_fiche[2].custom_minimum_size = Vector2(L_VEDETTE - 62.0, 0.0)
	rangee_ultime.add_child(lignes_fiche[2])
	# 🛒 Le bouton d'achat (gros : il se touche au doigt)
	bouton = Control.new()
	bouton.custom_minimum_size = Vector2(L_VEDETTE, H_BOUTON)
	bouton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bouton.draw.connect(_dessiner_bouton)
	bouton.mouse_entered.connect(func() -> void:
		survol_bouton = true
		bouton.queue_redraw()
	)
	bouton.mouse_exited.connect(func() -> void:
		survol_bouton = false
		bouton.queue_redraw()
	)
	bouton.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_acheter()
	)
	vitrine.add_child(bouton)
	return vitrine


## 🛒 À droite : toutes les tuiles, six par rangée
func _rayon() -> ScrollContainer:
	var largeur := COLONNES * L_TUILE + (COLONNES - 1) * ECART_TUILES + MARGE_GRILLE * 2.0
	var hauteur := RANGEES_VISIBLES * H_TUILE + (RANGEES_VISIBLES - 1) * ECART_TUILES + MARGE_GRILLE * 2.0
	var rangees := ceili(float(ids.size()) / float(COLONNES))
	defilement = ScrollContainer.new()
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	if rangees > RANGEES_VISIBLES:
		largeur += defilement.get_v_scroll_bar().custom_minimum_size.x
	defilement.custom_minimum_size = Vector2(largeur, hauteur)
	var marge := MarginContainer.new()
	for cote in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		marge.add_theme_constant_override(cote, MARGE_GRILLE)
	defilement.add_child(marge)
	grille = GridContainer.new()
	grille.columns = COLONNES
	grille.add_theme_constant_override("h_separation", ECART_TUILES)
	grille.add_theme_constant_override("v_separation", ECART_TUILES)
	marge.add_child(grille)
	for id in ids:
		var t := _tuile(id)
		tuiles.append(t)
		if not Partie.GRATUITS.has(id):
			cartes.append(t)
	return defilement


## 🛒 Une tuile : le fond à la couleur du combattant, son portrait, puis (devant) son prix, son
## cadenas ou sa coche, et le filet. Le « corps » grossit un peu quand la tuile est choisie.
func _tuile(id: String) -> Dictionary:
	var index := tuiles.size()
	var taille := Vector2(L_TUILE, H_TUILE)
	var cadre := Control.new()
	cadre.custom_minimum_size = taille
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var corps := Control.new()
	corps.size = taille
	corps.pivot_offset = taille * 0.5
	corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corps.draw.connect(_dessiner_fond_tuile.bind(index))
	cadre.add_child(corps)
	var apercu := Control.new()
	apercu.position = Vector2(3.0, 3.0)
	apercu.size = taille - Vector2(6.0, 6.0)
	apercu.clip_contents = true
	apercu.mouse_filter = Control.MOUSE_FILTER_IGNORE # 🛒 (le clic sur le portrait va à la tuile)
	corps.add_child(apercu)
	var sprite := _sprite_de(id)
	sprite.position = Vector2(L_TUILE * 0.5 - 3.0, H_TUILE - 29.0)
	sprite.scale = Vector2(ECHELLE_TUILE, ECHELLE_TUILE) * float(sprite.get_meta("facteur_echelle", 1.0))
	apercu.add_child(sprite)
	var devant := Control.new()
	devant.size = taille
	devant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	devant.draw.connect(_dessiner_devant_tuile.bind(index))
	corps.add_child(devant)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_appuyer_tuile(index)
	)
	cadre.mouse_entered.connect(func() -> void: _selectionner(index))
	grille.add_child(cadre)
	return {"id": id, "cadre": cadre, "corps": corps, "devant": devant, "sprite": sprite, "apercu": apercu, "choisie": false}


## 🗓️ Sous la vitrine : ce qui rapporte des pièces (les trois défis du jour, celui de la semaine)
func _bloc_defis() -> VBoxContainer:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 4)
	var tete := HBoxContainer.new()
	bloc.add_child(tete)
	var titre := _etiquette(15, ACCENT)
	titre.text = "Défis du jour"
	tete.add_child(titre)
	var gains := _etiquette(13, GRIS_ETEINT)
	gains.text = "Un match rapporte %d pièces (%d si tu perds)" % [Partie.PIECES_VICTOIRE, Partie.PIECES_DEFAITE]
	gains.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gains.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(gains)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	bloc.add_child(rangee)
	for k in Partie.NOMBRE_DEFIS:
		var cadre := PanelContainer.new()
		cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cadre.custom_minimum_size = Vector2(0.0, 44.0)
		rangee.add_child(cadre)
		cadres_defis.append(cadre)
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 7)
		cadre.add_child(ligne)
		var coche := _coche()
		ligne.add_child(coche)
		coches_defis.append(coche)
		var l := _etiquette(13, GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(120.0, 0.0)
		ligne.add_child(l)
		lignes_defis.append(l)
		ligne.add_child(_gain(Partie.PIECES_DEFI))
	# 📅 Le défi de la semaine, plus dur et mieux payé, en dessous
	var cadre_semaine := PanelContainer.new()
	cadre_semaine.add_theme_stylebox_override("panel", _style_defi(false, true))
	bloc.add_child(cadre_semaine)
	var ligne_s := HBoxContainer.new()
	ligne_s.add_theme_constant_override("separation", 8)
	cadre_semaine.add_child(ligne_s)
	coche_semaine = _coche()
	ligne_s.add_child(coche_semaine)
	var titre_semaine := _etiquette(13, ACCENT)
	titre_semaine.text = "Défi de la semaine"
	ligne_s.add_child(titre_semaine)
	ligne_semaine = _etiquette(13, Color.WHITE)
	ligne_semaine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne_semaine.clip_text = true
	ligne_s.add_child(ligne_semaine)
	etat_semaine = _etiquette(13, GRIS)
	ligne_s.add_child(etat_semaine)
	ligne_s.add_child(_gain(Partie.PIECES_DEFI_SEMAINE))
	var bonus := _etiquette(12, GRIS_ETEINT)
	bonus.text = "+%d points, 1 étoile" % Partie.XP_DEFI_SEMAINE
	ligne_s.add_child(bonus)
	return bloc


## 🪙 « +5 » suivi d'une petite pièce
func _gain(n: int) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 3)
	var l := _etiquette(14, ACCENT)
	l.text = "+%d" % n
	ligne.add_child(l)
	var piece := icone_piece(16.0)
	piece.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(piece)
	return ligne


## ✅ Un rond vide (à faire) ou coché (fait) ; l'état est dans la meta « fait »
func _coche() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(18.0, 18.0)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var centre := c.size * 0.5
		if bool(c.get_meta("fait", false)):
			c.draw_circle(centre, 8.5, VERT)
			_dessiner_coche(c, centre, 8.5, NUIT)
		else:
			c.draw_arc(centre, 7.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.4), 1.5, true)
	)
	return c


func _style_defi(fait: bool, semaine := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(VERT, 0.09) if fait else Color(1.0, 1.0, 1.0, 0.05)
	s.border_color = Color(VERT, 0.5) if fait else (Color(ACCENT, 0.45) if semaine else Color(1.0, 1.0, 1.0, 0.12))
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.content_margin_left = 9.0
	s.content_margin_right = 9.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	return s


func _etiquette(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


# 🖼️ --- Modèles --------------------------------------------------------------------------

## 🖼️ Le sprite modèle d'un combattant (hors de l'arbre, à dupliquer), son nom affiché, sa
## couleur et sa fiche, lus dans sa scène ; sert aussi au panneau Arcade.
## {"sprite": AnimatedSprite2D, "nom": String, "couleur": Color, "fiche": String}
static func charger_modele(id: String) -> Dictionary:
	var instance := Partie.scene_personnage(id).instantiate()
	var original: AnimatedSprite2D = instance.get_node("Sprite")
	var sprite: AnimatedSprite2D = original.duplicate()
	var hauteur_corps := 95.0
	var forme: CollisionShape2D = instance.get_node_or_null("Forme")
	if forme != null and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	sprite.set_meta("facteur_echelle", original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps))
	var nom := Partie.nom_affiche(id)
	if instance.has_method("nom_affiche"):
		# 🏷️ Le nom de la scène sert s'il a un espace ou un accent (« Mère Gertrude »), sinon
		# celui tiré de l'identifiant (« Roi Demon » plutôt que « RoiDemon »), comme menu.gd
		var nom_scene := String(instance.nom_affiche())
		if nom_scene.contains(" ") or nom_scene.to_utf8_buffer().size() != nom_scene.length():
			nom = nom_scene
	var couleur := SANS_COULEUR
	var lue: Variant = instance.get("couleur")
	if lue is Color:
		couleur = lue
	var fiche := ""
	var texte: Variant = instance.get("fiche")
	if texte is String:
		fiche = texte
	instance.free()
	return {"sprite": sprite, "nom": nom, "couleur": couleur, "fiche": fiche}


## 🖼️ Copie du sprite d'un combattant, comme dans le menu de sélection (voir menu.gd)
func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var m := charger_modele(id)
		modeles[id] = m["sprite"]
		noms[id] = m["nom"]
		teintes[id] = m["couleur"]
		fiches[id] = m["fiche"]
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


## 🎨 La couleur d'un combattant, éclaircie si elle est trop sombre pour se voir sur le fond
func _couleur_de(id: String) -> Color:
	var c: Color = teintes.get(id, SANS_COULEUR)
	if c.get_luminance() < 0.22:
		c = c.lightened(0.35)
	return c


func _nom_de(id: String) -> String:
	return String(noms.get(id, Partie.nom_affiche(id)))


func _etat(id: String) -> Etat:
	if Partie.est_debloque(id):
		return Etat.OFFERT if Partie.GRATUITS.has(id) else Etat.ACHETE
	return Etat.ABORDABLE if Partie.pieces >= Partie.prix_de(id) else Etat.TROP_CHER


func _exit_tree() -> void:
	for m in modeles.values():
		m.free() # 🖼️ (les modèles ne sont jamais dans l'arbre)


# 🎮 --- Choisir, acheter ------------------------------------------------------------------

func _selectionner(index: int) -> void:
	if tuiles.is_empty():
		return
	var nouvelle := wrapi(index, 0, tuiles.size())
	if nouvelle != selection:
		Sons.jouer("curseur")
		instant_selection = Time.get_ticks_msec()
	selection = nouvelle
	_rafraichir()
	_montrer_carte.call_deferred(tuiles[selection]["cadre"])


## 📱 Clic ou appui sur une tuile. À la souris, le survol l'a déjà choisie : le clic achète.
## Au doigt, le premier appui la choisit (on voit qui c'est et son prix), le suivant achète.
func _appuyer_tuile(index: int) -> void:
	var deja := index == selection and Time.get_ticks_msec() - instant_selection > 300
	_selectionner(index)
	if deja or not Partie.tactile_actif():
		_acheter()


## 🛒 Fait défiler le rayon juste ce qu'il faut pour voir la tuile choisie
func _montrer_carte(carte: Control) -> void:
	if defilement == null or not is_instance_valid(carte) or not carte.is_inside_tree():
		return
	var haut_carte: float = carte.global_position.y - grille.global_position.y
	var bas_carte: float = haut_carte + carte.size.y
	if bas_carte + MARGE_GRILLE * 2.0 > float(defilement.scroll_vertical) + defilement.size.y:
		defilement.scroll_vertical = int(bas_carte + MARGE_GRILLE * 2.0 - defilement.size.y)
	elif haut_carte < float(defilement.scroll_vertical):
		defilement.scroll_vertical = int(haut_carte)


## 🛒 Achète le combattant sélectionné si on a assez de pièces
func _acheter() -> void:
	if tuiles.is_empty():
		return
	var id: String = ids[selection]
	var nom := _nom_de(id)
	if Partie.est_debloque(id):
		Sons.jouer("curseur")
		_dire("%s est déjà dans tes combattants." % nom, GRIS)
		return
	var manque: int = Partie.prix_de(id) - Partie.pieces
	if manque > 0:
		Sons.jouer("retour")
		_dire("Il te manque %d pièce%s pour %s." % [manque, "" if manque == 1 else "s", nom], ROUGE)
		_secouer()
		return
	var avant: int = Partie.pieces
	if not Partie.acheter(id):
		return
	Sons.jouer("ultime_pret")
	_dire("%s rejoint tes combattants !" % nom, VERT)
	_rafraichir()
	_feter_achat(avant)


## 🛒 Petit message sous la vitrine, qui s'efface tout seul
func _dire(texte: String, couleur: Color) -> void:
	message.text = texte
	message.add_theme_color_override("font_color", couleur)
	if animation_message != null:
		animation_message.kill()
	animation_message = message.create_tween()
	animation_message.tween_interval(3.0)
	animation_message.tween_callback(func() -> void: message.text = "")


## ⛔ Achat refusé : le bouton fait « non » de la tête
func _secouer() -> void:
	if animation_secousse != null:
		animation_secousse.kill()
	animation_secousse = create_tween()
	for decalage in [9.0, -7.0, 5.0, -3.0, 0.0]:
		animation_secousse.tween_method(_poser_secousse, secousse, decalage, 0.05)


func _poser_secousse(x: float) -> void:
	secousse = x
	bouton.queue_redraw()


## ✨ Le moment de l'achat : les pièces quittent la bourse et volent vers la vitrine, le solde
## descend, puis la vitrine s'allume (bandeau, île), un éclat part derrière le combattant, qui
## sursaute dans une gerbe de confettis à sa couleur ; sa tuile sursaute aussi.
func _feter_achat(avant: int) -> void:
	var id: String = ids[selection]
	var tuile: Dictionary = tuiles[selection]
	if animation_achat != null:
		animation_achat.kill()
	if animation_solde != null:
		animation_solde.kill()
	lumiere = 0.0
	eclat = 1.0
	_poser_lumiere(0.0)
	# 🪙 Les pièces s'envolent de la bourse (le calque couvre tout le panneau)
	var depart := icone_solde.global_position - calque.global_position
	var arrivee := scene_vedette.global_position - calque.global_position + Vector2(L_VEDETTE * 0.5 - 10.0, H_SCENE * 0.5)
	for k in 7:
		var piece := icone_piece(22.0)
		piece.position = depart
		calque.add_child(piece)
		var vol := piece.create_tween()
		vol.tween_interval(k * 0.035)
		vol.tween_property(piece, "position", arrivee + Vector2(randf_range(-22.0, 22.0), randf_range(-16.0, 16.0)), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		vol.tween_callback(piece.queue_free)
	animation_solde = create_tween()
	animation_solde.tween_method(_ecrire_solde, float(avant), float(Partie.pieces), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# ⭐ Puis la vitrine s'allume
	animation_achat = create_tween()
	animation_achat.tween_interval(0.32)
	animation_achat.tween_callback(func() -> void:
		_confettis(_couleur_de(id))
		if sprite_vedette != null:
			var base := sprite_vedette.scale
			sprite_vedette.scale = base * 1.22
			var saut := sprite_vedette.create_tween()
			saut.tween_property(sprite_vedette, "scale", base, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		var corps: Control = tuile["corps"]
		corps.scale = Vector2(1.25, 1.25)
		var rebond := corps.create_tween()
		rebond.tween_property(corps, "scale", Vector2(1.07, 1.07), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	animation_achat.tween_method(_poser_lumiere, 0.0, 1.0, 0.25)
	animation_achat.parallel().tween_method(_poser_eclat, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _ecrire_solde(n: float) -> void:
	solde.text = _nombre(roundi(n))


func _poser_lumiere(x: float) -> void:
	lumiere = x
	if sprite_vedette != null:
		sprite_vedette.modulate = Color(0.8, 0.8, 0.86).lerp(Color.WHITE, x)
	scene_vedette.queue_redraw()


func _poser_eclat(x: float) -> void:
	eclat = x
	scene_vedette.queue_redraw()


## ✨ Confettis carrés (comme ceux du fond du menu), à la couleur du combattant et en or
func _confettis(couleur: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(L_VEDETTE * 0.5, H_SCENE * 0.55)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 44
	p.lifetime = 1.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 300.0
	p.gravity = Vector2(0.0, 520.0)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	var teinte := Gradient.new()
	teinte.set_color(0, couleur.lightened(0.35))
	teinte.set_color(1, ACCENT)
	teinte.add_point(0.5, Color.WHITE)
	p.color_initial_ramp = teinte
	scene_vedette.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


# 🔄 --- Mise à jour ------------------------------------------------------------------------

## 🛒 Tout remettre d'accord avec Partie : solde, tuiles, vitrine, bouton, défis
func _rafraichir() -> void:
	if animation_solde == null or not animation_solde.is_running():
		solde.text = _nombre(Partie.pieces)
	var a_soi := 0
	for k in tuiles.size():
		var t: Dictionary = tuiles[k]
		var id: String = t["id"]
		var libre := Partie.est_debloque(id)
		if libre:
			a_soi += 1
		var sprite: AnimatedSprite2D = t["sprite"]
		sprite.modulate = Color.WHITE if libre else Color(0.34, 0.34, 0.44)
		var corps: Control = t["corps"]
		var choisie := k == selection
		if choisie != bool(t["choisie"]):
			t["choisie"] = choisie
			corps.z_index = 1 if choisie else 0
			var grossir := corps.create_tween()
			grossir.tween_property(corps, "scale", Vector2(1.07, 1.07) if choisie else Vector2.ONE, 0.1)
		corps.queue_redraw()
		var devant: Control = t["devant"]
		devant.queue_redraw()
	compteur.text = "%d / %d combattants" % [a_soi, tuiles.size()]
	_rafraichir_vedette()
	bouton.queue_redraw()
	_rafraichir_defis()


## ⭐ La vitrine montre le combattant choisi : son sprite en grand, son nom, sa fiche
func _rafraichir_vedette() -> void:
	if ids.is_empty():
		return
	var id: String = ids[selection]
	var libre := Partie.est_debloque(id)
	if id != id_vedette:
		id_vedette = id
		if animation_achat != null:
			animation_achat.kill() # (une fête en cours ne doit pas rallumer la vitrine d'un autre)
			animation_achat = null
		eclat = 1.0
		if sprite_vedette != null:
			sprite_vedette.queue_free()
		sprite_vedette = _sprite_de(id)
		var place := Vector2(L_VEDETTE * 0.5, H_SCENE - 34.0)
		sprite_vedette.scale = Vector2(ECHELLE_VEDETTE, ECHELLE_VEDETTE) * float(sprite_vedette.get_meta("facteur_echelle", 1.0))
		scene_vedette.add_child(sprite_vedette)
		# 🎬 Il entre en glissant, en un clin d'œil
		sprite_vedette.position = place + Vector2(22.0, 0.0)
		if animation_vedette != null:
			animation_vedette.kill()
		animation_vedette = sprite_vedette.create_tween()
		animation_vedette.tween_property(sprite_vedette, "position", place, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		nom_vedette.text = _nom_de(id)
		_ecrire_fiche(String(fiches.get(id, "")))
		_poser_lumiere(1.0 if libre else 0.0)
	elif animation_achat == null or not animation_achat.is_running():
		_poser_lumiere(1.0 if libre else 0.0)


## 📝 « style · coups · Ultime : … » → trois lignes (ou deux s'il manque un morceau)
func _ecrire_fiche(fiche: String) -> void:
	var morceaux: Array[String] = []
	var ultime := ""
	for m in fiche.split(" · ", false):
		var texte := String(m).strip_edges()
		if texte.begins_with("Ultime"):
			ultime = texte.trim_prefix("Ultime").strip_edges().trim_prefix(":").strip_edges()
		else:
			morceaux.append(texte)
	lignes_fiche[0].text = morceaux[0] if morceaux.size() > 0 else ""
	lignes_fiche[0].visible = morceaux.size() > 0
	var suite := ""
	for k in range(1, morceaux.size()):
		suite += ("" if suite == "" else " · ") + morceaux[k]
	lignes_fiche[1].text = suite.left(1).to_upper() + suite.substr(1)
	lignes_fiche[1].visible = suite != ""
	lignes_fiche[2].text = ultime.left(1).to_upper() + ultime.substr(1)
	rangee_ultime.visible = ultime != ""


func _rafraichir_defis() -> void:
	var defis: Array = Partie.defis_du_jour()
	for k in lignes_defis.size():
		var fait := k < defis.size() and bool(defis[k]["fait"])
		lignes_defis[k].text = String(defis[k]["texte"]) if k < defis.size() else ""
		lignes_defis[k].add_theme_color_override("font_color", VERT if fait else GRIS)
		coches_defis[k].set_meta("fait", fait)
		coches_defis[k].queue_redraw()
		cadres_defis[k].add_theme_stylebox_override("panel", _style_defi(fait))
	var semaine: Dictionary = Partie.defi_de_la_semaine()
	var fait_semaine := bool(semaine["fait"])
	ligne_semaine.text = String(semaine["texte"])
	ligne_semaine.add_theme_color_override("font_color", VERT if fait_semaine else Color.WHITE)
	etat_semaine.text = "réussi" if fait_semaine else "%d / %d" % [int(semaine["progres"]), int(semaine["param"])]
	etat_semaine.add_theme_color_override("font_color", VERT if fait_semaine else GRIS)
	coche_semaine.set_meta("fait", fait_semaine)
	coche_semaine.queue_redraw()


## 🔢 « 2 400 » (espace insécable entre les milliers)
static func _nombre(n: int) -> String:
	var texte := str(absi(n))
	var sortie := ""
	while texte.length() > 3:
		sortie = " " + texte.right(3) + sortie
		texte = texte.left(texte.length() - 3)
	return ("-" if n < 0 else "") + texte + sortie


func _process(delta: float) -> void:
	if not visible or ids.is_empty():
		return
	temps += delta
	if _etat(ids[selection]) == Etat.ABORDABLE:
		bouton.queue_redraw() # ✨ (le bouton « Acheter » respire doucement)


# 🎨 --- Dessin ----------------------------------------------------------------------------

## ✒️ Écrit un texte centré en hauteur sur « y » ; alignement -1 : x est son bord gauche, 0 : son
## milieu, 1 : son bord droit. Renvoie sa largeur.
func _ecrire(c: CanvasItem, texte: String, x: float, y: float, taille: int, couleur: Color, alignement := -1) -> float:
	var police := get_theme_default_font()
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var gauche := x
	if alignement == 0:
		gauche = x - largeur * 0.5
	elif alignement == 1:
		gauche = x - largeur
	c.draw_string(police, Vector2(gauche, y + (police.get_ascent(taille) - police.get_descent(taille)) * 0.5), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
	return largeur


func _largeur_texte(texte: String, taille: int) -> float:
	return get_theme_default_font().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x


static func _dessiner_coche(c: CanvasItem, centre: Vector2, r: float, couleur: Color) -> void:
	var crochet := PackedVector2Array([centre + Vector2(-0.46, 0.02) * r, centre + Vector2(-0.12, 0.36) * r, centre + Vector2(0.48, -0.34) * r])
	c.draw_polyline(crochet, couleur, maxf(1.5, r * 0.26), true)


## ⭐ Le décor de la vitrine : un bandeau oblique à la couleur du combattant (comme celui du
## vainqueur en fin de combat) et son île flottante. Verrouillé, tout est éteint ; « lumiere »
## l'allume. L'éclat de l'achat (rayons et anneau) part de derrière le combattant.
func _dessiner_scene() -> void:
	if id_vedette == "":
		return
	var couleur := _couleur_de(id_vedette)
	var l := scene_vedette.size.x
	var h := scene_vedette.size.y
	var sol := h - 34.0
	var milieu := l * 0.5
	var fond := StyleBoxFlat.new()
	fond.bg_color = FOND_CARTE.lerp(couleur.darkened(0.74), lumiere)
	fond.set_corner_radius_all(14)
	scene_vedette.draw_style_box(fond, Rect2(Vector2.ZERO, scene_vedette.size))
	var eteint := Color(0.4, 0.38, 0.55)
	var bande := Color(eteint.lerp(couleur, 0.35).darkened(0.25), 0.4).lerp(Color(couleur.darkened(0.25), 0.9), lumiere)
	var lisere := Color(eteint, 0.3).lerp(Color(couleur.lightened(0.25), 0.85), lumiere)
	scene_vedette.draw_colored_polygon(PackedVector2Array([Vector2(0.0, h * 0.52), Vector2(l, h * 0.12), Vector2(l, h * 0.56), Vector2(0.0, h * 0.9)]), bande)
	scene_vedette.draw_colored_polygon(PackedVector2Array([Vector2(0.0, h * 0.44), Vector2(l, h * 0.04), Vector2(l, h * 0.08), Vector2(0.0, h * 0.48)]), lisere)
	# 🔆 Un halo en ronds derrière le combattant (comme le soleil du menu) : les plus sombres s'y détachent
	for rayon in [96.0, 70.0, 44.0]:
		scene_vedette.draw_circle(Vector2(milieu, sol - 58.0), rayon, Color(1.0, 1.0, 1.0, 0.045))
	# ✨ L'éclat de l'achat : des rayons qui s'ouvrent et un anneau qui s'élargit
	if eclat < 1.0:
		var centre := Vector2(milieu, sol - 56.0)
		var force := 1.0 - eclat
		for i in 12:
			var a := TAU * i / 12.0 + eclat * 0.5
			var ouverture := 0.11
			var loin := 60.0 + eclat * 240.0
			var pres := 20.0 + eclat * 110.0
			scene_vedette.draw_colored_polygon(PackedVector2Array([centre + Vector2(cos(a - ouverture * 0.4), sin(a - ouverture * 0.4)) * pres, centre + Vector2(cos(a - ouverture), sin(a - ouverture)) * loin, centre + Vector2(cos(a + ouverture), sin(a + ouverture)) * loin, centre + Vector2(cos(a + ouverture * 0.4), sin(a + ouverture * 0.4)) * pres]), Color(OR_CLAIR if i % 2 == 0 else Color.WHITE, force * 0.5))
		scene_vedette.draw_arc(centre, 24.0 + eclat * 150.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, force), 2.0 + force * 7.0, true)
	# 🏝️ L'île : le dessous en roche, le dessus à la couleur du combattant
	var roche := PackedVector2Array([Vector2(-78.0, 8.0), Vector2(78.0, 8.0), Vector2(60.0, 19.0), Vector2(34.0, 23.0), Vector2(14.0, 32.0), Vector2(-12.0, 25.0), Vector2(-44.0, 21.0), Vector2(-64.0, 15.0)])
	for i in roche.size():
		roche[i] += Vector2(milieu, sol)
	scene_vedette.draw_colored_polygon(roche, Color(0.19, 0.16, 0.3))
	scene_vedette.draw_colored_polygon(PackedVector2Array([Vector2(milieu - 78.0, sol + 8.0), Vector2(milieu + 78.0, sol + 8.0), Vector2(milieu + 68.0, sol + 14.0), Vector2(milieu - 70.0, sol + 14.0)]), Color(0.0, 0.0, 0.0, 0.25))
	var dessus := StyleBoxFlat.new()
	dessus.bg_color = Color(0.42, 0.4, 0.56).lerp(couleur.lightened(0.3), lumiere)
	dessus.set_corner_radius_all(6)
	scene_vedette.draw_style_box(dessus, Rect2(milieu - 86.0, sol - 3.0, 172.0, 13.0))
	var reflet := StyleBoxFlat.new()
	reflet.bg_color = Color(1.0, 1.0, 1.0, 0.35)
	reflet.set_corner_radius_all(2)
	scene_vedette.draw_style_box(reflet, Rect2(milieu - 78.0, sol - 1.0, 156.0, 3.0))
	# 🔒 Verrouillé : le cadenas dans le coin, qui s'efface quand la vitrine s'allume
	if lumiere < 1.0:
		dessiner_cadenas(scene_vedette, Vector2(l - 28.0, 30.0), 22.0, Color(ACCENT, 1.0 - lumiere))


## 🛒 Le bouton d'achat, selon l'état du combattant choisi : or plein « Acheter » quand on peut,
## sombre avec ce qu'il manque et la jauge des économies sinon, vert au repos quand il est à soi
func _dessiner_bouton() -> void:
	if ids.is_empty():
		return
	var id: String = ids[selection]
	var etat := _etat(id)
	var prix: int = Partie.prix_de(id)
	var zone := Rect2(Vector2(secousse, 0.0), bouton.size)
	var milieu := zone.position.y + zone.size.y * 0.5
	var centre := zone.position.x + zone.size.x * 0.5
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(13)
	match etat:
		Etat.ABORDABLE:
			# 🪙 La tranche sombre dessous, le dessus doré qui respire
			var tranche := StyleBoxFlat.new()
			tranche.bg_color = OR_FONCE
			tranche.set_corner_radius_all(13)
			bouton.draw_style_box(tranche, zone)
			style.bg_color = ACCENT.lerp(OR_CLAIR, 0.22 + 0.2 * sin(temps * 3.2) + (0.2 if survol_bouton else 0.0))
			bouton.draw_style_box(style, Rect2(zone.position, zone.size - Vector2(0.0, 4.0)))
			var texte_prix := _nombre(prix)
			var total := _largeur_texte("Acheter", 21) + 16.0 + 24.0 + 5.0 + _largeur_texte(texte_prix, 21)
			var x := centre - total * 0.5
			x += _ecrire(bouton, "Acheter", x, milieu - 2.0, 21, ENCRE) + 16.0
			dessiner_piece(bouton, Vector2(x + 12.0, milieu - 2.0), 11.0)
			_ecrire(bouton, texte_prix, x + 29.0, milieu - 2.0, 21, ENCRE)
		Etat.TROP_CHER:
			style.bg_color = FOND_CARTE
			style.border_color = Color(1.0, 1.0, 1.0, 0.35 if survol_bouton else 0.18)
			style.set_border_width_all(2)
			bouton.draw_style_box(style, zone)
			var gauche := zone.position.x + 16.0
			dessiner_piece(bouton, Vector2(gauche + 11.0, milieu - 3.0), 11.0)
			_ecrire(bouton, _nombre(prix), gauche + 28.0, milieu - 3.0, 21, GRIS)
			var manque: int = prix - Partie.pieces
			_ecrire(bouton, "il manque %s" % _nombre(manque), zone.end.x - 16.0, milieu - 3.0, 16, ROUGE, 1)
			# 📊 La jauge des économies : où en est la bourse par rapport au prix
			var piste := StyleBoxFlat.new()
			piste.bg_color = Color(1.0, 1.0, 1.0, 0.12)
			piste.set_corner_radius_all(2)
			var jauge := Rect2(zone.position.x + 16.0, zone.end.y - 10.0, zone.size.x - 32.0, 4.0)
			bouton.draw_style_box(piste, jauge)
			var part := clampf(float(Partie.pieces) / float(maxi(prix, 1)), 0.0, 1.0)
			if part > 0.0:
				var plein := StyleBoxFlat.new()
				plein.bg_color = ACCENT
				plein.set_corner_radius_all(2)
				bouton.draw_style_box(plein, Rect2(jauge.position, Vector2(maxf(4.0, jauge.size.x * part), 4.0)))
		_:
			style.bg_color = Color(VERT, 0.08)
			style.border_color = Color(VERT, 0.55)
			style.set_border_width_all(2)
			bouton.draw_style_box(style, zone)
			var texte := "Offert dès le départ" if etat == Etat.OFFERT else "Dans ton équipe"
			var total := 22.0 + 9.0 + _largeur_texte(texte, 18)
			var x := centre - total * 0.5
			bouton.draw_circle(Vector2(x + 11.0, milieu), 11.0, VERT)
			_dessiner_coche(bouton, Vector2(x + 11.0, milieu), 11.0, NUIT)
			_ecrire(bouton, texte, x + 31.0, milieu, 18, VERT)


## 🛒 Le fond d'une tuile : un pan oblique à la couleur du combattant (vif s'il est à soi,
## presque éteint s'il est verrouillé)
func _dessiner_fond_tuile(index: int) -> void:
	if index >= tuiles.size():
		return
	var t: Dictionary = tuiles[index]
	var c: Control = t["corps"]
	var id: String = t["id"]
	var couleur := _couleur_de(id)
	var libre := Partie.est_debloque(id)
	var l := c.size.x
	var h := c.size.y
	var fond := StyleBoxFlat.new()
	fond.bg_color = couleur.darkened(0.66) if libre else FOND_CARTE
	fond.set_corner_radius_all(11)
	if index == selection:
		fond.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		fond.shadow_size = 8
		fond.shadow_offset = Vector2(0.0, 3.0)
	c.draw_style_box(fond, Rect2(Vector2.ZERO, c.size))
	var pan := Color(couleur.darkened(0.18), 0.95) if libre else Color(couleur.darkened(0.5), 0.3)
	# 📐 (les coins du bas sont coupés pour rester dans l'arrondi de la tuile)
	c.draw_colored_polygon(PackedVector2Array([Vector2(2.0, h * 0.66), Vector2(l - 2.0, h * 0.3), Vector2(l - 2.0, h - 9.0), Vector2(l - 9.0, h - 2.0), Vector2(9.0, h - 2.0), Vector2(2.0, h - 9.0)]), pan)


## 🛒 Devant le portrait : le prix (doré si on peut se l'offrir, gris sinon) et le cadenas, ou
## la coche de ce qui est à soi ; puis le filet (blanc et épais sur la tuile choisie)
func _dessiner_devant_tuile(index: int) -> void:
	if index >= tuiles.size():
		return
	var t: Dictionary = tuiles[index]
	var c: Control = t["devant"]
	var id: String = t["id"]
	var etat := _etat(id)
	var l := c.size.x
	var h := c.size.y
	var bas := h - 15.0
	if etat == Etat.ABORDABLE or etat == Etat.TROP_CHER:
		var teinte := ACCENT if etat == Etat.ABORDABLE else GRIS_ETEINT
		var socle := StyleBoxFlat.new()
		socle.bg_color = Color(NUIT, 0.86)
		socle.set_corner_radius_all(8)
		c.draw_style_box(socle, Rect2(5.0, h - 26.0, l - 10.0, 21.0))
		var texte := _nombre(Partie.prix_de(id))
		var total := 14.0 + 4.0 + _largeur_texte(texte, 15)
		var x := l * 0.5 - total * 0.5
		if etat == Etat.ABORDABLE:
			dessiner_piece(c, Vector2(x + 7.0, bas), 7.0)
		else:
			c.draw_circle(Vector2(x + 7.0, bas), 6.5, Color(GRIS_ETEINT, 0.9))
			c.draw_circle(Vector2(x + 7.0, bas), 3.5, Color(NUIT, 0.5))
		_ecrire(c, texte, x + 18.0, bas, 15, teinte)
		dessiner_cadenas(c, Vector2(l - 15.0, 16.0), 12.0, teinte)
	else:
		c.draw_circle(Vector2(l - 14.0, 14.0), 8.5, NUIT)
		c.draw_circle(Vector2(l - 14.0, 14.0), 7.0, VERT)
		_dessiner_coche(c, Vector2(l - 14.0, 14.0), 7.0, NUIT)
		if etat == Etat.OFFERT:
			var police := get_theme_default_font()
			var largeur := _largeur_texte("Offert", 12)
			c.draw_string_outline(police, Vector2(l * 0.5 - largeur * 0.5, bas + 4.0), "Offert", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 5, Color(NUIT, 0.85))
			_ecrire(c, "Offert", l * 0.5, bas, 12, VERT, 0)
	var filet := StyleBoxFlat.new()
	filet.draw_center = false
	filet.set_corner_radius_all(11)
	if index == selection:
		filet.border_color = Color.WHITE
		filet.set_border_width_all(3)
	elif etat == Etat.ABORDABLE:
		filet.border_color = Color(ACCENT, 0.9)
		filet.set_border_width_all(2)
	elif etat == Etat.TROP_CHER:
		filet.border_color = Color(1.0, 1.0, 1.0, 0.14)
		filet.set_border_width_all(1)
	else:
		filet.border_color = Color(_couleur_de(id).lightened(0.3), 0.7)
		filet.set_border_width_all(2)
	c.draw_style_box(filet, Rect2(Vector2.ZERO, c.size))


## 🪙 Pièce d'or dessinée par code : tranche sombre, disque, anneau, étoile en relief et reflet
static func dessiner_piece(c: CanvasItem, centre: Vector2, r: float) -> void:
	var dore_fonce := Color("b8791e")
	var dore := Color("f2c14e")
	var dore_clair := Color("ffe9a3")
	var encre := Color(0.32, 0.19, 0.05)
	var epaisseur := maxf(1.0, r * 0.12)
	c.draw_circle(centre + Vector2(0.0, r * 0.14), r, encre)
	c.draw_circle(centre + Vector2(0.0, r * 0.12), r, dore_fonce)
	c.draw_circle(centre, r, dore)
	c.draw_arc(centre, r, 0.0, TAU, 32, encre, epaisseur, true)
	c.draw_arc(centre, r * 0.7, 0.0, TAU, 32, dore_fonce, epaisseur * 0.8, true)
	var etoile := PackedVector2Array()
	var relief := PackedVector2Array()
	for i in 8:
		var a := -PI / 2.0 + TAU * i / 8.0
		var rayon := r * 0.46 if i % 2 == 0 else r * 0.17
		etoile.append(centre + Vector2(cos(a), sin(a)) * rayon)
		relief.append(centre + Vector2(cos(a), sin(a)) * rayon + Vector2(-r * 0.05, -r * 0.05))
	c.draw_colored_polygon(etoile, dore_fonce)
	c.draw_colored_polygon(relief, dore_clair)
	c.draw_arc(centre, r * 0.84, PI * 1.12, PI * 1.5, 10, Color(1.0, 1.0, 1.0, 0.8), epaisseur, true)


## 🪙 Un petit Control qui dessine une pièce (pour poser à côté d'un texte)
static func icone_piece(diametre: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(diametre, diametre)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: dessiner_piece(c, Vector2(diametre * 0.5, diametre * 0.5), diametre * 0.44))
	return c


## 🪙 Une ligne « pièce + texte », centrée ; l'étiquette est dans la meta « etiquette »,
## l'icône dans « icone »
static func ligne_pieces(texte: String, taille_police: int, couleur: Color) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_theme_constant_override("separation", int(taille_police * 0.3))
	var icone := icone_piece(taille_police * 1.1)
	ligne.add_child(icone)
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", taille_police)
	etiquette.add_theme_color_override("font_color", couleur)
	ligne.add_child(etiquette)
	ligne.set_meta("etiquette", etiquette)
	ligne.set_meta("icone", icone)
	return ligne


## 🔒 Petit cadenas dessiné par code (aussi utilisé par la grille du menu de sélection) :
## le centre donné est celui du corps du cadenas
static func dessiner_cadenas(c: CanvasItem, centre: Vector2, taille: float, couleur: Color) -> void:
	var sombre := Color(0.08, 0.05, 0.12, 0.95 * couleur.a)
	var corps := Rect2(centre + Vector2(-taille * 0.5, -taille * 0.15), Vector2(taille, taille * 0.78))
	c.draw_arc(centre + Vector2(0.0, -taille * 0.15), taille * 0.34, PI, TAU, 16, sombre, taille * 0.26)
	c.draw_arc(centre + Vector2(0.0, -taille * 0.15), taille * 0.34, PI, TAU, 16, couleur, taille * 0.14)
	c.draw_rect(corps.grow(taille * 0.08), sombre)
	c.draw_rect(corps, couleur)
	c.draw_circle(centre + Vector2(0.0, taille * 0.18), taille * 0.11, sombre)
	c.draw_line(centre + Vector2(0.0, taille * 0.18), centre + Vector2(0.0, taille * 0.44), sombre, taille * 0.1)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	if Partie.action_pressee(event, "ui_cancel"):
		Sons.jouer("retour")
		visible = false
		ferme.emit()
	elif Partie.action_pressee(event, "ui_left"):
		_selectionner(selection - 1)
	elif Partie.action_pressee(event, "ui_right"):
		_selectionner(selection + 1)
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(selection - grille.columns)
	elif Partie.action_pressee(event, "ui_down"):
		_selectionner(selection + grille.columns)
	elif Partie.action_pressee(event, "ui_accept"):
		_acheter()
	else:
		return
	Partie.evenement_traite()
