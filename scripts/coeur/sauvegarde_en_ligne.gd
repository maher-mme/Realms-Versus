extends Node
## ☁️ Sauvegarde partagée entre le site, l'exe et l'apk : la progression (pièces, combattants
## achetés, stats, défis, tutoriel, pseudo) est copiée dans la base Firebase du jeu sous un
## « code de sauvegarde » de 16 signes, tiré au hasard sur le premier appareil. Sur un autre
## appareil, on tape ce code (Paramètres → Sauvegarde en ligne) et les deux jouent sur la même
## progression. Rien n'est demandé au joueur : le code existe toujours, il sert seulement à lier.
##  - 🛟 On n'envoie JAMAIS sans avoir lu la copie en ligne juste avant : si un autre appareil l'a
##    changée, on garde la progression la plus avancée (étoiles, Arcade, XP, matchs joués) et, à
##    égalité, la plus récente. Une partie neuve ne peut donc pas effacer une vraie progression.
##  - Les combattants achetés des deux côtés sont réunis, jamais perdus.
##  - À chaque enregistrement local : envoi quelques secondes plus tard (un seul à la fois).

signal etat_change(texte: String) ## ☁️ pour le panneau Paramètres

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LONGUEUR_CODE := 16
const SCRIPT_CLASSEMENT := preload("res://en_ligne/classement.gd")
const DELAI_ENVOI := 3.0 ## s après le dernier enregistrement local
const CHAMPS := ["pieces", "debloques", "victoires", "defaites", "stats_persos", "tutoriel_fait", "defis_date", "matchs_du_jour", "defis", "pseudo", "pseudo_reserve",
	"xp", "etoiles", "arcade_finies", "arcade_records", "defi_semaine", # 🏅 progression et Arcade (depuis la 1.13)
	"ligue_semaine", # 🏆 classement de la semaine (depuis la 1.37)
	"parrain", "parrain_recompense", "filleuls", # 🤝 parrainage (depuis la 1.42)
	"survie_record", "survie_records", # ❤️ mode Survie (depuis la 1.46)
	"defis_perso"] # 🎖️ défis par combattant
## 🗓️ Ces champs changent tout seuls chaque jour : ils sont envoyés, mais ne rendent pas notre partie « plus récente »
const CHAMPS_DU_JOUR := ["defis_date", "matchs_du_jour", "defis", "defi_semaine", "ligue_semaine"]
const DELAI_REESSAI := 30.0 ## s avant un nouvel essai quand la base ne répond pas
const ECART_DATES := 0.01 ## s : deux dates plus proches sont la même (le JSON arrondit les décimales)

var code := "" ## ☁️ le code de sauvegarde (Partie.code_sauvegarde)
var horodatage := 0.0 ## ☁️ date (s Unix) de la dernière progression connue, locale ou en ligne
var http: HTTPRequest
var occupe := false
var a_envoyer := false
var compte_a_rebours := -1.0
var etat := "" ## ☁️ dernier message (« À jour », « Hors ligne »…)
var en_liaison := false ## ☁️ un code vient d'être tapé : on lit, puis on prend la copie en ligne
var derniere_lecture := false ## ☁️ la requête en cours est une lecture (sinon un envoi)
var maj_en_ligne := 0.0 ## 🛟 date de la copie en ligne à la dernière lecture (ou au dernier envoi réussi)
var empreinte_jouee := "" ## 🛟 comme derniere_empreinte, sans les champs du jour
var url_base := "" ## 🧪 les tests mettent ici une fausse base (vide : la vraie)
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
	return (url_base if url_base != "" else String(Partie.reseau.URL_FIREBASE)) + "/sauvegardes/%s.json" % code


## ☁️ Au lancement (après la lecture du fichier local) : lire la copie en ligne
func demarrer() -> void:
	if code == "":
		return
	_noter_empreintes()
	_lire()


## ☁️ Le joueur a tapé un code : on s'y lie, et on prend la copie en ligne si elle existe
func lier(nouveau: String) -> void:
	# 🛟 Une requête pour l'ancien code est peut-être en route : sa réponse ne doit pas être prise
	# pour celle du nouveau, et rien ne part sous le nouveau code avant de l'avoir lu
	http.cancel_request()
	occupe = false
	a_envoyer = false
	compte_a_rebours = -1.0
	code = nouveau
	en_liaison = true
	_noter_empreintes()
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
	var jouee := _empreinte(CHAMPS_DU_JOUR)
	if jouee != empreinte_jouee:
		empreinte_jouee = jouee
		horodatage = _maintenant() # ☁️ date du dernier vrai changement local (pas le tirage des défis du jour)
	a_envoyer = true
	if not occupe:
		compte_a_rebours = DELAI_ENVOI


func _process(delta: float) -> void:
	if compte_a_rebours >= 0.0:
		compte_a_rebours -= delta
		if compte_a_rebours < 0.0 and (a_envoyer or en_liaison) and not occupe:
			_lire() # 🛟 (l'envoi suit la lecture)


func _lire() -> void:
	if occupe or code == "":
		return
	occupe = true
	derniere_lecture = true
	_dire("Lecture de la sauvegarde en ligne…")
	if http.request(_url(), [], HTTPClient.METHOD_GET) != OK:
		_echec("réseau")


func _envoyer() -> void:
	if occupe or code == "":
		return
	occupe = true
	derniere_lecture = false
	a_envoyer = false
	# 🕐 (la base refuse une date plus ancienne que la sienne : une horloge en retard ne doit pas bloquer)
	horodatage = maxf(_maintenant(), maj_en_ligne + 2.0 * ECART_DATES)
	var corps := {"maj": horodatage, "version": 1, "donnees": JSON.stringify(_empaqueter())}
	if http.request(_url(), ["Content-Type: application/json"], HTTPClient.METHOD_PUT, JSON.stringify(corps)) != OK:
		_echec("réseau")


## ☁️ Pas de réponse (ou un refus) : la sauvegarde locale suffit, nouvel essai plus tard
func _echec(raison: String) -> void:
	occupe = false
	if not derniere_lecture:
		a_envoyer = true # (cet envoi-là n'est pas arrivé)
	_dire("Hors ligne : la sauvegarde reste sur cet appareil (%s)" % raison)
	if a_envoyer or en_liaison:
		compte_a_rebours = DELAI_REESSAI


func _sur_reponse(resultat: int, code_http: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	if resultat != HTTPRequest.RESULT_SUCCESS or code_http < 200 or code_http >= 300:
		_echec("code %d" % code_http if code_http > 0 else "réseau")
		return
	occupe = false
	if not derniere_lecture:
		# ☁️ Réponse à un envoi : c'est fait
		maj_en_ligne = horodatage
		_dire("À jour (%s)" % _date_texte(horodatage))
		if a_envoyer:
			compte_a_rebours = DELAI_ENVOI # (ça a encore changé entre-temps)
		return
	var d: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if d is Dictionary and d.has("donnees"):
		var en_ligne: Variant = JSON.parse_string(String(d["donnees"]))
		if en_ligne is Dictionary:
			_decider(en_ligne, float(d.get("maj", 0.0)))
			return
	elif d == null and corps.get_string_from_utf8().strip_edges() != "null":
		_echec("réponse illisible") # 🛟 (une page d'erreur n'est pas « rien en ligne »)
		return
	# ☁️ Rien en ligne sous ce code (première fois) : on envoie la nôtre
	en_liaison = false
	_envoyer()


## 🛟 La copie en ligne vient d'être lue : on la prend, ou on envoie la nôtre
func _decider(en_ligne: Dictionary, date: float) -> void:
	var a_nous := absf(date - maj_en_ligne) < ECART_DATES # (personne d'autre n'a écrit depuis nous)
	maj_en_ligne = date
	var avance := _comparer_avance(_empaqueter(), en_ligne)
	var prendre := false
	if en_liaison:
		prendre = _a_joue(en_ligne) or not _a_joue(_empaqueter()) # (un code vide ne remplace pas une vraie partie)
	elif not a_nous:
		prendre = avance < 0 or (avance == 0 and date > horodatage + ECART_DATES)
	en_liaison = false
	if prendre:
		var achetes_avant := Partie.debloques.duplicate()
		_depaqueter(en_ligne)
		horodatage = date
		a_envoyer = false
		_noter_empreintes()
		Partie.enregistrer_choix()
		_dire("Sauvegarde en ligne reçue (%s)" % _date_texte(date))
		for id in achetes_avant:
			if not (en_ligne.get("debloques", []) as Array).has(id):
				a_envoyer = true # 🛒 (acheté ici seulement : la copie en ligne doit l'apprendre)
		if a_envoyer:
			compte_a_rebours = DELAI_ENVOI
		return
	var du_neuf := false
	if not a_nous:
		du_neuf = _reunir_achats(en_ligne)
		du_neuf = _reunir_ligue(en_ligne) or du_neuf
	if du_neuf:
		_noter_empreintes()
		a_envoyer = true
		Partie.enregistrer_choix()
	if a_envoyer or avance > 0 or horodatage > date + ECART_DATES:
		_envoyer()
	else:
		_dire("À jour (%s)" % _date_texte(date))


## 🛒 Ajoute les combattants achetés sur un autre appareil ; vrai s'il y en avait de nouveaux
func _reunir_achats(p: Dictionary) -> bool:
	var ajout := false
	var liste: Variant = p.get("debloques", [])
	if liste is Array:
		for id in liste:
			if not Partie.debloques.has(String(id)):
				Partie.debloques.append(String(id))
				ajout = true
	return ajout


## 🏆 Notre partie reste, mais les points de la semaine et le jeton de l'autre appareil ne sont pas
## écrasés ; vrai si ça change quelque chose ici
func _reunir_ligue(p: Dictionary) -> bool:
	var recue: Variant = p.get("ligue_semaine", {})
	if not (recue is Dictionary) or (recue as Dictionary).is_empty() or not _meme_joueur(Partie.pseudo, String(p.get("pseudo", ""))):
		return false
	var avant: Dictionary = Partie.ligue_semaine
	var apres: Dictionary = SCRIPT_CLASSEMENT.reunir(avant, recue)
	var change := int(avant.get("points", 0)) != int(apres.get("points", 0))
	for cle: String in ["semaine", "jeton", "autre_jeton"]:
		change = change or String(avant.get(cle, "")) != String(apres.get(cle, ""))
	if change:
		Partie.ligue_semaine = apres
	return change


## 🏆 Deux pseudos différents : deux joueurs, on ne mélange ni leurs points ni leurs jetons
static func _meme_joueur(a: String, b: String) -> bool:
	return a == "" or b == "" or a.to_lower() == b.to_lower()


## 🛟 Ce qui ne peut que monter en jouant, du plus important au moins important
static func _avance(p: Dictionary) -> Array[int]:
	return [int(p.get("etoiles", 0)), int(p.get("arcade_finies", 0)), int(p.get("xp", 0)), int(p.get("victoires", 0)) + int(p.get("defaites", 0))]


## 🛟 -1 : a est moins avancée que b ; 0 : pareil ; 1 : plus avancée
static func _comparer_avance(a: Dictionary, b: Dictionary) -> int:
	var x := _avance(a)
	var y := _avance(b)
	for i in x.size():
		if x[i] != y[i]:
			return 1 if x[i] > y[i] else -1
	return 0


static func _a_joue(p: Dictionary) -> bool:
	var achats: Variant = p.get("debloques", [])
	return _comparer_avance(p, {}) > 0 or int(p.get("pieces", 0)) > 0 or (achats is Array and not achats.is_empty())


## ☁️ La progression, et rien d'autre (les réglages d'écran ou de touches restent à l'appareil)
func _empaqueter() -> Dictionary:
	var p := {}
	for champ in CHAMPS:
		p[champ] = Partie.get(champ)
	return p


func _empreinte(sans: Array = []) -> String:
	var p := _empaqueter()
	for champ in sans:
		p.erase(champ)
	return JSON.stringify(p)


func _noter_empreintes() -> void:
	derniere_empreinte = _empreinte()
	empreinte_jouee = _empreinte(CHAMPS_DU_JOUR)


## 🕐 L'heure, au centième (le JSON arrondit les dates plus précises)
static func _maintenant() -> float:
	return snappedf(Time.get_unix_time_from_system(), 0.01)


## ☁️ Prend la progression reçue ; les combattants achetés des deux côtés sont gardés
func _depaqueter(p: Dictionary) -> void:
	var achetes: Array[String] = []
	achetes.assign(Partie.debloques)
	var meme_joueur := _meme_joueur(Partie.pseudo, String(p.get("pseudo", "")))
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
			"survie_record":
				Partie.survie_record = maxf(float(valeur), 0.0)
			"arcade_records":
				if valeur is Array:
					Partie.arcade_records = valeur
			"survie_records":
				if valeur is Array:
					Partie.survie_records = valeur
			"defi_semaine":
				if valeur is Dictionary:
					Partie.defi_semaine = valeur
			"ligue_semaine":
				if valeur is Dictionary:
					# 🔐 Points et jeton d'ici ne sont pas perdus : sans le bon jeton, la base refuse mon score
					Partie.ligue_semaine = SCRIPT_CLASSEMENT.reunir(Partie.ligue_semaine, valeur) if meme_joueur else valeur
			"filleuls":
				if valeur is Array:
					for cle in valeur: # 🤝 réunis : un ami déjà payé ne repaie jamais
						if not Partie.filleuls.has(String(cle)):
							Partie.filleuls.append(String(cle))
			"tutoriel_fait", "pseudo_reserve", "parrain_recompense":
				Partie.set(champ, bool(valeur) or bool(Partie.get(champ)))
			"stats_persos":
				if valeur is Dictionary:
					Partie.stats_persos = valeur
			"defis":
				if valeur is Array:
					Partie.defis = valeur
			"defis_perso":
				if valeur is Dictionary: # 🎖️ réunis : un défi fait sur un appareil reste fait (jamais payé deux fois ici)
					Partie.defis_perso = Partie.DefisPerso.reunir(Partie.defis_perso, valeur)
			_:
				Partie.set(champ, String(valeur))


func _date_texte(date: float) -> String:
	if date <= 0.0:
		return "jamais"
	# 🕐 (l'heure d'ici, pas celle de Greenwich)
	var d := Time.get_datetime_dict_from_unix_time(int(date) + int(Time.get_time_zone_from_system()["bias"]) * 60)
	return "%02d/%02d %02d:%02d" % [d["day"], d["month"], d["hour"], d["minute"]]


func _dire(texte: String) -> void:
	etat = texte
	etat_change.emit(texte)
