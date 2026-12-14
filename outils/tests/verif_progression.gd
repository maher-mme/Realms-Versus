extends SceneTree
## 🧪 Progression : points et ligues, rangs par combattant, défi de la semaine (numéro de
## semaine, tirage stable, avancement, récompense une seule fois), Arcade (tirage des étapes,
## réglages de l'étape, pièces et points, records, réglages rendus). Rien n'est enregistré.
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_progression.gd

var rates := 0


func _initialize() -> void:
	call_deferred("_lancer")


func _lancer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tout_debloque = true
	partie.pieces = 0
	partie.xp = 0
	partie.etoiles = 0
	partie.stats_persos = {}
	partie.arcade_records = []
	partie.arcade_finies = 0
	partie.en_ligne = false

	# 🏆 Paliers de ligue (les noms et le classement : verif_ligues.gd)
	_verifier("palier 1, Brindille III au départ", partie.palier() == 1 and partie.nom_ligue() == "Brindille III")
	_verifier("120 points = palier 2 (119 : palier 1)", partie.palier_pour(120) == 2 and partie.palier_pour(119) == 1)
	var passe: int = partie.gagner_xp(130)
	_verifier("passer un palier est signalé (%d), rester non" % passe, passe == 2 and partie.gagner_xp(10) == 0)
	var progres: Array = partie.progres_palier()
	_verifier("progrès dans le palier 2 : 20 / 160 (%s)" % [progres], progres[0] == 20 and progres[1] == 160)
	# 🏆 Les points d'une victoire dépendent du plus fort des bots
	partie.nombre_joueurs = 3
	partie.joueur2_actif = false
	partie.equipes = false
	var gains: Array = []
	for niveau in 5:
		partie.niveaux_bots[0] = 0
		partie.niveaux_bots[1] = niveau
		gains.append(partie.calculer_xp(true))
	_verifier("victoire selon le bot le plus fort : %s" % [gains], gains == [10, 18, 25, 35, 50])
	_verifier("défaite : 5", partie.calculer_xp(false) == 5)
	partie.nombre_joueurs = 2
	partie.joueur2_actif = true
	_verifier("à deux sans bot : 25", partie.calculer_xp(true) == 25)
	partie.joueur2_actif = false
	_verifier("le départ ne change pas, la suite est bien plus longue", partie.palier_pour(1241) == 6 and partie.palier_pour(31240) == 24 and partie.palier_pour(31239) == 23)
	partie.en_ligne = true
	_verifier("en ligne : 60 / 10", partie.calculer_xp(true) == 60 and partie.calculer_xp(false) == 10)
	partie.en_ligne = false

	# 🏅 Rangs
	var r0: Dictionary = partie.rang_de("zahir")
	_verifier("pas de rang sans victoire, Bronze à 3", r0["nom"] == "" and r0["suivant"] == 3)
	partie.stats_persos = {"zahir": {"parties": 12, "victoires": 10}}
	var r1: Dictionary = partie.rang_de("zahir")
	_verifier("10 victoires = Argent, Or à 25", r1["nom"] == "Argent" and r1["suivant"] == 25)
	partie.stats_persos["zahir"]["victoires"] = 60
	var r2: Dictionary = partie.rang_de("zahir")
	_verifier("60 victoires = Diamant, dernier rang", r2["nom"] == "Diamant" and r2["suivant"] == 0)

	# 📅 Semaine : du lundi 7 au dimanche 13 décembre 2026, c'est la même ; le 6 et le 14 non
	var lundi: float = float(Time.get_unix_time_from_datetime_string("2026-12-07T12:00:00"))
	var dimanche: float = float(Time.get_unix_time_from_datetime_string("2026-12-13T12:00:00"))
	var veille: float = float(Time.get_unix_time_from_datetime_string("2026-12-06T12:00:00"))
	var lendemain: float = float(Time.get_unix_time_from_datetime_string("2026-12-14T12:00:00"))
	var s_lundi: String = partie.semaine_de(lundi)
	_verifier("semaine du lundi au dimanche (%s)" % s_lundi, s_lundi == partie.semaine_de(dimanche) and s_lundi != partie.semaine_de(veille) and s_lundi != partie.semaine_de(lendemain))
	var d1: Dictionary = partie.tirer_defi_semaine("S2975")
	var d2: Dictionary = partie.tirer_defi_semaine("S2975")
	_verifier("même défi pour une même semaine, avec un texte (%s)" % String(d1["texte"]), JSON.stringify(d1) == JSON.stringify(d2) and String(d1["texte"]) != "" and int(d1["param"]) >= 1)
	var types: Array = []
	for k in 30:
		var d: Dictionary = partie.tirer_defi_semaine("S%d" % (2900 + k))
		if not types.has(d["type"]):
			types.append(d["type"])
	_verifier("les types varient d'une semaine à l'autre (%d types sur 30 semaines)" % types.size(), types.size() >= 4)
	# 📅 Avancement : un défi « 7 victoires » déjà à 5
	partie.defi_semaine = {"semaine": partie.semaine_actuelle(), "type": "victoires", "param": 7, "texte": "Gagne 7 matchs cette semaine", "progres": 5, "liste": [], "fait": false}
	var xp_avant: int = partie.xp
	var v1: Dictionary = partie.verifier_defi_semaine("zahir", true, 2, 0, false)
	_verifier("une victoire de plus : 6 / 7, pas encore réussi", not bool(v1["reussi"]) and int(partie.defi_semaine["progres"]) == 6)
	var v0: Dictionary = partie.verifier_defi_semaine("zahir", false, 2, 0, false)
	_verifier("une défaite ne compte pas", not bool(v0["reussi"]) and int(partie.defi_semaine["progres"]) == 6)
	var v2: Dictionary = partie.verifier_defi_semaine("zahir", true, 2, 0, false)
	_verifier("7e victoire : réussi, +%d pièces, +%d points, 1 étoile" % [partie.PIECES_DEFI_SEMAINE, partie.XP_DEFI_SEMAINE], bool(v2["reussi"]) and partie.pieces == partie.PIECES_DEFI_SEMAINE and partie.xp == xp_avant + partie.XP_DEFI_SEMAINE and partie.etoiles == 1)
	var v3: Dictionary = partie.verifier_defi_semaine("zahir", true, 2, 0, false)
	_verifier("réussi une seule fois", not bool(v3["reussi"]) and partie.pieces == partie.PIECES_DEFI_SEMAINE and partie.etoiles == 1)
	partie.defi_semaine = {"semaine": partie.semaine_actuelle(), "type": "persos", "param": 2, "texte": "Gagne avec 2 combattants différents", "progres": 0, "liste": [], "fait": false}
	partie.verifier_defi_semaine("zahir", true, 0, 0, false)
	partie.verifier_defi_semaine("zahir", true, 0, 0, false)
	var v4: Dictionary = partie.verifier_defi_semaine("selene", true, 0, 0, false)
	_verifier("combattants différents : le même ne compte qu'une fois", bool(v4["reussi"]) and partie.etoiles == 2)

	# 🕹️ Arcade : tes réglages sont mis de côté
	partie.nombre_joueurs = 4
	partie.mode_jeu = 2
	partie.vies = 5
	partie.equipes = true
	partie.joueur1 = "zahir"
	partie.niveaux_bots.assign([4, 4, 4])
	partie.choix_bots.assign(["ghost", "?", "?"])
	partie.arcade_preparer("zahir", 42)
	var etapes: int = partie.ARCADE_ETAPES.size()
	var adversaires: Array = partie.arcade_adversaires
	_verifier("%d étapes d'adversaires, le boss en dernier" % etapes, adversaires.size() == etapes and adversaires[etapes - 1] == [partie.ARCADE_BOSS])
	var sans_moi := true
	var sans_boss_avant := true
	var vus: Array = []
	var doublons := false
	for k in etapes - 1:
		for id in adversaires[k]:
			if id == "zahir":
				sans_moi = false
			if id == partie.ARCADE_BOSS:
				sans_boss_avant = false
			if vus.has(id):
				doublons = true
			vus.append(id)
	_verifier("jamais moi, le boss seulement à la fin, adversaires tous différents (%s)" % [adversaires], sans_moi and sans_boss_avant and not doublons)
	_verifier("deux adversaires à l'étape 5", adversaires[4].size() == 2)
	_verifier("%d terrains, le château noir pour le boss" % etapes, partie.arcade_terrains.size() == etapes and partie.arcade_terrains[etapes - 1] == partie.ARCADE_TERRAIN_BOSS)
	partie.arcade_preparer("zahir", 42)
	_verifier("même graine, même tirage", partie.arcade_adversaires == adversaires)
	partie.arcade_regler_etape()
	_verifier("étape 1 : 1 contre 1, bot Très facile, 3 vies, mode normal, sans équipes", partie.nombre_joueurs == 2 and partie.niveaux_bots[0] == 0 and partie.vies == partie.ARCADE_VIES and partie.mode_jeu == 0 and not partie.equipes and partie.pnjs == adversaires[0] and partie.terrain == partie.arcade_terrains[0])
	partie.arcade_etape = 4
	partie.arcade_regler_etape()
	_verifier("étape 5 : 1 contre 2, bots Normal", partie.nombre_joueurs == 3 and partie.niveaux_bots[0] == 2 and partie.niveaux_bots[1] == 2 and partie.pnjs.size() == 2)
	partie.arcade_etape = 0
	partie.pieces = 0
	var b1: Dictionary = partie.arcade_resultat(true)
	_verifier("étape gagnée : +%d pièces, +%d points, pas finie" % [partie.PIECES_ETAPE_ARCADE, partie.XP_ETAPE_ARCADE], int(b1["pieces"]) == partie.PIECES_ETAPE_ARCADE and int(b1["xp"]) == partie.XP_ETAPE_ARCADE and not bool(b1["fini"]) and partie.pieces == partie.PIECES_ETAPE_ARCADE)
	var b0: Dictionary = partie.arcade_resultat(false)
	_verifier("étape perdue : rien, perdu", int(b0["pieces"]) == 0 and bool(b0["perdu"]) and partie.pieces == partie.PIECES_ETAPE_ARCADE)
	partie.arcade_etape = etapes - 1
	partie.arcade_temps = 272.0
	var b2: Dictionary = partie.arcade_resultat(true)
	_verifier("boss battu : finie, +%d pièces, record 1er" % (partie.PIECES_ETAPE_ARCADE + partie.PIECES_ARCADE_FINIE), bool(b2["fini"]) and int(b2["pieces"]) == partie.PIECES_ETAPE_ARCADE + partie.PIECES_ARCADE_FINIE and int(b2["record"]) == 1 and partie.arcade_finies == 1)
	partie.arcade_temps = 150.0
	var b3: Dictionary = partie.arcade_resultat(true)
	_verifier("un temps plus court passe premier, l'autre second", int(b3["record"]) == 1 and partie.arcade_records.size() == 2 and float(partie.arcade_records[1]["temps"]) == 272.0)
	for k in 6:
		partie.arcade_temps = 400.0 + k
		partie.arcade_resultat(true)
	_verifier("jamais plus de %d records, le pire sort (%d)" % [partie.ARCADE_RECORDS_MAX, partie.arcade_records.size()], partie.arcade_records.size() == partie.ARCADE_RECORDS_MAX and float(partie.arcade_records[partie.ARCADE_RECORDS_MAX - 1]["temps"]) == 402.0)
	_verifier("temps en texte", partie.temps_texte(48.0) == "48 s" and partie.temps_texte(272.0) == "4 min 32 s" and partie.temps_texte(605.0) == "10 min 05 s")
	_verifier("description d'étape (%s)" % partie.arcade_description_etape(etapes - 1), partie.arcade_description_etape(etapes - 1).begins_with("Roi démon (Expert) sur "))
	partie.arcade_terminer()
	_verifier("réglages rendus : 4 joueurs, entraînement, 5 vies, équipes, bots Expert, Ghost", not partie.arcade_actif and partie.nombre_joueurs == 4 and partie.mode_jeu == 2 and partie.vies == 5 and partie.equipes and partie.niveaux_bots[0] == 4 and partie.choix_bots[0] == "ghost" and partie.joueur1 == "zahir")

	print("Progression : %d test(s) rate(s)" % rates)
	quit()


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
