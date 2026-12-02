extends SceneTree
## 🧪 Boutique : combattants offerts / à acheter, gains par match, achat, tuiles verrouillées du
## menu de sélection (le joueur ne peut pas y poser son jeton, un bot si), panneau du menu
## principal. Avec fenêtre : captures PNG. Rien n'est enregistré (sauvegarde_active = false).
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/verif_boutique.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var tick := 0
var scene: Node = null
var rates := 0
var partie: Node = null


func _liberer() -> void:
	if scene != null:
		root.remove_child(scene)
		scene.free()
		scene = null


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		partie = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.pseudo = "" # 🧪 (le pseudo du créateur débloque tout : pas ici)
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.equipes = false
		partie.mode_jeu = 0
		partie.en_ligne = false
		partie.pieces = 0
		partie.debloques.clear()
		# 🗓️ Pas de défi du jour qui viendrait ajouter des pièces pendant le match du test
		partie.defis_date = Time.get_date_string_from_system()
		partie.matchs_du_jour = 0
		partie.defis = []
		for k in partie.NOMBRE_DEFIS:
			partie.defis.append({"type": "equipes", "param": "", "texte": "(test)", "fait": true})
		var ids: Array = partie.personnages_disponibles()
		var manquants: Array = []
		for id in partie.GRATUITS:
			if not ids.has(id):
				manquants.append(id)
		_verifier("les %d combattants offerts existent (%s)" % [partie.GRATUITS.size(), manquants], manquants.is_empty())
		var sans_prix: Array = []
		for id in ids:
			if not partie.GRATUITS.has(id) and not partie.PRIX.has(id):
				sans_prix.append(id)
		_verifier("chaque combattant payant a un prix (sans : %s)" % [sans_prix], sans_prix.is_empty())
		_verifier("Petit Cube offert, Astra et Obstinate verrouillés (prix %d et %d)" % [partie.prix_de("astra"), partie.prix_de("obstinate")], partie.est_debloque("petit_cube") and not partie.est_debloque("astra") and not partie.est_debloque("obstinate") and partie.prix_de("astra") == 60)
		_verifier("gains : 10 gagné, 5 perdu en local", partie.calculer_gain(true) == 10 and partie.calculer_gain(false) == 5)
		partie.en_ligne = true
		_verifier("gains en ligne : 20 gagné, 10 perdu", partie.calculer_gain(true) == 20 and partie.calculer_gain(false) == 10)
		partie.en_ligne = false
		_verifier("sans pièces, l'achat échoue", not partie.acheter("astra") and not partie.est_debloque("astra"))
		for k in 6:
			partie.gagner_pieces(10)
		var achat: bool = partie.acheter("astra")
		_verifier("avec 60 pièces, Astra s'achète et il reste %d pièce(s)" % partie.pieces, achat and partie.est_debloque("astra") and partie.pieces == 0)
		_verifier("on ne l'achète pas deux fois", not partie.acheter("astra"))
		_verifier("%d combattants jouables par un humain (%d offerts + Astra)" % [partie.personnages_debloques().size(), partie.GRATUITS.size()], partie.personnages_debloques().size() == partie.GRATUITS.size() + 1)
		# 🎯 Le menu de sélection : tuiles verrouillées
		partie.joueur1 = "petit_cube"
		partie.choix_bots.assign(["?", "?", "?"])
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 20:
		scene._afficher_page(2)
		partie.nombre_joueurs = 2
		scene._preparer_jetons()
		var ids: Array = scene.ids
		var verrouilles_visibles: Array = []
		for id in ids:
			if not partie.est_debloque(id):
				verrouilles_visibles.append(id)
		_verifier("la grille ne propose que les débloqués : %s (+ « ? »)" % [ids], verrouilles_visibles.is_empty() and ids.size() == partie.personnages_debloques().size() and scene.tuiles.size() == ids.size() + 1)
		_verifier("Astra achetée est bien proposée, Zahir non", ids.has("astra") and not ids.has("zahir"))
		_verifier("une seule rangée de %d tuiles" % scene.tuiles.size(), scene.grille.columns == scene.tuiles.size())
		scene._poser_jeton(0, ids.find("astra"))
		_verifier("le joueur peut prendre Astra", int(scene.jetons[0]["tuile"]) == ids.find("astra"))
		scene._montrer_fiche("astra")
		_verifier("fiche d'Astra : « %s »" % scene.sous_titre.text, scene.sous_titre.text.begins_with("Astra — "))
	if tick == 30:
		_capture("boutique_grille.png")
		_liberer()
		# 🏠 Le menu principal et son panneau Boutique
		scene = load("res://scenes/menu_principal.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 45:
		_capture("menu_principal.png")
	if tick == 50:
		var index := -1
		for k in scene.ENTREES.size():
			if scene.ENTREES[k][1] == "boutique":
				index = k
		_verifier("le menu principal a une entrée Boutique (%d boutons)" % scene.boutons.size(), index >= 0 and scene.boutons.size() == scene.ENTREES.size())
		_verifier("le compteur affiche le solde (« %s »)" % scene.compteur_pieces.text, scene.compteur_pieces.text.begins_with("0 pièce"))
		scene._selectionner(index)
		scene._valider()
		var panneau: Node = scene.panneau_boutique
		_verifier("la boutique s'ouvre et le menu se cache", panneau.visible and not scene.liste.visible)
		_verifier("%d cartes en vitrine (les payants)" % panneau.cartes.size(), panneau.cartes.size() == partie.PRIX.size())
		partie.pieces = 75
		panneau._rafraichir()
		panneau._selectionner(panneau.ids.find("roi_demon"))
		panneau._acheter()
		_verifier("pas assez : message « %s »" % panneau.message.text, panneau.message.text.contains("manque") and not partie.est_debloque("roi_demon"))
		panneau._selectionner(panneau.ids.find("mere_gertrude"))
		panneau._acheter()
		_verifier("achat de Mère Gertrude : débloquée, reste %d pièces, message « %s »" % [partie.pieces, panneau.message.text], partie.est_debloque("mere_gertrude") and partie.pieces == 15 and panneau.message.text.contains("rejoint"))
		panneau._selectionner(panneau.ids.find("zahir"))
	if tick == 60:
		_capture("boutique.png")
		scene.panneau_boutique.visible = false
		scene._fermer_boutique()
		_verifier("fermée : menu de retour, compteur à jour (« %s »)" % scene.compteur_pieces.text, scene.liste.visible and scene.compteur_pieces.text.begins_with("15 pièces"))
		_liberer()
		# 🪙 Un match normal qui se termine : 10 pièces et la ligne à l'écran de résultats
		partie.joueur1 = "petit_cube"
		partie.pnjs.assign(["sylvain"])
		partie.frequence_objets = 0
		partie.effets_coups = false
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 80:
		var hud: Node = scene.get_node("HUD")
		var j1: Node = scene.get_node("Monde2D/Joueur1")
		var j2: Node = scene.get_node("Monde2D/Joueur2")
		hud._terminer(j1, j2)
	if tick == 90:
		var hud: Node = scene.get_node("HUD")
		_verifier("match gagné : +%d pièces, solde %d" % [hud.gain_pieces, partie.pieces], hud.gain_pieces == 10 and partie.pieces == 25)
	if tick == 300:
		_capture("resultats_pieces.png")
		paused = false
		_liberer()
		# 🎯 À l'entraînement, rien
		partie.mode_jeu = 2
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 320:
		var hud: Node = scene.get_node("HUD")
		var j1: Node = scene.get_node("Monde2D/Joueur1")
		var j2: Node = scene.get_node("Monde2D/Joueur2")
		hud._terminer(j1, j2)
	if tick == 330:
		var hud: Node = scene.get_node("HUD")
		_verifier("entraînement : aucune pièce (+%d, solde %d)" % [hud.gain_pieces, partie.pieces], hud.gain_pieces == 0 and partie.pieces == 25)
		paused = false
		print("Boutique : %d test(s) rate(s)" % rates)
		_liberer()
		quit()
		return true
	return false


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
