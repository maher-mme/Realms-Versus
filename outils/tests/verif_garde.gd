extends SceneTree
## 🧪 Garde : touche tenue au sol → état garde, coup amorti (un quart, pas d'éjection), usure,
## brisure et étourdissement, recharge ; actions, touches par défaut ; bots

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.commandes = {}
		InputMap.load_from_project_settings()
		partie.configurer_manettes()
		partie.equipes = false
		partie.frequence_objets = 0
		partie.mode_jeu = 0
		partie.effets_coups = false # 🧪 pas d'arrêt sur image pendant les mesures
		partie.joueur1 = "obstinate"
		partie.pnjs.assign(["petit_cube"])
		partie.niveaux_bots[0] = 4
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
		pnj = scene.get_node("Monde2D/Joueur2")
		_verifier("actions p1_garde et p2_garde", InputMap.has_action("p1_garde") and InputMap.has_action("p2_garde"))
		_verifier("touche M pour la garde (%s)" % partie.nom_touche("p1_garde", "clavier"), partie.nom_touche("p1_garde", "clavier") == "M")
		_verifier("bouton de manette pour la garde (%s)" % partie.nom_touche("p1_garde", "manette"), partie.nom_touche("p1_garde", "manette") == "RB")
		_verifier("la garde est dans la page Commandes", partie.ACTIONS_JOUEUR.any(func(a: Array) -> bool: return a[0] == "p1_garde"))
		_verifier("le bot expert sait se mettre en garde (%.2f)" % pnj.cerveau.chance_garde, pnj.cerveau.chance_garde >= 0.4)
		pnj.cerveau.queue_free()
		pnj.cerveau = null
		pnj.mannequin = true
		pnj.position = Vector2(300.0, -40.0)
		j1.position = Vector2(0.0, -40.0)
	if tick == 40:
		Input.action_press("p1_garde")
	if tick == 50:
		_verifier("touche tenue au sol : état garde (%s)" % j1.etat, j1.etat == "garde")
		var avant: float = j1.degats
		var endurance: float = j1.endurance_garde
		j1.subir_coup(12.0, 1, 30.0, 1.0, pnj)
		_verifier("coup amorti : 3 %% au lieu de 12 (%.1f)" % (j1.degats - avant), absf(j1.degats - avant - 3.0) < 0.01)
		_verifier("pas d'éjection (état %s)" % j1.etat, j1.etat == "garde")
		_verifier("la garde s'use sous le coup (%.2f → %.2f)" % [endurance, j1.endurance_garde], j1.endurance_garde < endurance - 0.25)
		_verifier("l'attaquant est crédité des dégâts amortis (%.1f)" % pnj.degats_infliges, absf(pnj.degats_infliges - 3.0) < 0.01)
	if tick == 60:
		Input.action_release("p1_garde")
	if tick == 66:
		_verifier("touche relâchée : retour au repos (%s)" % j1.etat, j1.etat == "repos")
	if tick == 70:
		Input.action_press("p1_garde")
	if tick == 200:
		_verifier("tenue trop longtemps : garde brisée, étourdi (%s, %.1f s, endurance %.2f)" % [j1.etat, j1.etourdi, j1.endurance_garde], j1.etat == "ejecte" and j1.etourdi > 0.3)
		Input.action_release("p1_garde")
	if tick == 520:
		_verifier("la garde se recharge (%.2f)" % j1.endurance_garde, j1.endurance_garde > 0.95)
		# 🧪 En l'air, pas de garde
		j1.position = Vector2(0.0, -400.0)
		Input.action_press("p1_garde")
	if tick == 526:
		_verifier("pas de garde en l'air (%s)" % j1.etat, j1.etat != "garde")
		Input.action_release("p1_garde")
		print("Garde : %d test(s) rate(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
