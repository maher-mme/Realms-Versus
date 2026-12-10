extends SceneTree
## 🧪 Sélecteur seul (Partie.selection_seule) : le menu local ouvert pour l'Arcade montre l'écran
## des combattants avec ton seul jeton, Échap rend ses réglages à Partie et rouvre l'Arcade ;
## ouvert pour le salon en ligne, la validation envoie combattant et couleur dans le salon.

var tick := 0
var scene: Node = null
var rates := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	if tick == 1:
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.mode_jeu = 1
		partie.nombre_joueurs = 3
		partie.equipes = false
		partie.joueur2_actif = false
		partie.configurer_manettes()
		partie.selection_seule = "arcade"
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 6:
		_verifier("Arcade : droit à l'écran des combattants (page %d)" % scene.page, scene.page == 2 and scene.page_combattants.visible and not scene.page_mode.visible)
		_verifier("un seul jeton, une seule étape (%d, %d)" % [scene.jetons.size(), scene.etapes.size()], scene.jetons.size() == 1 and scene.etapes.size() == 1)
		_verifier("une seule pancarte, « Toi » (%s)" % scene.cartes[0]["titre"].text, scene.cartes[0]["cadre"].visible and not scene.cartes[1]["cadre"].visible and scene.cartes[0]["titre"].text == "Toi")
		_verifier("sous-titre de l'Arcade (%s)" % scene.sous_titre.text, scene.sous_titre.text == "Ton combattant pour l'Arcade")
		_verifier("le temps du choix, Partie est à 1 joueur en mode normal", partie.nombre_joueurs == 1 and partie.mode_jeu == 0)
		# 🚪 Échap : retour au panneau Arcade, réglages rendus
		scene._annuler_selection()
		_verifier("Échap : l'Arcade se rouvre, sélecteur fermé", partie.arcade_a_rouvrir and partie.selection_seule == "")
		_verifier("réglages rendus : 3 joueurs, mode Temps (%d, %d)" % [partie.nombre_joueurs, partie.mode_jeu], partie.nombre_joueurs == 3 and partie.mode_jeu == 1)
	if tick == 14:
		# 🛋️ Salon en ligne : une deuxième ouverture (le menu principal est devenu la scène courante)
		partie.arcade_a_rouvrir = false
		var ancienne := current_scene
		if ancienne != null:
			ancienne.queue_free()
		partie.selection_seule = "en_ligne"
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 20:
		_verifier("salon : sous-titre du match en ligne (%s)" % scene.sous_titre.text, scene.page == 2 and scene.sous_titre.text == "Ton combattant pour le match en ligne")
		var cible: int = mini(2, scene.ids.size() - 1)
		scene._poser_jeton(0, cible)
		scene._poser_couleur(0, 3)
		scene._etape_suivante() # ⏎ la seule étape : validation
		var reseau: Node = partie.reseau
		var moi: Dictionary = reseau.salon[reseau.mon_camp()]
		_verifier("validation : joueur 1 = %s, couleur 3" % partie.joueur1, partie.joueur1 == scene.ids[cible] and partie.couleur_joueur1 == 3)
		_verifier("le salon reçoit le combattant et la couleur (%s, %s)" % [moi["perso"], moi.get("couleur", -1)], String(moi["perso"]) == scene.ids[cible] and int(moi.get("couleur", -1)) == 3 and not bool(moi["pret"]))
		_verifier("le menu principal doit rouvrir le salon, réglages rendus (%d joueurs)" % partie.nombre_joueurs, reseau.salon_a_rouvrir and partie.selection_seule == "" and partie.nombre_joueurs == 3)
	if tick == 28:
		print("Sélecteur seul : %d test(s) rate(s)" % rates)
		quit()
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
