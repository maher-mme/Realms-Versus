extends CanvasLayer
## 📱 Commandes tactiles (téléphone, tablette, écran tactile) : un joystick à gauche là où le pouce
## se pose, de gros boutons ronds à droite. Elles n'apparaissent que sur un écran tactile (ou si le
## réglage « Commandes tactiles » est sur Oui) et envoient les mêmes actions que le clavier, donc le
## reste du jeu ne sait pas qu'on joue au doigt.
##  - En combat : joystick = p1_gauche/droite/haut/bas, boutons Attaque, Spécial, Saut, Garde,
##    Ultime, et Pause en haut à droite.
##  - Dans les menus (et la pause, les résultats) : joystick = ui_left/right/up/down (une poussée
##    = un appui), boutons Entrée (ui_accept) et Retour (ui_cancel).

const RAYON_STICK := 78.0
const RAYON_POUCE := 32.0
const ZONE_STICK := Rect2(0.0, 0.2, 0.42, 0.8) ## (part de l'écran, à gauche) où le joystick peut naître
const FOND := Color(0.06, 0.05, 0.12, 0.5)
const BORD := Color(1.0, 1.0, 1.0, 0.55)
const APPUYE := Color("f2c14e", 0.65)
const ACCENT := Color("f2c14e")

## 📱 Boutons du combat : action, position depuis le coin bas-droit (ou haut-droit), rayon, étiquette
## (tous au-dessus des pancartes de dégâts, qui occupent le bas de l'écran)
const BOUTONS_COMBAT := [
	{"action": "p1_attaque", "coin": "bas", "a": Vector2(-120.0, -250.0), "rayon": 54.0, "texte": "A", "couleur": Color("ff6b5e")},
	{"action": "p1_special", "coin": "bas", "a": Vector2(-240.0, -200.0), "rayon": 46.0, "texte": "S", "couleur": Color("7fc8ff")},
	{"action": "p1_saut", "coin": "bas", "a": Vector2(-230.0, -325.0), "rayon": 44.0, "texte": "↑", "couleur": Color("8dff9c")},
	{"action": "p1_garde", "coin": "bas", "a": Vector2(-100.0, -375.0), "rayon": 40.0, "texte": "G", "couleur": Color("d9d9d9")},
	{"action": "p1_ultime", "coin": "bas", "a": Vector2(-340.0, -290.0), "rayon": 36.0, "texte": "U", "couleur": Color("e08dff")},
	{"action": "ui_cancel", "coin": "haut", "a": Vector2(-60.0, 60.0), "rayon": 28.0, "texte": "II", "couleur": Color.WHITE},
]
## 📱 Boutons des menus
const BOUTONS_MENU := [
	{"action": "ui_accept", "coin": "bas", "a": Vector2(-120.0, -250.0), "rayon": 54.0, "texte": "OK", "couleur": Color("8dff9c")},
	{"action": "ui_cancel", "coin": "bas", "a": Vector2(-245.0, -200.0), "rayon": 44.0, "texte": "←", "couleur": Color("ff6b5e")},
]
const DIRECTIONS_COMBAT := ["p1_gauche", "p1_droite", "p1_haut", "p1_bas"]
const DIRECTIONS_MENU := ["ui_left", "ui_right", "ui_up", "ui_down"]

var toile: Control
var en_combat := false ## 📱 vrai pendant un match en cours (pas en pause, pas aux résultats)
var doigt_stick := -1 ## index du doigt sur le joystick (-1 : aucun)
var origine_stick := Vector2.ZERO
var position_stick := Vector2.ZERO
var poussee := Vector2.ZERO
var appuis := {} ## doigt -> action
var directions_tenues := {} ## 📱 menus : action de direction -> true tant que la poussée dure
var force := false ## 🧪 pour les tests : affiché même sans écran tactile


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	toile = Control.new()
	toile.name = "Toile"
	toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toile.draw.connect(_dessiner)
	add_child(toile)
	visible = false


## 📱 Affichées sur un écran tactile (réglage « Auto »), ou si le réglage dit Oui
func voulues() -> bool:
	if force:
		return true
	match Partie.tactile:
		1:
			return true
		2:
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("android") or OS.has_feature("ios")


func _process(_delta: float) -> void:
	var montre := voulues()
	if montre != visible:
		if not montre:
			_tout_relacher()
		visible = montre
	if not visible:
		return
	var combat := _combat_en_cours()
	if combat != en_combat:
		_tout_relacher() # 📱 (les boutons changent de sens : on repart de zéro)
		en_combat = combat
	toile.queue_redraw()


## 📱 La scène courante est un combat en cours : ni en pause, ni à l'écran des résultats
func _combat_en_cours() -> bool:
	var scene := get_tree().current_scene
	if scene == null or scene.get_script() == null or not String(scene.get_script().resource_path).ends_with("combat.gd"):
		return false
	if get_tree().paused:
		return false
	var hud: Node = scene.get_node_or_null("HUD")
	if hud != null and bool(hud.get("fini")):
		return false
	return true


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_doigt_pose(event.index, event.position)
		else:
			_doigt_leve(event.index)
	elif event is InputEventScreenDrag and event.index == doigt_stick:
		position_stick = event.position
		_pousser()
		get_viewport().set_input_as_handled()


func _boutons() -> Array:
	return BOUTONS_COMBAT if en_combat else BOUTONS_MENU


func _doigt_pose(doigt: int, ou: Vector2) -> void:
	for b: Dictionary in _boutons():
		if ou.distance_to(_centre(b)) <= float(b["rayon"]) + 12.0:
			appuis[doigt] = b["action"]
			_envoyer(String(b["action"]), true)
			get_viewport().set_input_as_handled()
			return
	var vue := toile.size
	var zone := Rect2(ZONE_STICK.position * vue, ZONE_STICK.size * vue)
	if doigt_stick == -1 and zone.has_point(ou):
		doigt_stick = doigt
		origine_stick = ou
		position_stick = ou
		_pousser()
		get_viewport().set_input_as_handled()


func _doigt_leve(doigt: int) -> void:
	if appuis.has(doigt):
		_envoyer(String(appuis[doigt]), false)
		appuis.erase(doigt)
	if doigt == doigt_stick:
		doigt_stick = -1
		_pousser()


func _tout_relacher() -> void:
	for doigt: int in appuis.keys():
		_envoyer(String(appuis[doigt]), false)
	appuis.clear()
	doigt_stick = -1
	_pousser()


## 📱 Le joystick : en combat il appuie les directions plus ou moins fort ; dans les menus, une
## poussée franche compte pour un appui (relâché quand le pouce revient au centre)
func _pousser() -> void:
	poussee = Vector2.ZERO
	if doigt_stick != -1:
		poussee = ((position_stick - origine_stick) / RAYON_STICK).limit_length(1.0)
		if poussee.length() < 0.18:
			poussee = Vector2.ZERO # (le pouce tremble un peu)
	if en_combat:
		for d: String in directions_tenues.keys():
			_envoyer(d, false)
		directions_tenues.clear()
		var forces := [-poussee.x, poussee.x, -poussee.y, poussee.y]
		for i in 4:
			if forces[i] > 0.0:
				Input.action_press(DIRECTIONS_COMBAT[i], float(forces[i]))
			else:
				Input.action_release(DIRECTIONS_COMBAT[i])
	else:
		for d in DIRECTIONS_COMBAT:
			Input.action_release(d)
		var forces := [-poussee.x, poussee.x, -poussee.y, poussee.y]
		for i in 4:
			var action: String = DIRECTIONS_MENU[i]
			var tenue := directions_tenues.has(action)
			if forces[i] > 0.6 and not tenue:
				directions_tenues[action] = true
				_envoyer(action, true)
			elif forces[i] < 0.35 and tenue:
				directions_tenues.erase(action)
				_envoyer(action, false)


## 📱 Envoie une action comme si on avait appuyé sur sa touche (les menus l'entendent par
## _unhandled_input, le combat par Input.is_action_*)
func _envoyer(action: String, presse: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = presse
	Input.parse_input_event(event)


func _centre(b: Dictionary) -> Vector2:
	var vue := toile.size
	var a: Vector2 = b["a"]
	return Vector2(vue.x + a.x, (vue.y if b["coin"] == "bas" else 0.0) + a.y)


func _dessiner() -> void:
	var vue := toile.size
	# 🕹️ Le joystick : là où le pouce s'est posé, sinon un rappel discret en bas à gauche
	var base := origine_stick if doigt_stick != -1 else Vector2(170.0, vue.y - 290.0)
	var alpha := 1.0 if doigt_stick != -1 else 0.45
	toile.draw_circle(base, RAYON_STICK, Color(FOND, FOND.a * alpha))
	toile.draw_arc(base, RAYON_STICK, 0.0, TAU, 48, Color(BORD, BORD.a * alpha), 3.0)
	for k in 4:
		var dir := Vector2.RIGHT.rotated(k * PI / 2.0)
		toile.draw_line(base + dir * (RAYON_STICK - 18.0), base + dir * (RAYON_STICK - 8.0), Color(BORD, BORD.a * alpha), 3.0)
	var pouce := base + poussee * RAYON_STICK
	toile.draw_circle(pouce, RAYON_POUCE, Color(1.0, 1.0, 1.0, 0.18 + 0.3 * alpha))
	toile.draw_arc(pouce, RAYON_POUCE, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.7 * alpha), 2.0)
	# 🔘 Les boutons
	var police := ThemeDB.fallback_font
	for b: Dictionary in _boutons():
		var centre := _centre(b)
		var rayon := float(b["rayon"])
		var enfonce := appuis.values().has(b["action"])
		toile.draw_circle(centre, rayon, APPUYE if enfonce else FOND)
		toile.draw_arc(centre, rayon, 0.0, TAU, 40, Color(b["couleur"], 0.85), 3.0)
		var texte := String(b["texte"])
		var taille := int(rayon * 0.8)
		var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var pos := centre + Vector2(-largeur / 2.0, taille * 0.36)
		toile.draw_string_outline(police, pos, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 5, Color(0, 0, 0, 0.8))
		toile.draw_string(police, pos, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color.WHITE)
