extends SceneTree
## 🧪 Le réglage « plein écran » change bien le mode de la fenêtre (hors éditeur)

var tick := 0

func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		print("Mode de depart : ", DisplayServer.window_get_mode(), " taille ", DisplayServer.window_get_size())
		partie.regler("plein_ecran", true)
	if tick == 40:
		print("Apres plein ecran = oui : mode ", DisplayServer.window_get_mode(), " taille ", DisplayServer.window_get_size(), " ecran ", DisplayServer.screen_get_size())
		root.get_node("Partie").regler("plein_ecran", false)
	if tick == 80:
		print("Apres plein ecran = non : mode ", DisplayServer.window_get_mode(), " taille ", DisplayServer.window_get_size())
		return true
	return false
