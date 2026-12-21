extends Node
## 🏆 Classement de la semaine : les points de ligue gagnés du lundi au dimanche par chaque joueur
## qui a réservé son pseudo, dans la base Firebase du jeu (/classement/<semaine>/<clé du pseudo>).
##  - Après un match : envoi quelques secondes plus tard (un seul envoi pour plusieurs gains).
##  - Écran des ligues ouvert : lecture des meilleurs, puis le signal « change ».
##  - Nouvelle semaine : une fois, on regarde sa place de la semaine finie ; les trois premiers
##    reçoivent des pièces (Ligues.PIECES_PODIUM).
## 🔐 La première écriture sous un pseudo pose un jeton secret dans /classement_cles (illisible) ;
## les règles de la base refusent ensuite tout score envoyé sans ce jeton.
## Créé par Partie ; ce qu'il faut garder tient dans Partie.ligue_semaine.

signal change ## 🏆 la liste, l'état ou mes points ont changé : l'écran se redessine
signal podium ## 🏆 récompense de la semaine passée, à lire dans « annonce »

const Ligues := preload("res://scripts/coeur/ligues.gd")
const DELAI_ENVOI := 4.0 ## s après le dernier gain
const DELAI_RETENTER := 60.0 ## s après un envoi sans réseau
const LIGNES_LUES := 100
const LONGUEUR_JETON := 24
const DELAI_SEMAINE := 10.0 ## s entre deux regards sur le calendrier (une semaine peut finir panneau ouvert)

var etat := "chargement" ## chargement, pret ou hors_ligne
var lignes: Array = [] ## 🏆 {pseudo, points, palier, cle}, du premier au dernier
var reseau_permis := true ## 🧪 les tests le coupent
var annonce := {} ## 🏆 {place, pieces} à montrer au menu, une fois
var dernier_envoye := -1 ## 🏆 points acceptés par la base (-1 : rien envoyé depuis le lancement)
var attente_envoi := -1.0
var attente_semaine := DELAI_SEMAINE
var deja_demande := false ## 🏆 l'écran des ligues a été ouvert depuis le lancement
var a_relire := false ## 🏆 la semaine vient de changer : le classement affiché n'est plus le bon
var http: HTTPRequest
var file: Array = [] ## 🌐 requêtes en attente : {methode, chemin, corps, rappel}
var en_cours := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_sur_reponse)


func _process(delta: float) -> void:
	if attente_envoi >= 0.0:
		attente_envoi -= delta
		if attente_envoi < 0.0:
			_envoyer()
	# 📅 Lundi 0 h, écran des ligues ouvert : sans ça il restait sur « Chargement »
	attente_semaine -= delta
	if attente_semaine < 0.0:
		attente_semaine = DELAI_SEMAINE
		mettre_a_jour_semaine()
	if a_relire:
		demander()


# 🏆 --- Mes points de la semaine ------------------------------------------------------------

## 🏆 Passe à la semaine en cours si besoin (la semaine finie est gardée pour son podium)
func mettre_a_jour_semaine() -> void:
	var d: Dictionary = Partie.ligue_semaine
	var semaine: String = Partie.semaine_actuelle()
	if String(d.get("semaine", "")) == semaine:
		return
	if int(d.get("points", 0)) > 0:
		d["finie"] = String(d["semaine"])
	d["semaine"] = semaine
	d["points"] = 0
	lignes.clear()
	etat = "chargement"
	a_relire = deja_demande


func points_semaine() -> int:
	mettre_a_jour_semaine()
	return int(Partie.ligue_semaine.get("points", 0))


## 🏆 Des points viennent d'être gagnés (appelé par Partie.gagner_xp, qui enregistre ensuite)
func ajouter(n: int) -> void:
	mettre_a_jour_semaine()
	Partie.ligue_semaine["points"] = int(Partie.ligue_semaine.get("points", 0)) + maxi(n, 0)
	attente_envoi = DELAI_ENVOI
	change.emit()


## 🏆 Secondes avant lundi 0 h (heure de cette machine)
static func temps_restant() -> float:
	var d := Time.get_datetime_dict_from_system()
	var jour := posmod(int(d["weekday"]) - 1, 7) # (Godot : 0 = dimanche ; ici 0 = lundi)
	return float((7 - jour) * 86400 - int(d["hour"]) * 3600 - int(d["minute"]) * 60 - int(d["second"]))


# 🌐 --- Envoi et lecture ---------------------------------------------------------------------

func _peut_envoyer() -> bool:
	return Partie.pseudo_reserve and Partie.pseudo != "" and points_semaine() > 0


func _ma_cle() -> String:
	return String(Partie.reseau.cle_pseudo(Partie.pseudo))


## 🔐 Mon jeton secret, tiré une fois (il voyage avec la sauvegarde en ligne)
func _jeton() -> String:
	var jeton := String(Partie.ligue_semaine.get("jeton", ""))
	if jeton == "":
		jeton = Crypto.new().generate_random_bytes(int(LONGUEUR_JETON * 0.5)).hex_encode()
		Partie.ligue_semaine["jeton"] = jeton
		Partie.enregistrer_choix()
	return jeton


## 🔐 « autre_essai » : on vient de présenter le deuxième jeton, il n'y en a pas de troisième
func _envoyer(autre_essai := false) -> void:
	if not _peut_envoyer():
		return
	var cle := _ma_cle()
	var envoyes := points_semaine()
	# 🔐 Les deux écritures partent ensemble : la base accepte le score parce que le bon jeton
	# vient d'être présenté au même instant
	var corps := {
		"classement_cles/" + cle: {"jeton": _jeton(), "maj": {".sv": "timestamp"}},
		"classement/%s/%s" % [String(Partie.ligue_semaine["semaine"]), cle]: {"pseudo": Partie.pseudo, "points": envoyes, "palier": Partie.palier()},
	}
	_requete(HTTPClient.METHOD_PATCH, "/.json", corps, func(code: int, _d: Variant) -> void:
		if code == 200:
			dernier_envoye = envoyes
			_jeton_accepte()
		elif (code == 401 or code == 403) and not autre_essai and String(Partie.ligue_semaine.get("autre_jeton", "")) != "":
			# 🔐 Refusé : deux appareils avaient chacun leur jeton, le bon est peut-être l'autre
			var refuse := _jeton()
			Partie.ligue_semaine["jeton"] = String(Partie.ligue_semaine["autre_jeton"])
			Partie.ligue_semaine["autre_jeton"] = refuse
			_envoyer(true)
		elif code <= 0 or code >= 500:
			attente_envoi = DELAI_RETENTER
	)


## 🔐 La base a pris le score : ce jeton est le bon, l'autre ne sert plus
func _jeton_accepte() -> void:
	var d: Dictionary = Partie.ligue_semaine
	if bool(d.get("jeton_ok", false)) and not d.has("autre_jeton"):
		return
	d["jeton_ok"] = true
	d.erase("autre_jeton")
	Partie.enregistrer_choix()


## 🔐 Réunit les points de la semaine de deux appareils du même joueur : la semaine la plus récente,
## le plus grand nombre de points, et jamais un jeton perdu (l'autre attend dans « autre_jeton »)
static func reunir(ici: Dictionary, recu: Dictionary) -> Dictionary:
	var semaine_ici := String(ici.get("semaine", ""))
	var semaine_recue := String(recu.get("semaine", ""))
	var r: Dictionary = (recu if semaine_recue >= semaine_ici else ici).duplicate()
	if semaine_ici == semaine_recue:
		r["points"] = maxi(int(ici.get("points", 0)), int(recu.get("points", 0)))
	var bon := recu
	var autre := ici
	if String(recu.get("jeton", "")) == "" or (bool(ici.get("jeton_ok", false)) and not bool(recu.get("jeton_ok", false))):
		bon = ici
		autre = recu
	for cle: String in ["jeton", "jeton_ok", "autre_jeton"]:
		r.erase(cle)
	var jeton := String(bon.get("jeton", ""))
	if jeton == "":
		return r
	r["jeton"] = jeton
	if bool(bon.get("jeton_ok", false)):
		r["jeton_ok"] = true
		return r
	for candidat: String in [String(autre.get("jeton", "")), String(bon.get("autre_jeton", "")), String(autre.get("autre_jeton", ""))]:
		if candidat != "" and candidat != jeton:
			r["autre_jeton"] = candidat
			break
	return r


## 🏆 L'écran des ligues s'ouvre : mes points partent d'abord, puis la liste est relue
func demander() -> void:
	mettre_a_jour_semaine()
	deja_demande = true
	a_relire = false
	var semaine := String(Partie.ligue_semaine["semaine"])
	if lignes.is_empty():
		etat = "chargement"
	change.emit()
	if attente_envoi >= 0.0 or not _suis_a_jour():
		attente_envoi = -1.0
		_envoyer()
	_requete(HTTPClient.METHOD_GET, _chemin(semaine, LIGNES_LUES), null, func(code: int, d: Variant) -> void:
		if String(Partie.ligue_semaine.get("semaine", "")) != semaine:
			return # 📅 (la semaine a changé pendant la demande : une autre est déjà partie)
		if code != 200:
			etat = "hors_ligne"
		else:
			lignes = trier(d)
			etat = "pret"
			# 📱 Plus de points en ligne qu'ici : gagnés sur mon autre appareil, je les reprends
			var place := place_de(lignes, _ma_cle()) if Partie.pseudo_reserve else 0
			if place > 0 and String(Partie.ligue_semaine.get("jeton", "")) != "":
				var moi: Dictionary = lignes[place - 1]
				Partie.ligue_semaine["points"] = maxi(points_semaine(), int(moi["points"]))
		change.emit()
	)


func _suis_a_jour() -> bool:
	var cle := _ma_cle()
	for l: Dictionary in lignes:
		if String(l["cle"]) == cle:
			return int(l["points"]) >= points_semaine()
	return false


static func _chemin(semaine: String, combien: int) -> String:
	return "/classement/%s.json?orderBy=%%22points%%22&limitToLast=%d" % [semaine, combien]


## 🏆 Réponse de la base -> liste du premier au dernier (à égalité, l'ordre des pseudos)
static func trier(d: Variant) -> Array:
	var liste: Array = []
	if d is Dictionary:
		var recu: Dictionary = d
		for cle: String in recu:
			if recu[cle] is Dictionary:
				var l: Dictionary = recu[cle]
				liste.append({"cle": cle, "pseudo": String(l.get("pseudo", "")), "points": int(l.get("points", 0)), "palier": int(l.get("palier", 1))})
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["points"]) != int(b["points"]):
			return int(a["points"]) > int(b["points"])
		return String(a["cle"]) < String(b["cle"])
	)
	return liste


## 🏆 Place d'un joueur (1 = premier), ou 0 s'il n'est pas dans la liste
static func place_de(liste: Array, cle: String) -> int:
	for k in liste.size():
		var l: Dictionary = liste[k]
		if String(l["cle"]) == cle:
			return k + 1
	return 0


## 🪙 Pièces du podium (0 si on n'y est pas, ou s'il y avait trop peu de joueurs)
static func pieces_podium(liste: Array, cle: String) -> int:
	var place := place_de(liste, cle)
	if liste.size() < Ligues.JOUEURS_MIN_PODIUM or place < 1 or place > Ligues.PIECES_PODIUM.size():
		return 0
	return int(Ligues.PIECES_PODIUM[place - 1])


## 🏆 Menu principal : la semaine d'avant est finie et pas encore regardée ? On lit son classement,
## une seule fois, et on donne la récompense
func verifier_podium() -> void:
	mettre_a_jour_semaine()
	if attente_envoi < 0.0 and points_semaine() > 0 and dernier_envoye != points_semaine():
		attente_envoi = DELAI_ENVOI # 📤 (le jeu avait été fermé avant l'envoi)
	var finie := String(Partie.ligue_semaine.get("finie", ""))
	if finie == "" or not Partie.pseudo_reserve:
		return
	_requete(HTTPClient.METHOD_GET, _chemin(finie, LIGNES_LUES), null, func(code: int, d: Variant) -> void:
		if code != 200 or String(Partie.ligue_semaine.get("finie", "")) != finie:
			return # (hors ligne : on regardera au prochain passage au menu)
		Partie.ligue_semaine.erase("finie")
		var liste := trier(d)
		var pieces := pieces_podium(liste, _ma_cle())
		if pieces > 0:
			Partie.gagner_pieces(pieces)
			annonce = {"place": place_de(liste, _ma_cle()), "pieces": pieces}
			podium.emit()
		Partie.enregistrer_choix()
	)


## 🏆 Tout ce que l'écran des ligues affiche (voir scripts/menus/panneau_ligues.gd)
func donnees() -> Dictionary:
	var progres: Array[int] = Partie.progres_palier()
	var cle := _ma_cle() if Partie.pseudo_reserve else ""
	var affichees: Array = []
	for l: Dictionary in lignes:
		affichees.append({"pseudo": l["pseudo"], "points": l["points"], "palier": l["palier"], "moi": cle != "" and String(l["cle"]) == cle})
	return {
		"palier": Partie.palier(), "points": Partie.xp, "progres": progres[0], "demande": progres[1],
		"points_semaine": points_semaine(), "etat": etat, "lignes": affichees, "ma_place": place_de(lignes, cle),
		"pseudo": Partie.pseudo if Partie.pseudo_reserve else "", "reste": temps_restant(),
	}


# 🌐 --- File de requêtes : une à la fois -----------------------------------------------------

func _requete(methode: int, chemin: String, corps: Variant, rappel: Callable) -> void:
	if not reseau_permis or not Partie.sauvegarde_active:
		rappel.call(0, null) # 🧪 (un script de test ne touche pas à la base)
		return
	if Partie.essai_godot and methode != HTTPClient.METHOD_GET:
		rappel.call(0, null) # 🧪 (les combats d'essai dans Godot ne comptent pas dans le classement)
		return
	file.append({"methode": methode, "chemin": chemin, "corps": corps, "rappel": rappel})
	_suivante()


func _suivante() -> void:
	if not en_cours.is_empty() or file.is_empty():
		return
	en_cours = file.pop_front()
	var texte := "" if en_cours["corps"] == null else JSON.stringify(en_cours["corps"])
	var url: String = Partie.reseau.URL_FIREBASE + String(en_cours["chemin"])
	if http.request(url, PackedStringArray(["Content-Type: application/json"]), int(en_cours["methode"]), texte) != OK:
		_finir(0, null)


func _sur_reponse(resultat: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	if resultat != HTTPRequest.RESULT_SUCCESS:
		_finir(0, null)
	else:
		_finir(code, JSON.parse_string(corps.get_string_from_utf8()))


func _finir(code: int, d: Variant) -> void:
	var rappel: Callable = en_cours["rappel"]
	en_cours = {}
	if rappel.is_valid():
		rappel.call(code, d)
	_suivante()
