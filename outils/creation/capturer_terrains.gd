extends SceneTree
## 📷 Outil : photographie chaque terrain de scenes/arenes/ pour le menu de choix du
## terrain, dans res://interface/terrains/<terrain>.png (480 x 270).
## À lancer AVEC fenêtre (pas de --headless, il faut un vrai rendu), depuis le projet :
##   Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1280x720 --script res://outils/creation/capturer_terrains.gd

const DOSSIER := "res://interface/terrains/"

var ids: Array[String] = []
var index := 0
var attente := 0
var arene: Node3D = null
var camera: Camera3D = null


func _process(_delta: float) -> bool:
	if ids.is_empty() and index == 0 and arene == null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
		# 📷 L'autoload n'existe pas encore quand ce script est compilé : on le cherche par son nom
		var partie: Node = root.get_node("Partie")
		ids = partie.terrains_disponibles()
		if ids.is_empty():
			print("Aucun terrain dans scenes/arenes/")
			return true
		camera = Camera3D.new()
		camera.fov = 45.0
		root.add_child(camera)
		camera.position = Vector3(0.0, 3.0, 30.0)
		camera.look_at(Vector3(0.0, -1.5, 0.0))
		camera.current = true
	if index >= ids.size():
		return true
	if arene == null:
		arene = root.get_node("Partie").scene_terrain(ids[index]).instantiate()
		root.add_child(arene)
		# 📷 Recule la caméra selon l'agrandissement du terrain
		var echelle := float(arene.get_meta("echelle", 1.0))
		camera.position = Vector3(0.0, 3.0 * echelle, 30.0 * echelle)
		camera.look_at(Vector3(0.0, -1.5 * echelle, 0.0))
		attente = 0
		return false
	attente += 1
	if attente < 25:
		return false
	var image := root.get_texture().get_image()
	image.resize(480, 270, Image.INTERPOLATE_LANCZOS)
	var chemin := DOSSIER + ids[index] + ".png"
	var err := image.save_png(ProjectSettings.globalize_path(chemin))
	print("Apercu : ", chemin, " (", err, ")")
	root.remove_child(arene)
	arene.free()
	arene = null
	index += 1
	return false
