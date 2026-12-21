extends SceneTree
## 🧪 Ligues et classement de la semaine, sans toucher à la base :
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_ligues.gd

var rates := 0
var tick := 0


func _verifier(nom: String, ok: bool) -> void:
	print(("  OK    " if ok else "  RATE  ") + nom)
	if not ok:
		rates += 1


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick < 3:
		return false
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	var ligues: GDScript = load("res://scripts/coeur/ligues.gd")
	var classement: Node = partie.classement
	classement.reseau_permis = false
	partie.xp = 0
	partie.pieces = 0
	partie.ligue_semaine = {}
	# 🏆 Noms, divisions, bornes
	_verifier("départ : %s" % ligues.nom(1), ligues.nom(1) == "Brindille III" and partie.nom_ligue() == "Brindille III")
	_verifier("3 = Brindille I, 4 = Marée III", ligues.nom(3) == "Brindille I" and ligues.nom(4) == "Marée III")
	_verifier("dernier palier : %s, et rien au-dessus" % ligues.nom(24), ligues.nom(24) == "Couronne I" and ligues.nom(40) == "Couronne I")
	# 🏆 Les anciens points donnent le palier qu'avait le niveau
	_verifier("120 points = palier 2, 280 = palier 3, 480 = palier 4", partie.palier_pour(120) == 2 and partie.palier_pour(280) == 3 and partie.palier_pour(479) == 3 and partie.palier_pour(480) == 4)
	partie.xp = 999999
	_verifier("énormément de points : palier 24, barre pleine", partie.palier() == 24 and partie.progres_palier()[0] == partie.progres_palier()[1])
	# 🪙 Promotion : pièces seulement en changeant de ligue
	partie.xp = 0
	_verifier("nouvelle division : annoncée, sans pièces", partie.gagner_xp(130) == 2 and partie.pieces == 0)
	_verifier("rester dans la division : rien", partie.gagner_xp(10) == 0)
	_verifier("nouvelle ligue : +%d pièces" % ligues.PIECES_PROMOTION, partie.gagner_xp(340) == 4 and partie.pieces == ligues.PIECES_PROMOTION)
	# 🏆 Points de la semaine
	_verifier("points de la semaine comptés (%d)" % classement.points_semaine(), classement.points_semaine() == 480)
	partie.ligue_semaine["semaine"] = "S1000"
	_verifier("nouvelle semaine : compteur à zéro, ancienne gardée pour le podium", classement.points_semaine() == 0 and String(partie.ligue_semaine["finie"]) == "S1000")
	var reste: float = classement.temps_restant()
	_verifier("temps restant entre 0 et 7 jours", reste > 0.0 and reste <= 7.0 * 86400.0)
	# 🏆 Classement et podium
	var liste: Array = classement.trier({"zoe": {"pseudo": "Zoé", "points": 90, "palier": 2}, "ana": {"pseudo": "Ana", "points": 300, "palier": 5}, "max": {"pseudo": "Max", "points": 90, "palier": 1}, "leo": {"pseudo": "Léo", "points": 10, "palier": 1}})
	_verifier("trié par points, égalité stable", liste[0]["cle"] == "ana" and liste[1]["cle"] == "max" and liste[2]["cle"] == "zoe" and liste.size() == 4)
	_verifier("podium 60 / 40 / 20, rien au 4e", classement.pieces_podium(liste, "ana") == 60 and classement.pieces_podium(liste, "max") == 40 and classement.pieces_podium(liste, "zoe") == 20 and classement.pieces_podium(liste, "leo") == 0)
	_verifier("moins de trois joueurs : pas de podium", classement.pieces_podium(liste.slice(0, 2), "ana") == 0)
	_verifier("liste vide ou réponse bizarre : vide", classement.trier(null).is_empty() and classement.trier("x").is_empty())
	# ☁️ La sauvegarde en ligne emporte la semaine et le jeton
	_verifier("ligue_semaine voyage avec la sauvegarde", partie.sauvegarde_en_ligne.CHAMPS.has("ligue_semaine"))
	# 🔐 Deux appareils, deux jetons : rien ne se perd, et les points ne baissent pas
	var s: Node = partie.sauvegarde_en_ligne
	var semaine: String = partie.semaine_actuelle()
	partie.pseudo = "Zoe"
	partie.ligue_semaine = {"semaine": semaine, "points": 200, "jeton": "aaa"}
	s._depaqueter({"pseudo": "Zoe", "ligue_semaine": {"semaine": semaine, "points": 50.0, "jeton": "bbb"}})
	_verifier("copie reçue : les points restent à 200", int(partie.ligue_semaine["points"]) == 200)
	_verifier("copie reçue : les deux jetons sont gardés", partie.ligue_semaine["jeton"] == "bbb" and partie.ligue_semaine["autre_jeton"] == "aaa")
	partie.ligue_semaine = {"semaine": semaine, "points": 200, "jeton": "aaa", "jeton_ok": true}
	s._depaqueter({"pseudo": "Zoe", "ligue_semaine": {"semaine": semaine, "points": 350.0, "jeton": "bbb"}})
	_verifier("le jeton déjà accepté par la base gagne, et le plus grand score aussi", partie.ligue_semaine["jeton"] == "aaa" and not partie.ligue_semaine.has("autre_jeton") and int(partie.ligue_semaine["points"]) == 350)
	partie.ligue_semaine = {"semaine": semaine, "points": 10, "jeton": "aaa"}
	_verifier("notre partie gardée : le jeton et les points de l'autre appareil sont repris", s._reunir_ligue({"pseudo": "Zoe", "ligue_semaine": {"semaine": semaine, "points": 90.0, "jeton": "bbb", "jeton_ok": true}}) and partie.ligue_semaine["jeton"] == "bbb" and int(partie.ligue_semaine["points"]) == 90)
	_verifier("une deuxième fois : plus rien à changer", not s._reunir_ligue({"pseudo": "Zoe", "ligue_semaine": {"semaine": semaine, "points": 90.0, "jeton": "bbb", "jeton_ok": true}}))
	s._depaqueter({"pseudo": "Leo", "ligue_semaine": {"semaine": semaine, "points": 5.0, "jeton": "ccc"}})
	_verifier("un autre joueur (code d'un ami) : rien n'est mélangé", partie.ligue_semaine["jeton"] == "ccc" and int(partie.ligue_semaine["points"]) == 5 and not partie.ligue_semaine.has("autre_jeton"))
	_verifier("semaine plus ancienne reçue : la nôtre reste", classement.reunir({"semaine": "S2000", "points": 3}, {"semaine": "S1999", "points": 900})["points"] == 3)
	# 🔐 La base refuse le premier jeton : le deuxième est présenté, une seule fois
	partie.pseudo_reserve = true
	partie.sauvegarde_active = true
	classement.reseau_permis = true
	classement.en_cours = {"occupe": true} # 🧪 (la file est retenue : rien ne part vers la base)
	partie.ligue_semaine = {"semaine": semaine, "points": 40, "jeton": "aaa", "autre_jeton": "bbb"}
	if partie.get("essai_godot") != null:
		partie.essai_godot = false
	classement._envoyer()
	classement.file.pop_back()["rappel"].call(401, null)
	_verifier("refus : deuxième essai avec l'autre jeton", partie.ligue_semaine["jeton"] == "bbb" and classement.file.size() == 1)
	classement.file.pop_back()["rappel"].call(401, null)
	_verifier("deuxième refus : on n'insiste pas, les deux jetons restent", classement.file.is_empty() and partie.ligue_semaine["autre_jeton"] == "aaa")
	partie.sauvegarde_active = false
	# 📅 La semaine change pendant que l'écran est ouvert : il redemande tout seul
	classement.demander()
	classement.etat = "pret"
	partie.ligue_semaine["semaine"] = "S1000"
	classement.donnees()
	_verifier("nouvelle semaine : « Chargement », relecture prévue", classement.etat == "chargement" and classement.a_relire)
	classement._process(0.1)
	_verifier("la relecture est partie (ici sans réseau : « hors ligne »)", classement.etat == "hors_ligne" and not classement.a_relire)
	print("Ligues : %d test(s) raté(s)" % rates)
	quit(1 if rates > 0 else 0)
	return true
