extends PanelContainer
## ⚙️ Panneau Paramètres du menu principal : volumes, plein écran, objets, sensations de coup,
## vies du mode normal, durée et mort subite du mode temps, et des pages : « Commandes » pour
## changer les touches du clavier et les boutons de la manette du joueur 1, « Sauvegarde en
## ligne » (le code qui partage la progression entre appareils) et « Signaler un problème »
## (un message envoyé au créateur du jeu, dans la base Firebase) ; et « Crédits » (scripts/menus/credits.gd).
## (Le mode de jeu lui-même se choisit avant chaque match, voir scripts/menus/menu.gd.)
## Haut / Bas choisit une ligne, Gauche / Droite change la valeur (ou clic sur les
## flèches), Entrée bascule un Oui / Non ou ouvre une page, Échap referme. Chaque
## changement est appliqué et enregistré aussitôt par Partie (user://reglages.cfg).

signal ferme
signal autre_jeu ## 🏠 la ligne « Du même créateur » : le menu principal montre l'image du jeu

const ACCENT := Color("f2c14e")
const VERT := Color(0.5, 1.0, 0.6)
const SCRIPT_SAUVEGARDE := preload("res://scripts/coeur/sauvegarde_en_ligne.gd")
const SCRIPT_CREDITS := preload("res://scripts/menus/credits.gd")
## ⚙️ Lignes dans l'ordre : clé dans Partie, texte, type (pourcent, oui_non, choix, entier, page)
const TOUTES_LIGNES := [
	{"cle": "volume_general", "nom": "Volume général", "type": "pourcent", "pas": 10},
	{"cle": "volume_musique", "nom": "Volume de la musique", "type": "pourcent", "pas": 10},
	{"cle": "volume_effets", "nom": "Volume des effets", "type": "pourcent", "pas": 10},
	{"cle": "plein_ecran", "nom": "Plein écran", "type": "oui_non"},
	{"cle": "effets_coups", "nom": "Secousses et chiffres de dégâts", "type": "oui_non"},
	{"cle": "tactile", "nom": "Commandes tactiles", "type": "choix", "options": ["Auto", "Oui", "Non"]},
	{"cle": "commandes", "nom": "Touches du clavier et de la manette", "type": "page"},
	# ⚙️ Fréquence des objets : l'indice est enregistré dans Partie.frequence_objets
	{"cle": "frequence_objets", "nom": "Objets pendant les combats", "type": "choix", "options": ["Aucun", "Rares", "Normaux", "Fréquents"]},
	{"cle": "vies", "nom": "Vies en mode normal", "type": "entier", "min": 1, "max": 5},
	{"cle": "duree_match", "nom": "Durée en mode temps", "type": "choix", "options": ["2 min", "3 min", "5 min"]},
	{"cle": "mort_subite", "nom": "Mort subite à égalité (mode temps)", "type": "oui_non"},
	{"cle": "sauvegarde", "nom": "Sauvegarde en ligne (même progression partout)", "type": "page"},
	{"cle": "signaler", "nom": "Signaler un problème", "type": "page"},
	{"cle": "credits", "nom": "Crédits et licences", "type": "page"},
	# 🏠 Pas une page du panneau : le menu principal ouvre son cadre « Du même créateur »
	{"cle": "autre_jeu", "nom": "Du même créateur : Cuberra Isles", "type": "page"},
]
## 🗂️ Les rubriques : leur titre s'affiche au-dessus de la première ligne qui leur appartient
## (si cette ligne manque, comme le plein écran sur le web, le titre passe à la suivante)
const RUBRIQUES := [
	["Son", ["volume_general", "volume_musique", "volume_effets"]],
	["Affichage", ["plein_ecran", "effets_coups"]],
	["Commandes", ["tactile", "commandes"]],
	["Combats", ["frequence_objets", "vies", "duree_match", "mort_subite"]],
	["Compte et aide", ["sauvegarde", "signaler"]],
	["À propos", ["credits", "autre_jeu"]],
]
## 🌐 Dans le navigateur, pas de plein écran : Échap (qu'on presse sans arrêt pour revenir en
## arrière) en ferait sortir à chaque fois. La ligne n'est pas proposée.
var LIGNES: Array = TOUTES_LIGNES.filter(func(l: Dictionary) -> bool: return not (OS.has_feature("web") and l["cle"] == "plein_ecran"))

var selection := 0
var lignes: Array = [] ## cadre de chaque ligne
var titres_rubriques: Array = [] ## 🗂️ les titres de rubrique (cachés hors de la page des réglages)
var noms: Array = [] ## étiquette du nom de chaque ligne
var valeurs: Array = [] ## étiquette de la valeur de chaque ligne
var fleches: Array = [] ## [gauche, droite] par ligne
var colonne: VBoxContainer
var defilement: ScrollContainer ## ⚙️ cadre à hauteur fixe dans lequel les lignes défilent
var contenu: VBoxContainer
var titre: Label
var retour: Label
# 🎮 Page des commandes
var page := "reglages" ## reglages, commandes, sauvegarde, signaler ou credits
var bloc_commandes: VBoxContainer
var lignes_commandes: Array = [] ## {cadre, nom, clavier, manette}
var selection_commande := 0
var colonne_commande := 0 ## 0 = clavier, 1 = manette
var attente := false ## 🎮 on attend la prochaine touche ou le prochain bouton
var ligne_remise: PanelContainer
# ☁️ Page de la sauvegarde en ligne
var bloc_sauvegarde: VBoxContainer
var etiquette_code_sauvegarde: Label
var etat_sauvegarde: Label
var champ_code_sauvegarde: LineEdit
var lignes_sauvegarde: Array = [] ## cadres sélectionnables : Copier, le champ, Valider
var selection_sauvegarde := 0
# 📣 Page « Signaler un problème »
var bloc_signalement: VBoxContainer
var champ_signalement: TextEdit
var etat_signalement: Label
var lignes_signalement: Array = [] ## le champ, Envoyer
var selection_signalement := 0
var http_signalement: HTTPRequest
var envoi_signalement_en_cours := false
var bloc_credits: VBoxContainer ## 🎬 page « Crédits » (scripts/menus/credits.gd)


func _ready() -> void:
	Partie.reglage_change.connect(func(_cle: String) -> void: _rafraichir()) # 🖥️ (F11 pendant que la page est ouverte)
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
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	contenu = VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 6)
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(contenu)
	var rubriques_posees := {}
	for i in LIGNES.size():
		for r: Array in RUBRIQUES:
			if not rubriques_posees.has(r[0]) and (r[1] as Array).has(LIGNES[i]["cle"]):
				rubriques_posees[r[0]] = true
				var t := _titre_rubrique(String(r[0]), titres_rubriques.is_empty())
				titres_rubriques.append(t)
				contenu.add_child(t)
		contenu.add_child(_ligne(i))
	_construire_commandes()
	_construire_sauvegarde()
	_construire_signalement()
	bloc_credits = SCRIPT_CREDITS.new()
	bloc_credits.visible = false
	bloc_credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bloc_credits.defilement = defilement
	contenu.add_child(bloc_credits)
	retour = Label.new()
	retour.text = Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)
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


## 🗂️ Un titre de rubrique : le mot en doré entre deux filets fins (comme dans les Crédits)
func _titre_rubrique(texte: String, premier: bool) -> Control:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 0)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not premier:
		var espace := Control.new()
		espace.custom_minimum_size = Vector2(0.0, 8.0)
		espace.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bloc.add_child(espace)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 12)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc.add_child(rangee)
	rangee.add_child(_filet(true))
	var mot := Label.new()
	mot.text = texte
	mot.add_theme_font_size_override("font_size", 18)
	mot.add_theme_color_override("font_color", ACCENT)
	mot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rangee.add_child(mot)
	rangee.add_child(_filet(false))
	return bloc


func _filet(vers_la_droite: bool) -> Control:
	var filet := Control.new()
	filet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filet.draw.connect(func() -> void:
		var y := filet.size.y * 0.5 + 1.0
		var couleurs := PackedColorArray([Color(ACCENT, 0.0), Color(ACCENT, 0.55)] if vers_la_droite else [Color(ACCENT, 0.55), Color(ACCENT, 0.0)])
		filet.draw_polyline_colors(PackedVector2Array([Vector2(0.0, y), Vector2(filet.size.x, y)]), couleurs, 2.0, true)
	)
	return filet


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
	# 🗂️ La première ligne d'une rubrique remonte avec son titre
	var avant := ligne.get_index() - 1
	if avant >= 0 and titres_rubriques.has(ligne.get_parent().get_child(avant)):
		haut_ligne = (ligne.get_parent().get_child(avant) as Control).global_position.y - contenu.global_position.y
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
		if info["cle"] == "autre_jeu":
			autre_jeu.emit()
		else:
			_montrer_page(String(info["cle"]))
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
	for t: Control in titres_rubriques:
		t.visible = reglages
	bloc_commandes.visible = page == "commandes"
	bloc_sauvegarde.visible = page == "sauvegarde"
	bloc_signalement.visible = page == "signaler"
	bloc_credits.visible = page == "credits"
	retour.remove_theme_color_override("font_color")
	retour.text = _texte_retour()
	match page:
		"commandes":
			titre.text = "Commandes du joueur 1"
			_selectionner_commande(0)
		"sauvegarde":
			titre.text = "Sauvegarde en ligne"
			_rafraichir_sauvegarde()
			_selectionner_sauvegarde(0)
		"signaler":
			titre.text = "Signaler un problème"
			_selectionner_signalement(0)
		"credits":
			titre.text = "Crédits"
			bloc_credits.ouvrir()
		_:
			titre.text = "Paramètres"


## ⚙️ L'aide du bas selon la page
func _texte_retour() -> String:
	match page:
		"commandes":
			return Partie.aide("Entrée : changer la touche choisie  ·  Échap : retour", "Touche une case pour changer sa touche  ·  " + Partie.AIDE_RETOUR_TACTILE)
		"sauvegarde", "signaler":
			return Partie.aide("Entrée : choisir  ·  Échap : retour", "Touche une ligne pour choisir  ·  " + Partie.AIDE_RETOUR_TACTILE)
		"credits":
			return SCRIPT_CREDITS.texte_aide()
	return Partie.aide("Échap : retour", "Touche une ligne ou ses flèches  ·  " + Partie.AIDE_RETOUR_TACTILE)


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


## 🎮 Petit message (rouge, ou de la couleur donnée) à la place de l'aide du bas, qui s'efface tout seul
func _message(texte: String, couleur := Color("ff6b5e")) -> void:
	retour.text = texte
	retour.add_theme_color_override("font_color", couleur)
	var attente_message := retour.create_tween()
	attente_message.tween_interval(2.5)
	attente_message.tween_callback(func() -> void:
		retour.remove_theme_color_override("font_color")
		retour.text = _texte_retour()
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
				Partie.evenement_traite()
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
		Partie.evenement_traite()
		return
	if page == "sauvegarde" or page == "signaler":
		_clavier_page_texte(event)
		return
	if page == "credits":
		if Partie.action_pressee(event, "ui_cancel"):
			Sons.jouer("retour")
			_montrer_page("reglages")
			_selectionner(selection)
		elif not bloc_credits.touche(event):
			return
		Partie.evenement_traite()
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
	Partie.evenement_traite()


# ☁️ --- Page de la sauvegarde en ligne ------------------------------------------------------

func _construire_sauvegarde() -> void:
	bloc_sauvegarde = VBoxContainer.new()
	bloc_sauvegarde.add_theme_constant_override("separation", 8)
	bloc_sauvegarde.visible = false
	contenu.add_child(bloc_sauvegarde)
	bloc_sauvegarde.add_child(_etiquette_page("Ta progression (pièces, combattants, stats, défis, pseudo) est copiée en ligne sous ce code. Sur un autre appareil (navigateur, PC, tablette), tape ce code ici : les deux joueront sur la même sauvegarde.", 17, Color(0.85, 0.85, 0.9)))
	etiquette_code_sauvegarde = Label.new()
	etiquette_code_sauvegarde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette_code_sauvegarde.add_theme_font_size_override("font_size", 34)
	etiquette_code_sauvegarde.add_theme_color_override("font_color", Color.WHITE)
	bloc_sauvegarde.add_child(etiquette_code_sauvegarde)
	etat_sauvegarde = _etiquette_page("", 16, ACCENT)
	bloc_sauvegarde.add_child(etat_sauvegarde)
	bloc_sauvegarde.add_child(_ligne_page(lignes_sauvegarde, "Copier mon code", _copier_code_sauvegarde, _selectionner_sauvegarde))
	# ⌨️ Le champ pour taper le code d'un autre appareil
	var cadre := PanelContainer.new()
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	cadre.add_child(rangee)
	var nom := Label.new()
	nom.text = "Code d'un autre appareil :"
	nom.add_theme_font_size_override("font_size", 20)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rangee.add_child(nom)
	champ_code_sauvegarde = LineEdit.new()
	Partie.preparer_champ(champ_code_sauvegarde)
	champ_code_sauvegarde.placeholder_text = "ABCD-EFGH-JKLM-NPQR"
	champ_code_sauvegarde.max_length = 19
	champ_code_sauvegarde.custom_minimum_size = Vector2(260.0, 0.0)
	champ_code_sauvegarde.add_theme_font_size_override("font_size", 20)
	champ_code_sauvegarde.text_submitted.connect(func(_t: String) -> void: _lier_code_sauvegarde())
	champ_code_sauvegarde.focus_entered.connect(func() -> void: _selectionner_sauvegarde(1))
	rangee.add_child(champ_code_sauvegarde)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			champ_code_sauvegarde.grab_focus()
	)
	lignes_sauvegarde.append(cadre)
	bloc_sauvegarde.add_child(cadre)
	bloc_sauvegarde.add_child(_ligne_page(lignes_sauvegarde, "Utiliser ce code", _lier_code_sauvegarde, _selectionner_sauvegarde))
	if Partie.sauvegarde_en_ligne != null:
		Partie.sauvegarde_en_ligne.etat_change.connect(func(_texte: String) -> void: _rafraichir_sauvegarde())


## ⚙️ Une étiquette centrée qui va à la ligne (pages sauvegarde et signalement)
func _etiquette_page(texte: String, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


## ⚙️ Une ligne-bouton (Entrée ou clic) pour une page : elle s'ajoute à la liste donnée
func _ligne_page(liste: Array, texte: String, action: Callable, selectionner: Callable) -> PanelContainer:
	var cadre := PanelContainer.new()
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	cadre.add_child(l)
	var index := liste.size()
	cadre.set_meta("action", action)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			selectionner.call(index)
			action.call()
	)
	liste.append(cadre)
	return cadre


func _selectionner_sauvegarde(index: int) -> void:
	selection_sauvegarde = wrapi(index, 0, lignes_sauvegarde.size())
	for k in lignes_sauvegarde.size():
		lignes_sauvegarde[k].add_theme_stylebox_override("panel", _style_ligne(k == selection_sauvegarde))


func _rafraichir_sauvegarde() -> void:
	if etiquette_code_sauvegarde == null or Partie.sauvegarde_en_ligne == null:
		return
	etiquette_code_sauvegarde.text = SCRIPT_SAUVEGARDE.joli(Partie.code_sauvegarde) if Partie.code_sauvegarde != "" else "(pas encore de code)"
	var etat := String(Partie.sauvegarde_en_ligne.etat)
	etat_sauvegarde.text = etat if etat != "" else "Copie en ligne automatique après chaque changement."


func _copier_code_sauvegarde() -> void:
	if Partie.code_sauvegarde == "":
		return
	DisplayServer.clipboard_set(SCRIPT_SAUVEGARDE.joli(Partie.code_sauvegarde))
	Sons.jouer("valider")
	_message("Code copié !", VERT)


## ☁️ Le joueur a tapé le code d'un autre appareil : on s'y lie (la copie en ligne arrive)
func _lier_code_sauvegarde() -> void:
	var code: String = SCRIPT_SAUVEGARDE.propre(champ_code_sauvegarde.text)
	if code == "":
		_message("Un code fait 16 lettres ou chiffres (ex. ABCD-EFGH-JKLM-NPQR)")
		return
	champ_code_sauvegarde.release_focus()
	if code == Partie.code_sauvegarde:
		_message("C'est déjà ton code", VERT)
		return
	Sons.jouer("valider")
	champ_code_sauvegarde.text = ""
	Partie.sauvegarde_en_ligne.lier(code)
	_rafraichir_sauvegarde()


# 📣 --- Page « Signaler un problème » ------------------------------------------------------

func _construire_signalement() -> void:
	bloc_signalement = VBoxContainer.new()
	bloc_signalement.add_theme_constant_override("separation", 8)
	bloc_signalement.visible = false
	contenu.add_child(bloc_signalement)
	bloc_signalement.add_child(_etiquette_page("Un bug, un plantage, quelque chose de bizarre ? Décris ce que tu faisais et ce qui s'est passé. Le message n'est lu que par le créateur du jeu.", 17, Color(0.85, 0.85, 0.9)))
	var cadre := PanelContainer.new()
	champ_signalement = TextEdit.new()
	Partie.preparer_champ(champ_signalement)
	champ_signalement.placeholder_text = "Décris le problème ici…"
	champ_signalement.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	champ_signalement.custom_minimum_size = Vector2(580.0, 150.0)
	champ_signalement.add_theme_font_size_override("font_size", 18)
	champ_signalement.focus_entered.connect(func() -> void: _selectionner_signalement(0))
	cadre.add_child(champ_signalement)
	lignes_signalement.append(cadre)
	bloc_signalement.add_child(cadre)
	bloc_signalement.add_child(_ligne_page(lignes_signalement, "Envoyer", _envoyer_signalement, _selectionner_signalement))
	etat_signalement = _etiquette_page("", 16, ACCENT)
	bloc_signalement.add_child(etat_signalement)
	http_signalement = HTTPRequest.new()
	http_signalement.timeout = 15.0
	add_child(http_signalement)
	http_signalement.request_completed.connect(_sur_signalement_envoye)


func _selectionner_signalement(index: int) -> void:
	selection_signalement = wrapi(index, 0, lignes_signalement.size())
	for k in lignes_signalement.size():
		lignes_signalement[k].add_theme_stylebox_override("panel", _style_ligne(k == selection_signalement))


## 📣 Envoi dans la base Firebase (signalements/, lisible seulement depuis la console Firebase)
func _envoyer_signalement() -> void:
	var texte := champ_signalement.text.strip_edges()
	if texte.length() < 5:
		_message("Écris d'abord ce qui ne va pas")
		return
	if envoi_signalement_en_cours:
		return
	champ_signalement.release_focus()
	var corps := {
		"texte": texte.left(2000),
		"version": String(Partie.reseau.VERSION_JEU),
		"plateforme": OS.get_name(),
		"date": {".sv": "timestamp"},
		"code": Partie.pseudo, # 📣 ton pseudo s'il y en a un (le champ s'appelle « code » dans la base, 16 signes max)
	}
	var erreur := http_signalement.request(String(Partie.reseau.URL_FIREBASE) + "/signalements.json", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(corps))
	if erreur != OK:
		_message("Impossible d'envoyer (pas de réseau ?)")
		return
	envoi_signalement_en_cours = true
	etat_signalement.text = "Envoi…"


func _sur_signalement_envoye(resultat: int, code: int, _entetes: PackedStringArray, _corps: PackedByteArray) -> void:
	envoi_signalement_en_cours = false
	if resultat == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
		champ_signalement.text = ""
		etat_signalement.text = "Merci ! Ton message est parti."
		Sons.jouer("valider")
	else:
		etat_signalement.text = "Envoi raté (%s). Réessaie plus tard." % ("code %d" % code if code > 0 else "réseau")


# ⌨️ --- Clavier des pages sauvegarde et signalement -------------------------------------------

func _clavier_page_texte(event: InputEvent) -> void:
	var champ: Control = champ_signalement
	if page == "sauvegarde":
		champ = champ_code_sauvegarde
	var liste: Array = lignes_sauvegarde if page == "sauvegarde" else lignes_signalement
	var selectionner: Callable = _selectionner_sauvegarde if page == "sauvegarde" else _selectionner_signalement
	var index_champ := 1 if page == "sauvegarde" else 0
	var selection_page := selection_sauvegarde if page == "sauvegarde" else selection_signalement
	if Partie.action_pressee(event, "ui_cancel"):
		if champ.has_focus():
			champ.release_focus()
		else:
			Sons.jouer("retour")
			_montrer_page("reglages")
			_selectionner(selection)
	elif champ.has_focus():
		return # ⌨️ le champ garde le clavier (Entrée passe par lui)
	elif Partie.action_pressee(event, "ui_down"):
		selectionner.call(selection_page + 1)
	elif Partie.action_pressee(event, "ui_up"):
		selectionner.call(selection_page - 1)
	elif Partie.action_pressee(event, "ui_accept"):
		if selection_page == index_champ:
			champ.grab_focus()
		else:
			liste[selection_page].get_meta("action").call()
	else:
		return
	Partie.evenement_traite()
