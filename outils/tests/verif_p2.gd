extends SceneTree
## 🧪 Joueur 2 à la manette : deux humains + un bot, la manette passe aux actions p2_*, le
## joueur 2 répond à ses commandes, et tout revient quand on le remet en bot

var tick := 0
var scene: Node = null
var j1: Node = null
var j2: Node = null
var j3: Node = null
var rates := 0


func _a_manette(action: String) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			return true
	return false


func _trouver_texte(noeud: Node, texte: String) -> bool:
	if noeud is Label and String(noeud.text).contains(texte):
		return true
	for enfant in noeud.get_children():
		if _trouver_texte(enfant, texte):
			return true
	return false


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.commandes = {}
		InputMap.load_from_project_settings()
		partie.nombre_joueurs = 3
		partie.joueur2_actif = true
		partie.configurer_manettes()
		partie.equipes = false
		partie.frequence_objets = 0
		partie.mode_jeu = 0
		partie.joueur1 = "astra"
		partie.joueur2 = "obstinate"
		partie.choix_bots.assign(["?", "?", "?"])
		partie.choisir_pnjs()
		partie.terrain = "terrain_de_base"
		_verifier("2 humains et 1 bot (%d, %d)" % [partie.nombre_humains(), partie.nombre_bots()], partie.nombre_humains() == 2 and partie.nombre_bots() == 1 and partie.pnjs.size() == 1)
		_verifier("le bot n'est ni Astra ni Obstinate (%s)" % partie.pnjs[0], partie.pnjs[0] != "astra" and partie.pnjs[0] != "obstinate")
		_verifier("la manette est au joueur 2 (p2_saut oui, p1_saut non)", _a_manette("p2_saut") and not _a_manette("p1_saut") and _a_manette("p2_garde") and not _a_manette("p1_garde"))
		_verifier("la page Commandes montre toujours le bouton (%s)" % partie.nom_touche("p1_saut", "manette"), partie.nom_touche("p1_saut", "manette") == "A")
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
		j2 = scene.get_node("Monde2D/Joueur2")
		j3 = scene.get_node("Monde2D/Joueur3")
		_verifier("Joueur1 et Joueur2 humains, Joueur3 bot n° 1", not j1.ia and not j2.ia and j2.joueur == 2 and j3.ia and j3.numero_bot == 1)
		_verifier("le joueur 2 joue son combattant (%s)" % j2.id_personnage, j2.id_personnage == "obstinate")
		_verifier("sa pancarte dit « Joueur 2 · manette »", _trouver_texte(scene.get_node("HUD"), "Joueur 2 · manette"))
		j3.cerveau.queue_free()
		j3.cerveau = null
		j3.mannequin = true
	if tick == 40:
		Input.action_press("p2_saut")
	if tick == 42:
		Input.action_release("p2_saut")
	if tick == 46:
		_verifier("le joueur 2 saute avec ses commandes, pas le joueur 1 (%.0f, %.0f)" % [j2.velocity.y, j1.velocity.y], j2.velocity.y < -100.0 and j1.is_on_floor())
		partie.joueur2_actif = false
		partie.configurer_manettes()
		_verifier("remis en bot : la manette revient au joueur 1", _a_manette("p1_saut") and not _a_manette("p2_saut") and partie.nombre_humains() == 1)
		print("Joueur 2 : %d test(s) rate(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
