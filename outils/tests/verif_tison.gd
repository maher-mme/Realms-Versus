extends SceneTree
## 🧪 Tison : animations, marteau, geyser de lave qui court sur le sol, coup de botte aux deux
## geysers, charge, geyser qui le soulève, garde, accroche au bord, poids lourd, et l'ultime : la
## rangée de geysers géants touche les adversaires des deux côtés.
##   Godot_console.exe --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_tison.gd
## 📸 Captures (avec fenêtre) dans le dossier donné par la variable d'environnement DOSSIER_CAPTURES

const ANIMS := ["repos", "course", "saut", "chute", "ejection", "bord", "garde", "victoire", "atterrissage", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime"]

var tick := 0
var scene: Node = null
var j1: Node = null
var bots: Array = []
var rates := 0
var avant := 0.0
var y_avant := 0.0
var y_haut := 0.0
var depart: Array = []


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		_preparer()
	if tick < 490 and bots.size() > 1:
		# 🧍 le deuxième adversaire attend loin, sans gêner les essais un contre un
		bots[1].position = Vector2(780.0, -600.0)
		bots[1].velocity = Vector2.ZERO
	if tick > 340 and tick < 400:
		y_haut = minf(y_haut, j1.position.y)
	match tick:
		40:
			_capture("repos")
			_presser(["p1_attaque"])
		52:
			_capture("attaque")
		90:
			_verifier("le coup de marteau touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(-30.0)
			_presser(["p1_haut", "p1_attaque"])
		103:
			_capture("attaque_haut")
		135:
			_verifier("le coup vers le haut touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(120.0)
			_presser(["p1_bas", "p1_attaque"])
		147:
			_capture("attaque_bas")
		180:
			_verifier("le balayage touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(330.0)
			_presser(["p1_special"])
		204, 214:
			_capture("geyser_%d" % tick)
		250:
			_verifier("le geyser de lave touche à distance (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(-100.0) # 🌋 derrière lui : les deux geysers du coup de botte frappent des deux côtés
			_presser(["p1_bas", "p1_special"])
		270:
			_capture("botte")
		300:
			_verifier("le coup de botte touche aussi derrière lui (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(170.0)
			_presser(["p1_droite", "p1_special"])
		314:
			_capture("charge")
		340:
			_verifier("la charge touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(500.0)
			y_avant = j1.position.y
			y_haut = y_avant
			_presser(["p1_haut", "p1_special"])
		362:
			_capture("envol")
		400:
			_verifier("le geyser le soulève (%.0f px, %.1f m)" % [y_avant - y_haut, (y_avant - y_haut) / j1.pixels_par_unite], (y_avant - y_haut) / j1.pixels_par_unite > 8.0)
		415:
			_placer(500.0)
			j1.position.y = -5.0
		425:
			Input.action_press("p1_garde")
		435:
			_verifier("il se met en garde (%s)" % j1.etat, j1.etat == "garde")
			_capture("garde")
			Input.action_release("p1_garde")
		445:
			# 🧗 lâché juste à côté du rebord droit, un peu sous le plateau
			j1.position = Vector2(j1.bord_terrain + 30.0, 40.0)
			j1.velocity = Vector2(0.0, 50.0)
			j1.bord_refus = 0.0
		453:
			_verifier("il s'accroche au bord (%s)" % j1.etat, j1.etat == "bord")
		460:
			_capture("bord")
			Input.action_press("p1_haut")
		464:
			Input.action_release("p1_haut")
		490:
			j1.position = Vector2(0.0, -5.0)
			j1.velocity = Vector2.ZERO
			j1.regard = 1
			bots[0].position = Vector2(390.0, -5.0)
			bots[1].position = Vector2(-260.0, -5.0)
			for b in bots:
				b.velocity = Vector2.ZERO
				b.invulnerable = 0.0
			j1.preparer_ultime()
			depart = [bots[0].degats, bots[1].degats]
			_presser(["p1_ultime"])
		505, 520, 535, 550, 565:
			_capture("ultime_%d" % tick)
		640:
			_verifier("les geysers touchent l'adversaire de devant (+%.0f)" % (bots[0].degats - depart[0]), bots[0].degats > depart[0])
			_verifier("et celui de derrière (+%.0f)" % (bots[1].degats - depart[1]), bots[1].degats > depart[1])
			print("Tison : %d test(s) rate(s)" % rates)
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
	partie.joueur1 = "tison"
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
	_verifier("poids lourd (%.2f) et lent (%.0f)" % [j1.poids, j1.vitesse_course], j1.poids >= 1.3 and j1.vitesse_course <= 330.0)
	_verifier("220 pièces dans la boutique", int(partie.PRIX.get("tison", 0)) == 220)
	_placer(100.0)


## 🧍 Tison à gauche, tournée vers la droite, et le premier adversaire à cette distance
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
	root.get_texture().get_image().save_png(dossier + "/tison_" + nom + ".png")


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
