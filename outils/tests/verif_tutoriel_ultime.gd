extends SceneTree
## 🧪 Tutoriel : l'étape « L'ultime » (7e) remplit la jauge, se valide quand l'ultime part,
## puis la dernière étape arrive. Capture avec fenêtre.

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var tick := 0
var scene: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	if scene == null:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.joueur1 = "obstinate"
		scene = load("res://scenes/tutoriel.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		tick = 0
		return false
	match tick:
		10:
			scene._lancer_etape(7)
		20:
			var ok: bool = scene.etape == 7 and scene.joueur.ultime >= scene.joueur.ULTIME_MAX
			print("  etape ultime lancee, jauge pleine : %s (etape %d, jauge %.0f)" % ["OK" if ok else "RATE", scene.etape, scene.joueur.ultime])
			if not ok:
				rates += 1
			if not DisplayServer.get_name().begins_with("headless"):
				var image := root.get_texture().get_image()
				print("Capture : tutoriel_ultime.png (", image.save_png(DOSSIER + "tutoriel_ultime.png"), ")")
			var e := InputEventAction.new()
			e.action = "p1_ultime"
			e.pressed = true
			Input.parse_input_event(e)
		90:
			var ok: bool = scene.etape == 8 and scene.mannequin.degats > 0.0
			print("  ultime declenche, etape suivante : %s (etape %d, mannequin %.0f %%)" % ["OK" if ok else "RATE", scene.etape, scene.mannequin.degats])
			if not ok:
				rates += 1
			print("Tutoriel ultime : %d test(s) rate(s)" % rates)
			return true
	return false
