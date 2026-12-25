extends PanelContainer
## ❤️ Panneau Survie du menu principal : une seule vie, trois bots en même temps, et dès qu'un
## bot tombe un autre arrive trois secondes plus tard. Le but : tenir le plus longtemps possible.
## Trois cartes disent les règles, ton meilleur temps trône au milieu. Entrée ou la
## plaque « Commencer » ouvre le vrai sélecteur de combattant, puis la Survie démarre.
## Construit par scripts/menus/menu_principal.gd ; la logique est dans scripts/coeur/partie.gd (section Survie).

signal ferme

const ACCENT := Color("f2c14e")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const GRIS := Color(0.8, 0.8, 0.86)
const ORANGE := Color("ff9f6b")
const ROUGE := Color("ff5d6c") ## ❤️ la vie unique : le seul rouge du panneau
const VERT := Color("7dff9a") ## 💚 le soin : le même vert que le « −75 % » du combat
const ENCRE := Color(0.06, 0.04, 0.12)
const LARGEUR_CARTE := 214.0

var nombre_record: Label
var legende_record: Label
var records: Label
var plaque: PanelContainer
var coeur: Control
var temps := 0.0


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Survie"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var sous_titre := Label.new()
	sous_titre.text = "Toi contre %d bots, sur un terrain au hasard. Combien de temps tiendras-tu ?" % Partie.SURVIE_BOTS
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.add_theme_font_size_override("font_size", 16)
	sous_titre.add_theme_color_override("font_color", GRIS)
	colonne.add_child(sous_titre)
	# ❤️ Les trois règles, chacune sur sa carte avec son dessin
	var regles := HBoxContainer.new()
	regles.alignment = BoxContainer.ALIGNMENT_CENTER
	regles.add_theme_constant_override("separation", 12)
	colonne.add_child(regles)
	regles.add_child(_carte_regle("vie", "Une seule vie", "pour toi, et une seule\npour chaque bot."))
	regles.add_child(_carte_regle("bots", "Toujours %d bots" % Partie.SURVIE_BOTS, "Un bot tombe ? Un autre\narrive %d secondes après." % int(Partie.SURVIE_DELAI)))
	regles.add_child(_carte_regle("soin", "Bot éliminé : −%d %%" % int(Partie.SURVIE_SOIN), "Tes dégâts baissent à\nchaque bot qui tombe."))
	var echelle := Label.new()
	echelle.text = "Les bots sont de niveau %s, et parfois %s." % [Partie.nom_du_niveau(Partie.SURVIE_NIVEAU), Partie.nom_du_niveau(Partie.SURVIE_NIVEAU_FORT)]
	echelle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	echelle.add_theme_font_size_override("font_size", 14)
	echelle.add_theme_color_override("font_color", ORANGE)
	colonne.add_child(echelle)
	var gains := Label.new()
	gains.text = "+1 pièce toutes les %d secondes tenues, +%d par bot éliminé (%d au plus), et autant de points de ligue." % [int(Partie.SURVIE_SECONDES_PAR_PIECE), Partie.SURVIE_PIECES_BOT, Partie.SURVIE_GAIN_MAX]
	gains.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gains.add_theme_font_size_override("font_size", 14)
	gains.add_theme_color_override("font_color", GRIS)
	colonne.add_child(gains)
	# 🏆 Le record : le cœur qui bat, le temps en grand, sa légende, puis les meilleurs scores
	var bloc := HBoxContainer.new()
	bloc.alignment = BoxContainer.ALIGNMENT_CENTER
	bloc.add_theme_constant_override("separation", 22)
	colonne.add_child(bloc)
	var record := HBoxContainer.new()
	record.add_theme_constant_override("separation", 10)
	record.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bloc.add_child(record)
	coeur = Control.new()
	coeur.custom_minimum_size = Vector2(52.0, 52.0)
	coeur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coeur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coeur.draw.connect(func() -> void:
		var battement := 1.0 + 0.07 * maxf(sin(temps * 5.2), 0.0)
		_dessiner_coeur(coeur, Vector2(26.0, 27.0), 21.0 * battement, ROUGE)
	)
	record.add_child(coeur)
	nombre_record = Label.new()
	nombre_record.add_theme_font_size_override("font_size", 54)
	nombre_record.add_theme_color_override("font_color", ACCENT)
	record.add_child(nombre_record)
	legende_record = Label.new()
	legende_record.add_theme_font_size_override("font_size", 16)
	legende_record.add_theme_color_override("font_color", GRIS)
	legende_record.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	record.add_child(legende_record)
	records = Label.new()
	records.add_theme_font_size_override("font_size", 15)
	records.add_theme_color_override("font_color", GRIS)
	records.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bloc.add_child(records)
	var porte := HBoxContainer.new()
	porte.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_child(porte)
	plaque = _plaque("Commencer", _commencer)
	porte.add_child(plaque)
	var aide := Label.new()
	aide.text = Partie.aide("Entrée : choisir ton combattant et commencer        Échap : retour", "Touche « Commencer » pour choisir ton combattant        " + Partie.AIDE_RETOUR_TACTILE)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aide.add_theme_font_size_override("font_size", 15)
	aide.add_theme_color_override("font_color", GRIS)
	colonne.add_child(aide)


func _process(delta: float) -> void:
	if visible:
		temps += delta
		coeur.queue_redraw() # ❤️ le cœur du record bat


## ❤️ Ouvre le panneau (appelé par le menu principal) : record à jour
func ouvrir() -> void:
	visible = true
	_rafraichir()


func _rafraichir() -> void:
	var meilleur: float = Partie.survie_record
	nombre_record.text = Partie.survie_chrono(meilleur)
	legende_record.text = "ton meilleur\ntemps" if meilleur > 0.0 else "aucun temps\npour l'instant"
	# 🏆 Les meilleurs temps, du plus long au plus court
	var lignes: Array[String] = []
	for k in Partie.survie_records.size():
		var r: Dictionary = Partie.survie_records[k]
		var morceaux: PackedStringArray = String(r.get("date", "")).split("-")
		var date := "%s/%s/%s" % [morceaux[2], morceaux[1], morceaux[0]] if morceaux.size() == 3 else String(r.get("date", ""))
		lignes.append("%d.  %s  ·  %s  ·  %s" % [k + 1, Partie.nom_affiche(String(r.get("perso", ""))), "%s  ·  %s" % [Partie.temps_texte(float(r.get("temps", 0.0))), Partie.survie_texte_bots(int(r.get("bots", 0)))], date])
	records.text = "\n".join(lignes)
	records.visible = not lignes.is_empty()


## ❤️ Entrée ou « Commencer » : le vrai sélecteur de combattant, puis la Survie démarre (menu.gd)
func _commencer() -> void:
	Sons.jouer("valider")
	Partie.ouvrir_selecteur("survie")


## ❤️ Une carte de règle : le dessin à gauche, le titre doré et deux lignes à droite
func _carte_regle(genre: String, titre: String, texte: String) -> PanelContainer:
	var carte := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = FOND_CARTE
	style.border_color = Color(ACCENT, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(10.0)
	carte.add_theme_stylebox_override("panel", style)
	carte.custom_minimum_size = Vector2(LARGEUR_CARTE, 0.0)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	carte.add_child(rangee)
	var dessin := Control.new()
	dessin.custom_minimum_size = Vector2(44.0, 44.0)
	dessin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.draw.connect(func() -> void: _dessiner_regle(dessin, genre))
	rangee.add_child(dessin)
	var textes := VBoxContainer.new()
	textes.add_theme_constant_override("separation", 0)
	rangee.add_child(textes)
	var etiquette := Label.new()
	etiquette.text = titre
	etiquette.add_theme_font_size_override("font_size", 17)
	etiquette.add_theme_color_override("font_color", ACCENT)
	textes.add_child(etiquette)
	var detail := Label.new()
	detail.text = texte
	detail.add_theme_font_size_override("font_size", 13)
	detail.add_theme_color_override("font_color", GRIS)
	textes.add_child(detail)
	return carte


## 🎨 Les trois dessins des règles, dans un carré de 44 px
func _dessiner_regle(c: CanvasItem, genre: String) -> void:
	var centre := Vector2(22.0, 22.0)
	match genre:
		"vie":
			# ❤️ Un seul cœur plein, deux emplacements vides à côté : il n'y en a pas d'autre
			_dessiner_coeur(c, Vector2(15.0, 23.0), 14.0, ROUGE)
			for k in 2:
				c.draw_arc(Vector2(35.0, 14.0 + k * 16.0), 4.5, 0.0, TAU, 16, Color(GRIS, 0.45), 1.5, true)
		"bots":
			# 🤖 Trois têtes de bot côte à côte ; celle qui arrive tombe du ciel, plus pâle
			for k in 3:
				var x := 3.0 + k * 14.0
				var y := 24.0 if k < 2 else 12.0
				c.draw_rect(Rect2(x, y, 11.0, 11.0), ORANGE if k < 2 else Color(ORANGE, 0.55))
				c.draw_rect(Rect2(x + 2.0, y + 3.0, 2.5, 2.5), ENCRE)
				c.draw_rect(Rect2(x + 6.5, y + 3.0, 2.5, 2.5), ENCRE)
			for k in 3:
				c.draw_line(Vector2(36.5, k * 4.0), Vector2(36.5, 2.0 + k * 4.0), Color(ORANGE, 0.7), 1.5)
		"soin":
			# 💚 La jauge de dégâts qui redescend : il n'en reste qu'un fond, la flèche verte pointe vers le bas
			c.draw_rect(Rect2(6.0, 6.0, 14.0, 32.0), Color(GRIS, 0.22))
			c.draw_rect(Rect2(6.0, 28.0, 14.0, 10.0), ORANGE)
			c.draw_rect(Rect2(6.0, 6.0, 14.0, 32.0), Color(GRIS, 0.7), false, 1.5)
			c.draw_rect(Rect2(29.0, 8.0, 5.0, 18.0), VERT)
			c.draw_primitive(PackedVector2Array([Vector2(23.0, 25.0), Vector2(40.0, 25.0), Vector2(31.5, 37.0)]), PackedColorArray([VERT, VERT, VERT]), PackedVector2Array())


## ❤️ Un cœur : deux ronds, une pointe, un reflet
func _dessiner_coeur(c: CanvasItem, centre: Vector2, r: float, couleur: Color) -> void:
	if r < 2.0:
		return # 🛟 (trop petit pour être dessiné : rien, plutôt qu'une forme aplatie)
	c.draw_circle(centre + Vector2(-r * 0.46, -r * 0.32), r * 0.52, couleur)
	c.draw_circle(centre + Vector2(r * 0.46, -r * 0.32), r * 0.52, couleur)
	# 🛟 La pointe est un simple triangle (draw_primitive) : redessinée à chaque image par le cœur
	# qui bat, elle ne passe ni par la triangulation ni par un tampon d'indices
	c.draw_primitive(PackedVector2Array([centre + Vector2(-r * 0.95, -r * 0.1), centre + Vector2(r * 0.95, -r * 0.1), centre + Vector2(0.0, r * 1.02)]), PackedColorArray([couleur, couleur, couleur]), PackedVector2Array())
	c.draw_circle(centre + Vector2(-r * 0.52, -r * 0.44), r * 0.16, Color(1.0, 1.0, 1.0, 0.55))


## ❤️ La plaque « Commencer », cliquable et touchable au doigt
func _plaque(texte: String, action: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.08, 0.7)
	style.border_color = Color(ACCENT, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	p.add_theme_stylebox_override("panel", style)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", 24)
	etiquette.add_theme_color_override("font_color", ACCENT)
	p.add_child(etiquette)
	p.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
	)
	return p


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	if Partie.action_pressee(event, "ui_cancel"):
		Sons.jouer("retour")
		ferme.emit()
	elif Partie.action_pressee(event, "ui_accept"):
		_commencer()
	else:
		return
	Partie.evenement_traite()
