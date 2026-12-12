extends SceneTree
## 🧪 Gaiko : animations, réglages, coup d'épée, rayon lancé, tourbillon, tempête de lames ; captures en fenêtre
##   Godot_console.exe --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_gaiko.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "ejection", "atterrissage", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0
var x_avant := 0.0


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
		partie.joueur1 = "gaiko"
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
		_verifier("la ruée du spécial côté est active", bool(j1.get("ruee_special_cote")))
		j1.position = Vector2(-120.0, -40.0)
		pnj.position = Vector2(-30.0, -40.0)
		j1.regard = 1
	if tick == 40:
		_capture("gaiko_repos.png")
		Input.action_press("p1_attaque")
	if tick == 43:
		Input.action_release("p1_attaque")
	if tick == 52:
		_capture("gaiko_attaque.png")
	if tick == 90:
		_verifier("le coup d'épée touche (dégâts %.0f)" % pnj.degats, pnj.degats > 0.0)
		degats_avant = pnj.degats
		pnj.position = Vector2(320.0, -40.0)
		Input.action_press("p1_special")
	if tick == 93:
		Input.action_release("p1_special")
	if tick == 104:
		_capture("gaiko_rayon.png")
	if tick == 150:
		_verifier("le rayon touche de loin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		pnj.position = Vector2(j1.position.x + 90.0, -40.0)
		pnj.velocity = Vector2.ZERO
		Input.action_press("p1_bas")
		Input.action_press("p1_special")
	if tick == 153:
		Input.action_release("p1_special")
		Input.action_release("p1_bas")
	if tick == 164:
		_capture("gaiko_tourbillon.png")
	if tick == 210:
		_verifier("le tourbillon touche (+%.0f)" % (pnj.degats - degats_avant), pnj.degats > degats_avant)
		degats_avant = pnj.degats
		x_avant = j1.position.x
		pnj.position = Vector2(600.0, -40.0)
		pnj.velocity = Vector2.ZERO
		Input.action_press("p1_droite")
		Input.action_press("p1_special")
	if tick == 213:
		Input.action_release("p1_special")
		Input.action_release("p1_droite")
	if tick == 222:
		_capture("gaiko_ruee.png")
	if tick == 270:
		_verifier("la ruée le fait avancer (%.0f px)" % (j1.position.x - x_avant), j1.position.x - x_avant > 80.0)
		pnj.position = Vector2(j1.position.x + 120.0, -40.0)
		pnj.velocity = Vector2.ZERO
		degats_avant = pnj.degats
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 273:
		Input.action_release("p1_ultime")
	if tick == 300:
		_capture("gaiko_ultime.png")
	if tick == 360:
		_verifier("la tempête de lames fait très mal (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 25.0)
		print("Gaiko : %d test(s) rate(s)" % rates)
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
