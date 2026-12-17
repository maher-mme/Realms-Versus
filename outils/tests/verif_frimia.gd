extends SceneTree
## 🧪 Frimia : animations, sceptre, éclat de glace, pic de glace, glissade, pilier, garde,
## accroche au bord, et l'ultime : le blizzard gèle tous les adversaires, proches et lointains,
## puis les éjecte.
##   Godot_console.exe --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_frimia.gd
## 📸 Captures (avec fenêtre) dans le dossier donné par la variable d'environnement DOSSIER_CAPTURES

const ANIMS := ["repos", "course", "saut", "chute", "ejection", "bord", "garde", "victoire", "atterrissage", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime"]

var tick := 0
var scene: Node = null
var j1: Node = null
var bots: Array = []
var rates := 0
var avant := 0.0
var y_avant := 0.0
var x_bot := 0.0
var depart: Array = []


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		_preparer()
	if tick < 420 and bots.size() > 1:
		# 🧍 le deuxième adversaire attend loin, sans gêner les essais un contre un
		bots[1].position = Vector2(780.0, -600.0)
		bots[1].velocity = Vector2.ZERO
	match tick:
		40:
			_capture("repos")
			_presser(["p1_attaque"])
		50:
			_capture("attaque")
		85:
			_verifier("le coup de sceptre touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(-40.0)
			_presser(["p1_haut", "p1_attaque"])
		130:
			_verifier("l'arc de givre touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(110.0)
			_presser(["p1_bas", "p1_attaque"])
		175:
			_verifier("la fente touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(420.0)
			_presser(["p1_special"])
		190:
			_capture("eclat")
		240:
			_verifier("l'éclat de glace touche de loin (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(110.0)
			_presser(["p1_bas", "p1_special"])
		254:
			_capture("pic")
		285:
			_verifier("le pic de glace touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(170.0)
			_presser(["p1_droite", "p1_special"])
		297:
			_capture("glissade")
		325:
			_verifier("la glissade touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(500.0)
			y_avant = j1.position.y
			_presser(["p1_haut", "p1_special"])
		342:
			_capture("envol")
		345:
			_verifier("elle s'envole (%.0f px)" % (y_avant - j1.position.y), y_avant - j1.position.y > 80.0)
		385:
			_placer(500.0)
			j1.position.y = -5.0
		395:
			Input.action_press("p1_garde")
		405:
			_verifier("elle se met en garde (%s)" % j1.etat, j1.etat == "garde")
			_capture("garde")
			Input.action_release("p1_garde")
		410:
			# 🧗 lâchée juste à côté du rebord droit, un peu sous le plateau
			j1.position = Vector2(j1.bord_terrain + 30.0, 40.0)
			j1.velocity = Vector2(0.0, 50.0)
			j1.bord_refus = 0.0
		418:
			_verifier("elle s'accroche au bord (%s)" % j1.etat, j1.etat == "bord")
		424:
			_capture("bord")
			Input.action_press("p1_haut")
		428:
			Input.action_release("p1_haut")
		440:
			j1.position = Vector2(-100.0, -5.0)
			j1.velocity = Vector2.ZERO
			j1.regard = 1
			bots[0].position = Vector2(80.0, -5.0)
			bots[1].position = Vector2(-520.0, -5.0)
			for b in bots:
				b.velocity = Vector2.ZERO
				b.invulnerable = 0.0
			j1.preparer_ultime()
			depart = [bots[0].degats, bots[1].degats]
			_presser(["p1_ultime"])
		470, 500, 530:
			_capture("ultime_%d" % tick)
		505:
			_verifier("le blizzard gèle le proche", bots[0].a_effet("gele"))
			_verifier("et le lointain", bots[1].a_effet("gele"))
		600:
			_verifier("le blizzard frappe le proche (+%.0f)" % (bots[0].degats - depart[0]), bots[0].degats > depart[0])
			_verifier("et le lointain (+%.0f)" % (bots[1].degats - depart[1]), bots[1].degats > depart[1])
			print("Frimia : %d test(s) rate(s)" % rates)
			quit()
			return true
	return false


func _preparer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 3
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 2
	partie.effets_coups = false
	partie.joueur1 = "frimia"
	partie.pnjs.assign(["grondar", "obstinate"])
	partie.terrain = "terrain_de_base"
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	for n in ["Joueur2", "Joueur3"]:
		var b: Node = scene.get_node_or_null("Monde2D/" + n)
		if b != null:
			bots.append(b)
	scene.cristaux_restants = 0
	_verifier("deux adversaires présents (%d)" % bots.size(), bots.size() == 2)
	var manque: Array = []
	for a in ANIMS:
		if not j1.sprite.sprite_frames.has_animation(a):
			manque.append(a)
	_verifier("toutes ses animations (%s)" % [manque], manque.is_empty())
	_verifier("150 pièces dans la boutique", int(partie.PRIX.get("frimia", 0)) == 150)
	_placer(100.0)


## 🧍 Frimia à gauche, tournée vers la droite, et le premier adversaire à cette distance
func _placer(ecart: float) -> void:
	j1.position = Vector2(-150.0, -40.0 if tick < 5 else minf(j1.position.y, -5.0))
	j1.velocity = Vector2.ZERO
	j1.regard = 1
	bots[0].position = Vector2(-150.0 + ecart, -40.0 if tick < 5 else -5.0)
	bots[0].velocity = Vector2.ZERO
	bots[0].invulnerable = 0.0
	avant = bots[0].degats


func _presser(actions: Array) -> void:
	for a in actions:
		Input.action_press(a)
	await create_timer(0.05).timeout
	for a in actions:
		Input.action_release(a)


func _capture(nom: String) -> void:
	var dossier := OS.get_environment("DOSSIER_CAPTURES")
	if DisplayServer.get_name() == "headless" or dossier == "":
		return
	root.get_texture().get_image().save_png(dossier + "/frimia_" + nom + ".png")


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
