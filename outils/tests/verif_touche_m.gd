extends SceneTree
## 🧪 La garde répond à la touche marquée M d'un clavier AZERTY, pas à la virgule

var tick := 0
var scene: Node = null
var j1: Node = null


func _evenement(lettre: Key, position: Key, appui: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = lettre
	e.physical_keycode = position
	e.pressed = appui
	return e


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.mode_jeu = 2
		partie.frequence_objets = 0
		partie.joueur1 = "obstinate"
		partie.pnjs.assign(["petit_cube"])
		partie.terrain = "terrain_de_base"
		print("M marquee (AZERTY) reconnue comme garde : ", InputMap.event_is_action(_evenement(KEY_M, KEY_SEMICOLON, true), "p1_garde"))
		print("Virgule (AZERTY) reconnue comme garde : ", InputMap.event_is_action(_evenement(KEY_COMMA, KEY_M, true), "p1_garde"))
		print("M d'un clavier QWERTY reconnue comme garde : ", InputMap.event_is_action(_evenement(KEY_M, KEY_M, true), "p1_garde"))
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
	if tick == 60:
		Input.parse_input_event(_evenement(KEY_M, KEY_SEMICOLON, true))
		Input.flush_buffered_events()
	if tick == 70:
		print("En jeu, touche marquee M tenue : etat = ", j1.etat)
		Input.parse_input_event(_evenement(KEY_M, KEY_SEMICOLON, false))
		Input.flush_buffered_events()
	if tick == 80:
		print("Touche relachee : etat = ", j1.etat)
		return true
	return false
