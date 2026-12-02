extends SceneTree
## 🧪 Ghost : animations, réglages, boule de feu, pieux d'ombre, trou noir ; captures en fenêtre
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/verif_ghost.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0
var distance_min := 9999.0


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
		partie.joueur1 = "ghost"
		partie.pnjs.assign(["grondar"])
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
		pnj = scene.get_node("Monde2D/Joueur2")
		scene.cristaux_restants = 0
		var manque: Array = []
		for a in ANIMS:
			if not j1.sprite.sprite_frames.has_animation(a):
				manque.append(a)
		_verifier("toutes ses animations (%s)" % [manque], manque.is_empty())
		_verifier("rapide et léger (poids %.2f, vitesse %.0f)" % [j1.poids, j1.vitesse_course], j1.poids <= 0.9 and j1.vitesse_course >= 400.0)
		j1.position = Vector2(-120.0, -40.0)
		pnj.position = Vector2(-30.0, -40.0)
		j1.regard = 1
	if tick == 40:
		_capture("ghost_repos.png")
		Input.action_press("p1_attaque")
	if tick == 43:
		Input.action_release("p1_attaque")
	if tick == 52:
		_capture("ghost_attaque.png")
	if tick == 90:
		_verifier("l'épée touche (dégâts %.0f)" % pnj.degats, pnj.degats > 0.0)
		degats_avant = pnj.degats
		pnj.position = Vector2(300.0, -40.0)
		Input.action_press("p1_special")
	if tick == 93:
		Input.action_release("p1_special")
	if tick == 100:
		_capture("ghost_boule.png")
	if tick == 150:
		_verifier("la boule de feu touche de loin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		pnj.position = Vector2(j1.position.x + 80.0, -40.0)
		pnj.velocity = Vector2.ZERO
		Input.action_press("p1_bas")
		Input.action_press("p1_special")
	if tick == 153:
		Input.action_release("p1_special")
		Input.action_release("p1_bas")
	if tick == 162:
		_capture("ghost_pieux.png")
	if tick == 210:
		_verifier("les pieux d'ombre touchent (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		pnj.position = Vector2(j1.position.x + 120.0, -40.0)
		pnj.velocity = Vector2.ZERO
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 213:
		Input.action_release("p1_ultime")
	if tick == 232:
		_capture("ghost_ultime.png")
	if tick == 250:
		_capture("ghost_ultime_fin.png")
	if tick > 215 and tick < 320:
		distance_min = minf(distance_min, absf(pnj.position.x - j1.position.x))
	if tick == 320:
		_verifier("le trou noir aspire pendant l'ultime (au plus près : %.0f px, parti de 120)" % distance_min, distance_min < 70.0)
	if tick == 380:
		_verifier("le trou noir frappe autour à la fin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 24.0)
		print("Ghost : %d test(s) rate(s)" % rates)
		quit()
		return true
	return false


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
