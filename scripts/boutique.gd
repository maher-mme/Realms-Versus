extends PanelContainer
## 🛒 Boutique du menu principal : les combattants qui ne sont pas offerts au départ s'achètent
## avec les pièces gagnées en match (voir Partie.calculer_gain). Une carte par combattant payant :
## portrait, nom, prix ou « Débloqué ». Gauche / Droite (ou survol) pour choisir, Entrée (ou clic)
## pour acheter, Échap pour revenir. Les combattants offerts et les prix sont dans Partie
## (GRATUITS, PRIX).

signal ferme

const ACCENT := Color("f2c14e")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_CARTE_ACTIVE := Color(0.13, 0.1, 0.22, 0.95)
const ROUGE := Color("ff6b5e")
const VERT := Color(0.5, 1.0, 0.6)
const GRIS := Color(0.8, 0.8, 0.86)

var ids: Array[String] = [] ## 🛒 les combattants payants, du moins cher au plus cher
var cartes: Array = [] ## {id, cadre, sprite, prix, cadenas, apercu}
var selection := 0
var solde: Label
var message: Label
var grille: GridContainer ## 🛒 les cartes, cinq par rangée
var defilement: ScrollContainer ## 🛒 la vitrine défile quand il y a plus de deux rangées
var modeles := {} ## id -> sprite modèle (dupliqué pour chaque carte)
var noms := {} ## id -> nom affiché (avec ses accents)
var animation_message: Tween = null
var lignes_defis: Array[Label] = [] ## 🗓️ les trois défis du jour
var ligne_semaine: Label = null ## 📅 le défi de la semaine, sous ceux du jour


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Boutique"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var ligne_solde := ligne_pieces("", 22, Color.WHITE)
	colonne.add_child(ligne_solde)
	solde = ligne_solde.get_meta("etiquette")
	# 🛒 La vitrine défile : deux rangées visibles, la carte choisie est toujours amenée à l'écran
	defilement = ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(740.0, 290.0) # 📱 (assez bas pour un écran de téléphone)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	colonne.add_child(defilement)
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	grille = GridContainer.new()
	grille.columns = 5
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 10)
	defilement.add_child(grille)
	# 🛒 Les combattants payants, du moins cher au plus cher (les gratuits ne sont pas en vitrine)
	for id in Partie.personnages_disponibles():
		if not Partie.GRATUITS.has(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return Partie.prix_de(a) < Partie.prix_de(b))
	for id in ids:
		cartes.append(_carte(id))
	message = Label.new()
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.custom_minimum_size = Vector2(0.0, 28.0)
	message.add_theme_font_size_override("font_size", 19)
	colonne.add_child(message)
	# 🗓️ Les défis du jour : un titre, puis les trois côte à côte, cochés quand c'est fait
	var bloc_defis := VBoxContainer.new()
	bloc_defis.add_theme_constant_override("separation", 2)
	colonne.add_child(bloc_defis)
	var titre_defis := Label.new()
	titre_defis.text = "Défis du jour  (+%d pièces chacun, nouveaux chaque jour)" % Partie.PIECES_DEFI
	titre_defis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre_defis.add_theme_font_size_override("font_size", 17)
	titre_defis.add_theme_color_override("font_color", ACCENT)
	bloc_defis.add_child(titre_defis)
	var rangee_defis := HBoxContainer.new()
	rangee_defis.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee_defis.add_theme_constant_override("separation", 12) # (serré : le panneau ne doit pas toucher le bouton Retour tactile)
	bloc_defis.add_child(rangee_defis)
	for k in Partie.NOMBRE_DEFIS:
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		rangee_defis.add_child(l)
		lignes_defis.append(l)
	# 📅 Le défi de la semaine, plus dur et mieux payé, en dessous
	ligne_semaine = Label.new()
	ligne_semaine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ligne_semaine.add_theme_font_size_override("font_size", 15)
	bloc_defis.add_child(ligne_semaine)
	# 🛒 Deux lignes d'aide courtes (une longue élargirait le panneau jusque sous le bouton Retour tactile)
	var aide := Label.new()
	aide.text = "Un match rapporte %d pièces (%d si tu perds)" % [Partie.PIECES_VICTOIRE, Partie.PIECES_DEFAITE]
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aide.add_theme_font_size_override("font_size", 16)
	aide.add_theme_color_override("font_color", GRIS)
	colonne.add_child(aide)
	var retour := Label.new()
	retour.text = Partie.aide("Entrée : acheter        Échap : retour", "Touche un combattant pour l'acheter        " + Partie.AIDE_RETOUR_TACTILE)
	retour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retour.add_theme_font_size_override("font_size", 16)
	retour.add_theme_color_override("font_color", GRIS)
	colonne.add_child(retour)
	_rafraichir()


## 🛒 Ouvre la vitrine (appelé par le menu principal) et se met à jour
func ouvrir() -> void:
	visible = true
	message.text = ""
	_rafraichir()


func _carte(id: String) -> Dictionary:
	var index := cartes.size()
	var cadre := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	cadre.add_child(colonne)
	var apercu := Control.new()
	apercu.custom_minimum_size = Vector2(118.0, 96.0)
	apercu.mouse_filter = Control.MOUSE_FILTER_IGNORE # 🛒 (le clic sur le portrait va à la carte)
	colonne.add_child(apercu)
	var sprite := _sprite_de(id)
	sprite.position = Vector2(59.0, 92.0)
	sprite.scale = Vector2(0.4, 0.4) * float(sprite.get_meta("facteur_echelle", 1.0))
	apercu.add_child(sprite)
	# 🔒 Le cadenas, en haut à droite du portrait, tant qu'il n'est pas acheté
	var cadenas := Control.new()
	cadenas.set_anchors_preset(Control.PRESET_FULL_RECT)
	cadenas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadenas.draw.connect(func() -> void: dessiner_cadenas(cadenas, Vector2(100.0, 18.0), 22.0, ACCENT))
	apercu.add_child(cadenas)
	var nom := Label.new()
	nom.text = String(noms.get(id, Partie.nom_affiche(id)))
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 16)
	colonne.add_child(nom)
	var ligne_prix := ligne_pieces("", 15, GRIS)
	colonne.add_child(ligne_prix)
	var prix: Label = ligne_prix.get_meta("etiquette")
	prix.set_meta("icone", ligne_prix.get_meta("icone"))
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			_acheter()
	)
	cadre.mouse_entered.connect(func() -> void: _selectionner(index))
	grille.add_child(cadre)
	return {"id": id, "cadre": cadre, "sprite": sprite, "prix": prix, "cadenas": cadenas, "apercu": apercu}


## 🖼️ Le sprite modèle d'un combattant (hors de l'arbre, à dupliquer) et son nom affiché, lus
## dans sa scène ; sert aussi au panneau Arcade. {"sprite": AnimatedSprite2D, "nom": String}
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
	instance.free()
	return {"sprite": sprite, "nom": nom}


## 🖼️ Copie du sprite d'un combattant, comme dans le menu de sélection (voir menu.gd)
func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var m := charger_modele(id)
		modeles[id] = m["sprite"]
		noms[id] = m["nom"]
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


func _exit_tree() -> void:
	for m in modeles.values():
		m.free() # 🖼️ (les modèles ne sont jamais dans l'arbre)


func _selectionner(index: int) -> void:
	if cartes.is_empty():
		return
	var nouvelle := wrapi(index, 0, cartes.size())
	if nouvelle != selection:
		Sons.jouer("curseur")
	selection = nouvelle
	_rafraichir()
	_montrer_carte.call_deferred(cartes[selection]["cadre"])


## 🛒 Fait défiler la vitrine juste ce qu'il faut pour voir la carte choisie
func _montrer_carte(carte: Control) -> void:
	if defilement == null or not is_instance_valid(carte) or not carte.is_inside_tree():
		return
	var haut_carte: float = carte.global_position.y - grille.global_position.y
	var bas_carte: float = haut_carte + carte.size.y
	if bas_carte > float(defilement.scroll_vertical) + defilement.size.y:
		defilement.scroll_vertical = int(bas_carte - defilement.size.y + 4.0)
	elif haut_carte < float(defilement.scroll_vertical):
		defilement.scroll_vertical = int(haut_carte - 4.0)


## 🛒 Solde, et chaque carte : éteinte avec cadenas et prix tant qu'elle n'est pas achetée
func _rafraichir() -> void:
	var n: int = Partie.pieces
	solde.text = "Tu as %d pièce%s" % [n, "" if n == 1 else "s"]
	var defis: Array = Partie.defis_du_jour()
	for k in lignes_defis.size():
		if k < defis.size():
			var fait: bool = bool(defis[k]["fait"])
			lignes_defis[k].text = ("•  " if fait else "–  ") + String(defis[k]["texte"]) # (la police du jeu n'a pas de cases à cocher)
			lignes_defis[k].add_theme_color_override("font_color", VERT if fait else GRIS)
		else:
			lignes_defis[k].text = ""
	var semaine: Dictionary = Partie.defi_de_la_semaine()
	var fait_semaine := bool(semaine["fait"])
	var etat := "•  réussi" if fait_semaine else "(%d / %d)" % [int(semaine["progres"]), int(semaine["param"])]
	ligne_semaine.text = "Défi de la semaine (+%d pièces, +%d points, 1 étoile) :  %s  %s" % [Partie.PIECES_DEFI_SEMAINE, Partie.XP_DEFI_SEMAINE, String(semaine["texte"]), etat]
	ligne_semaine.add_theme_color_override("font_color", VERT if fait_semaine else Color("ffd36b"))
	for k in cartes.size():
		var c: Dictionary = cartes[k]
		var id: String = c["id"]
		var achete: bool = Partie.est_debloque(id)
		var prix: int = Partie.prix_de(id)
		c["sprite"].modulate = Color.WHITE if achete else Color(0.3, 0.3, 0.38)
		c["cadenas"].visible = not achete
		c["prix"].text = "Débloqué" if achete else "%d pièces" % prix
		c["prix"].get_meta("icone").visible = not achete
		c["prix"].add_theme_color_override("font_color", VERT if achete else (ACCENT if n >= prix else GRIS))
		c["cadre"].add_theme_stylebox_override("panel", _style(k == selection, achete))
		c["cadre"].modulate = Color.WHITE if k == selection else Color(0.85, 0.85, 0.85)


func _style(actif: bool, achete: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = FOND_CARTE_ACTIVE if actif else FOND_CARTE
	var couleur := VERT if achete else ACCENT
	s.border_color = Color.WHITE if actif else Color(couleur, 0.8)
	s.set_border_width_all(4 if actif else 2)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(8.0)
	s.shadow_color = Color(couleur, 0.45) if actif else Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 14 if actif else 6
	s.shadow_offset = Vector2(0.0, 3.0)
	return s


## 🛒 Achète le combattant sélectionné si on a assez de pièces
func _acheter() -> void:
	if cartes.is_empty():
		return
	var id: String = ids[selection]
	var nom := String(noms.get(id, Partie.nom_affiche(id)))
	if Partie.est_debloque(id):
		Sons.jouer("curseur")
		_dire("%s est déjà dans tes combattants." % nom, GRIS)
		return
	var manque: int = Partie.prix_de(id) - Partie.pieces
	if manque > 0:
		Sons.jouer("retour")
		_dire("Il te manque %d pièce%s pour %s." % [manque, "" if manque == 1 else "s", nom], ROUGE)
		return
	if not Partie.acheter(id):
		return
	Sons.jouer("ultime_pret")
	_dire("%s rejoint tes combattants !" % nom, VERT)
	_etincelles(cartes[selection]["apercu"])
	_rafraichir()


## 🛒 Petit message sous les cartes, qui s'efface tout seul
func _dire(texte: String, couleur: Color) -> void:
	message.text = texte
	message.add_theme_color_override("font_color", couleur)
	if animation_message != null:
		animation_message.kill()
	animation_message = message.create_tween()
	animation_message.tween_interval(3.0)
	animation_message.tween_callback(func() -> void: message.text = "")


## ✨ Étincelles de toutes les couleurs sur la carte achetée
func _etincelles(apercu: Control) -> void:
	var p := CPUParticles2D.new()
	p.position = apercu.size * 0.5
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 36
	p.lifetime = 0.9
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0.0, 500.0)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = ACCENT
	p.hue_variation_min = -0.5
	p.hue_variation_max = 0.5
	apercu.add_child(p)
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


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
	var sombre := Color(0.08, 0.05, 0.12, 0.95)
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
