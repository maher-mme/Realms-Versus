extends SceneTree
## 🧪 Nitro : animations, épée rouge, garde, tornade, vents, charge dans l'éclair, montée, et surtout l'ultime :
## la foudre frappe les trois adversaires en même temps, même en l'air au-dessus du vide, 20 dégâts chacun.
##   Godot_console.exe --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_nitro.gd
## 📸 Captures (avec fenêtre) dans le dossier donné par la variable d'environnement DOSSIER_CAPTURES

const ANIMS := ["repos", "course", "saut", "chute", "ejection", "bord", "garde", "victoire", "atterrissage", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime"]

var tick := 0
var scene: Node = null
var j1: Node = null
var bots: Array = []
var rates := 0
var avant := 0.0
var x_avant := 0.0
var y_avant := 0.0
var y_min := 0.0
var depart_ultime: Array = []
var ticks_coup: Array = [-1, -1, -1]
var en_vol := false ## ⚡ deux adversaires tenus en l'air, l'un très loin au-dessus du vide


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		_preparer()
	if tick < 415 and not bots.is_empty():
		# 🧍 les deux autres attendent loin, sans gêner les essais un contre un
		for i in [1, 2]:
			bots[i].position = Vector2(700.0 + 80.0 * i, -600.0)
			bots[i].velocity = Vector2.ZERO
	match tick:
		40:
			_capture("repos")
			_presser(["p1_attaque"])
		49:
			_capture("attaque")
		85:
			_verifier("le coup d'épée touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(-50.0)
			_presser(["p1_haut", "p1_attaque"])
		97:
			_capture("attaque_haut")
		130:
			_verifier("l'épée vers le haut touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(110.0)
			_presser(["p1_bas", "p1_attaque"])
		145:
			_capture("attaque_bas")
		175:
			_verifier("l'épée au ras du sol touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(380.0)
			_presser(["p1_special"])
		200:
			_capture("tornade")
		240:
			_verifier("la tornade touche de loin (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(90.0)
			_presser(["p1_bas", "p1_special"])
		256:
			_capture("vents")
		285:
			_verifier("les vents touchent autour de lui (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(170.0)
			x_avant = j1.position.x
			_presser(["p1_droite", "p1_special"])
		297:
			_capture("charge")
		325:
			_verifier("la charge avance (%.0f px)" % (j1.position.x - x_avant), j1.position.x - x_avant > 80.0)
			_verifier("la charge touche (+%.0f)" % (bots[0].degats - avant), bots[0].degats > avant)
			_placer(500.0)
			y_avant = j1.position.y
			_presser(["p1_haut", "p1_special"])
		342:
			_capture("montee")
		345:
			_verifier("il monte dans la foudre (%.0f px)" % (y_avant - j1.position.y), y_avant - j1.position.y > 80.0)
		385:
			_placer(500.0) # 🧍 reposé au sol après sa montée
			j1.position.y = -5.0
		395:
			Input.action_press("p1_garde")
		405:
			_verifier("il se met en garde (%s)" % j1.etat, j1.etat == "garde" and String(j1.sprite.animation).begins_with("garde"))
			_capture("garde")
			Input.action_release("p1_garde")
		420:
			en_vol = true
			j1.position = Vector2(-100.0, j1.position.y)
			j1.velocity = Vector2.ZERO
			bots[0].position = Vector2(120.0, -40.0)
			bots[0].velocity = Vector2.ZERO
			for b in bots:
				b.invulnerable = 0.0
			j1.preparer_ultime()
			depart_ultime = [bots[0].degats, bots[1].degats, bots[2].degats, j1.degats]
			_presser(["p1_ultime"])
		520:
			en_vol = false
			for i in 3:
				var recu: float = bots[i].degats - depart_ultime[i]
				_verifier("la foudre frappe l'adversaire %d : %.0f dégâts" % [i + 1, recu], is_equal_approx(recu, 20.0))
			_verifier("tous au même instant %s" % [ticks_coup], ticks_coup[0] > 0 and ticks_coup[0] == ticks_coup[1] and ticks_coup[1] == ticks_coup[2])
			_verifier("Nitro ne se blesse pas", is_equal_approx(j1.degats, depart_ultime[3]))
			print("Nitro : %d test(s) rate(s)" % rates)
			quit()
			return true
	if en_vol:
		# 🕳️ l'adversaire 2 en plein saut, le 3 hors du terrain, sans sol dessous
		if ticks_coup[1] < 0:
			bots[1].position = Vector2(330.0, -330.0)
			bots[1].velocity = Vector2.ZERO
		if ticks_coup[2] < 0:
			bots[2].position = Vector2(-900.0, -100.0)
			bots[2].velocity = Vector2.ZERO
		for i in 3:
			if ticks_coup[i] < 0 and bots[i].degats > depart_ultime[i]:
				ticks_coup[i] = tick
				if i == 2:
					_capture("ultime_impact")
		if tick in [440, 452, 456, 460, 464, 468, 476]:
			_capture("ultime_%d" % tick)
	return false


func _preparer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 4
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 2
	partie.effets_coups = false
	partie.joueur1 = "nitro"
	partie.pnjs.assign(["grondar", "obstinate", "astra"])
	partie.terrain = "terrain_de_base"
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	for n in ["Joueur2", "Joueur3", "Joueur4"]:
		var b: Node = scene.get_node_or_null("Monde2D/" + n)
		if b != null:
			bots.append(b)
	scene.cristaux_restants = 0
	_verifier("trois adversaires présents (%d)" % bots.size(), bots.size() == 3)
	var manque: Array = []
	for a in ANIMS:
		if not j1.sprite.sprite_frames.has_animation(a):
			manque.append(a)
	_verifier("toutes ses animations (%s)" % [manque], manque.is_empty())
	_verifier("220 pièces dans la boutique", int(partie.PRIX.get("nitro", 0)) == 220)
	_placer(100.0)


## 🧍 Nitro au centre, tourné vers la droite, et le premier adversaire à cette distance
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
	root.get_texture().get_image().save_png(dossier + "/nitro_" + nom + ".png")


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
