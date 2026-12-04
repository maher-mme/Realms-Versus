extends PanelContainer
## ⚙️ Panneau Paramètres du menu principal : volumes, plein écran, objets, sensations de coup,
## vies du mode normal, durée et mort subite du mode temps, et la page « Commandes » pour
## changer les touches du clavier et les boutons de la manette du joueur 1.
## (Le mode de jeu lui-même se choisit avant chaque match, voir scripts/menu.gd.)
## Haut / Bas choisit une ligne, Gauche / Droite change la valeur (ou clic sur les
## flèches), Entrée bascule un Oui / Non ou ouvre une page, Échap referme. Chaque
## changement est appliqué et enregistré aussitôt par Partie (user://reglages.cfg).

signal ferme

const ACCENT := Color("f2c14e")
## ⚙️ Lignes dans l'ordre : clé dans Partie, texte, type (pourcent, oui_non, choix, entier, page)
const TOUTES_LIGNES := [
	{"cle": "volume_general", "nom": "Volume général", "type": "pourcent", "pas": 10},
	{"cle": "volume_musique", "nom": "Volume de la musique", "type": "pourcent", "pas": 10},
	{"cle": "volume_effets", "nom": "Volume des effets", "type": "pourcent", "pas": 10},
	{"cle": "plein_ecran", "nom": "Plein écran", "type": "oui_non"},
	{"cle": "tactile", "nom": "Commandes tactiles", "type": "choix", "options": ["Auto", "Oui", "Non"]},
	# ⚙️ Fréquence des objets : l'indice est enregistré dans Partie.frequence_objets
	{"cle": "frequence_objets", "nom": "Objets pendant les combats", "type": "choix", "options": ["Aucun", "Rares", "Normaux", "Fréquents"]},
	{"cle": "effets_coups", "nom": "Secousses et chiffres de dégâts", "type": "oui_non"},
	{"cle": "vies", "nom": "Vies en mode normal", "type": "entier", "min": 1, "max": 5},
	{"cle": "duree_match", "nom": "Durée en mode temps", "type": "choix", "options": ["2 min", "3 min", "5 min"]},
	{"cle": "mort_subite", "nom": "Mort subite à égalité (mode temps)", "type": "oui_non"},
	{"cle": "commandes", "nom": "Commandes (clavier et manette)", "type": "page"},
]
## 🌐 Dans le navigateur, pas de plein écran : Échap (qu'on presse sans arrêt pour revenir en
## arrière) en ferait sortir à chaque fois. La ligne n'est pas proposée.
var LIGNES: Array = TOUTES_LIGNES.filter(func(l: Dictionary) -> bool: return not (OS.has_feature("web") and l["cle"] == "plein_ecran"))

var selection := 0
var lignes: Array = [] ## cadre de chaque ligne
var noms: Array = [] ## étiquette du nom de chaque ligne
var valeurs: Array = [] ## étiquette de la valeur de chaque ligne
var fleches: Array = [] ## [gauche, droite] par ligne
var colonne: VBoxContainer
var defilement: ScrollContainer ## ⚙️ cadre à hauteur fixe dans lequel les lignes défilent
var contenu: VBoxContainer
var titre: Label
var retour: Label
# 🎮 Page des commandes
var page := "reglages" ## reglages ou commandes
var bloc_commandes: VBoxContainer
var lignes_commandes: Array = [] ## {cadre, nom, clavier, manette}
var selection_commande := 0
var colonne_commande := 0 ## 0 = clavier, 1 = manette
var attente := false ## 🎮 on attend la prochaine touche ou le prochain bouton
var ligne_remise: PanelContainer


func _ready() -> void:
	colonne = VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 6)
	add_child(colonne)
	titre = Label.new()
	titre.text = "Paramètres"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	# ⚙️ Les lignes défilent dans un cadre à hauteur fixe : à la molette, ou en suivant la sélection
	defilement = ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(640.0, 430.0)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	contenu = VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 6)
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(contenu)
	for i in LIGNES.size():
		contenu.add_child(_ligne(i))
	_construire_commandes()
	retour = Label.new()
	retour.text = "Échap : retour"
	retour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retour.add_theme_font_size_override("font_size", 16)
	retour.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	colonne.add_child(retour)
	visibility_changed.connect(func() -> void:
		if visible:
			_montrer_page("reglages")
			_selectionner(0)
	)
	_selectionner(0)


func _ligne(index: int) -> PanelContainer:
	var info: Dictionary = LIGNES[index]
	var cadre := PanelContainer.new()
	var rangee := HBoxContainer.new()
	rangee.custom_minimum_size = Vector2(560.0, 0.0)
	rangee.add_theme_constant_override("separation", 10)
	cadre.add_child(rangee)
	var nom := Label.new()
	nom.text = info["nom"]
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.add_theme_font_size_override("font_size", 22)
	rangee.add_child(nom)
	var valeur := Label.new()
	valeur.add_theme_font_size_override("font_size", 22)
	valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	valeur.custom_minimum_size = Vector2(110.0, 0.0)
	var gauche := _fleche("<", index, -1)
	rangee.add_child(gauche)
	rangee.add_child(valeur)
	var droite := _fleche(">", index, 1)
	rangee.add_child(droite)
	if info["type"] == "page":
		gauche.visible = false
		droite.visible = false
		valeur.text = "Ouvrir"
	fleches.append([gauche, droite])
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner(index)
			if info["type"] == "oui_non" or info["type"] == "page":
				_valider()
	)
	lignes.append(cadre)
	noms.append(nom)
	valeurs.append(valeur)
	return cadre


func _fleche(texte: String, index: int, sens: int) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(40.0, 36.0)
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.add_theme_font_size_override("font_size", 22)
	bouton.pressed.connect(func() -> void:
		_selectionner(index)
		_changer(sens)
	)
	return bouton


func _style_ligne(actif: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.1) if actif else Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = ACCENT if actif else Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(2 if actif else 0)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8.0)
	return style


func _selectionner(index: int) -> void:
	selection = wrapi(index, 0, LIGNES.size())
	for k in lignes.size():
		var actif := k == selection
		lignes[k].add_theme_stylebox_override("panel", _style_ligne(actif))
		noms[k].add_theme_color_override("font_color", ACCENT if actif else Color.WHITE)
	if defilement != null and selection < lignes.size():
		_montrer_ligne(lignes[selection]) # ⚙️ la ligne choisie reste à l'écran
	_rafraichir()


## ⚙️ Met à jour le texte des valeurs et l'état des flèches d'après Partie
func _rafraichir() -> void:
	for k in LIGNES.size():
		var info: Dictionary = LIGNES[k]
		if info["type"] == "page":
			continue
		var texte := ""
		match info["type"]:
			"pourcent":
				texte = "%d %%" % int(Partie.get(info["cle"]))
			"oui_non":
				texte = "Oui" if Partie.get(info["cle"]) else "Non"
			"choix":
				var options: Array = info["options"]
				texte = options[clampi(int(Partie.get(info["cle"])), 0, options.size() - 1)]
			"entier":
				texte = str(Partie.get(info["cle"]))
		valeurs[k].text = texte
		var actuel: Variant = Partie.get(info["cle"])
		fleches[k][0].disabled = _valeur_suivante(k, -1) == actuel
		fleches[k][1].disabled = _valeur_suivante(k, 1) == actuel


## ⚙️ Fait défiler jusqu'à une ligne, une fois la mise en page refaite (deux images plus tard :
## juste après un changement de page, les tailles ne sont pas encore connues)
func _montrer_ligne(ligne: Control) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return # ⚙️ (le menu a été remplacé entre-temps : un match en ligne vient de démarrer)
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(ligne) or defilement == null or not ligne.is_visible_in_tree():
		return
	# ⚙️ Position de la ligne dans le contenu qui défile, puis on fait glisser juste ce qu'il faut
	var haut_ligne: float = ligne.global_position.y - contenu.global_position.y
	var bas_ligne: float = haut_ligne + ligne.size.y
	if bas_ligne > float(defilement.scroll_vertical) + defilement.size.y:
		defilement.scroll_vertical = int(bas_ligne - defilement.size.y + 6.0)
	elif haut_ligne < float(defilement.scroll_vertical):
		defilement.scroll_vertical = int(maxf(haut_ligne - 6.0, 0.0))


func _valeur_suivante(k: int, sens: int) -> Variant:
	var info: Dictionary = LIGNES[k]
	var actuel: Variant = Partie.get(info["cle"])
	match info["type"]:
		"pourcent":
			return clampi(int(actuel) + sens * int(info["pas"]), 0, 100)
		"oui_non":
			return sens > 0
		"choix":
			return clampi(int(actuel) + sens, 0, info["options"].size() - 1)
		"entier":
			return clampi(int(actuel) + sens, int(info["min"]), int(info["max"]))
	return actuel


func _changer(sens: int) -> void:
	var info: Dictionary = LIGNES[selection]
	if info["type"] == "page":
		return
	var nouveau: Variant = _valeur_suivante(selection, sens)
	if nouveau != Partie.get(info["cle"]):
		Partie.regler(info["cle"], nouveau)
		Sons.jouer("curseur") # 🔊 (et pour le volume des effets, ça fait entendre le réglage)
	_rafraichir()


## ⚙️ Entrée (ou clic sur la ligne) : bascule un Oui / Non, ou ouvre une page
func _valider() -> void:
	var info: Dictionary = LIGNES[selection]
	if info["type"] == "oui_non":
		Partie.regler(info["cle"], not Partie.get(info["cle"]))
	elif info["type"] == "page":
		Sons.jouer("valider")
		_montrer_page("commandes")
	_rafraichir()


# 🎮 --- Page des commandes --------------------------------------------------------------

func _construire_commandes() -> void:
	bloc_commandes = VBoxContainer.new()
	bloc_commandes.add_theme_constant_override("separation", 4)
	bloc_commandes.visible = false
	contenu.add_child(bloc_commandes)
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 10)
	bloc_commandes.add_child(entete)
	for texte in ["Action", "Clavier", "Manette"]:
		var e := Label.new()
		e.text = texte
		e.add_theme_font_size_override("font_size", 16)
		e.add_theme_color_override("font_color", Color(0.8, 0.8, 0.88))
		e.custom_minimum_size = Vector2(170.0 if texte != "Action" else 190.0, 0.0)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if texte == "Action" else HORIZONTAL_ALIGNMENT_CENTER
		entete.add_child(e)
	for a in Partie.ACTIONS_JOUEUR:
		bloc_commandes.add_child(_ligne_commande(String(a[0]), String(a[1])))
	# 🎮 Dernière ligne : tout remettre d'origine
	ligne_remise = PanelContainer.new()
	var etiquette := Label.new()
	etiquette.text = "Remettre les touches d'origine"
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.add_theme_font_size_override("font_size", 18)
	ligne_remise.add_child(etiquette)
	ligne_remise.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_selectionner_commande(lignes_commandes.size())
			_valider_commande()
	)
	bloc_commandes.add_child(ligne_remise)


func _ligne_commande(action: String, nom_action: String) -> PanelContainer:
	var cadre := PanelContainer.new()
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	cadre.add_child(rangee)
	var nom := Label.new()
	nom.text = nom_action
	nom.custom_minimum_size = Vector2(190.0, 0.0)
	nom.add_theme_font_size_override("font_size", 20)
	rangee.add_child(nom)
	var valeurs_ligne: Array = []
	for type in ["clavier", "manette"]:
		var valeur := PanelContainer.new()
		var texte := Label.new()
		texte.custom_minimum_size = Vector2(150.0, 0.0)
		texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texte.add_theme_font_size_override("font_size", 18)
		valeur.add_child(texte)
		var indice := lignes_commandes.size()
		var col := 0 if type == "clavier" else 1
		valeur.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				colonne_commande = col
				_selectionner_commande(indice)
				_valider_commande()
		)
		rangee.add_child(valeur)
		valeurs_ligne.append(valeur)
	lignes_commandes.append({"cadre": cadre, "nom": nom, "action": action, "cases": valeurs_ligne})
	return cadre


func _montrer_page(nom: String) -> void:
	page = nom
	attente = false
	var reglages := page == "reglages"
	for cadre in lignes:
		cadre.visible = reglages
	bloc_commandes.visible = not reglages
	titre.text = "Paramètres" if reglages else "Commandes du joueur 1"
	retour.text = "Échap : retour" if reglages else "Entrée : changer la touche choisie  ·  Échap : retour"
	if not reglages:
		_selectionner_commande(0)


func _selectionner_commande(index: int) -> void:
	selection_commande = wrapi(index, 0, lignes_commandes.size() + 1)
	for k in lignes_commandes.size():
		var ligne: Dictionary = lignes_commandes[k]
		var actif := k == selection_commande
		ligne["cadre"].add_theme_stylebox_override("panel", _style_ligne(actif))
		ligne["nom"].add_theme_color_override("font_color", ACCENT if actif else Color.WHITE)
		for c in 2:
			var case_valeur: PanelContainer = ligne["cases"][c]
			var texte: Label = case_valeur.get_child(0)
			var choisie := actif and c == colonne_commande
			var style := StyleBoxFlat.new()
			style.bg_color = Color(ACCENT, 0.25) if choisie else Color(1.0, 1.0, 1.0, 0.06)
			style.border_color = ACCENT if choisie else Color(1.0, 1.0, 1.0, 0.15)
			style.set_border_width_all(2)
			style.set_corner_radius_all(8)
			style.set_content_margin_all(4.0)
			case_valeur.add_theme_stylebox_override("panel", style)
			texte.text = "Appuie…" if (choisie and attente) else Partie.nom_touche(String(ligne["action"]), "clavier" if c == 0 else "manette")
			texte.add_theme_color_override("font_color", ACCENT if (choisie and attente) else Color.WHITE)
	ligne_remise.add_theme_stylebox_override("panel", _style_ligne(selection_commande == lignes_commandes.size()))
	if defilement != null:
		_montrer_ligne(ligne_remise if selection_commande >= lignes_commandes.size() else lignes_commandes[selection_commande]["cadre"])


func _valider_commande() -> void:
	if selection_commande >= lignes_commandes.size():
		Partie.remettre_touches()
		Sons.jouer("valider")
		_selectionner_commande(selection_commande)
		return
	attente = true
	Sons.jouer("curseur")
	_selectionner_commande(selection_commande)


## 🎮 Petit message rouge à la place de l'aide du bas, qui s'efface tout seul
func _message(texte: String) -> void:
	retour.text = texte
	retour.add_theme_color_override("font_color", Color("ff6b5e"))
	var attente_message := retour.create_tween()
	attente_message.tween_interval(2.5)
	attente_message.tween_callback(func() -> void:
		retour.remove_theme_color_override("font_color")
		retour.text = "Échap : retour" if page == "reglages" else "Entrée : changer la touche choisie  ·  Échap : retour"
	)


## 🎮 En attente d'une touche : la prochaine touche du clavier (colonne clavier) ou le
## prochain bouton / stick de la manette (colonne manette) devient la commande
func _capturer(event: InputEvent) -> bool:
	# 🎮 Échap annule quelle que soit la colonne (sans manette, la colonne manette bloquait tout)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		attente = false
		return true
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		attente = false # 🎮 (Start = retour partout dans le jeu : il annule aussi ici)
		return true
	if selection_commande >= lignes_commandes.size():
		attente = false # (la ligne « Remettre » n'attend rien)
		return true
	var ligne: Dictionary = lignes_commandes[selection_commande]
	if colonne_commande == 0 and event is InputEventKey and event.pressed and not event.echo:
		attente = false
		if Partie.regler_touche(String(ligne["action"]), "clavier", event):
			Sons.jouer("valider")
		else:
			Sons.jouer("retour")
			_message("Cette touche sert déjà à une autre action")
		return true
	if colonne_commande == 1 and event is InputEventJoypadButton and event.pressed:
		Partie.regler_touche(String(ligne["action"]), "manette", event)
		attente = false
		Sons.jouer("valider")
		return true
	if colonne_commande == 1 and event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
		Partie.regler_touche(String(ligne["action"]), "manette", event)
		attente = false
		Sons.jouer("valider")
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if page == "commandes":
		if attente:
			if _capturer(event):
				_selectionner_commande(selection_commande)
				get_viewport().set_input_as_handled()
			return
		if Partie.action_pressee(event, "ui_cancel"):
			Sons.jouer("retour")
			_montrer_page("reglages")
			_selectionner(selection)
		elif Partie.action_pressee(event, "ui_down"):
			_selectionner_commande(selection_commande + 1)
		elif Partie.action_pressee(event, "ui_up"):
			_selectionner_commande(selection_commande - 1)
		elif Partie.action_pressee(event, "ui_left") or Partie.action_pressee(event, "ui_right"):
			colonne_commande = 1 - colonne_commande
			_selectionner_commande(selection_commande)
		elif Partie.action_pressee(event, "ui_accept"):
			_valider_commande()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if Partie.action_pressee(event, "ui_cancel"):
		visible = false
		ferme.emit()
	elif Partie.action_pressee(event, "ui_down"):
		_selectionner(selection + 1)
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(selection - 1)
	elif Partie.action_pressee(event, "ui_left"):
		_changer(-1)
	elif Partie.action_pressee(event, "ui_right"):
		_changer(1)
	elif Partie.action_pressee(event, "ui_accept"):
		_valider()
	else:
		return
	get_viewport().set_input_as_handled()
