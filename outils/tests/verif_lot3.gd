extends SceneTree
## 🧪 Lot 3 : coup de grâce (ralenti + gros plan), enchaînement de trois coups, bouclier de
## cristal à deux coups, stats détaillées, et les cinq objets nouveaux

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var hud: Node = null
var camera: Node = null
var rates := 0
var objet: Node = null
var v_normal := 0.0
var x_avant := 0.0
var echelle_avant := Vector2.ONE


func _charger() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 0
	partie.vies = 3
	partie.effets_coups = true
	partie.joueur1 = "obstinate"
	partie.pnjs.assign(["petit_cube"])
	partie.terrain = "terrain_de_base"
	paused = false
	Engine.time_scale = 1.0
	if scene != null:
		root.remove_child(scene)
		scene.free()
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	pnj = scene.get_node("Monde2D/Joueur2")
	hud = scene.get_node("HUD")
	camera = scene.get_node("Monde2D/Camera2D")
	scene.cristaux_restants = 0
	pnj.cerveau.queue_free()
	pnj.cerveau = null
	pnj.mannequin = true
	j1.position = Vector2(-100.0, -40.0)
	pnj.position = Vector2(60.0, -40.0)
	j1.regard = 1


func _frapper() -> void:
	# 🧪 Une attaque de base qui touche (le mannequin est devant, à portée)
	Input.action_press("p1_attaque")


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		_charger()
	# ⚔️ Enchaînement : trois attaques qui touchent, la troisième est le coup final
	if tick == 60 or tick == 100 or tick == 140:
		pnj.position = Vector2(j1.position.x + 70.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		_frapper()
	if tick == 62 or tick == 102 or tick == 142:
		Input.action_release("p1_attaque")
	if tick == 99:
		_verifier("premier coup compté dans l'enchaînement (%d)" % j1.enchainement, j1.enchainement == 1)
	if tick == 139:
		_verifier("deuxième coup compté (%d)" % j1.enchainement, j1.enchainement == 2)
		v_normal = pnj.velocity.length()
	if tick == 143:
		_verifier("troisième attaque : coup final (%s, état %s)" % [j1.coup_final, j1.etat], j1.coup_final)
	if tick == 160:
		_verifier("le coup final envoie plus loin (%.0f contre %.0f px/s)" % [pnj.velocity.length(), v_normal], pnj.velocity.length() > v_normal * 1.3)
		_verifier("stats : plus gros coup %.1f, encaissés %.1f" % [j1.plus_gros_coup, pnj.degats_encaisses], j1.plus_gros_coup >= 10.0 and pnj.degats_encaisses > 20.0)
	# 💎 Bouclier de cristal : deux coups annulés, le troisième passe
	if tick == 200:
		pnj.position = Vector2(60.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.appliquer_effet("bouclier", 20.0)
		var avant: float = pnj.degats
		pnj.subir_coup(10.0, 1, 30.0, 1.0, j1)
		pnj.subir_coup(10.0, 1, 30.0, 1.0, j1)
		_verifier("bouclier : deux coups annulés (dégâts %.0f → %.0f, encore %d)" % [avant, pnj.degats, pnj.bouclier_coups], pnj.degats == avant and pnj.a_effet("bouclier") == false)
		pnj.invulnerable = 0.0
		pnj.subir_coup(10.0, 1, 30.0, 1.0, j1)
		_verifier("le troisième coup passe (%.0f)" % (pnj.degats - avant), pnj.degats - avant >= 9.9)
	# 🎬 Coup de grâce : dernière vie, dernier adversaire, gros coup près du bord
	if tick == 260:
		Engine.time_scale = 1.0
		pnj.vies = 1
		pnj.degats = 120.0
		pnj.position = Vector2(300.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		pnj.subir_coup(14.0, 1, 35.0, 1.5, j1)
		_verifier("coup de grâce : ralenti (vitesse du temps %.2f)" % Engine.time_scale, is_equal_approx(Engine.time_scale, 0.3))
		_verifier("coup de grâce : gros plan de la caméra (%.1f s)" % camera.gros_plan, camera.gros_plan > 0.5)
	if tick == 330:
		_verifier("le temps est revenu à la normale (%.2f)" % Engine.time_scale, is_equal_approx(Engine.time_scale, 1.0))
		# 🧪 Un coup ordinaire à 0 % sur une cible loin du bord ne déclenche rien
		pnj.vies = 3
		pnj.degats = 0.0
		pnj.position = Vector2(0.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		pnj.subir_coup(5.0, 1, 30.0, 1.0, j1)
		_verifier("un petit coup ne déclenche pas le ralenti (%.2f)" % Engine.time_scale, Engine.time_scale < 0.1 or is_equal_approx(Engine.time_scale, 1.0))
	# 🔨 Marteau lancé : choc au sol, puis éclat
	if tick == 400:
		Engine.time_scale = 1.0
		pnj.position = Vector2(200.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		objet = scene.apparaitre_objet("marteau", -100.0, true)
		objet.position = Vector2(-100.0, -30.0)
	if tick == 430:
		objet.ramasser(j1)
		j1.objet_tenu = objet
		x_avant = pnj.degats
		Input.action_press("p1_attaque")
	if tick == 432:
		Input.action_release("p1_attaque")
	if tick == 433:
		_verifier("marteau lancé (état %s)" % objet.etat, objet.etat == "lance")
	if tick == 520:
		_verifier("le marteau a frappé le mannequin ou le sol (dégâts +%.0f, objet %s)" % [pnj.degats - x_avant, "éclat" if is_instance_valid(objet) and objet.etat == "eclat" else "disparu"], pnj.degats - x_avant >= 8.0 or not is_instance_valid(objet) or objet.etat == "eclat")
	# 🪃 Boomerang : aller, retour, et de nouveau dans la main
	if tick == 560:
		pnj.position = Vector2(220.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		j1.objet_tenu = null
		objet = scene.apparaitre_objet("boomerang", -100.0, true)
		objet.position = Vector2(-100.0, -30.0)
	if tick == 580:
		objet.ramasser(j1)
		j1.objet_tenu = objet
		x_avant = pnj.degats
		Input.action_press("p1_attaque")
	if tick == 582:
		Input.action_release("p1_attaque")
	if tick == 586:
		_verifier("boomerang en vol (état %s)" % objet.etat, objet.etat == "boomerang")
	if tick == 700:
		_verifier("le boomerang a touché le mannequin (+%.0f)" % (pnj.degats - x_avant), pnj.degats - x_avant >= 6.0)
		_verifier("et il est revenu dans la main (%s)" % (j1.objet_tenu != null and is_instance_valid(objet) and objet.etat == "tenu"), j1.objet_tenu != null and is_instance_valid(objet) and objet.etat == "tenu")
	# 🍄 Champignon posé : quiconque marche dessus bondit
	if tick == 720:
		if is_instance_valid(objet):
			objet.queue_free()
		j1.objet_tenu = null
		objet = scene.apparaitre_objet("champignon", -100.0, true)
		objet.position = Vector2(-100.0, -30.0)
	if tick == 740:
		objet.ramasser(j1)
		j1.objet_tenu = objet
		Input.action_press("p1_attaque")
	if tick == 742:
		Input.action_release("p1_attaque")
	if tick == 750:
		_verifier("champignon posé (état %s)" % objet.etat, objet.etat == "actif")
		pnj.position = Vector2(objet.global_position.x, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
	if tick == 775:
		_verifier("le mannequin a bondi (vitesse %.0f, y %.0f)" % [pnj.velocity.y, pnj.position.y], pnj.position.y < -120.0)
	# 🧪 Potion de géant : plus grand, puis retour à la normale
	if tick == 820:
		objet.queue_free()
		echelle_avant = j1.sprite.scale
		objet = scene.apparaitre_objet("potion_geant", -100.0, true)
		objet.ramasser(j1)
		j1.objet_tenu = objet
		Input.action_press("p1_attaque")
	if tick == 822:
		Input.action_release("p1_attaque")
	if tick == 826:
		_verifier("géant : sprite agrandi (%.2f → %.2f), zone du corps plus grande" % [echelle_avant.x, j1.sprite.scale.x], j1.a_effet("geant") and j1.sprite.scale.x > echelle_avant.x * 1.3 and j1.rect_corps().size.x > 60.0)
		j1.effets["geant"] = 0.05 # 🧪 on abrège
	if tick == 840:
		_verifier("fin de l'effet : taille normale (%.2f)" % j1.sprite.scale.x, not j1.a_effet("geant") and is_equal_approx(j1.sprite.scale.x, echelle_avant.x))
	# 🧲 Aimant : le mannequin est aspiré vers Obstinate
	if tick == 860:
		pnj.position = Vector2(350.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		x_avant = pnj.position.x
		objet = scene.apparaitre_objet("aimant", -100.0, true)
		objet.ramasser(j1)
		j1.objet_tenu = objet
		Input.action_press("p1_attaque")
	if tick == 862:
		Input.action_release("p1_attaque")
	if tick == 900:
		_verifier("aimant : le mannequin a été attiré (x %.0f → %.0f)" % [x_avant, pnj.position.x], pnj.position.x < x_avant - 120.0)
		print("Lot 3 : %d test(s) rate(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
