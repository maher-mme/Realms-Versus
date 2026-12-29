extends SceneTree
## 🧪 Défis par combattant : trois défis pour chacun (et pour un combattant inconnu), des données
## valides, la progression à la fin d'un match (cumul, record d'un match, série), les pièces
## données une seule fois, la Survie qui ne compte que les KO et les dégâts, la réunion de deux
## appareils, l'aller-retour par le fichier de réglages, et le panneau du menu principal.
## Rien n'est enregistré (sauvegarde_active = false).
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_defis_perso.gd

var rates := 0


func _initialize() -> void:
	call_deferred("_lancer")


func _lancer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.pseudo = ""
	partie.pieces = 0
	partie.defis_perso = {}
	partie.niveaux_bots.assign([0, 0, 0])
	var d: Script = partie.DefisPerso
	# 🎖️ Les données : chaque combattant du jeu a ses trois défis, de types connus, avec un titre
	var types: Array = d.TYPES_CUMUL + d.TYPES_RECORD + ["serie"]
	var sans_entree: Array[String] = []
	var invalides: Array[String] = []
	var titres := {}
	var doublons: Array[String] = []
	for id: String in partie.personnages_disponibles():
		if not d.DEFIS.has(id):
			sans_entree.append(id)
		var l: Array = d.liste(id)
		for k in l.size():
			if l.size() != d.NOMBRE or String(l[k][0]) == "" or not types.has(String(l[k][1])) or int(l[k][2]) < 1 or d.texte(id, k) == "":
				invalides.append("%s/%d" % [id, k])
			if titres.has(String(l[k][0])):
				doublons.append(String(l[k][0]))
			titres[String(l[k][0])] = true
	_verifier("chaque combattant a ses propres défis (sans : %s)" % [sans_entree], sans_entree.is_empty())
	_verifier("défis valides : titre, type connu, objectif, consigne (%s)" % [invalides], invalides.is_empty())
	_verifier("aucun titre en double (%s)" % [doublons], doublons.is_empty())
	_verifier("un combattant inconnu a les trois défis de repli", d.liste("futur_combattant") == d.DEFIS_DEFAUT and d.texte("futur_combattant", 0) != "")
	_verifier("les types de la Survie sont des types connus", d.TYPES_SURVIE.all(func(t: String) -> bool: return types.has(t)))
	# 🎖️ Petit Cube : 3 victoires, 3 KO en un match, 12 victoires
	var r: Array = partie.verifier_defis_perso("petit_cube", true, 2, 1, 120.0)
	_verifier("une victoire à 2 KO : rien de réussi, 1/3 et record 2 (%s)" % [partie.defis_perso], r.is_empty() and partie.defis_perso["petit_cube"]["p"] == [1, 2, 1])
	r = partie.verifier_defis_perso("petit_cube", false, 3, 3, 150.0)
	_verifier("une défaite à 3 KO : le défi argent est réussi (%s)" % [r], r.size() == 1 and int(r[0]["medaille"]) == 1 and String(r[0]["titre"]) == "Coup triple" and partie.pieces == d.PIECES[1])
	r = partie.verifier_defis_perso("petit_cube", true, 3, 0, 150.0)
	r = partie.verifier_defis_perso("petit_cube", true, 3, 0, 150.0)
	_verifier("troisième victoire : le bronze, et l'argent n'est pas repayé (%s, %d pièces)" % [r, partie.pieces], r.size() == 1 and int(r[0]["medaille"]) == 0 and partie.pieces == d.PIECES[0] + d.PIECES[1])
	_verifier("pas encore complet (2 sur 3)", not partie.defis_perso_complets("petit_cube") and d.nombre_faits(partie.defis_perso, "petit_cube") == 2)
	for n in 9:
		r = partie.verifier_defis_perso("petit_cube", true, 1, 1, 50.0)
	_verifier("douze victoires : l'or, et le combattant est complet (%d pièces)" % partie.pieces, r.size() == 1 and int(r[0]["medaille"]) == 2 and partie.defis_perso_complets("petit_cube") and partie.pieces == d.PIECES[0] + d.PIECES[1] + d.PIECES[2])
	r = partie.verifier_defis_perso("petit_cube", true, 9, 0, 900.0)
	_verifier("complet : plus rien à gagner", r.is_empty() and partie.pieces == 30)
	_verifier("les autres combattants n'ont pas bougé", not partie.defis_perso.has("sylvain") and d.nombre_faits(partie.defis_perso, "sylvain") == 0)
	# 🎖️ Série (Astra : 3 victoires d'affilée en or) : une défaite remet à zéro
	partie.verifier_defis_perso("astra", true, 1, 1, 10.0)
	partie.verifier_defis_perso("astra", true, 1, 1, 10.0)
	partie.verifier_defis_perso("astra", false, 1, 3, 10.0)
	_verifier("série cassée par une défaite (%s)" % [partie.defis_perso["astra"]["p"]], int(partie.defis_perso["astra"]["p"][2]) == 0)
	for n in 3:
		r = partie.verifier_defis_perso("astra", true, 1, 1, 10.0)
	_verifier("trois victoires d'affilée : la série est réussie (%s)" % [r], r.size() == 1 and String(r[0]["titre"]) == "Étoile filante")
	# 🎖️ Sans chute (Astra, argent) et bot Expert (Nadir, or)
	_verifier("gagner en perdant une vie ne valide pas « sans perdre une seule vie »", not bool(partie.defis_perso["astra"]["f"][1]))
	r = partie.verifier_defis_perso("astra", true, 0, 0, 10.0)
	_verifier("gagner sans perdre de vie le valide (%s)" % [r], r.size() == 1 and int(r[0]["medaille"]) == 1)
	partie.nombre_joueurs = 2
	partie.equipes = false
	r = partie.verifier_defis_perso("nadir", true, 0, 1, 0.0)
	_verifier("battre un bot Débutant ne valide pas le défi Expert", r.is_empty())
	partie.niveaux_bots.assign([partie.NIVEAUX.size() - 1, 0, 0])
	r = partie.verifier_defis_perso("nadir", true, 0, 1, 0.0)
	_verifier("battre un bot Expert le valide (%s)" % [r], r.size() == 1 and int(r[0]["medaille"]) == 2)
	partie.niveaux_bots.assign([0, 0, 0])
	# ❤️ Survie : KO et dégâts seulement (Zahir : 3 victoires, 3 KO en un match, série de 4)
	var avant: int = partie.pieces
	r = partie.verifier_defis_perso("zahir", false, 6, 1, 400.0, true)
	_verifier("Survie : les KO d'un match comptent (%s)" % [r], r.size() == 1 and int(r[0]["medaille"]) == 1 and partie.pieces == avant + d.PIECES[1])
	partie.verifier_defis_perso("zahir", true, 1, 1, 10.0)
	partie.verifier_defis_perso("zahir", false, 2, 1, 10.0, true)
	_verifier("Survie : ni victoire ni série cassée (%s)" % [partie.defis_perso["zahir"]["p"]], partie.defis_perso["zahir"]["p"] == [1, 3, 1])
	# 🎖️ Combattant sans entrée : le repli marche de bout en bout
	for n in 3:
		r = partie.verifier_defis_perso("futur_combattant", true, 0, 1, 0.0)
	_verifier("repli : le bronze après trois victoires (%s)" % [r], r.size() == 1 and String(r[0]["titre"]) == "Débutant")
	_verifier("aucun combattant : rien", partie.verifier_defis_perso("", true, 9, 0, 900.0).is_empty() and not partie.defis_perso.has(""))
	# 💾 Sauvegarde abîmée : l'état est remis d'aplomb
	var abime := {"sylvain": {"p": [99.0, "x"], "f": [true]}, "nadir": 3}
	var e: Dictionary = d.etat(abime, "sylvain")
	_verifier("état abîmé réparé (%s)" % [e], e["p"] == [10, 0, 0] and e["f"] == [true, false, false] and d.etat(abime, "nadir")["f"] == [false, false, false])
	# 💾 Aller-retour par le texte du fichier de réglages (le JSON rend des nombres à virgule)
	var relu: Variant = JSON.parse_string(JSON.stringify(partie.defis_perso))
	var pareil := relu is Dictionary
	if pareil:
		for id: String in partie.defis_perso:
			if d.etat(relu, id) != d.etat(partie.defis_perso, id):
				pareil = false
	_verifier("progression identique après un aller-retour JSON", pareil)
	# ☁️ Deux appareils : le plus avancé de chaque défi, un défi fait reste fait
	var ici := {"sylvain": {"p": [4, 0, 2], "f": [false, false, false]}, "astra": {"p": [500, 0, 1], "f": [true, false, false]}}
	var la_bas := {"sylvain": {"p": [10, 1, 1], "f": [true, true, false]}, "lyra": {"p": [3, 0, 0], "f": [false, false, false]}}
	var reuni: Dictionary = d.reunir(ici, la_bas)
	_verifier("réunion de deux appareils (%s)" % [reuni], reuni["sylvain"]["p"] == [10, 1, 2] and reuni["sylvain"]["f"] == [true, true, false] and reuni["astra"]["f"] == [true, false, false] and reuni["lyra"]["p"] == [3, 0, 0] and ici["sylvain"]["p"] == [4, 0, 2])
	_verifier("le champ est dans la sauvegarde en ligne", partie.sauvegarde_en_ligne.CHAMPS.has("defis_perso"))
	var paquet: Dictionary = partie.sauvegarde_en_ligne._empaqueter()
	var pieces_avant: int = partie.pieces
	partie.defis_perso = {"sylvain": {"p": [4, 0, 0], "f": [false, false, false]}}
	partie.sauvegarde_en_ligne._depaqueter(paquet)
	_verifier("sauvegarde en ligne reprise : défis réunis, pièces reprises telles quelles", partie.defis_perso_complets("petit_cube") and int(partie.defis_perso["sylvain"]["p"][0]) == 4 and partie.pieces == pieces_avant)
	# 🎖️ Le panneau du menu principal : le bouton Défis l'ouvre, Échap le referme
	partie.tout_debloque = true
	partie.joueur1 = "petit_cube"
	change_scene_to_file("res://scenes/menu_principal.tscn")
	await create_timer(0.6).timeout
	var menu: Node = current_scene
	_verifier("le bouton Défis est prêt", menu.DEFIS_PRETS)
	for k in menu.ENTREES.size():
		if menu.ENTREES[k][1] == "defis":
			menu._selectionner(k)
	menu._valider()
	await process_frame
	var panneau: Control = menu.panneau_defis
	_verifier("le panneau s'ouvre, le menu se cache", panneau.visible and not menu.titre.visible and menu.retour_possible())
	_verifier("une vignette par combattant (%d)" % panneau.vignettes.size(), panneau.vignettes.size() == partie.personnages_disponibles().size() and panneau.vignettes.size() >= 23)
	_verifier("le combattant du joueur est choisi d'entrée (%s)" % panneau.nom_choisi.text, panneau.ids[panneau.selection] == "petit_cube" and panneau.etat_choisi.text.contains("trois médailles"))
	panneau._selectionner(panneau.ids.find("astra"))
	_verifier("Astra : ses trois consignes (%s)" % panneau.cartes[2]["consigne"].text, panneau.cartes[0]["titre"].text == "Étincelle" and panneau.cartes[2]["consigne"].text == "Gagne 3 matchs d'affilée" and panneau.cartes[1]["coche"].visible and panneau.cartes[0]["prime"].visible)
	_verifier("jauge du défi en cours (%s)" % panneau.cartes[0]["progres"].text, panneau.cartes[0]["progres"].text.ends_with("/ 500") and float(panneau.cartes[0]["jauge"].get_meta("fraction")) > 0.0)
	var taille: Vector2 = panneau.size
	var ecran: Vector2 = root.get_visible_rect().size
	_verifier("le panneau tient dans l'écran (%s dans %s)" % [taille, ecran], taille.x <= ecran.x and taille.y <= ecran.y)
	var echap := InputEventAction.new()
	echap.action = "ui_cancel"
	echap.pressed = true
	root.push_input(echap)
	await process_frame
	await process_frame
	_verifier("Échap referme le panneau, le menu revient", not panneau.visible and menu.titre.visible)
	print("Défis perso : %d test(s) raté(s)" % rates)
	quit()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
