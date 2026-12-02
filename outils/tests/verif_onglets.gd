extends SceneTree
## 🧪 Onglets du choix du terrain (3D / 2D) : présence, contenu, bascule au clavier
var tick := 0
var scene: Node
var rates := 0
func _physics_process(_d: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 5:
		scene._afficher_page(3)
		_verifier("barre d'onglets présente (%d)" % scene.onglets_terrain.size(), scene.onglets_terrain.size() == 2)
		_verifier("onglet 3D : %s" % [scene.terrains], scene.onglet_terrain == 0 and not scene.terrains.has("foret_lanternes") and scene.terrains.has("grotte"))
		scene._choisir_onglet_terrain(1)
		_verifier("onglet 2D : %s" % [scene.terrains], scene.terrains == Array(partie_2d()) and scene.tuiles_terrain.size() == partie_2d().size())
	if tick == 12:
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/menu_terrains.png")
		print("Onglets : %d test(s) rate(s)" % rates)
		quit()
		return true
	return false
func partie_2d() -> Array:
	return Array(root.get_node("Partie").TERRAINS_2D)
func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok: rates += 1
