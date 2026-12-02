extends SceneTree
## 🧪 Défis du jour : tirage stable pour une date, trois types différents, validation à la fin
## d'un match (KO, victoire avec un combattant, terrain 2D, trois matchs) et pièces gagnées.
## Rien n'est enregistré (sauvegarde_active = false).
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_defis.gd

var rates := 0


func _initialize() -> void:
	call_deferred("_lancer")


func _lancer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.pseudo = ""
	partie.debloques.clear()
	partie.pieces = 0
	var a: Array = partie.tirer_defis("2026-12-19")
	var b: Array = partie.tirer_defis("2026-12-19")
	var c: Array = partie.tirer_defis("2026-12-20")
	_verifier("trois défis pour une date (%d)" % a.size(), a.size() == partie.NOMBRE_DEFIS)
	var types: Array = []
	for d in a:
		types.append(d["type"])
	var distincts := true
	for t in types:
		if types.count(t) > 1:
			distincts = false
	_verifier("trois types différents (%s)" % [types], distincts)
	_verifier("le même tirage deux fois pour la même date", JSON.stringify(a) == JSON.stringify(b))
	var autres := false
	for k in c.size():
		if k >= a.size() or c[k]["texte"] != a[k]["texte"]:
			autres = true
	_verifier("un autre tirage le lendemain", autres)
	var textes_vides := false
	for d in a + c:
		if String(d["texte"]) == "":
			textes_vides = true
	_verifier("chaque défi a un texte", not textes_vides)
	# 🗓️ Validation : on impose trois défis connus, puis un match qui en réussit deux
	partie.defis_date = Time.get_date_string_from_system()
	partie.matchs_du_jour = 0
	partie.defis = [
		{"type": "ko", "param": 3, "texte": "Fais 3 KO en un seul match", "fait": false},
		{"type": "perso", "param": "petit_cube", "texte": "Gagne un match avec Petit Cube", "fait": false},
		{"type": "deux_d", "param": "", "texte": "Gagne un match sur un terrain en 2D", "fait": false},
	]
	partie.terrain = "terrain_de_base"
	partie.nombre_joueurs = 2
	var reussis: Array = partie.verifier_defis("petit_cube", true, 3, 1, 80.0)
	_verifier("2 défis réussis (%s)" % [reussis], reussis.size() == 2 and partie.defis[0]["fait"] and partie.defis[1]["fait"] and not partie.defis[2]["fait"])
	_verifier("+%d pièces (%d)" % [2 * partie.PIECES_DEFI, partie.pieces], partie.pieces == 2 * partie.PIECES_DEFI)
	var encore: Array = partie.verifier_defis("petit_cube", true, 5, 0, 80.0)
	_verifier("un défi réussi ne rapporte qu'une fois (%s)" % [encore], encore.is_empty() and partie.pieces == 2 * partie.PIECES_DEFI)
	partie.terrain = "volcan"
	var perdu: Array = partie.verifier_defis("sylvain", false, 0, 2, 10.0)
	_verifier("perdre sur un terrain 2D ne valide pas le défi 2D (%s)" % [perdu], perdu.is_empty())
	var gagne_2d: Array = partie.verifier_defis("sylvain", true, 0, 2, 10.0)
	_verifier("gagner sur un terrain 2D valide le défi 2D (%s)" % [gagne_2d], gagne_2d.size() == 1 and partie.defis[2]["fait"])
	_verifier("matchs du jour comptés (%d)" % partie.matchs_du_jour, partie.matchs_du_jour == 4)
	# 🗓️ Changement de jour : nouveaux défis, compteur remis à zéro
	partie.defis_date = "2000-01-01"
	var du_jour: Array = partie.defis_du_jour()
	_verifier("le lendemain : trois nouveaux défis non faits", du_jour.size() == 3 and not du_jour[0]["fait"] and partie.matchs_du_jour == 0)
	print("Défis : %d test(s) raté(s)" % rates)
	quit()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
