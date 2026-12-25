extends SceneTree
## 🧪 Alizée : animations, sabre, boulet de canon, ancre, ruée, grappin (montée haute et rebord
## attrapé de loin), garde, et l'ultime : le navire volant lâche ses boulets sur les adversaires.
##   Godot_console.exe --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_alizee.gd
## 📸 Captures (avec fenêtre) dans le dossier donné par la variable d'environnement DOSSIER_CAPTURES

const ANIMS := ["repos", "course", "saut", "chute", "ejection", "bord", "garde", "victoire", "atterrissage", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime", "projectile_navire"]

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
	if tick < 470 and bots.size() > 1:
		# 🧍 le deuxième adversaire attend loin, sans gêner les essais un contre un
		bots[1].position = Vector2(780.0, -600.0)
		bots[1].velocity = Vector2.ZERO
	if tick > 330 and tick < 385:
		y_haut = minf(y_haut, j1.position.y)
	match tick:
		40:
			_capture("repos")
			_presser(["p1_attaque"])
		48:
			_capture("attaque")
		85:
			_verifier("le coup de sabre touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(-30.0)
			_presser(["p1_haut", "p1_attaque"])
		94:
			_capture("attaque_haut")
		130:
			_verifier("le coup vers le haut touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(110.0)
			_presser(["p1_bas", "p1_attaque"])
		139:
			_capture("attaque_bas")
		175:
			_verifier("le balayage touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(420.0)
			_presser(["p1_special"])
		192:
			_capture("canon")
		240:
			_verifier("le boulet de canon touche de loin (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(90.0)
			_presser(["p1_bas", "p1_special"])
		254:
			_capture("ancre")
		285:
			_verifier("l'ancre touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(170.0)
			_presser(["p1_droite", "p1_special"])
		297:
			_capture("ruee")
		325:
			_verifier("la ruée touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(500.0)
			y_avant = j1.position.y
			y_haut = y_avant
			_presser(["p1_haut", "p1_special"])
		342:
			_capture("grappin")
		385:
			# 🪝 17 m demandés : nettement plus haut que les 13-14 m des autres
			_verifier("le grappin la monte haut (%.0f px, %.1f m)" % [y_avant - y_haut, (y_avant - y_haut) / j1.pixels_par_unite], (y_avant - y_haut) / j1.pixels_par_unite > 15.0)
		400:
			_placer(500.0)
			j1.position.y = -5.0
		410:
			Input.action_press("p1_garde")
		420:
			_verifier("elle se met en garde (%s)" % j1.etat, j1.etat == "garde")
			_capture("garde")
			Input.action_release("p1_garde")
		430:
			# 🪝 lâchée loin du rebord droit (150 px : hors de portée des autres, 70 px), bien sous le plateau
			j1.position = Vector2(j1.bord_terrain + 150.0, 200.0)
			j1.velocity = Vector2(0.0, 50.0)
			j1.bord_refus = 0.0
		438:
			_verifier("le grappin attrape le rebord de loin (%s)" % j1.etat, j1.etat == "bord")
		450:
			_capture("bord")
			Input.action_press("p1_haut")
		454:
			Input.action_release("p1_haut")
		470:
			j1.position = Vector2(-100.0, -5.0)
			j1.velocity = Vector2.ZERO
			j1.regard = 1
			bots[0].position = Vector2(150.0, -5.0)
			bots[1].position = Vector2(-420.0, -5.0)
			for b in bots:
				b.velocity = Vector2.ZERO
				b.invulnerable = 0.0
				b.set_physics_process(false) # 🧍 ils attendent la salve sans bouger
			j1.preparer_ultime()
			depart = [bots[0].degats, bots[1].degats]
			_presser(["p1_ultime"])
		485, 515, 545, 575, 605, 635:
			_capture("ultime_%d" % tick)
		720:
			_verifier("la salve touche l'adversaire de devant (+%.0f)" % (bots[0].degats - depart[0]), bots[0].degats > depart[0])
			_verifier("et celui de derrière (+%.0f)" % (bots[1].degats - depart[1]), bots[1].degats > depart[1])
			print("Alizée : %d test(s) rate(s)" % rates)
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
	partie.joueur1 = "alizee"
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
	_verifier("son nom s'écrit avec l'accent (%s)" % partie.nom_affiche("alizee"), partie.nom_affiche("alizee") == "Alizée")
	_verifier("150 pièces dans la boutique", int(partie.PRIX.get("alizee", 0)) == 150)
	_placer(100.0)


## 🧍 Alizée à gauche, tournée vers la droite, et le premier adversaire à cette distance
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
	root.get_texture().get_image().save_png(dossier + "/alizee_" + nom + ".png")


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
