extends Node
## ☁️ Sauvegarde partagée entre le site, l'exe et l'apk : la progression (pièces, combattants
## achetés, stats, défis, tutoriel, pseudo) est copiée dans la base Firebase du jeu sous un
## « code de sauvegarde » de 16 signes, tiré au hasard sur le premier appareil. Sur un autre
## appareil, on tape ce code (Paramètres → Sauvegarde en ligne) et les deux jouent sur la même
## progression. Rien n'est demandé au joueur : le code existe toujours, il sert seulement à lier.
##  - Au lancement : on lit la copie en ligne ; si elle est plus récente que la nôtre, on la prend
##    (les combattants achetés sont réunis, jamais perdus) ; sinon on envoie la nôtre.
##  - À chaque enregistrement local : envoi en ligne quelques secondes plus tard (pas plus d'un
##    envoi à la fois).

signal etat_change(texte: String) ## ☁️ pour le panneau Paramètres

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LONGUEUR_CODE := 16
const DELAI_ENVOI := 3.0 ## s après le dernier enregistrement local
const CHAMPS := ["pieces", "debloques", "victoires", "defaites", "stats_persos", "tutoriel_fait", "defis_date", "matchs_du_jour", "defis", "pseudo", "pseudo_reserve",
	"xp", "etoiles", "arcade_finies", "arcade_records", "defi_semaine"] # 🏅 progression et Arcade (depuis la 1.13)

var code := "" ## ☁️ le code de sauvegarde (Partie.code_sauvegarde)
var horodatage := 0.0 ## ☁️ date (s Unix) de la dernière progression connue, locale ou en ligne
var http: HTTPRequest
var occupe := false
var a_envoyer := false
var compte_a_rebours := -1.0
var etat := "" ## ☁️ dernier message (« À jour », « Hors ligne »…)
var en_liaison := false ## ☁️ un code vient d'être tapé : on lit, puis on prend la copie en ligne
var derniere_lecture := false ## ☁️ la requête en cours est une lecture (sinon un envoi)
var derniere_empreinte := "" ## ☁️ la progression telle qu'envoyée (ou lue) la dernière fois : un réglage d'écran ne déclenche rien


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_sur_reponse)


static func tirer_code() -> String:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var c := ""
	for i in LONGUEUR_CODE:
		c += ALPHABET[r.randi_range(0, ALPHABET.length() - 1)]
	return c


## ☁️ « ABCD-EFGH-JKLM-NPQR » pour l'affichage
static func joli(c: String) -> String:
	var parts: Array[String] = []
	for i in range(0, c.length(), 4):
		parts.append(c.substr(i, 4))
	return "-".join(parts)


## ☁️ Nettoie ce qu'a tapé le joueur (tirets, espaces, minuscules) ; "" si ce n'est pas un code.
## L'alphabet n'a ni O, ni 0, ni I, ni 1 : pas de confusion possible.
static func propre(texte: String) -> String:
	var c := ""
	for lettre in texte.to_upper():
		if ALPHABET.contains(lettre):
			c += lettre
	return c if c.length() == LONGUEUR_CODE else ""


func _url() -> String:
	return Partie.reseau.URL_FIREBASE + "/sauvegardes/%s.json" % code


## ☁️ Au lancement (après la lecture du fichier local) : lire la copie en ligne
func demarrer() -> void:
	if code == "":
		return
	derniere_empreinte = _empreinte()
	_lire()


## ☁️ Le joueur a tapé un code : on s'y lie, et on prend la copie en ligne si elle existe
func lier(nouveau: String) -> void:
	code = nouveau
	en_liaison = true
	Partie.code_sauvegarde = code
	Partie.enregistrer_choix()
	_lire()


## ☁️ Quelque chose a changé en local : envoi dans quelques secondes
func prevenir() -> void:
	if code == "":
		return
	var e := _empreinte()
	if e == derniere_empreinte:
		return # (rien de la progression n'a changé : un simple réglage)
	derniere_empreinte = e
	horodatage = Time.get_unix_time_from_system() # ☁️ date du dernier changement local
	a_envoyer = true
	compte_a_rebours = DELAI_ENVOI


func _process(delta: float) -> void:
	if compte_a_rebours >= 0.0:
		compte_a_rebours -= delta
		if compte_a_rebours < 0.0 and a_envoyer and not occupe:
			_envoyer()


func _lire() -> void:
	if occupe or code == "":
		return
	occupe = true
	derniere_lecture = true
	_dire("Lecture de la sauvegarde en ligne…")
	if http.request(_url(), [], HTTPClient.METHOD_GET) != OK:
		occupe = false
		_dire("Hors ligne : la sauvegarde reste sur cet appareil")


func _envoyer() -> void:
	if occupe or code == "":
		return
	occupe = true
	derniere_lecture = false
	a_envoyer = false
	horodatage = Time.get_unix_time_from_system()
	var corps := {"maj": horodatage, "version": 1, "donnees": JSON.stringify(_empaqueter())}
	if http.request(_url(), ["Content-Type: application/json"], HTTPClient.METHOD_PUT, JSON.stringify(corps)) != OK:
		occupe = false
		a_envoyer = true
		_dire("Hors ligne : la sauvegarde reste sur cet appareil")


func _sur_reponse(resultat: int, code_http: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	occupe = false
	var lecture := derniere_lecture
	if resultat != HTTPRequest.RESULT_SUCCESS or code_http < 200 or code_http >= 300:
		_dire("Hors ligne : la sauvegarde reste sur cet appareil (%s)" % ("code %d" % code_http if code_http > 0 else "réseau"))
		en_liaison = false
		if a_envoyer:
			compte_a_rebours = 30.0 # (nouvel essai plus tard)
		return
	var d: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if d is Dictionary and d.has("donnees"):
		# ☁️ Réponse à une lecture : la copie en ligne existe
		var en_ligne: Variant = JSON.parse_string(String(d["donnees"]))
		var date := float(d.get("maj", 0.0))
		if en_ligne is Dictionary and (en_liaison or date > horodatage):
			_depaqueter(en_ligne)
			horodatage = date
			Partie.enregistrer_choix()
			_dire("Sauvegarde en ligne reçue (%s)" % _date_texte(date))
		elif horodatage > date:
			_envoyer() # (la nôtre est plus récente)
			return
		else:
			_dire("À jour (%s)" % _date_texte(date))
	elif d == null or (d is Dictionary and d.is_empty()):
		# ☁️ Rien en ligne sous ce code (première fois) : on envoie la nôtre
		if lecture or not a_envoyer:
			_envoyer()
			return
	else:
		_dire("À jour (%s)" % _date_texte(horodatage))
	en_liaison = false
	if a_envoyer:
		compte_a_rebours = DELAI_ENVOI


## ☁️ La progression, et rien d'autre (les réglages d'écran ou de touches restent à l'appareil)
func _empaqueter() -> Dictionary:
	var p := {}
	for champ in CHAMPS:
		p[champ] = Partie.get(champ)
	return p


func _empreinte() -> String:
	return JSON.stringify(_empaqueter())


## ☁️ Prend la progression reçue ; les combattants achetés des deux côtés sont gardés
func _depaqueter(p: Dictionary) -> void:
	var achetes: Array[String] = []
	achetes.assign(Partie.debloques)
	for champ in CHAMPS:
		if not p.has(champ):
			continue
		var valeur: Variant = p[champ]
		match champ:
			"debloques":
				var liste: Array[String] = []
				if valeur is Array:
					for id in valeur:
						liste.append(String(id))
				for id in achetes:
					if not liste.has(id):
						liste.append(id)
				Partie.debloques = liste
			"pieces", "victoires", "defaites", "matchs_du_jour", "xp", "etoiles", "arcade_finies":
				Partie.set(champ, int(valeur))
			"arcade_records":
				if valeur is Array:
					Partie.arcade_records = valeur
			"defi_semaine":
				if valeur is Dictionary:
					Partie.defi_semaine = valeur
			"tutoriel_fait", "pseudo_reserve":
				Partie.set(champ, bool(valeur) or bool(Partie.get(champ)))
			"stats_persos":
				if valeur is Dictionary:
					Partie.stats_persos = valeur
			"defis":
				if valeur is Array:
					Partie.defis = valeur
			_:
				Partie.set(champ, String(valeur))


func _date_texte(date: float) -> String:
	if date <= 0.0:
		return "jamais"
	var d := Time.get_datetime_dict_from_unix_time(int(date))
	return "%02d/%02d %02d:%02d" % [d["day"], d["month"], d["hour"], d["minute"]]


func _dire(texte: String) -> void:
	etat = texte
	etat_change.emit(texte)
