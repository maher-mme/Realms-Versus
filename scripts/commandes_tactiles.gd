extends CanvasLayer
## 📱 Commandes tactiles (téléphone, tablette, écran tactile) : un joystick à gauche là où le pouce
## se pose, de gros boutons ronds à droite. Elles n'apparaissent que sur un écran tactile (ou si le
## réglage « Commandes tactiles » est sur Oui) et envoient les mêmes actions que le clavier, donc le
## reste du jeu ne sait pas qu'on joue au doigt.
##  - En combat : joystick = p1_gauche/droite/haut/bas (une poussée franche vers le haut = un
##    saut), à droite les boutons Attaque (impact), Spécial (étoile) et Ultime (cristal), le
##    Bouclier à côté du joystick, et Pause en haut à droite.
##  - Dans les menus (et la pause, les résultats) : pas de joystick, les lignes, pancartes et
##    tuiles se touchent directement (un tap = un clic de souris) ; un seul bouton, Retour
##    (ui_cancel), en bas à gauche, à la place d'Échap.
##  - Dès qu'un champ de texte a le focus : un clavier à l'écran en bas (lettres AZERTY, chiffres,
##    ⇧, ⌫, espace, OK), qui écrit dans le champ. Le clavier du téléphone ou du navigateur, lui,
##    n'apparaît pas toujours (surtout dans un navigateur) : celui-ci marche partout.

const RAYON_STICK := 78.0
const RAYON_POUCE := 32.0
const ZONE_STICK := Rect2(0.0, 0.2, 0.42, 0.8) ## (part de l'écran, à gauche) où le joystick peut naître
const FOND := Color(0.06, 0.05, 0.12, 0.5)
const BORD := Color(1.0, 1.0, 1.0, 0.55)
const APPUYE := Color("f2c14e", 0.65)
const ACCENT := Color("f2c14e")

## 📱 Boutons du combat : action, coin de référence (bas-droit, haut-droit ou bas-gauche), position
## depuis ce coin, rayon, dessin, couleur (tous au-dessus des pancartes de dégâts, en bas de l'écran)
const BOUTONS_COMBAT := [
	{"action": "p1_attaque", "coin": "bas", "a": Vector2(-120.0, -260.0), "rayon": 58.0, "dessin": "impact", "couleur": Color("ff6b5e")},
	{"action": "p1_special", "coin": "bas", "a": Vector2(-250.0, -200.0), "rayon": 48.0, "dessin": "etoile", "couleur": Color("7fc8ff")},
	{"action": "p1_ultime", "coin": "bas", "a": Vector2(-250.0, -340.0), "rayon": 48.0, "dessin": "cristal", "couleur": Color("e08dff")},
	{"action": "p1_garde", "coin": "bas_gauche", "a": Vector2(330.0, -250.0), "rayon": 48.0, "dessin": "bouclier", "couleur": Color("c3ccd9")},
	{"action": "ui_cancel", "coin": "haut", "a": Vector2(-60.0, 60.0), "rayon": 28.0, "dessin": "pause", "couleur": Color.WHITE},
]
## 📱 Le seul bouton des menus : Retour, en bas à gauche (le reste se touche directement)
const BOUTONS_MENU := [
	{"action": "ui_cancel", "coin": "bas_gauche", "a": Vector2(74.0, -64.0), "rayon": 40.0, "dessin": "retour", "couleur": Color("ff6b5e")}, # 📐 (petit : il ne doit pas mordre sur les panneaux)
]
const DIRECTIONS_COMBAT := ["p1_gauche", "p1_droite", "p1_haut", "p1_bas"]
const DIRECTIONS_MENU := ["ui_left", "ui_right", "ui_up", "ui_down"]
const BASE_STICK := Vector2(170.0, -230.0) ## 🕹️ place du joystick au repos, depuis le coin bas-gauche
## ⌨️ Le clavier à l'écran : rangées de touches (⇧ bascule majuscules / minuscules, ⌫ efface, OK valide)
const HAUTEUR_CLAVIER := 250.0
const RANGEES_CLAVIER := [
	["A", "Z", "E", "R", "T", "Y", "U", "I", "O", "P"],
	["Q", "S", "D", "F", "G", "H", "J", "K", "L", "M"],
	["⇧", "W", "X", "C", "V", "B", "N", "_", "-", "⌫"],
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
	["espace", "OK"],
]

var toile: Control
var en_combat := false ## 📱 vrai pendant un match en cours (pas en pause, pas aux résultats)
var doigt_stick := -1 ## index du doigt sur le joystick (-1 : aucun)
var origine_stick := Vector2.ZERO
var position_stick := Vector2.ZERO
var poussee := Vector2.ZERO
var appuis := {} ## doigt -> action
var directions_tenues := {} ## 📱 menus : action de direction -> true tant que la poussée dure
var saut_tenu := false ## 🕹️ la poussée vers le haut a déjà donné son saut (jusqu'au retour du pouce)
var saut_a_relacher := false ## 🕹️ p1_saut a été pressée à cette image : relâchée à la suivante
var temps := 0.0
# ⌨️ Clavier à l'écran
var clavier: Control
var champ_actif: Control = null ## le LineEdit ou TextEdit qui a le focus
var majuscules := true
var touches_clavier: Array = [] ## [{"texte": String, "rect": Rect2}] dans les coordonnées du clavier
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
	# ⌨️ Le clavier à l'écran : un vrai Control qui garde les clics (rien ne passe dessous)
	clavier = Control.new()
	clavier.name = "Clavier"
	clavier.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	clavier.offset_top = -HAUTEUR_CLAVIER
	clavier.mouse_filter = Control.MOUSE_FILTER_STOP
	clavier.visible = false
	clavier.gui_input.connect(_sur_clavier_input)
	clavier.draw.connect(_dessiner_clavier)
	add_child(clavier)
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


func _process(delta: float) -> void:
	temps += delta
	if saut_a_relacher:
		saut_a_relacher = false
		Input.action_release("p1_saut")
	var montre := voulues()
	if montre != visible:
		if not montre:
			_tout_relacher()
		visible = montre
	if not visible:
		return
	_suivre_champ()
	var combat := _combat_en_cours()
	if combat != en_combat:
		_tout_relacher() # 📱 (les boutons changent de sens : on repart de zéro)
		en_combat = combat
	toile.queue_redraw()


## 📱 La scène courante est un combat (ou le tutoriel) en cours : ni en pause, ni aux résultats.
## (On regarde le nom de la scène et pas son script : dans un export, le chemin du script change.)
func _combat_en_cours() -> bool:
	var scene := get_tree().current_scene
	if scene == null or (scene.name != "Combat" and scene.name != "Tutoriel"):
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
	if en_combat:
		return BOUTONS_COMBAT
	# 📱 Sur le menu principal, Retour n'a rien à fermer : pas de bouton du tout
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("retour_possible") and not scene.retour_possible():
		return []
	return BOUTONS_MENU


func _doigt_pose(doigt: int, ou: Vector2) -> void:
	if clavier.visible:
		return # ⌨️ pendant la saisie, les doigts vont au clavier (ou aux champs), pas au joystick
	for b: Dictionary in _boutons():
		if ou.distance_to(_centre(b)) <= float(b["rayon"]) + 12.0:
			appuis[doigt] = b["action"]
			_envoyer(String(b["action"]), true)
			get_viewport().set_input_as_handled()
			return
	if not en_combat:
		return # 📱 dans un menu, le doigt va aux lignes du menu (tap = clic), pas à un joystick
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
		# 🕹️ Gauche/droite dès que le pouce part de côté ; haut/bas seulement si la poussée est
		# franchement verticale. Avant, un pouce à peine de travers « tenait » Haut ou Bas, et
		# le spécial côté devenait toujours un spécial haut ou bas.
		var vertical := absf(poussee.y) > 0.5 and absf(poussee.y) > absf(poussee.x)
		var forces := [-poussee.x, poussee.x, -poussee.y if vertical else 0.0, poussee.y if vertical else 0.0]
		for i in 4:
			if forces[i] > 0.0:
				Input.action_press(DIRECTIONS_COMBAT[i], float(forces[i]))
			else:
				Input.action_release(DIRECTIONS_COMBAT[i])
		# 🕹️ Une poussée franche vers le haut = un saut (un seul, jusqu'au retour du pouce)
		if -poussee.y > 0.6 and not saut_tenu:
			saut_tenu = true
			saut_a_relacher = true
			Input.action_press("p1_saut")
		elif -poussee.y < 0.35:
			saut_tenu = false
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
	match String(b["coin"]):
		"haut":
			return Vector2(vue.x + a.x, a.y)
		"bas_gauche":
			return Vector2(a.x, vue.y + a.y)
	return Vector2(vue.x + a.x, vue.y + a.y)


func _dessiner() -> void:
	if clavier.visible:
		return # ⌨️ (pas de joystick ni de boutons pendant la saisie)
	var vue := toile.size
	if en_combat:
		# 🕹️ Le joystick (en combat seulement) : là où le pouce s'est posé, sinon à sa place en bas à gauche
		var base := origine_stick if doigt_stick != -1 else Vector2(BASE_STICK.x, vue.y + BASE_STICK.y)
		var alpha := 1.0 if doigt_stick != -1 else 0.7
		toile.draw_circle(base, RAYON_STICK, Color(FOND, FOND.a * alpha))
		toile.draw_arc(base, RAYON_STICK, 0.0, TAU, 48, Color(BORD, BORD.a * alpha), 3.0)
		for k in 4:
			var dir := Vector2.RIGHT.rotated(k * PI / 2.0)
			var pointe := base + dir * (RAYON_STICK - 14.0)
			var cote := dir.orthogonal() * 7.0
			toile.draw_colored_polygon(PackedVector2Array([pointe, pointe - dir * 10.0 + cote, pointe - dir * 10.0 - cote]), Color(BORD, BORD.a * alpha))
		var pouce := base + poussee * RAYON_STICK
		toile.draw_circle(pouce, RAYON_POUCE, Color(1.0, 1.0, 1.0, 0.18 + 0.3 * alpha))
		toile.draw_arc(pouce, RAYON_POUCE, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.7 * alpha), 2.0)
	# 🔘 Les boutons
	for b: Dictionary in _boutons():
		var centre := _centre(b)
		var rayon := float(b["rayon"])
		var enfonce := appuis.values().has(b["action"])
		toile.draw_circle(centre, rayon, APPUYE if enfonce else FOND)
		toile.draw_arc(centre, rayon, 0.0, TAU, 40, Color(b["couleur"], 0.85), 3.0)
		_dessiner_icone(String(b["dessin"]), centre, rayon, b["couleur"])


## 🎨 Le dessin au milieu d'un bouton : impact (attaque), étoile (spécial), cristal (ultime),
## bouclier (garde), pause, ou un mot (menus)
func _dessiner_icone(genre: String, c: Vector2, rayon: float, couleur: Color) -> void:
	var encre := Color(0.1, 0.06, 0.16)
	match genre:
		"impact":
			# 💥 Éclat de choc : étoile irrégulière orange, cœur jaune
			var pts := PackedVector2Array()
			for k in 16:
				var r := rayon * (0.78 if k % 2 == 0 else 0.42) * (1.0 + 0.08 * sin(float(k) * 2.3))
				pts.append(c + Vector2.RIGHT.rotated(k * TAU / 16.0 - PI / 2.0) * r)
			toile.draw_colored_polygon(pts, Color("ff8a3d"))
			toile.draw_polyline(pts + PackedVector2Array([pts[0]]), encre, 2.5, true)
			var coeur := PackedVector2Array()
			for k in 8:
				coeur.append(c + Vector2.RIGHT.rotated(k * TAU / 8.0 - PI / 2.0) * rayon * (0.36 if k % 2 == 0 else 0.2))
			toile.draw_colored_polygon(coeur, Color("ffe36b"))
		"etoile":
			# ⭐ Petite étoile à cinq branches
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2.RIGHT.rotated(k * TAU / 10.0 - PI / 2.0) * rayon * (0.62 if k % 2 == 0 else 0.27))
			toile.draw_colored_polygon(pts, Color("9fe0ff"))
			toile.draw_polyline(pts + PackedVector2Array([pts[0]]), encre, 2.5, true)
			toile.draw_circle(c + Vector2(-rayon * 0.12, -rayon * 0.12), rayon * 0.08, Color(1.0, 1.0, 1.0, 0.9))
		"cristal":
			# 💎 Le cristal d'ultime : gemme à six faces aux couleurs qui tournent, comme l'objet
			var sommets := PackedVector2Array([Vector2(0.0, -0.62), Vector2(0.37, -0.25), Vector2(0.31, 0.37), Vector2(0.0, 0.62), Vector2(-0.31, 0.37), Vector2(-0.37, -0.25)])
			var contour := PackedVector2Array()
			for s_ in sommets:
				contour.append(c + s_ * rayon)
			toile.draw_circle(c, rayon * 0.72, Color.from_hsv(fmod(temps * 0.15, 1.0), 0.6, 1.0, 0.25))
			for i in sommets.size():
				var teinte := Color.from_hsv(fmod(temps * 0.25 + i / 6.0, 1.0), 0.7, 1.0)
				toile.draw_colored_polygon(PackedVector2Array([c, contour[i], contour[(i + 1) % 6]]), teinte)
			for p in contour:
				toile.draw_line(c, p, Color(1.0, 1.0, 1.0, 0.35), 1.0, true)
			toile.draw_polyline(contour + PackedVector2Array([contour[0]]), encre, 2.5, true)
			toile.draw_line(c + Vector2(-0.12, -0.38) * rayon, c + Vector2(0.06, 0.12) * rayon, Color(1.0, 1.0, 1.0, 0.6), 2.0, true)
		"bouclier":
			# 🛡️ Écu d'argent au cœur de cristal bleu, comme le bouclier du jeu
			var ecu := PackedVector2Array([c + Vector2(-0.5, -0.55) * rayon, c + Vector2(0.5, -0.55) * rayon, c + Vector2(0.5, 0.0) * rayon, c + Vector2(0.0, 0.62) * rayon, c + Vector2(-0.5, 0.0) * rayon])
			toile.draw_colored_polygon(ecu, Color("c3ccd9"))
			toile.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.55) * rayon, c + Vector2(0.5, -0.55) * rayon, c + Vector2(0.5, 0.0) * rayon, c + Vector2(0.0, 0.62) * rayon]), Color("7d8794"))
			var coeur := PackedVector2Array([c + Vector2(-0.36, -0.42) * rayon, c + Vector2(0.36, -0.42) * rayon, c + Vector2(0.36, -0.02) * rayon, c + Vector2(0.0, 0.46) * rayon, c + Vector2(-0.36, -0.02) * rayon])
			toile.draw_colored_polygon(coeur, Color("6fd8ff"))
			toile.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.42) * rayon, c + Vector2(0.36, -0.42) * rayon, c + Vector2(0.36, -0.02) * rayon, c + Vector2(0.0, 0.46) * rayon]), Color("3aa6dd"))
			toile.draw_polyline(ecu + PackedVector2Array([ecu[0]]), encre, 2.5, true)
			toile.draw_polyline(coeur + PackedVector2Array([coeur[0]]), encre, 1.5, true)
		"pause":
			var l := rayon * 0.16
			var h := rayon * 0.42
			toile.draw_rect(Rect2(c + Vector2(-l * 2.2, -h), Vector2(l * 1.6, h * 2.0)), Color.WHITE)
			toile.draw_rect(Rect2(c + Vector2(l * 0.6, -h), Vector2(l * 1.6, h * 2.0)), Color.WHITE)
		"retour":
			# ↩️ La flèche et le mot « Retour » (menus)
			var police_r := ThemeDB.fallback_font
			var t1 := int(rayon * 0.72)
			var t2 := int(rayon * 0.36)
			var l1 := police_r.get_string_size("←", HORIZONTAL_ALIGNMENT_LEFT, -1, t1).x
			var l2 := police_r.get_string_size("Retour", HORIZONTAL_ALIGNMENT_LEFT, -1, t2).x
			var p1 := c + Vector2(-l1 / 2.0, rayon * 0.08)
			var p2 := c + Vector2(-l2 / 2.0, rayon * 0.64)
			toile.draw_string_outline(police_r, p1, "←", HORIZONTAL_ALIGNMENT_LEFT, -1, t1, 5, Color(0, 0, 0, 0.8))
			toile.draw_string(police_r, p1, "←", HORIZONTAL_ALIGNMENT_LEFT, -1, t1, Color.WHITE)
			toile.draw_string_outline(police_r, p2, "Retour", HORIZONTAL_ALIGNMENT_LEFT, -1, t2, 4, Color(0, 0, 0, 0.8))
			toile.draw_string(police_r, p2, "Retour", HORIZONTAL_ALIGNMENT_LEFT, -1, t2, Color.WHITE)
		_:
			# 🔤 Un mot (OK, ←)
			var police := ThemeDB.fallback_font
			var taille := int(rayon * 0.8)
			var largeur := police.get_string_size(genre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			var pos := c + Vector2(-largeur / 2.0, taille * 0.36)
			toile.draw_string_outline(police, pos, genre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 5, Color(0, 0, 0, 0.8))
			toile.draw_string(police, pos, genre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color.WHITE)


# ⌨️ --- Clavier à l'écran ----------------------------------------------------------------------

## ⌨️ Le champ qui a le focus (LineEdit ou TextEdit) : le clavier apparaît avec lui, disparaît sans lui
func _suivre_champ() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var champ: Control = null
	if focus is LineEdit or focus is TextEdit:
		champ = focus
	if champ != champ_actif:
		champ_actif = champ
		if champ_actif != null:
			champ_actif.set("virtual_keyboard_enabled", false) # (pas celui du téléphone en plus)
			DisplayServer.virtual_keyboard_hide()
			_tout_relacher()
		clavier.visible = champ_actif != null
	if clavier.visible:
		clavier.queue_redraw()


## ⌨️ Les touches, placées d'après la largeur du clavier : dix par rangée, espace et OK en bas
func _disposer_clavier() -> void:
	touches_clavier.clear()
	var marge := 6.0
	var largeur := (clavier.size.x - marge * 11.0) / 10.0
	var hauteur := (HAUTEUR_CLAVIER - marge * 6.0) / 5.0
	for r in RANGEES_CLAVIER.size():
		var rangee: Array = RANGEES_CLAVIER[r]
		var y := marge + r * (hauteur + marge)
		if rangee.size() == 2:
			# ⌨️ espace (large) et OK
			touches_clavier.append({"texte": "espace", "rect": Rect2(marge + 2.0 * (largeur + marge), y, 6.0 * largeur + 5.0 * marge, hauteur)})
			touches_clavier.append({"texte": "OK", "rect": Rect2(marge + 8.0 * (largeur + marge), y, 2.0 * largeur + marge, hauteur)})
			continue
		for c in rangee.size():
			touches_clavier.append({"texte": rangee[c], "rect": Rect2(marge + c * (largeur + marge), y, largeur, hauteur)})


func _centre_touche(texte: String) -> Vector2:
	_disposer_clavier()
	for t: Dictionary in touches_clavier:
		if t["texte"] == texte:
			return (t["rect"] as Rect2).get_center()
	return Vector2(-1.0, -1.0)


func _sur_clavier_input(event: InputEvent) -> void:
	# ⌨️ (un doigt donne aussi un clic de souris : on n'écoute que le clic, sinon chaque lettre serait doublée)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_taper_a(event.position)
		clavier.accept_event()


func _taper_a(local: Vector2) -> void:
	_disposer_clavier()
	for t: Dictionary in touches_clavier:
		if (t["rect"] as Rect2).has_point(local):
			_taper(String(t["texte"]))
			return


## ⌨️ Une touche : écrit dans le champ, efface, bascule majuscules, ou valide (comme Entrée)
func _taper(texte: String) -> void:
	if champ_actif == null or not is_instance_valid(champ_actif):
		return
	match texte:
		"⇧":
			majuscules = not majuscules
		"⌫":
			if champ_actif is LineEdit:
				var le := champ_actif as LineEdit
				if le.caret_column > 0:
					le.delete_text(le.caret_column - 1, le.caret_column)
			elif champ_actif is TextEdit:
				(champ_actif as TextEdit).backspace()
		"OK":
			if champ_actif is LineEdit:
				var le := champ_actif as LineEdit
				le.text_submitted.emit(le.text)
			if is_instance_valid(champ_actif):
				champ_actif.release_focus()
		"espace":
			champ_actif.call("insert_text_at_caret", " ")
		_:
			champ_actif.call("insert_text_at_caret", texte if majuscules else texte.to_lower())
	if is_instance_valid(clavier):
		clavier.queue_redraw()


func _dessiner_clavier() -> void:
	_disposer_clavier()
	clavier.draw_rect(Rect2(Vector2.ZERO, clavier.size), Color(0.05, 0.04, 0.1, 0.92))
	clavier.draw_line(Vector2.ZERO, Vector2(clavier.size.x, 0.0), Color(ACCENT, 0.8), 2.0)
	var police := ThemeDB.fallback_font
	for t: Dictionary in touches_clavier:
		var texte := String(t["texte"])
		var r: Rect2 = t["rect"]
		var speciale := texte.length() > 1 or texte == "⇧" or texte == "⌫"
		var fond := Color(1.0, 1.0, 1.0, 0.12) if not speciale else Color(ACCENT, 0.3)
		if texte == "⇧" and majuscules:
			fond = Color(ACCENT, 0.6)
		clavier.draw_rect(r, fond)
		clavier.draw_rect(r, Color(1.0, 1.0, 1.0, 0.25), false, 1.5)
		var affiche := texte if (majuscules or speciale or texte.is_valid_int()) else texte.to_lower()
		var taille := 22 if texte != "espace" else 16
		var largeur := police.get_string_size(affiche, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		clavier.draw_string(police, r.get_center() + Vector2(-largeur / 2.0, taille * 0.36), affiche, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color.WHITE)
