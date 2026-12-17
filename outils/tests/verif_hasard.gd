extends SceneTree
## 🧪 Le hasard (tuile « ? » et sac des bots) propose bien les vingt et un combattants

var tick := 0

func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick < 2:
		return false
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	var ids: Array = partie.personnages_disponibles()
	print("combattants disponibles : %d -> %s" % [ids.size(), ids])
	partie.nombre_joueurs = 4
	partie.joueur2_actif = false
	partie.joueur1 = "petit_cube"
	partie.choix_bots.assign(["?", "?", "?"])
	var vus := {}
	for i in 40:
		partie.choisir_pnjs()
		for id in partie.pnjs:
			vus[id] = true
	var manquants: Array = []
	for id in ids:
		if id != "petit_cube" and not vus.has(id):
			manquants.append(id)
	print(("OK   " if manquants.is_empty() and ids.size() == 21 else "RATE ") + "le sac des bots a sorti tout le monde en 40 tirages (manquants : %s)" % [manquants])
	return true
