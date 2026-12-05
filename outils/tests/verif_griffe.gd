extends SceneTree
## 🧪 Griffe : animations, réglages, griffure, bloc de code lancé, bloc piège, boucle infinie ; captures en fenêtre
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/verif_griffe.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "projectile_ultime", "special_bas", "special_cote", "special_haut", "ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0
var blocs_max := 0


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
		partie.joueur1 = "griffe"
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
		_verifier("rapide et léger (poids %.2f, vitesse %.0f)" % [j1.poids, j1.vitesse_course], j1.poids <= 0.85 and j1.vitesse_course >= 420.0)
		j1.position = Vector2(-120.0, -40.0)
		pnj.position = Vector2(-30.0, -40.0)
		j1.regard = 1
	if tick == 40:
		_capture("griffe_repos.png")
		Input.action_press("p1_attaque")
	if tick == 43:
		Input.action_release("p1_attaque")
	if tick == 50:
		_capture("griffe_attaque.png")
	if tick == 90:
		_verifier("la griffure touche (dégâts %.0f)" % pnj.degats, pnj.degats > 0.0)
		degats_avant = pnj.degats
		pnj.position = Vector2(300.0, -40.0)
		Input.action_press("p1_special")
	if tick == 93:
		Input.action_release("p1_special")
	if tick == 100:
		_capture("griffe_bloc.png")
	if tick == 150:
		_verifier("le bloc de code touche de loin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		pnj.position = Vector2(j1.position.x + 80.0, -40.0)
		pnj.velocity = Vector2.ZERO
		Input.action_press("p1_bas")
		Input.action_press("p1_special")
	if tick == 153:
		Input.action_release("p1_special")
		Input.action_release("p1_bas")
	if tick == 162:
		_capture("griffe_piege.png")
	if tick == 210:
		_verifier("le bloc piège touche (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		pnj.position = Vector2(j1.position.x + 110.0, -40.0)
		pnj.velocity = Vector2.ZERO
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 213:
		Input.action_release("p1_ultime")
	if tick > 213 and tick < 450:
		var blocs := 0
		for p in j1.get_parent().get_children(): # (les projectiles sont posés à côté des combattants)
			if "orbite_rayon" in p and float(p.orbite_rayon) > 0.0:
				blocs += 1
		blocs_max = maxi(blocs_max, blocs)
	if tick == 240:
		_capture("griffe_ultime.png")
	if tick == 300:
		# 🎯 Les blocs tournent : on ramène l'adversaire sur leur passage pour qu'ils le frappent
		pnj.position = Vector2(j1.position.x + 110.0, -40.0)
		pnj.velocity = Vector2.ZERO
	if tick == 450:
		_verifier("huit blocs tournent autour de lui (vu %d)" % blocs_max, blocs_max >= 8)
		_verifier("la boucle infinie frappe (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 6.0)
		print("Griffe : %d test(s) rate(s)" % rates)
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
