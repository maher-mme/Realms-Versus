extends SceneTree
## 🧪 Sauvegarde en ligne : codes, fusion de la progression, page Paramètres, et (si les règles
## Firebase sont publiées) un aller-retour réel sous un code de test.
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_sauvegarde.gd

const CODE_TEST := "TESTTESTTESTTEST"
var tick := 0
var rates := 0
var partie: Node
var cloud: Node
var panneau: PanelContainer
var http: HTTPRequest
var reponses: Array = []


func _physics_process(_delta: float) -> bool:
	tick += 1
	match tick:
		1:
			partie = root.get_node("Partie")
			partie.sauvegarde_active = false
			cloud = partie.sauvegarde_en_ligne
			_verifier("le nœud SauvegardeEnLigne existe sous Partie", cloud != null)
			var script: GDScript = cloud.get_script()
			# 🔤 Codes
			var c: String = script.tirer_code()
			_verifier("tirer_code : 16 signes de l'alphabet", c.length() == 16 and _alphabet(c, script))
			_verifier("joli : ABCD-EFGH-JKLM-NPQR", script.joli("ABCDEFGHJKLMNPQR") == "ABCD-EFGH-JKLM-NPQR")
			_verifier("propre : minuscules, tirets et espaces acceptés", script.propre(" abcd-efgh jklm-npqr ") == "ABCDEFGHJKLMNPQR")
			_verifier("propre : O, 0, I et 1 (hors alphabet) sont ignorés", script.propre("ABCD-EFGH-JKLM-NPQR0O1I") == "ABCDEFGHJKLMNPQR")
			_verifier("propre : trop court → vide", script.propre("ABCD") == "")
			# 🔀 Fusion de la progression
			partie.debloques.assign(["petit_cube", "sylvain"])
			partie.pieces = 5
			partie.victoires = 1
			partie.tutoriel_fait = true
			cloud._depaqueter({"debloques": ["sylvain", "zahir"], "pieces": 9, "victoires": 3, "tutoriel_fait": false, "pseudo": "Ami"})
			_verifier("fusion : les combattants des deux côtés sont gardés", partie.debloques.has("petit_cube") and partie.debloques.has("sylvain") and partie.debloques.has("zahir") and partie.debloques.size() == 3)
			_verifier("fusion : pièces et victoires de la copie en ligne", partie.pieces == 9 and partie.victoires == 3)
			_verifier("fusion : tutoriel fait reste fait", partie.tutoriel_fait)
			_verifier("fusion : pseudo repris", partie.pseudo == "Ami")
			# ⏱️ prevenir : sans code rien, avec code seulement si la progression change
			cloud.code = ""
			cloud.prevenir()
			_verifier("prevenir sans code : rien à envoyer", not cloud.a_envoyer)
			cloud.code = CODE_TEST
			cloud.derniere_empreinte = cloud._empreinte()
			cloud.prevenir()
			_verifier("prevenir sans changement : rien à envoyer", not cloud.a_envoyer)
			partie.pieces = 12
			cloud.prevenir()
			_verifier("prevenir après un changement : envoi prévu, date locale posée", cloud.a_envoyer and cloud.horodatage > 0.0)
			cloud.a_envoyer = false
			cloud.compte_a_rebours = -1.0
			# ⚙️ La page Paramètres
			partie.code_sauvegarde = CODE_TEST
			panneau = load("res://scripts/menus/parametres.gd").new()
			root.add_child(panneau)
			panneau._montrer_page("sauvegarde")
			_verifier("page sauvegarde : le bloc est visible, les réglages cachés", panneau.bloc_sauvegarde.visible and not panneau.lignes[0].visible)
			_verifier("page sauvegarde : le code est affiché joliment", panneau.etiquette_code_sauvegarde.text == "TEST-TEST-TEST-TEST")
			panneau.champ_code_sauvegarde.text = "abcd"
			panneau._lier_code_sauvegarde()
			_verifier("code tapé trop court : refusé, code inchangé", partie.code_sauvegarde == CODE_TEST)
			panneau.champ_code_sauvegarde.text = "abcd-efgh-jklm-npqr"
			panneau._lier_code_sauvegarde()
			_verifier("code tapé valide : Partie et le nœud prennent ce code", partie.code_sauvegarde == "ABCDEFGHJKLMNPQR" and cloud.code == "ABCDEFGHJKLMNPQR" and cloud.en_liaison)
			panneau._montrer_page("signaler")
			_verifier("page signaler : le bloc est visible", panneau.bloc_signalement.visible and not panneau.bloc_sauvegarde.visible)
			panneau._montrer_page("reglages")
			_verifier("retour aux réglages : lignes visibles", panneau.lignes[0].visible and not panneau.bloc_signalement.visible)
			# ☁️ Aller-retour réel (si les règles sont publiées)
			cloud.code = ""
			http = HTTPRequest.new()
			root.add_child(http)
			http.request_completed.connect(func(r: int, code: int, _e: PackedStringArray, corps: PackedByteArray) -> void: reponses.append([r, code, corps.get_string_from_utf8()]))
			var corps := {"maj": 1.0, "version": 1, "donnees": JSON.stringify({"pieces": 42})}
			http.request(_url(), ["Content-Type: application/json"], HTTPClient.METHOD_PUT, JSON.stringify(corps))
		_:
			if tick > 20 and reponses.size() == 1 and not http.get_http_client_status():
				var r: Array = reponses[0]
				if int(r[1]) == 401:
					print("INFO ☁️ Firebase refuse l'écriture (401) : les règles de en_ligne/regles_firebase.txt ne sont pas encore publiées")
					_fin()
					return true
				_verifier("Firebase : écriture acceptée (code %d)" % int(r[1]), int(r[0]) == 0 and int(r[1]) == 200)
				http.request(_url(), [], HTTPClient.METHOD_GET)
			elif reponses.size() == 2 and not http.get_http_client_status():
				var r: Array = reponses[1]
				var d: Variant = JSON.parse_string(String(r[2]))
				_verifier("Firebase : relecture, mêmes données", d is Dictionary and String(d.get("donnees", "")).contains("42"))
				http.request(_url(), [], HTTPClient.METHOD_DELETE)
			elif reponses.size() == 3 and not http.get_http_client_status():
				_verifier("Firebase : suppression du code de test", int(reponses[2][1]) == 200)
				_fin()
				return true
			elif tick > 900:
				_verifier("Firebase : réponse dans les temps", false)
				_fin()
				return true
	return false


func _url() -> String:
	return String(partie.reseau.URL_FIREBASE) + "/sauvegardes/%s.json" % CODE_TEST


func _alphabet(c: String, script: GDScript) -> bool:
	for lettre in c:
		if not String(script.ALPHABET).contains(lettre):
			return false
	return true


func _fin() -> void:
	print("Sauvegarde en ligne : %d test(s) raté(s)" % rates)
	quit()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
