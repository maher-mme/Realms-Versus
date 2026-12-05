extends SceneTree
## 🖼️ Capture chaque terrain 2D en plein combat (deux combattants, entraînement) : une image
## dans le scratchpad pour vérifier, et la vignette 480x270 du menu dans interface/terrains/<id>.png.
## Avec fenêtre uniquement :
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/capture_terrains.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const DOSSIER_VIGNETTES := "res://interface/terrains/"

var tick := 0
var terrains: Array = []
var indice := 0
var scene: Node = null


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.equipes = false
		partie.frequence_objets = 0
		partie.mode_jeu = 2
		partie.effets_coups = false
		partie.joueur1 = "obstinate"
		partie.pnjs.assign(["ghost"])
		var voulus: String = OS.get_environment("TERRAINS")
		terrains = voulus.split(",", false) if voulus != "" else Array(partie.TERRAINS_2D)
		_charger()
	elif tick % 90 == 0:
		_capture(String(terrains[indice]))
		indice += 1
		if indice >= terrains.size():
			quit()
			return true
		_charger()
	return false


func _charger() -> void:
	var partie: Node = root.get_node("Partie")
	partie.terrain = String(terrains[indice])
	if scene != null:
		root.remove_child(scene)
		scene.free()
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	scene.cristaux_restants = 0
	var j1: Node = scene.get_node("Monde2D/Joueur1")
	var j2: Node = scene.get_node("Monde2D/Joueur2")
	j1.position = Vector2(-150.0, -40.0)
	j2.position = Vector2(150.0, -40.0)
	j2.regard = -1
	# 🖼️ Pour la vignette : ni combattants, ni pancartes, ni « Partez ! » (juste le décor)
	if OS.get_environment("AVEC_COMBATTANTS") == "":
		j1.visible = false
		j2.visible = false
		scene.get_node("HUD").visible = false


func _capture(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var image := root.get_texture().get_image()
	image.save_png(DOSSIER + "terrain_" + id + ".png")
	var vignette := image.duplicate()
	vignette.resize(480, 270, Image.INTERPOLATE_LANCZOS)
	vignette.save_png(DOSSIER_VIGNETTES + id + ".png")
	print("capture : ", id)
