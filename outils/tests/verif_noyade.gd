extends SceneTree
## 🧪 Noyade façon Smash : dans la mer de la plage, on nage 10 s puis on coule sans dégâts
## (image du coup reçu, mousse) jusqu'au KO ; sur l'île inondée, on nage sans limite.
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_noyade.gd

var tick := 0
var scene: Node = null
var j1: Node = null
var rates := 0
var phase := 0
var vies_avant := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1 and scene == null:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.equipes = false
		partie.frequence_objets = 0
		partie.mode_jeu = 0 # (match normal : la noyade coûte une vie)
		partie.effets_coups = false
		partie.joueur1 = "petit_cube"
		partie.choix_bots.assign(["sylvain", "?", "?"])
		_charger("plage_coraux")
		return false
	if phase == 0 and tick == 120:
		_verifier("la plage a une mer où nager (%s)" % j1.zone_eau, j1.zone_eau.has_area())
		j1.position = Vector2(j1.bord_terrain + 200.0, j1.zone_eau.position.y + 40.0) # 🌊 dans la mer, à côté de l'île
		j1.velocity = Vector2.ZERO
		vies_avant = j1.vies
	if phase == 0 and tick == 120 + 60 * 5:
		_verifier("après 5 s : il nage encore, pas de noyade (%.1f s)" % j1.temps_nage, j1.dans_eau and not j1.noyade)
		Input.action_press("p1_haut") # 🏊 il remonte pour rester à la surface
	if phase == 0 and tick == 120 + 60 * 11:
		_verifier("après 11 s : il coule (noyade, image « %s »)" % j1.sprite.animation, j1.noyade and j1.etat == "noyade")
		_verifier("sans dégâts (%.0f %%)" % j1.degats, j1.degats == 0.0)
		Input.action_release("p1_haut")
	if phase == 0 and tick == 120 + 60 * 16:
		_verifier("puis le KO : une vie de moins (%d → %d) et il est revenu hors de l'eau" % [vies_avant, j1.vies], j1.vies == vies_avant - 1 and not j1.noyade and not j1.dans_eau)
		phase = 1
		_charger("ile_inondee")
		tick = 0
	if phase == 1 and tick == 120:
		j1.position = Vector2(0.0, j1.zone_eau.position.y + 40.0) # 🌊 le lac de l'île inondée est au centre
		j1.velocity = Vector2.ZERO
		Input.action_press("p1_haut")
	if phase == 1 and tick == 120 + 60 * 13:
		_verifier("île inondée : 13 s dans l'eau sans couler (noyade %s, dans l'eau %s, position %s, lac %s)" % [j1.noyade, j1.dans_eau, j1.position, j1.zone_eau], j1.dans_eau and not j1.noyade)
		Input.action_release("p1_haut")
		print("Noyade : %d test(s) raté(s)" % rates)
		quit()
		return true
	return false


func _charger(terrain: String) -> void:
	var partie: Node = root.get_node("Partie")
	partie.terrain = terrain
	partie.choisir_pnjs()
	if scene != null:
		root.remove_child(scene)
		scene.free()
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	scene.cristaux_restants = 0
	j1 = scene.get_node("Monde2D/Joueur1")
	var bot: Node = scene.get_node("Monde2D/Joueur2")
	bot.mannequin = true # 🎯 (il ne doit pas frapper le nageur)
	bot.ia = false
	if bot.cerveau != null:
		bot.cerveau.queue_free()
		bot.cerveau = null


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
