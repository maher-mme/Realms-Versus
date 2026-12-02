extends SceneTree
## 🧪 Entraînement : le menu pause règle le mannequin (immobile, en garde, riposte) et remet à zéro

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var pause: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.frequence_objets = 0
		partie.mode_jeu = 2
		partie.mode_mannequin = 0
		partie.effets_coups = false
		partie.joueur1 = "obstinate"
		partie.pnjs.assign(["petit_cube"])
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
		pnj = scene.get_node("Monde2D/Joueur2")
		pause = scene.get_node("Pause")
		j1.position = Vector2(-80.0, -40.0)
		pnj.position = Vector2(60.0, -40.0)
		_verifier("menu pause d'entraînement : 5 lignes (%s)" % [pause.actions], pause.actions.size() == 5 and pause.actions[2] == "mannequin" and pause.actions[3] == "zero")
	if tick == 30:
		pause.ouvrir()
		pause.selection = 2
		pause._valider_menu() # → en garde
		pause.fermer()
		_verifier("réglage : en garde (%d, « %s »)" % [partie.mode_mannequin, pause.boutons[2].get_child(0).text], partie.mode_mannequin == 1 and pause.boutons[2].get_child(0).text == "Mannequin : En garde")
	if tick == 60:
		_verifier("le mannequin tient sa garde (état %s)" % pnj.etat, pnj.etat == "garde")
		pause.ouvrir()
		pause.selection = 2
		pause._valider_menu() # → riposte
		pause.fermer()
		pnj.endurance_garde = 1.0
	if tick == 80:
		_verifier("réglage : riposte (%d), il a lâché la garde (%s)" % [partie.mode_mannequin, pnj.etat], partie.mode_mannequin == 2 and pnj.etat != "garde")
		pnj.subir_coup(6.0, 1, 30.0, 0.6, j1)
	if tick > 80 and tick < 200 and pnj.etat == "attaque":
		pnj.set_meta("a_riposte", true)
	if tick == 200:
		_verifier("frappé, il riposte d'une attaque", pnj.get_meta("a_riposte", false))
		pnj.degats = 50.0
		j1.degats = 30.0
		pnj.position = Vector2(300.0, -200.0)
		pause.ouvrir()
		pause.selection = 3
		pause._valider_menu() # remise à zéro (ferme le menu)
	if tick == 203:
		_verifier("remise à zéro : dégâts %d / %d, menu fermé (%s)" % [int(pnj.degats), int(j1.degats), not pause.ouvert], pnj.degats == 0.0 and j1.degats == 0.0 and not pause.ouvert)
		_verifier("le mannequin est revenu à sa place (x %.0f)" % pnj.position.x, absf(pnj.position.x - pnj.point_reapparition.x) < 2.0)
		partie.mode_mannequin = 0
		print("Mannequin : %d test(s) rate(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
