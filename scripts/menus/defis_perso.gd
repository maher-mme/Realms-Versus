extends PanelContainer
## 🎖️ Panneau Défis du menu principal : le carnet de médailles. À gauche, tous les combattants,
## chacun avec ses trois pastilles (bronze, argent, or) qui s'allument ; à droite, les trois défis
## du combattant choisi : la médaille, le titre, la consigne, la jauge et les pièces à gagner.
## Trois médailles : sa vignette passe au doré, comme sa tuile dans le sélecteur (menu.gd).
## Construit par scripts/menus/menu_principal.gd ; données et règles dans scripts/coeur/defis_perso.gd,
## progression dans Partie.defis_perso (avancée à la fin des matchs par le HUD).

signal ferme

const SCRIPT_BOUTIQUE := preload("res://scripts/menus/boutique.gd")
const ACCENT := Color("f2c14e")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const GRIS := Color(0.8, 0.8, 0.86)
const BLANC := Color(0.95, 0.95, 0.98)
const VERT := Color("7dff9a") ## ✅ fait : le seul vert du panneau
const ENCRE := Color(0.06, 0.04, 0.12)
const COLONNES := 6
const TAILLE_VIGNETTE := Vector2(74.0, 56.0)
const LARGEUR_DETAIL := 452.0

var ids: Array[String] = [] ## 🎖️ les combattants, dans l'ordre de la grille
var selection := 0
var construit := false ## 🖼️ les vignettes chargent les combattants : seulement à la première ouverture
var modeles := {} ## id -> sprite modèle (hors de l'arbre)
var noms := {}
var teintes := {}
var grille: GridContainer
var vignettes: Array[PanelContainer] = []
var portrait: Control
var sprite_portrait: AnimatedSprite2D = null
var nom_choisi: Label
var etat_choisi: Label
var medailles_choisi: Control
var cartes: Array[Dictionary] = [] ## 🎖️ par défi : {cadre, medaille, titre, consigne, jauge, progres, prime, coche}
var bilan: Label


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Défis"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var sous_titre := Label.new()
	sous_titre.text = "Trois médailles à gagner avec chaque combattant : bronze, argent, puis or."
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.add_theme_font_size_override("font_size", 16)
	sous_titre.add_theme_color_override("font_color", GRIS)
	colonne.add_child(sous_titre)
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", 18)
	colonne.add_child(corps)
	grille = GridContainer.new()
	grille.columns = COLONNES
	grille.add_theme_constant_override("h_separation", 6)
	grille.add_theme_constant_override("v_separation", 6)
	grille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	corps.add_child(grille)
	corps.add_child(_construire_detail())
	bilan = Label.new()
	bilan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bilan.add_theme_font_size_override("font_size", 15)
	bilan.add_theme_color_override("font_color", GRIS)
	colonne.add_child(bilan)


## 🎖️ La colonne de droite : le combattant choisi en tête, puis ses trois défis
func _construire_detail() -> VBoxContainer:
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(LARGEUR_DETAIL, 0.0)
	detail.add_theme_constant_override("separation", 8)
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 12)
	detail.add_child(entete)
	portrait = Control.new()
	portrait.custom_minimum_size = Vector2(104.0, 80.0)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 🎨 Un halo à la couleur du combattant derrière lui : même un combattant sombre se détache du fond
	portrait.draw.connect(func() -> void:
		if ids.is_empty():
			return
		var teinte := _couleur_de(ids[selection])
		for n in 4:
			portrait.draw_circle(Vector2(52.0, 44.0), 46.0 - n * 9.0, Color(teinte, 0.07))
		portrait.draw_rect(Rect2(14.0, 78.0, 76.0, 2.0), Color(teinte, 0.5))
	)
	entete.add_child(portrait)
	var textes := VBoxContainer.new()
	textes.add_theme_constant_override("separation", 0)
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	entete.add_child(textes)
	nom_choisi = Label.new()
	nom_choisi.add_theme_font_size_override("font_size", 26)
	nom_choisi.add_theme_color_override("font_color", BLANC)
	textes.add_child(nom_choisi)
	etat_choisi = Label.new()
	etat_choisi.add_theme_font_size_override("font_size", 15)
	etat_choisi.add_theme_color_override("font_color", GRIS)
	textes.add_child(etat_choisi)
	# 🎖️ Les trois médailles du combattant, en grand, à droite de son nom
	medailles_choisi = Control.new()
	medailles_choisi.custom_minimum_size = Vector2(118.0, 44.0)
	medailles_choisi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medailles_choisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medailles_choisi.draw.connect(func() -> void:
		if ids.is_empty():
			return
		var e: Dictionary = Partie.DefisPerso.etat(Partie.defis_perso, ids[selection])
		for k in Partie.DefisPerso.NOMBRE:
			dessiner_medaille(medailles_choisi, Vector2(20.0 + k * 39.0, 22.0), 17.0, k, bool(e["f"][k]))
	)
	entete.add_child(medailles_choisi)
	for k in Partie.DefisPerso.NOMBRE:
		detail.add_child(_carte_defi(k))
	return detail


## 🎖️ La carte d'un défi : médaille à gauche ; titre et pièces sur la première ligne, la consigne,
## puis la jauge et son compte
func _carte_defi(k: int) -> PanelContainer:
	var cadre := PanelContainer.new()
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 12)
	cadre.add_child(rangee)
	var medaille := Control.new()
	medaille.custom_minimum_size = Vector2(46.0, 50.0)
	medaille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medaille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medaille.set_meta("fait", false)
	medaille.draw.connect(func() -> void: dessiner_medaille(medaille, Vector2(23.0, 27.0), 20.0, k, bool(medaille.get_meta("fait"))))
	rangee.add_child(medaille)
	var textes := VBoxContainer.new()
	textes.add_theme_constant_override("separation", 1)
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rangee.add_child(textes)
	var haut := HBoxContainer.new()
	haut.custom_minimum_size = Vector2(0.0, 27.0) # 📐 (même hauteur avec la prime ou avec « Fait » : le panneau ne bouge pas)
	textes.add_child(haut)
	var titre := Label.new()
	titre.add_theme_font_size_override("font_size", 18)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	var prime: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("+%d" % int(Partie.DefisPerso.PIECES[k]), 16, ACCENT)
	prime.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haut.add_child(prime)
	# ✅ Une fois le défi fait, la prime laisse la place à la coche et au mot « Fait »
	var coche := HBoxContainer.new()
	coche.add_theme_constant_override("separation", 4)
	coche.visible = false
	var dessin_coche := Control.new()
	dessin_coche.custom_minimum_size = Vector2(18.0, 18.0)
	dessin_coche.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dessin_coche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin_coche.draw.connect(func() -> void:
		dessin_coche.draw_polyline(PackedVector2Array([Vector2(3.0, 9.5), Vector2(7.5, 14.0), Vector2(15.5, 4.5)]), VERT, 2.6, true)
	)
	coche.add_child(dessin_coche)
	var mot := Label.new()
	mot.text = "Fait"
	mot.add_theme_font_size_override("font_size", 16)
	mot.add_theme_color_override("font_color", VERT)
	coche.add_child(mot)
	haut.add_child(coche)
	var consigne := Label.new()
	consigne.add_theme_font_size_override("font_size", 15)
	consigne.add_theme_color_override("font_color", BLANC)
	textes.add_child(consigne)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.custom_minimum_size = Vector2(0.0, 19.0) # 📐 (même hauteur avec ou sans le compte)
	textes.add_child(bas)
	var jauge := Control.new()
	jauge.custom_minimum_size = Vector2(150.0, 8.0)
	jauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jauge.set_meta("fraction", 0.0)
	jauge.set_meta("fait", false)
	jauge.draw.connect(func() -> void:
		var plein := float(jauge.get_meta("fraction"))
		var fait := bool(jauge.get_meta("fait"))
		jauge.draw_rect(Rect2(Vector2.ZERO, jauge.size), Color(1.0, 1.0, 1.0, 0.12))
		if plein > 0.0:
			jauge.draw_rect(Rect2(0.0, 0.0, maxf(jauge.size.x * plein, 3.0), jauge.size.y), VERT if fait else Partie.DefisPerso.COULEURS[k])
	)
	bas.add_child(jauge)
	var progres := Label.new()
	progres.add_theme_font_size_override("font_size", 13)
	progres.add_theme_color_override("font_color", GRIS)
	progres.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bas.add_child(progres)
	cartes.append({"cadre": cadre, "medaille": medaille, "titre": titre, "consigne": consigne, "jauge": jauge, "progres": progres, "prime": prime, "coche": coche})
	return cadre


## 🎖️ Ouvre le panneau (appelé par le menu principal) : vignettes à la première ouverture,
## progression à jour, et le combattant du joueur choisi d'entrée
func ouvrir() -> void:
	visible = true
	if not construit:
		construit = true
		ids = _ordre()
		for k in ids.size():
			vignettes.append(_vignette(k))
	var depart := ids.find(Partie.joueur1)
	selection = depart if depart >= 0 else 0
	_rafraichir()


## 🎖️ Les combattants offerts d'abord, puis du moins cher au plus cher (l'ordre de la boutique)
func _ordre() -> Array[String]:
	var liste: Array[String] = Partie.personnages_disponibles()
	var rangs := {}
	for k in liste.size():
		rangs[liste[k]] = (0 if Partie.GRATUITS.has(liste[k]) else Partie.prix_de(liste[k])) * 1000 + k
	liste.sort_custom(func(a: String, b: String) -> bool: return int(rangs[a]) < int(rangs[b]))
	return liste


## 🖼️ Copie du sprite d'un combattant (modèle lu une fois dans sa scène, comme la boutique)
func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var m: Dictionary = SCRIPT_BOUTIQUE.charger_modele(id)
		modeles[id] = m["sprite"]
		noms[id] = m["nom"]
		teintes[id] = m["couleur"]
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


func _exit_tree() -> void:
	for id: String in modeles:
		modeles[id].free()
	modeles.clear()


## 🎨 La couleur d'un combattant, éclaircie si elle est trop sombre pour se lire sur le fond
func _couleur_de(id: String) -> Color:
	var lue: Variant = teintes.get(id, GRIS)
	var c: Color = lue if lue is Color else GRIS
	if c.get_luminance() < 0.3:
		c = c.lightened(0.4)
	return c


## 🎖️ La vignette d'un combattant : son portrait, ses trois pastilles dessous ; la médaille dorée
## dans le coin quand tout est fait, un cadenas tant qu'il n'est pas débloqué
func _vignette(k: int) -> PanelContainer:
	var id := ids[k]
	var cadre := PanelContainer.new()
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(colonne)
	var apercu := Control.new()
	apercu.custom_minimum_size = TAILLE_VIGNETTE
	apercu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apercu.clip_contents = true
	colonne.add_child(apercu)
	var sprite := _sprite_de(id)
	sprite.position = Vector2(TAILLE_VIGNETTE.x * 0.5, TAILLE_VIGNETTE.y - 1.0)
	sprite.scale = Vector2(0.27, 0.27) * float(sprite.get_meta("facteur_echelle", 1.0))
	apercu.add_child(sprite)
	# 🏅 Par-dessus le portrait : le cadenas (pas encore débloqué) ou la médaille dorée (tout est fait)
	var coin := Control.new()
	coin.set_anchors_preset(Control.PRESET_FULL_RECT)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.draw.connect(func() -> void:
		if not Partie.est_debloque(id):
			SCRIPT_BOUTIQUE.dessiner_cadenas(coin, Vector2(TAILLE_VIGNETTE.x - 11.0, 12.0), 11.0, GRIS)
		elif Partie.defis_perso_complets(id):
			dessiner_medaille(coin, Vector2(TAILLE_VIGNETTE.x - 11.0, 12.0), 10.0, 2, true)
	)
	apercu.add_child(coin)
	var pastilles := Control.new()
	pastilles.custom_minimum_size = Vector2(TAILLE_VIGNETTE.x, 12.0)
	pastilles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastilles.draw.connect(func() -> void:
		var e: Dictionary = Partie.DefisPerso.etat(Partie.defis_perso, id)
		for n in Partie.DefisPerso.NOMBRE:
			var centre := Vector2(TAILLE_VIGNETTE.x * 0.5 + (n - 1) * 15.0, 6.0)
			if bool(e["f"][n]):
				pastilles.draw_circle(centre, 5.0, Partie.DefisPerso.COULEURS[n])
				pastilles.draw_circle(centre + Vector2(-1.4, -1.4), 1.4, Color(1.0, 1.0, 1.0, 0.6))
			else:
				pastilles.draw_arc(centre, 4.2, 0.0, TAU, 16, Color(GRIS, 0.4), 1.4, true)
	)
	colonne.add_child(pastilles)
	cadre.set_meta("sprite", sprite)
	cadre.set_meta("coin", coin)
	cadre.set_meta("pastilles", pastilles)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(k)
	)
	grille.add_child(cadre)
	return cadre


func _style_vignette(id: String, choisie: bool) -> StyleBoxFlat:
	var complet: bool = Partie.defis_perso_complets(id)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.15, 0.05, 0.9) if complet else Color(0.13, 0.11, 0.22, 0.9)
	style.border_color = BLANC if choisie else (Color(ACCENT, 0.75) if complet else Color(1.0, 1.0, 1.0, 0.1))
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(3.0)
	return style


func _selectionner(k: int) -> void:
	if ids.is_empty():
		return
	k = clampi(k, 0, ids.size() - 1)
	if k != selection:
		Sons.jouer("curseur")
	selection = k
	_rafraichir()


func _rafraichir() -> void:
	if ids.is_empty():
		return
	for k in vignettes.size():
		var id := ids[k]
		vignettes[k].add_theme_stylebox_override("panel", _style_vignette(id, k == selection))
		(vignettes[k].get_meta("sprite") as AnimatedSprite2D).modulate = Color.WHITE if Partie.est_debloque(id) else Color(0.22, 0.22, 0.3)
		(vignettes[k].get_meta("coin") as Control).queue_redraw()
		(vignettes[k].get_meta("pastilles") as Control).queue_redraw()
	var choisi := ids[selection]
	var debloque: bool = Partie.est_debloque(choisi)
	var e: Dictionary = Partie.DefisPerso.etat(Partie.defis_perso, choisi)
	var faits: int = (e["f"] as Array).count(true)
	# 🖼️ Le grand portrait du combattant choisi
	if sprite_portrait != null:
		sprite_portrait.queue_free()
	sprite_portrait = _sprite_de(choisi)
	sprite_portrait.position = Vector2(52.0, 80.0)
	sprite_portrait.scale = Vector2(0.4, 0.4) * float(sprite_portrait.get_meta("facteur_echelle", 1.0))
	sprite_portrait.modulate = Color.WHITE if debloque else Color(0.22, 0.22, 0.3)
	portrait.add_child(sprite_portrait)
	portrait.queue_redraw()
	nom_choisi.text = String(noms.get(choisi, Partie.nom_affiche(choisi)))
	nom_choisi.add_theme_color_override("font_color", _couleur_de(choisi))
	if not debloque:
		etat_choisi.text = "À débloquer dans la boutique"
		etat_choisi.add_theme_color_override("font_color", GRIS)
	elif faits == Partie.DefisPerso.NOMBRE:
		etat_choisi.text = "Les trois médailles sont à toi !"
		etat_choisi.add_theme_color_override("font_color", ACCENT)
	else:
		etat_choisi.text = "Aucune médaille pour l'instant" if faits == 0 else ("1 médaille sur 3" if faits == 1 else "%d médailles sur 3" % faits)
		etat_choisi.add_theme_color_override("font_color", GRIS)
	medailles_choisi.queue_redraw()
	for k in cartes.size():
		var carte: Dictionary = cartes[k]
		var fait := bool(e["f"][k])
		var couleur: Color = Partie.DefisPerso.COULEURS[k]
		var style := StyleBoxFlat.new()
		style.bg_color = FOND_CARTE
		style.border_color = Color(couleur, 0.85 if fait else 0.3)
		style.set_border_width_all(1)
		style.border_width_left = 4 # 🎖️ le liseré de la médaille : bronze, argent ou or
		style.set_corner_radius_all(10)
		style.content_margin_left = 12.0
		style.content_margin_right = 14.0
		style.content_margin_top = 7.0
		style.content_margin_bottom = 9.0
		(carte["cadre"] as PanelContainer).add_theme_stylebox_override("panel", style)
		(carte["medaille"] as Control).set_meta("fait", fait)
		(carte["medaille"] as Control).queue_redraw()
		(carte["titre"] as Label).text = Partie.DefisPerso.titre(choisi, k)
		(carte["titre"] as Label).add_theme_color_override("font_color", couleur)
		(carte["consigne"] as Label).text = Partie.DefisPerso.texte(choisi, k)
		(carte["jauge"] as Control).set_meta("fraction", Partie.DefisPerso.fraction(Partie.defis_perso, choisi, k))
		(carte["jauge"] as Control).set_meta("fait", fait)
		(carte["jauge"] as Control).queue_redraw()
		(carte["progres"] as Label).text = "" if fait else Partie.DefisPerso.texte_progres(choisi, k, int(e["p"][k]))
		(carte["progres"] as Label).visible = not fait
		(carte["prime"] as Control).visible = not fait
		(carte["coche"] as Control).visible = fait
	var total: Array[int] = Partie.DefisPerso.bilan(Partie.defis_perso, ids)
	bilan.text = "%d médailles sur %d  ·  Joue un match avec un combattant pour faire avancer ses défis." % [total[0], total[1]]


## 🎖️ Une médaille dessinée par code : ruban, disque, liseré, étoile. Niveau 0 = bronze,
## 1 = argent, 2 = or. Éteinte, il n'en reste que le contour. (Aussi dessinée sur les tuiles du
## sélecteur de combattant, voir menu.gd.)
static func dessiner_medaille(c: CanvasItem, centre: Vector2, r: float, niveau: int, allumee: bool) -> void:
	var couleurs: Array = [Color("d08a4a"), Color("c9d3e0"), Color("f2c14e")]
	var base: Color = couleurs[clampi(niveau, 0, 2)]
	if not allumee:
		c.draw_arc(centre, r * 0.86, 0.0, TAU, 28, Color(base, 0.38), maxf(1.4, r * 0.11), true)
		c.draw_arc(centre, r * 0.5, 0.0, TAU, 20, Color(base, 0.18), maxf(1.0, r * 0.08), true)
		return
	var sombre := base.darkened(0.42)
	var clair := base.lightened(0.45)
	var encre := Color(0.1, 0.06, 0.14)
	if r >= 9.0:
		# 🎀 Les deux pans du ruban, qui dépassent sous le disque
		for cote: float in [-1.0, 1.0]:
			var pan := PackedVector2Array([centre + Vector2(cote * r * 0.12, r * 0.3), centre + Vector2(cote * r * 0.74, r * 0.3), centre + Vector2(cote * r * 0.82, r * 1.28), centre + Vector2(cote * r * 0.46, r * 1.02), centre + Vector2(cote * r * 0.2, r * 1.28)])
			c.draw_colored_polygon(pan, sombre)
	c.draw_circle(centre, r, encre)
	c.draw_circle(centre, r * 0.9, base)
	c.draw_arc(centre, r * 0.66, 0.0, TAU, 28, sombre, maxf(1.0, r * 0.1), true)
	var etoile := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		etoile.append(centre + Vector2(cos(a), sin(a)) * (r * 0.5 if i % 2 == 0 else r * 0.22))
	c.draw_colored_polygon(etoile, clair)
	c.draw_arc(centre, r * 0.78, PI * 1.1, PI * 1.45, 8, Color(1.0, 1.0, 1.0, 0.75), maxf(1.0, r * 0.1), true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	if Partie.action_pressee(event, "ui_cancel"):
		Sons.jouer("retour")
		ferme.emit()
	elif Partie.action_pressee(event, "ui_left"):
		_selectionner(selection - 1)
	elif Partie.action_pressee(event, "ui_right"):
		_selectionner(selection + 1)
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(selection - COLONNES if selection - COLONNES >= 0 else selection)
	elif Partie.action_pressee(event, "ui_down"):
		_selectionner(selection + COLONNES if selection + COLONNES < ids.size() else selection)
	else:
		return
	Partie.evenement_traite()
