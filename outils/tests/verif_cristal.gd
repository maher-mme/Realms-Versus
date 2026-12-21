extends SceneTree
## 🧪 Cristal d'ultime : les coups donnent de l'énergie, le cristal tenu absorbe cette énergie,
## il garde son niveau quand il tombe, celui qui le finit a l'ultime (et pas avant), le combat
## en prévoit nombre de joueurs × 2, et un bot le veut toujours

var tick := 0
var phase := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var cristal: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	match phase:
		0:
			var partie: Node = root.get_node("Partie")
			partie.sauvegarde_active = false
			partie.tutoriel_fait = true
			partie.nombre_joueurs = 3
			partie.equipes = false
			partie.frequence_objets = 0
			partie.mode_jeu = 0
			partie.joueur1 = "petit_cube"
			partie.pnjs.assign(["sylvain", "nadir"])
			partie.terrain = "terrain_de_base"
			scene = load("res://scenes/combat.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			for c in get_nodes_in_group("joueurs"):
				c.set_physics_process(true)
			j1 = scene.get_node("Monde2D/Joueur1")
			pnj = scene.get_node("Monde2D/Joueur2")
			var veut: bool = false
			_verifier("6 cristaux prévus à 3 joueurs (%d)" % scene.cristaux_restants, scene.cristaux_restants == 6)
			_verifier("premier cristal après %.0f s" % scene.prochain_cristal, scene.prochain_cristal >= 20.0)
			cristal = scene.apparaitre_objet("cristal_ultime", 0.0, true)
			_verifier("le cristal tombe même sans objets activés", cristal != null and cristal.type == "cristal_ultime")
			veut = pnj.cerveau._veut_objet(cristal)
			_verifier("sans énergie, le bot ignore le cristal (%s)" % veut, not veut)
			pnj.ultime = 50.0
			_verifier("avec de l'énergie, il attend d'abord un peu (%s)" % pnj.cerveau._veut_objet(cristal), not pnj.cerveau._veut_objet(cristal))
			pnj.cerveau.patience_cristal[cristal.get_instance_id()] = 0
			_verifier("puis il le veut (%s)" % pnj.cerveau._veut_objet(cristal), pnj.cerveau._veut_objet(cristal))
			pnj.ultime = 0.0
			_verifier("un deuxième cristal ne tombe pas tant que celui-ci est en jeu", scene._cristal_en_jeu())
			# 🧪 Bots immobiles pour le reste du test
			for c in get_nodes_in_group("joueurs"):
				if c != j1 and c.cerveau != null:
					c.cerveau.queue_free()
					c.cerveau = null
					c.ia = false
					c.mannequin = true # 🎯 ni IA ni clavier (sinon il lit des touches p3_* qui n’existent pas)
					c.position = Vector2(900.0, -40.0)
			var tirages := 0
			for i in 200:
				if load("res://scripts/combat/objet.gd").type_aleatoire() == "cristal_ultime":
					tirages += 1
			_verifier("le cristal n'est jamais tiré au hasard", tirages == 0)
			pnj.subir_coup(20.0, 1, 30.0, 1.0, j1)
			_verifier("un coup donne de l'énergie (j1 %.1f, pnj %.1f) sans rendre l'ultime prêt" % [j1.ultime, pnj.ultime], j1.ultime > 0.0 and pnj.ultime > 0.0 and not j1.ultime_pret)
			j1.ultime = 60.0 # 🧪 énergie de départ : 60 %
			phase = 1
			tick = 0
		1:
			if tick == 5:
				j1.position = Vector2(0.0, -40.0)
				cristal.ramasser(j1)
				j1.objet_tenu = cristal
			if tick == 60:
				_verifier("l'énergie passe dans le cristal (jauge %.0f, cristal %.0f %%)" % [j1.ultime, cristal.charge * 100.0], j1.ultime < 60.0 and cristal.charge > 0.2)
			if tick == 200:
				_verifier("jauge vidée (%.0f), cristal à 60 %% (%.0f), ultime pas prêt" % [j1.ultime, cristal.charge * 100.0], j1.ultime < 1.0 and absf(cristal.charge - 0.6) < 0.03 and not j1.ultime_pret)
				# 🧪 Un coup fait lâcher le cristal : il garde son niveau
				j1.subir_coup(5.0, 1, 30.0, 0.5, pnj)
			if tick == 210:
				_verifier("lâché : le cristal garde son niveau (%.0f %%) et est libre (%s)" % [cristal.charge * 100.0, cristal.etat], absf(cristal.charge - 0.6) < 0.03 and cristal.est_libre())
				# 🧪 Le pnj, avec de l'énergie, finit de le remplir
				pnj.ultime = 100.0
				pnj.position = Vector2(0.0, -40.0)
				pnj.etat = "repos"
				cristal.position = Vector2(0.0, -40.0)
				cristal.ramasser(pnj)
				pnj.objet_tenu = cristal
			if tick == 210 + 90:
				_verifier("le pnj finit le cristal : son ultime est prêt (%s), cristal disparu (%s), jauge %.0f" % [pnj.ultime_pret, not is_instance_valid(cristal), pnj.ultime], pnj.ultime_pret and not is_instance_valid(cristal) and pnj.objet_tenu == null)
				_verifier("j1 n'a pas l'ultime (%s)" % j1.ultime_pret, not j1.ultime_pret)
				j1.ultime = 100.0
				j1.entrees["ultime"] = true
				j1._gerer_attaques(0.0, true)
				_verifier("jauge pleine sans cristal : pas d'ultime (état %s)" % j1.etat, j1.etat != "ultime")
				print("Cristal : %d test(s) rate(s)" % rates)
				return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
