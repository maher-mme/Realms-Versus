extends SceneTree
## 🧪 Codes de connexion : aller-retour adresse → code → adresse, détection des fautes de frappe,
## reconnaissance code / adresse.
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_code_reseau.gd

var rates := 0


func _physics_process(_delta: float) -> bool:
	# (Partie.reseau n'existe qu'après le _ready de l'autoload : on attend le premier tic)
	var reseau: Node = root.get_node("Partie").reseau
	for ip in ["192.168.1.20", "10.0.0.1", "26.113.45.200", "0.0.0.0", "255.255.255.255", "172.16.254.3"]:
		var code: String = reseau.code_depuis_adresse(ip)
		var retour: String = reseau.adresse_depuis_code(code)
		_verifier("%s -> %s -> %s" % [ip, code, retour], retour == ip and code.length() == 8 and code[3] == "-")
		_verifier("  accepté en minuscules sans tiret", reseau.adresse_depuis_code(code.replace("-", "").to_lower()) == ip)
	var code_ok: String = reseau.code_depuis_adresse("192.168.1.20")
	var faux := code_ok.substr(0, 7) + ("X" if code_ok[7] != "X" else "Y")
	_verifier("une faute de frappe est repérée (%s)" % faux, reseau.adresse_depuis_code(faux) == "")
	_verifier("un code trop court est refusé", reseau.adresse_depuis_code("7KP-2Q") == "")
	_verifier("0, O, 1 et I n'existent pas dans les codes", not ("0" in reseau.ALPHABET_CODE or "O" in reseau.ALPHABET_CODE or "1" in reseau.ALPHABET_CODE or "I" in reseau.ALPHABET_CODE))
	_verifier("« %s » ressemble à un code, « 192.168.1.20 » non" % code_ok, reseau.ressemble_a_un_code(code_ok) and not reseau.ressemble_a_un_code("192.168.1.20"))
	_verifier("une adresse invalide ne donne pas de code", reseau.code_depuis_adresse("300.1.1.1") == "" and reseau.code_depuis_adresse("abc") == "")
	# 🏷️ Codes de salon (5 signes)
	_verifier("« KR7PX » et « kr7px » sont des codes de salon", reseau.est_code_salon("KR7PX") and reseau.est_code_salon(" kr7px "))
	_verifier("« KR7P », « KR7PXY » et « KR0PX » n'en sont pas", not reseau.est_code_salon("KR7P") and not reseau.est_code_salon("KR7PXY") and not reseau.est_code_salon("KR0PX"))
	_verifier("un code de salon n'est pas un code Wi-Fi", not reseau.ressemble_a_un_code("KR7PX") and not reseau.est_code_salon(code_ok))
	for _k in 20:
		var tire: String = reseau._tirer_code()
		if not reseau.est_code_salon(tire):
			_verifier("code tiré invalide : " + tire, false)
	_verifier("20 codes tirés au hasard sont valides", true)
	print("Codes reseau : %d test(s) rate(s)" % rates)
	quit()
	return true


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
