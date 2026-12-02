extends SceneTree
## 🧪 Écran des combattants façon Smash : jetons, tuile « ? », étapes au clavier, choix des
## bots respectés par Partie.choisir_pnjs

var tick := 0
var scene: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 4
		partie.equipes = false
		partie.joueur1 = "petit_cube"
		partie.mode_jeu = 0
		partie.joueur2_actif = false
		partie.choix_bots.assign(["?", "?", "?"])
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		return false
	if tick == 5:
		var ids: Array = scene.ids
		_verifier("une tuile par combattant + « ? » (%d)" % scene.tuiles.size(), scene.tuiles.size() == ids.size() + 1)
		scene._valider() # écran des modes -> nombre de joueurs
		scene._valider() # -> écran des combattants
		_verifier("4 jetons", scene.jetons.size() == 4)
		_verifier("ton jeton sur petit_cube", scene.jetons[0]["tuile"] == ids.find("petit_cube"))
		_verifier("les bots sur « ? » par défaut", scene.jetons[1]["tuile"] == ids.size() and scene.jetons[3]["tuile"] == ids.size())
		_verifier("7 étapes (toi, puis jeton + niveau par bot)", scene.etapes.size() == 7)
		# 🎨 Couleurs façon Smash : huit en boucle, et deux jetons identiques séparés d'office
		scene._poser_couleur(0, 9)
		_verifier("couleur 9 boucle sur 1 (%d)" % partie.couleur_joueur1, partie.couleur_joueur1 == 1)
		scene._poser_couleur(0, 0)
		partie.couleurs_bots[0] = 0
		scene._poser_jeton(1, ids.find("petit_cube"))
		_verifier("bot 1 sur le même combattant prend une autre couleur (%d)" % partie.couleurs_bots[0], partie.couleurs_bots[0] != 0)
		scene._poser_jeton(1, ids.size())
		# 🎯 déplacement au clavier : droite puis bas
		scene._poser_jeton(0, scene.jetons[0]["tuile"] + 1)
		var attendu: int = (ids.find("petit_cube") + 1) % (ids.size() + 1)
		_verifier("Droite déplace le jeton (%d)" % scene.jetons[0]["tuile"], scene.jetons[0]["tuile"] == attendu)
		scene._poser_jeton(0, ids.find("neree"))
		scene._etape_suivante() # -> jeton bot 1
		_verifier("Entrée passe au jeton du bot 1", scene._jeton_actif() == 1 and scene.etapes[scene.etape]["type"] == "jeton")
		scene._poser_jeton(1, ids.find("sylvain"))
		scene._etape_suivante() # -> niveau bot 1
		_verifier("puis au niveau du bot 1", scene.etapes[scene.etape]["type"] == "niveau")
		scene._choisir_niveau(0, 4)
		for k in 4:
			scene._etape_suivante() # bot 2 jeton, niveau, bot 3 jeton, niveau
		_verifier("dernière étape atteinte (%d/%d)" % [scene.etape, scene.etapes.size()], scene.etape == scene.etapes.size() - 1)
		scene._etape_suivante() # valide l'écran 2 -> écran 3
		_verifier("écran des terrains affiché", scene.page == 3)
		_verifier("joueur1 = neree (%s)" % partie.joueur1, partie.joueur1 == "neree")
		_verifier("choix_bots = [sylvain, ?, ?] (%s)" % [partie.choix_bots], partie.choix_bots[0] == "sylvain" and partie.choix_bots[1] == "?" and partie.choix_bots[2] == "?")
		_verifier("niveau du bot 1 = 4", partie.niveaux_bots[0] == 4)
		partie.choisir_pnjs()
		_verifier("choisir_pnjs garde sylvain pour le bot 1 (%s)" % [partie.pnjs], partie.pnjs.size() == 3 and partie.pnjs[0] == "sylvain" and partie.pnjs[1] != "" and partie.pnjs[1] != "neree")
		print("Menu jetons : %d test(s) raté(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
