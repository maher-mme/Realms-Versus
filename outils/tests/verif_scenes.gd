extends SceneTree
## 🧪 Toutes les scènes du jeu (menus, combat, chargement, tutoriel, arènes, combattants) se
## chargent et s'instancient sans erreur de script

var tick := 0

func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick < 2:
		return false
	root.get_node("Partie").sauvegarde_active = false
	var chemins: Array = []
	for dossier in ["res://scenes/", "res://scenes/arenes/", "res://scenes/personnages/"]:
		var d := DirAccess.open(dossier)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			if not d.current_is_dir() and f.ends_with(".tscn"):
				chemins.append(dossier + f)
			f = d.get_next()
		d.list_dir_end()
	var ok := 0
	for chemin in chemins:
		var scene: PackedScene = load(chemin)
		if scene == null:
			print("RATE chargement : ", chemin)
			continue
		var instance := scene.instantiate()
		if instance == null:
			print("RATE instanciation : ", chemin)
			continue
		instance.free()
		ok += 1
	print("Scenes verifiees : %d / %d" % [ok, chemins.size()])
	return true
