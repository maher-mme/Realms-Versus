extends SceneTree
## 🧪 La copie en ligne de la sauvegarde n'est jamais écrasée par une partie neuve ou plus ancienne.
## Une fausse base tourne dans ce test (rien ne part sur la vraie), la sauvegarde locale est coupée.
##   Godot_console.exe --headless --audio-driver Dummy --path . --script res://outils/tests/verif_copie_en_ligne.gd

const PORT := 8877
const BONNE := {"pieces": 100, "xp": 1161, "etoiles": 1, "arcade_finies": 1, "victoires": 30, "defaites": 10, "debloques": ["obstinate", "astra"], "pseudo": "Ami"}
const NEUVE := {"pieces": 0, "xp": 0, "etoiles": 0, "arcade_finies": 0, "victoires": 0, "defaites": 0, "debloques": [], "pseudo": ""}

var partie: Node
var cloud: Node
var serveur := TCPServer.new()
var clients: Array = [] ## [StreamPeerTCP, octets reçus]
var base := {} ## chemin -> valeur
var panne := false ## la fausse base répond « 503 »
var envois := 0
var rates := 0


func _initialize() -> void:
	_tout.call_deferred()


func _process(_delta: float) -> bool:
	while serveur.is_connection_available():
		clients.append([serveur.take_connection(), PackedByteArray()])
	for c in clients.duplicate():
		var pair: StreamPeerTCP = c[0]
		pair.poll()
		if pair.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			clients.erase(c)
			continue
		if pair.get_available_bytes() > 0:
			c[1].append_array(pair.get_data(pair.get_available_bytes())[1])
		_servir(c)
	return false


func _servir(c: Array) -> void:
	var texte: String = c[1].get_string_from_utf8()
	var fin := texte.find("\r\n\r\n")
	if fin < 0:
		return
	var longueur := 0
	for ligne in texte.left(fin).split("\r\n"):
		if ligne.to_lower().begins_with("content-length:"):
			longueur = int(ligne.get_slice(":", 1))
	var corps := texte.substr(fin + 4)
	if corps.to_utf8_buffer().size() < longueur:
		return
	var mots := texte.get_slice("\r\n", 0).split(" ")
	var reponse := "null"
	var code := "200 OK"
	if panne:
		code = "503 Service Unavailable"
	elif mots[0] == "PUT":
		envois += 1
		var avant: Variant = JSON.parse_string(base.get(mots[1], "null"))
		if avant is Dictionary and float(JSON.parse_string(corps)["maj"]) < float(avant["maj"]):
			code = "401 Unauthorized" # (la même règle que la vraie base)
		else:
			base[mots[1]] = corps
			reponse = corps
	else:
		reponse = base.get(mots[1], "null")
	var octets := reponse.to_utf8_buffer()
	c[0].put_data(("HTTP/1.1 %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [code, octets.size()]).to_utf8_buffer())
	c[0].put_data(octets)
	clients.erase(c)
	garde.append(c[0])


var garde: Array = [] ## (les liaisons servies restent ouvertes le temps que la réponse parte)


func _tout() -> void:
	partie = root.get_node("Partie")
	partie.sauvegarde_active = false
	cloud = partie.sauvegarde_en_ligne
	cloud.url_base = "http://127.0.0.1:%d" % PORT
	serveur.listen(PORT, "127.0.0.1")
	var hier := Time.get_unix_time_from_system() - 86400.0

	# 1. Partie neuve, vraie progression en ligne, défis du jour tirés pendant la lecture
	_locale(NEUVE, 0.0)
	_en_ligne("A", BONNE, hier)
	_lancer("A")
	partie.defis_date = "2000-01-01"
	partie.defis_du_jour()
	cloud.prevenir()
	await _attendre()
	_verifier("partie neuve au lancement : la progression en ligne revient", partie.xp == 1161 and partie.victoires == 30)
	_verifier("… et elle est toujours en ligne", _xp("A") == 1161)

	# 2. Partie à zéro mais datée d'aujourd'hui
	_locale(NEUVE, Time.get_unix_time_from_system())
	_en_ligne("A", BONNE, hier)
	_lancer("A")
	await _attendre()
	_verifier("partie à zéro plus récente : la plus avancée gagne", partie.xp == 1161 and _xp("A") == 1161)

	# 3. Un autre appareil a joué pendant que celui-ci était ouvert
	_locale(BONNE, hier)
	_en_ligne("A", BONNE, hier)
	_lancer("A")
	await _attendre()
	var loin := BONNE.duplicate()
	loin["xp"] = 2000
	loin["debloques"] = ["obstinate", "astra", "zahir"]
	_en_ligne("A", loin, Time.get_unix_time_from_system())
	partie.pieces += 5
	cloud.prevenir()
	await _attendre()
	_verifier("autre appareil plus avancé : pas écrasé", _xp("A") == 2000 and partie.xp == 2000)

	# 4. Un match joué ici part bien en ligne
	partie.xp = 2100
	cloud.prevenir()
	await _attendre()
	_verifier("un match joué ici est envoyé", _xp("A") == 2100)

	# 5. Achats des deux côtés
	partie.debloques.append("selene")
	partie.xp = 2200
	var achat := loin.duplicate()
	achat["debloques"] = ["obstinate", "astra", "zahir", "neree"]
	_en_ligne("A", achat, Time.get_unix_time_from_system() + 0.5)
	cloud.prevenir()
	await _attendre()
	var achetes: Array = JSON.parse_string(JSON.parse_string(base[_chemin("A")])["donnees"])["debloques"]
	_verifier("les achats des deux appareils sont réunis en ligne", achetes.has("selene") and achetes.has("neree") and partie.debloques.has("neree"))

	# 6. Code tapé pendant une requête pour l'ancien code
	_locale(NEUVE, Time.get_unix_time_from_system())
	_en_ligne("A", NEUVE, hier)
	_en_ligne("B", BONNE, hier)
	_lancer("A")
	cloud.lier("B".repeat(16))
	await _attendre()
	_verifier("code tapé pendant un échange : la bonne progression arrive", partie.xp == 1161 and _xp("B") == 1161)

	# 7. Code tapé alors que la base ne répond pas
	_locale(NEUVE, Time.get_unix_time_from_system())
	panne = true
	_lancer("A")
	cloud.lier("B".repeat(16))
	await _attendre(0.6)
	partie.defis_date = "2000-01-01"
	partie.defis_du_jour()
	cloud.prevenir()
	_verifier("base en panne : nouvel essai prévu", cloud.compte_a_rebours > 0.0)
	panne = false
	await _attendre()
	_verifier("code tapé hors ligne : repris au retour, sans rien écraser", partie.xp == 1161 and _xp("B") == 1161)

	# 8. Code neuf : la progression locale y est envoyée
	_lancer("C")
	await _attendre()
	_verifier("code encore vide : notre progression y est envoyée", _xp("C") == 1161)

	# 9. Horloge en retard sur la copie en ligne
	_en_ligne("C", BONNE, Time.get_unix_time_from_system() + 3600.0)
	partie.xp = 1500
	cloud.prevenir()
	await _attendre()
	_verifier("horloge en retard : l'envoi passe quand même", _xp("C") == 1500)

	# 10. Rien n'a changé : aucun envoi en boucle
	var avant := envois
	_lancer("C")
	await _attendre()
	_verifier("rien de neuf : aucun envoi", envois == avant)

	print("Copie en ligne : %d test(s) raté(s)" % rates)
	quit(rates)


func _chemin(lettre: String) -> String:
	return "/sauvegardes/%s.json" % lettre.repeat(16)


func _xp(lettre: String) -> int:
	return int(JSON.parse_string(JSON.parse_string(base[_chemin(lettre)])["donnees"])["xp"])


func _en_ligne(lettre: String, p: Dictionary, date: float) -> void:
	base[_chemin(lettre)] = JSON.stringify({"maj": date, "version": 1, "donnees": JSON.stringify(p)})


func _locale(p: Dictionary, date: float) -> void:
	partie.debloques.clear()
	cloud._depaqueter(p)
	cloud.horodatage = date


## Comme un lancement du jeu
func _lancer(lettre: String) -> void:
	cloud.http.cancel_request()
	cloud.occupe = false
	cloud.a_envoyer = false
	cloud.en_liaison = false
	cloud.compte_a_rebours = -1.0
	cloud.maj_en_ligne = 0.0
	cloud.code = lettre.repeat(16)
	cloud.demarrer()


## Laisse finir les échanges (les délais d'attente sont raccourcis)
func _attendre(duree := 1.2) -> void:
	var fin := Time.get_ticks_msec() + int(duree * 1000.0)
	while Time.get_ticks_msec() < fin:
		if not panne and cloud.compte_a_rebours > 0.05:
			cloud.compte_a_rebours = 0.05
		await process_frame


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
