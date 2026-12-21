extends SceneTree
## 🖼️ Planche-contact des objets : chaque objet dessiné en grand sur un fond uni, avec son nom,
## pour juger les dessins (scripts/combat/objet.gd). Avec fenêtre uniquement :
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/capture_objets.gd -- nom.png

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var tick := 0
var nom_fichier := "objets.png"
var objets: Array = []
var monde: Node2D = null


func _physics_process(delta: float) -> bool:
	tick += 1
	if tick == 1:
		var args := OS.get_cmdline_user_args()
		if not args.is_empty():
			nom_fichier = args[0]
		root.get_node("Partie").sauvegarde_active = false
		var fond := CanvasLayer.new()
		fond.layer = -1
		var rect := ColorRect.new()
		rect.color = Color(0.16, 0.2, 0.3)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		fond.add_child(rect)
		root.add_child(fond)
		monde = Node2D.new()
		root.add_child(monde)
		var camera := Camera2D.new()
		camera.zoom = Vector2(2.4, 2.4)
		camera.position = Vector2(0.0, 0.0)
		monde.add_child(camera)
		camera.make_current()
		var script_objet: GDScript = load("res://scripts/combat/objet.gd")
		var types: Array = script_objet.TYPES.keys()
		var colonnes := 5
		for k in types.size():
			@warning_ignore("integer_division")
			var rangee: int = k / colonnes
			var pos := Vector2(-200.0 + (k % colonnes) * 100.0, -80.0 + rangee * 95.0)
			var objet: Node2D = script_objet.new()
			objet.type = types[k]
			objet.position = pos
			monde.add_child(objet)
			objet.set_physics_process(false) # 🖼️ figé en « posé », animé à la main plus bas
			objet.etat = "pose"
			objets.append(objet)
			var nom := Label.new()
			nom.text = String(script_objet.TYPES[types[k]]["nom"])
			nom.add_theme_font_size_override("font_size", 9)
			nom.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95))
			nom.position = pos + Vector2(-50.0, 6.0)
			nom.custom_minimum_size = Vector2(100.0, 0.0)
			nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			monde.add_child(nom)
	for o in objets:
		o.temps += delta
		o.queue_redraw()
	if tick == 30:
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png(DOSSIER + nom_fichier)
			print("capture : ", nom_fichier)
		quit()
		return true
	return false
