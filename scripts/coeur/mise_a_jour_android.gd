extends Node
## 📱 Télécharge l'apk d'une nouvelle version depuis le jeu, puis ouvre la fenêtre d'installation
## d'Android (le joueur n'a plus qu'à toucher « Mettre à jour »). Utilisé par mise_a_jour.gd.
## ⏯️ L'apk arrive par morceaux de 2 Mo ajoutés au fichier : un appel, le métro ou le jeu fermé ne
## font perdre que le morceau en cours, la suite reprend là.
## 🔎 Le fichier ne s'ouvre que s'il a exactement l'empreinte annoncée par version.json.

signal avance(recu: int, total: int)
signal fini(chemin: String)
signal rate(texte: String)

const DEBUT_APK := "mise_a_jour_" ## ⏯️ user://mise_a_jour_<version>.apk
const MORCEAU := 2097152 ## 📦 octets demandés à chaque fois
const ESSAIS_MAX := 5 ## 🔁 échecs d'affilée avant d'abandonner (le morceau déjà reçu reste)

var adresse := ""
var version := ""
var taille := 0
var sha := ""
var en_cours := false
var delai_reessai := 2.0 ## 🔁 s avant le premier nouvel essai (doublé à chaque échec)

var _http: HTTPRequest
var _essais := 0


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	_http.accept_gzip = false # 📦 (on veut les octets exacts du fichier)
	_http.request_completed.connect(_sur_morceau)
	add_child(_http)


func chemin() -> String:
	return "user://%s%s.apk" % [DEBUT_APK, version.validate_filename()]


## 🧹 Les apk déjà installés (ou d'une version dépassée) ne servent plus : 70 Mo rendus au téléphone
static func nettoyer(garder: String) -> void:
	for nom in DirAccess.get_files_at("user://"):
		if nom != garder and nom.begins_with(DEBUT_APK) and nom.ends_with(".apk"):
			DirAccess.remove_absolute("user://" + nom)


## 📱 Commence, ou reprend, le téléchargement
func demarrer(url: String, version_apk: String, taille_apk: int, sha_apk: String) -> void:
	if en_cours:
		return
	adresse = url
	version = version_apk
	taille = taille_apk
	sha = sha_apk
	_essais = 0
	en_cours = true
	nettoyer(chemin().get_file())
	if _recu() > taille:
		DirAccess.remove_absolute(chemin())
	_suivant()


func _recu() -> int:
	var f := FileAccess.open(chemin(), FileAccess.READ)
	return f.get_length() if f != null else 0


func _suivant() -> void:
	var recu := _recu()
	avance.emit(recu, taille)
	if recu >= taille:
		_controler()
		return
	var fin := mini(recu + MORCEAU, taille) - 1
	if _http.request(adresse, ["User-Agent: RealmsVersus", "Range: bytes=%d-%d" % [recu, fin]]) != OK:
		_echec_morceau()


func _sur_morceau(resultat: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	# 🌍 206 : le morceau demandé. 200 : le site a ignoré la demande et envoyé tout le fichier.
	var entier := code == 200 and corps.size() == taille
	if resultat != HTTPRequest.RESULT_SUCCESS or corps.is_empty() or (code != 206 and not entier):
		_echec_morceau()
		return
	var existe := FileAccess.file_exists(chemin()) and not entier
	var f := FileAccess.open(chemin(), FileAccess.READ_WRITE if existe else FileAccess.WRITE)
	if f == null:
		_abandon("Impossible d'enregistrer la mise à jour")
		return
	f.seek_end()
	var ecrit := f.store_buffer(corps)
	f.close()
	if not ecrit:
		_abandon("Plus assez de place sur l'appareil pour la mise à jour")
		return
	_essais = 0
	_suivant()


func _echec_morceau() -> void:
	_essais += 1
	if _essais >= ESSAIS_MAX:
		_abandon("Connexion perdue : la suite reprendra où elle s'est arrêtée")
		return
	await get_tree().create_timer(delai_reessai * pow(2.0, _essais - 1)).timeout
	_suivant()


func _abandon(texte: String) -> void:
	en_cours = false
	rate.emit(texte)


func _controler() -> void:
	if sha == "" or FileAccess.get_sha256(chemin()) != sha:
		DirAccess.remove_absolute(chemin())
		_abandon("Téléchargement abîmé : il faut recommencer")
		return
	en_cours = false
	fini.emit(chemin())


## 📱 La fenêtre d'installation d'Android (la première fois, Android demande d'abord d'autoriser
## Realms Versus à installer des applis ; l'apk reste là, il suffit de retoucher « Installer »)
func ouvrir() -> bool:
	return OS.shell_open(ProjectSettings.globalize_path(chemin())) == OK
