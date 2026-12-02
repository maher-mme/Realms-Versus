extends SceneTree
## 🧪 Menu : écran des modes en premier, l'entraînement saute l'écran du nombre de joueurs,
## la deuxième pancarte et son bouton « Joueur 2 » (message sans manette), les étapes

var tick := 0
var scene: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.mode_jeu = 0
		partie.nombre_joueurs = 3
		partie.equipes = false
		partie.joueur2_actif = false
		partie.configurer_manettes()
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 6:
		_verifier("le premier écran est celui des modes (3 pancartes)", scene.page == 0 and scene.pancartes_modes.size() == 3 and scene.page_mode.visible and not scene.page_joueurs.visible)
		_verifier("sous-titre « Quel mode de jeu ? » (%s)" % scene.sous_titre.text, scene.sous_titre.text == "Quel mode de jeu ?")
		# 🎯 Entraînement
		scene._selectionner_mode(2)
		scene._valider()
		_verifier("Entraînement : droit au choix des combattants, à 2", scene.page == 2 and partie.mode_jeu == 2 and partie.nombre_joueurs == 2)
		_verifier("pancarte du bot : « Mannequin », sans flèches de niveau (%s)" % scene.cartes[1]["niveau"].text, scene.cartes[1]["niveau"].text == "Mannequin" and not scene.cartes[1]["moins"].visible)
		_verifier("étapes : deux jetons, pas de niveau (%d)" % scene.etapes.size(), scene.etapes.size() == 2)
		# 🎮 Joueur 2 sans manette
		scene._basculer_joueur2()
		_verifier("sans manette : message, et la pancarte reste un bot (%s)" % scene.cartes[1]["message"].text, not partie.joueur2_actif and scene.cartes[1]["message"].visible and scene.cartes[1]["message"].text == "Aucune manette détectée")
		_verifier("bouton « → Joueur 2 (manette) » (%s)" % scene.cartes[1]["bascule"].text, scene.cartes[1]["bascule"].text == "→ Joueur 2 (manette)")
		# 🎮 Joueur 2 actif (comme si une manette était branchée)
		partie.joueur2_actif = true
		scene._preparer_jetons()
		_verifier("joueur 2 : jeton P2, titre « Joueur 2 », niveau caché, bouton « → Bot »", scene._nom_jeton(1) == "P2" and scene.cartes[1]["titre"].text == "Joueur 2" and not scene.cartes[1]["bloc_niveau"].visible and scene.cartes[1]["bascule"].text == "→ Bot")
		scene._basculer_joueur2()
		_verifier("re-clic : retour en bot (jeton %s)" % scene._nom_jeton(1), not partie.joueur2_actif and scene._nom_jeton(1) == "B1" and scene.cartes[1]["titre"].text == "Bot 1")
		# ⏱️ Mode temps, 3 joueurs dont le joueur 2
		scene._afficher_page(0)
		scene._selectionner_mode(1)
		scene._valider()
		_verifier("Temps : on passe par le nombre de joueurs", scene.page == 1 and partie.mode_jeu == 1)
		scene._selectionner_joueurs(1)
		scene._valider()
		_verifier("3 joueurs : 5 étapes (3 jetons, 2 niveaux) (%d)" % scene.etapes.size(), scene.page == 2 and partie.nombre_joueurs == 3 and scene.etapes.size() == 5)
		partie.joueur2_actif = true
		scene._preparer_jetons()
		_verifier("avec le joueur 2 : P1, P2, B1 et 4 étapes (%s %s %s, %d)" % [scene._nom_jeton(0), scene._nom_jeton(1), scene._nom_jeton(2), scene.etapes.size()], scene._nom_jeton(2) == "B1" and scene.etapes.size() == 4 and scene.cartes[2]["titre"].text == "Bot 1")
		# 🛒 Le joueur 2 (humain) va sur un combattant offert ; le bot peut prendre un verrouillé
		var tuile_p2: int = scene.ids.find("sylvain")
		scene._poser_jeton(1, tuile_p2)
		scene._poser_jeton(2, 1)
		scene._activer_etape(scene.etapes.size() - 1)
		scene._etape_suivante()
		_verifier("validation : joueur 2 = %s, bot 1 = %s, écran des terrains" % [partie.joueur2, partie.choix_bots[0]], scene.page == 3 and partie.joueur2 == "sylvain" and partie.choix_bots[0] == scene.ids[1])
		scene._afficher_page(1)
		_verifier("sous-titre de la pancarte 3 joueurs (%s)" % scene.etiquettes_equipes[1].text, scene.etiquettes_equipes[1].text == "toi + Joueur 2 + 1 bot")
		partie.joueur2_actif = false
		partie.configurer_manettes()
		print("Menu des modes : %d test(s) rate(s)" % rates)
		return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
