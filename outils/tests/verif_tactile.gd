extends SceneTree
## 🧪 Commandes tactiles : cachées sans écran tactile ; forcées, elles envoient les actions du
## joueur 1 en combat (boutons et joystick) ; dans les menus, seulement Retour (ui_cancel),
## le reste se touche directement.
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_tactile.gd
##   (à lancer seul : sous forte charge, deux ticks physiques peuvent passer sans image entre eux,
##   et « le saut est relâché l'image d'après » rate alors à tort)

var tick := 0
var rates := 0
var scene: Node = null
var tactile: CanvasLayer = null
var j1: Node = null
var champ: LineEdit = null
var soumis := false


func _physics_process(_delta: float) -> bool:
	tick += 1
	Input.flush_buffered_events() # 🧪 (sans fenêtre, les événements injectés ne partent pas tout seuls)
	var partie: Node = root.get_node("Partie")
	match tick:
		1:
			partie.sauvegarde_active = false
			partie.tutoriel_fait = true
			partie.nombre_joueurs = 2
			partie.joueur2_actif = false
			partie.equipes = false
			partie.frequence_objets = 0
			partie.mode_jeu = 2
			partie.effets_coups = false
			partie.joueur1 = "petit_cube"
			partie.choix_bots.assign(["sylvain", "?", "?"])
			partie.terrain = "foret_lanternes"
			partie.choisir_pnjs()
			tactile = partie.commandes_tactiles
			_verifier("la couche tactile existe sous Partie", tactile != null)
			_verifier("sans écran tactile, elle est cachée (réglage Auto)", not tactile.visible)
			partie.tactile = 2
			tactile.force = true
			scene = load("res://scenes/combat.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			j1 = scene.get_node("Monde2D/Joueur1")
		20:
			_verifier("forcée, elle est visible", tactile.visible)
			_verifier("en combat, les boutons du combat sont là", tactile.en_combat)
			_toucher(0, _centre("p1_attaque"), true)
			_toucher(1, Vector2(200.0, 500.0), true) # 🕹️ le pouce se pose à gauche
		21:
			_verifier("bouton A : p1_attaque est pressée", Input.is_action_pressed("p1_attaque"))
			_verifier("le joystick a pris le doigt 1", tactile.doigt_stick == 1)
			_glisser(1, Vector2(200.0 + 78.0, 500.0)) # 🕹️ poussée à fond vers la droite
		22:
			_verifier("joystick à droite : p1_droite pressée à %.2f, pas p1_gauche" % Input.get_action_strength("p1_droite"), Input.get_action_strength("p1_droite") > 0.9 and not Input.is_action_pressed("p1_gauche"))
			_glisser(1, Vector2(200.0 + 70.0, 500.0 - 25.0)) # 🕹️ à droite, pouce un peu de travers
			_verifier("joystick à droite un peu vers le haut : p1_droite pressée, pas p1_haut (spécial côté possible)", Input.is_action_pressed("p1_droite") and not Input.is_action_pressed("p1_haut"))
			_glisser(1, Vector2(200.0, 500.0 - 60.0))
			_verifier("joystick poussé en haut : p1_haut pressée, p1_droite relâchée, et un saut", Input.is_action_pressed("p1_haut") and not Input.is_action_pressed("p1_droite") and Input.is_action_pressed("p1_saut"))
		23:
			_verifier("l'image d'après : le saut est relâché (un seul saut par poussée)", not Input.is_action_pressed("p1_saut") and tactile.saut_tenu)
			_toucher(0, _centre("p1_attaque"), false)
			_toucher(1, Vector2.ZERO, false)
			_toucher(3, _centre("p1_garde"), true) # 🛡️ le bouclier, à côté du joystick
		24:
			_verifier("doigts levés : plus rien de pressé", not Input.is_action_pressed("p1_attaque") and not Input.is_action_pressed("p1_haut"))
			_verifier("bouton bouclier : p1_garde pressée", Input.is_action_pressed("p1_garde"))
			_verifier("le bouclier est à gauche de l'écran, à droite du joystick", _centre("p1_garde").x > 250.0 and _centre("p1_garde").x < 500.0)
			_toucher(3, Vector2.ZERO, false)
			_toucher(2, _centre("ui_cancel"), true) # ⏸️ le bouton Pause en haut à droite
		25:
			_toucher(2, Vector2.ZERO, false)
		30:
			_verifier("bouton Pause : le jeu est en pause", paused)
			_verifier("en pause, le seul bouton des menus (Retour) prend la place", not tactile.en_combat and tactile._boutons().size() == 1)
			_toucher(1, Vector2(200.0, 400.0), true)
			_glisser(1, Vector2(200.0, 400.0 + 70.0)) # 📱 dans un menu, le doigt ne fait pas de joystick
		31:
			_verifier("menu : pas de joystick, le doigt passe au menu (ui_down non pressée)", tactile.doigt_stick == -1 and not Input.is_action_pressed("ui_down"))
			_toucher(1, Vector2.ZERO, false)
		32:
			_verifier("le bouton Retour est en bas à gauche", _centre("ui_cancel").x < 200.0 and _centre("ui_cancel").y > 450.0)
			_toucher(0, _centre("ui_cancel"), true) # ← : ferme la pause
		33:
			_toucher(0, Vector2.ZERO, false)
		40:
			_verifier("bouton Retour : la pause est fermée, le combat reprend", not paused and tactile.en_combat)
			tactile.force = false
		42:
			_verifier("réglage Non : cachée à nouveau", not tactile.visible)
			# ⌨️ Le clavier à l'écran : un champ de texte prend le focus
			tactile.force = true
			champ = LineEdit.new()
			champ.text_submitted.connect(func(_t: String) -> void: soumis = true)
			root.add_child(champ)
			champ.grab_focus()
		44:
			_verifier("un champ a le focus : le clavier à l'écran est là", tactile.clavier.visible and tactile.champ_actif == champ)
			tactile._taper_a(tactile._centre_touche("A"))
			tactile._taper_a(tactile._centre_touche("⇧"))
			tactile._taper_a(tactile._centre_touche("B"))
			tactile._taper_a(tactile._centre_touche("7"))
			_verifier("A, ⇧, B, 7 : le champ contient « Ab7 »", champ.text == "Ab7")
			tactile._taper_a(tactile._centre_touche("⌫"))
			_verifier("⌫ : « Ab »", champ.text == "Ab")
			tactile._taper_a(tactile._centre_touche("OK"))
			_verifier("OK : le champ est validé (text_submitted) et lâche le focus", soumis and not champ.has_focus())
		46:
			_verifier("plus de champ : le clavier est parti", not tactile.clavier.visible)
			tactile.force = false
			print("Tactile : %d test(s) raté(s)" % rates)
			quit()
			return true
	return false


func _centre(action: String) -> Vector2:
	for b: Dictionary in tactile._boutons():
		if b["action"] == action:
			return tactile._centre(b)
	return Vector2.ZERO


## 🧪 Les positions sont données dans la toile du jeu ; l'événement injecté est en pixels de
## la fenêtre (sans fenêtre, 64 x 64), que Godot étire ensuite vers la toile
func _ecran(ou: Vector2) -> Vector2:
	return ou * (Vector2(root.size) / tactile.toile.size)


func _toucher(doigt: int, ou: Vector2, presse: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = doigt
	e.position = _ecran(ou)
	e.pressed = presse
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _glisser(doigt: int, ou: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = doigt
	e.position = _ecran(ou)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
