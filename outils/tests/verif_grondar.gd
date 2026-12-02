extends SceneTree
## 🧪 Grondar : animations, réglages, séisme (touche au sol, épargne en l'air)

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0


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
		partie.joueur1 = "grondar"
		partie.pnjs.assign(["petit_cube"])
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
		_verifier("le plus lourd (poids %.2f, vitesse %.0f)" % [j1.poids, j1.vitesse_course], j1.poids >= 1.4 and j1.vitesse_course <= 300.0)
		j1.position = Vector2(-200.0, -40.0)
		pnj.position = Vector2(250.0, -40.0) # 🧪 loin : le séisme porte partout
		j1.regard = 1
	if tick == 60:
		degats_avant = pnj.degats
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 63:
		Input.action_release("p1_ultime")
	if tick == 180:
		_verifier("séisme : le mannequin au sol, loin, est projeté (+%.0f, état %s)" % [pnj.degats - degats_avant, pnj.etat], pnj.degats - degats_avant >= 14.0)
		_capture("seisme_grondar.png")
		pnj.position = Vector2(250.0, -300.0) # 🧪 en l'air cette fois
		pnj.velocity = Vector2.ZERO
		pnj.etat = "chute"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		degats_avant = pnj.degats
		j1.preparer_ultime()
	if tick == 182:
		Input.action_press("p1_ultime")
	if tick == 185:
		Input.action_release("p1_ultime")
		_verifier("deuxième ultime parti (état %s)" % j1.etat, j1.etat == "ultime")
	if tick == 230:
		_verifier("en l'air au moment du coup : épargné (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant < 1.0)
		print("Grondar : %d test(s) rate(s)" % rates)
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
