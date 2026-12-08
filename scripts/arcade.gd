extends PanelContainer
## 🕹️ Panneau Arcade du menu principal : sept combats d'affilée, de plus en plus durs, le Roi
## démon pour finir, et le chrono des combats qui tourne. Choisis ton combattant (flèches ou
## clic), puis Entrée ou la plaque « Commencer ». Les cinq meilleurs temps restent affichés.
## Construit par scripts/menu_principal.gd ; la logique est dans scripts/partie.gd (section Arcade).

signal ferme

const ACCENT := Color("f2c14e")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_CARTE_ACTIVE := Color(0.13, 0.1, 0.22, 0.95)
const GRIS := Color(0.8, 0.8, 0.86)
const ORANGE := Color("ff9f6b")
const COLONNES := 8
const SCRIPT_BOUTIQUE := preload("res://scripts/boutique.gd")

var ids: Array[String] = [] ## 🕹️ les combattants débloqués, dans l'ordre du jeu
var cartes: Array = [] ## {id, cadre, sprite}
var selection := 0
var modeles := {} ## id -> sprite modèle (hors de l'arbre), dupliqué pour chaque carte
var noms := {} ## id -> nom affiché (avec ses accents)
var grille: GridContainer
var records: Label
var plaque: PanelContainer


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Arcade"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var sous_titre := Label.new()
	sous_titre.text = "%d combats d'affilée, de plus en plus durs, le Roi démon pour finir. Le chrono tourne : bats ton record !" % Partie.ARCADE_ETAPES.size()
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sous_titre.add_theme_font_size_override("font_size", 16)
	sous_titre.add_theme_color_override("font_color", GRIS)
	colonne.add_child(sous_titre)
	# 🕹️ Les étapes en une ligne : « Très facile · Facile · … · Expert (boss) »
	var noms_etapes: Array[String] = []
	for k in Partie.ARCADE_ETAPES.size():
		var e: Array = Partie.ARCADE_ETAPES[k]
		var n: String = Partie.nom_du_niveau(int(e[0]))
		if int(e[1]) > 1:
			n += " (%d adversaires)" % int(e[1])
		if k == Partie.ARCADE_ETAPES.size() - 1:
			n += " (boss)"
		noms_etapes.append(n)
	var etapes := Label.new()
	etapes.text = "Étapes : " + "  ·  ".join(noms_etapes)
	etapes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etapes.add_theme_font_size_override("font_size", 14)
	etapes.add_theme_color_override("font_color", ORANGE)
	colonne.add_child(etapes)
	var gains := Label.new()
	gains.text = "+%d pièces et +%d XP par combat gagné, +%d pièces et +%d XP pour le boss. Perdre termine l'Arcade." % [Partie.PIECES_ETAPE_ARCADE, Partie.XP_ETAPE_ARCADE, Partie.PIECES_ARCADE_FINIE, Partie.XP_ARCADE_FINIE]
	gains.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gains.add_theme_font_size_override("font_size", 14)
	gains.add_theme_color_override("font_color", GRIS)
	colonne.add_child(gains)
	var choix := Label.new()
	choix.text = "Ton combattant :"
	choix.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choix.add_theme_font_size_override("font_size", 17)
	choix.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(choix)
	grille = GridContainer.new()
	grille.columns = COLONNES
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grille.add_theme_constant_override("h_separation", 6)
	grille.add_theme_constant_override("v_separation", 6)
	colonne.add_child(grille)
	records = Label.new()
	records.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	records.add_theme_font_size_override("font_size", 15)
	records.add_theme_color_override("font_color", GRIS)
	colonne.add_child(records)
	var porte := HBoxContainer.new()
	porte.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_child(porte)
	plaque = _plaque("Commencer", _commencer)
	porte.add_child(plaque)
	var aide := Label.new()
	aide.text = Partie.aide("Flèches : combattant        Entrée : commencer        Échap : retour", "Touche ton combattant, puis « Commencer »        " + Partie.AIDE_RETOUR_TACTILE)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aide.add_theme_font_size_override("font_size", 15)
	aide.add_theme_color_override("font_color", GRIS)
	colonne.add_child(aide)


## 🕹️ Ouvre le panneau (appelé par le menu principal) : combattants à jour, records à jour
func ouvrir() -> void:
	visible = true
	_remplir()
	_rafraichir()


## 🕹️ Les combattants débloqués (la liste change après un achat : refaite à chaque ouverture)
func _remplir() -> void:
	for c in cartes:
		c["cadre"].queue_free()
	cartes = []
	ids.assign(Partie.personnages_debloques())
	for id in ids:
		cartes.append(_carte(id))
	selection = maxi(ids.find(Partie.joueur1), 0)


func _carte(id: String) -> Dictionary:
	var index := cartes.size()
	var cadre := PanelContainer.new()
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	cadre.add_child(colonne)
	var apercu := Control.new()
	apercu.custom_minimum_size = Vector2(84.0, 64.0)
	colonne.add_child(apercu)
	var sprite := _sprite_de(id)
	sprite.position = Vector2(42.0, 62.0)
	sprite.scale = Vector2(0.28, 0.28) * float(sprite.get_meta("facteur_echelle", 1.0))
	apercu.add_child(sprite)
	var nom := Label.new()
	nom.text = _nom_de(id)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 12)
	colonne.add_child(nom)
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			if event.double_click:
				_commencer()
	)
	cadre.mouse_entered.connect(func() -> void: _selectionner(index))
	grille.add_child(cadre)
	return {"id": id, "cadre": cadre, "sprite": sprite}


## 🖼️ Copie du sprite d'un combattant (modèle lu une fois dans sa scène, comme la boutique)
func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var m: Dictionary = SCRIPT_BOUTIQUE.charger_modele(id)
		modeles[id] = m["sprite"]
		noms[id] = m["nom"]
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


func _nom_de(id: String) -> String:
	if not noms.has(id):
		_sprite_de(id).free()
	return String(noms.get(id, Partie.nom_affiche(id)))


func _exit_tree() -> void:
	for id in modeles:
		modeles[id].free()
	modeles.clear()


func _selectionner(index: int) -> void:
	if ids.is_empty():
		return
	var cible := wrapi(index, 0, ids.size())
	if cible != selection:
		Sons.jouer("curseur")
	selection = cible
	_rafraichir()


func _rafraichir() -> void:
	for k in cartes.size():
		var actif := k == selection
		var style := StyleBoxFlat.new()
		style.bg_color = FOND_CARTE_ACTIVE if actif else FOND_CARTE
		style.border_color = ACCENT if actif else Color(1.0, 1.0, 1.0, 0.15)
		style.set_border_width_all(2 if actif else 1)
		style.set_corner_radius_all(10)
		style.set_content_margin_all(4.0)
		cartes[k]["cadre"].add_theme_stylebox_override("panel", style)
		cartes[k]["cadre"].modulate = Color.WHITE if actif else Color(0.85, 0.85, 0.85)
	# 🏆 Les meilleurs temps, du plus rapide au plus lent
	var lignes: Array[String] = []
	if Partie.arcade_records.is_empty():
		lignes.append("Aucun temps pour l'instant : sois le premier à finir l'Arcade !")
	else:
		lignes.append("Meilleurs temps :")
		for k in Partie.arcade_records.size():
			var r: Dictionary = Partie.arcade_records[k]
			var morceaux: PackedStringArray = String(r.get("date", "")).split("-")
			var date := "%s/%s/%s" % [morceaux[2], morceaux[1], morceaux[0]] if morceaux.size() == 3 else String(r.get("date", ""))
			lignes.append("%d.  %s  ·  %s  ·  %s" % [k + 1, _nom_de(String(r.get("perso", ""))), Partie.temps_texte(float(r.get("temps", 0.0))), date])
	lignes.append("Arcades terminées : %d" % Partie.arcade_finies)
	records.text = "\n".join(lignes)


func _commencer() -> void:
	if ids.is_empty():
		return
	Sons.jouer("valider")
	Partie.arcade_commencer(ids[selection])


## 🕹️ La plaque « Commencer », cliquable et touchable au doigt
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
	elif Partie.action_pressee(event, "ui_right"):
		_selectionner(selection + 1)
	elif Partie.action_pressee(event, "ui_left"):
		_selectionner(selection - 1)
	elif Partie.action_pressee(event, "ui_down"):
		_selectionner(selection + COLONNES)
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(selection - COLONNES)
	else:
		return
	get_viewport().set_input_as_handled()
