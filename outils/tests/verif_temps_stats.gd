extends SceneTree
## 🧪 Mode temps (chrono, vies infinies, score), statistiques (dégâts infligés, KO donnés et
## reçus), événement du terrain (stalactite de la grotte) et noms des touches

var tick := 0
var phase := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	match phase:
		0:
			partie.sauvegarde_active = false
			partie.tutoriel_fait = true
			partie.nombre_joueurs = 2
			partie.equipes = false
			partie.frequence_objets = 0
			partie.mode_jeu = 1
			partie.duree_match = 0
			partie.joueur1 = "petit_cube"
			partie.pnjs.assign(["sylvain"])
			partie.terrain = "grotte"
			_verifier("touche du saut au clavier = Espace (%s)" % partie.nom_touche("p1_saut", "clavier"), partie.nom_touche("p1_saut", "clavier") == "Espace")
			_verifier("bouton du saut à la manette = A (%s)" % partie.nom_touche("p1_saut", "manette"), partie.nom_touche("p1_saut", "manette") == "A")
			_verifier("Start fait pause / retour", InputMap.action_get_events("ui_cancel").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START))
			scene = load("res://scenes/combat.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			for c in get_nodes_in_group("joueurs"):
				c.set_physics_process(true)
			j1 = scene.get_node("Monde2D/Joueur1")
			pnj = scene.get_node("Monde2D/Joueur2")
			pnj.cerveau.queue_free()
			pnj.cerveau = null
			pnj.ia = false
			var hud: Node = scene.get_node("HUD")
			_verifier("vies infinies en mode temps (%d)" % j1.vies, j1.vies == 99)
			_verifier("chrono affiché à 2:00 (%s)" % (hud.chrono.text if hud.chrono != null else "aucun"), hud.chrono != null and hud.chrono.text == "2:00")
			_verifier("charge d'ultime de petit_cube = 1.3 (%s)" % j1.charge_ultime, is_equal_approx(j1.charge_ultime, 1.3))
			var evenement: Node = scene.get_node_or_null("Monde2D/Evenement")
			_verifier("événement stalactite créé pour la grotte", evenement != null and evenement.type == "stalactite")
			if evenement != null:
				evenement.attente = 0.05
			phase = 1
			tick = 0
		1:
			var evenement: Node = scene.get_node_or_null("Monde2D/Evenement")
			if tick == 5:
				j1.position = Vector2(-300.0, -10.0)
				pnj.position = Vector2(300.0, -10.0)
				pnj.subir_coup(10.0, 1, 30.0, 1.0, j1)
				_verifier("dégâts infligés comptés pour j1 (%.0f)" % j1.degats_infliges, is_equal_approx(j1.degats_infliges, 10.0))
			if tick == 10:
				_verifier("alerte de la stalactite en cours (%s)" % evenement.phase, evenement.phase == "alerte")
				pnj.position = Vector2(0.0, 5000.0) # 📊 KO du pnj, j1 l'a touché il y a moins de 6 s
			if tick == 120:
				_verifier("KO reçu par le pnj (%d) et donné à j1 (%d)" % [pnj.ko_recus, j1.ko_donnes], pnj.ko_recus == 1 and j1.ko_donnes == 1)
				_verifier("la stalactite est tombée et l'événement s'est rangé (phase « %s »)" % evenement.phase, evenement.phase == "")
				var hud: Node = scene.get_node("HUD")
				hud.chrono_actif = true
				hud.temps_restant = 0.3
			if tick == 340:
				var hud: Node = scene.get_node("HUD")
				_verifier("le match s'est terminé au temps", hud.fini)
				var vainqueur := false
				for n in hud.find_children("*", "Label", true, false):
					if n.text == "VAINQUEUR":
						vainqueur = true
				_verifier("écran de résultats avec un vainqueur", vainqueur)
				var tableau := hud.find_children("*", "GridContainer", true, false)
				_verifier("tableau des statistiques présent", not tableau.is_empty())
				print("Temps et stats : %d test(s) rate(s)" % rates)
				paused = false
				return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
