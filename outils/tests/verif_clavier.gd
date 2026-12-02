extends SceneTree
## 🧪 Quelle touche du clavier de l'utilisateur correspond à la garde ?

var tick := 0


func _touche(lettre: Key, position: Key, appui: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = lettre
	e.physical_keycode = position
	e.pressed = appui
	Input.parse_input_event(e)


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick < 3:
		return false
	if tick == 3:
		_touche(KEY_M, KEY_SEMICOLON, true) # 🧪 la touche marquée M d'un AZERTY
		return false
	if tick == 6:
		print("Touche marquee M (AZERTY) -> garde : ", Input.is_action_pressed("p1_garde"))
		_touche(KEY_M, KEY_SEMICOLON, false)
		return false
	if tick == 9:
		_touche(KEY_COMMA, KEY_M, true) # 🧪 la virgule d'un AZERTY (position du M americain)
		return false
	if tick == 12:
		print("Touche virgule (AZERTY) -> garde : ", Input.is_action_pressed("p1_garde"))
		_touche(KEY_COMMA, KEY_M, false)
		return false
	if tick < 15:
		return false
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	var index := DisplayServer.keyboard_get_current_layout()
	print("Disposition du clavier : ", DisplayServer.keyboard_get_layout_name(index), " (", DisplayServer.keyboard_get_layout_language(index), ")")
	print("Touche physique « M » (position QWERTY) = sur ce clavier : ", OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(KEY_M)))
	print("Touche physique « ; » (position QWERTY) = sur ce clavier : ", OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(KEY_SEMICOLON)))
	print("Action p1_garde presente : ", InputMap.has_action("p1_garde"))
	if InputMap.has_action("p1_garde"):
		for e in InputMap.action_get_events("p1_garde"):
			print("  evenement : ", e.as_text(), "  [", e.get_class(), "]")
		print("  nom affiche dans Commandes : clavier = ", partie.nom_touche("p1_garde", "clavier"), ", manette = ", partie.nom_touche("p1_garde", "manette"))
	print("Reglages de touches enregistres : ", partie.commandes)
	print("Joueur 2 actif : ", partie.joueur2_actif, " ; manettes branchees : ", Input.get_connected_joypads())
	return true
