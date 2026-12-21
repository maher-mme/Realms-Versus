extends PanelContainer
## 🔄 Mise à jour automatique de la version Windows, discrète : au lancement, on lit le petit
## fichier version.json du site (version + adresse du zip) ; si cette version est plus récente que
## VERSION_JEU, le zip est téléchargé EN SILENCE dans user:// pendant qu'on joue, puis décompressé.
## Un petit panneau dit alors que la nouvelle version s'installera toute seule à la fermeture du
## jeu (ou tout de suite, avec « Installer maintenant »). À la fermeture, Partie appelle
## installer_a_la_fermeture : un petit script .bat attend que le jeu soit fermé et copie les
## nouveaux fichiers par-dessus les anciens (« Installer maintenant » relance le jeu en plus).
## Rien ne se passe dans l'éditeur ni dans le navigateur.
## 📱 Sur Android, une appli ne peut pas se remplacer toute seule : le panneau prévient qu'une
## version est sortie, son bouton télécharge l'apk dans le jeu puis ouvre la fenêtre d'installation
## d'Android (mise_a_jour_android.gd). Si ça échoue, il propose la page du site.
## ⏯️ Jeu fermé avant la fin : le morceau déjà reçu est gardé, et le téléchargement reprend là au
## lancement suivant (avant, il repartait de zéro et n'aboutissait jamais sur une partie courte).
## 🔁 Le site est relu toutes les 10 minutes tant que le jeu est ouvert (une version publiée pendant
## qu'on joue arrive sans relancer), et un téléchargement coupé reprend tout seul peu après.
## 🛡️ Certains antivirus (Avast…) filtrent le https avec leur propre certificat, que Godot ne
## connaît pas : la connexion directe échoue. On refait alors la demande avec curl.exe (livré
## avec Windows), qui se fie aux certificats du système, exactement comme le navigateur.

const SITE := "https://maher-mme.github.io/Realms-Versus"
const URL_DERNIERE := SITE + "/version.json"
const ACCENT := Color("f2c14e")
const VERT := Color(0.5, 1.0, 0.6)
const ROUGE := Color("ff6b5e")
const DEBUT_ZIP := "mise_a_jour_" ## ⏯️ user://mise_a_jour_<version>_<complet|pck>.zip : un morceau par version
const FICHIER_VERSION := "user://version_distante.json"
const DOSSIER_MAJ := "user://mise_a_jour"
const FICHIER_VERSION_PRETE := "version_prete.txt" ## 🔄 dans DOSSIER_MAJ : la version déjà décompressée
const DELAI_VERIFICATION := 600.0 ## 🔁 s entre deux regards sur le site, jeu ouvert
const DELAI_REESSAI := 30.0 ## 🔁 s avant de reprendre un téléchargement coupé (doublé à chaque échec, 10 min au plus)
const APK := preload("res://scripts/coeur/mise_a_jour_android.gd")
const NOM_PCK := "RealmsVersus.pck" ## 📦 le fichier du jeu seul (l'exe ne change presque jamais)

var android := OS.has_feature("android") ## 📱 le joueur confirme l'installation dans la fenêtre d'Android
var apk: APK = null ## 📱 le téléchargement de l'apk
var apk_pret := false ## 📱 l'apk est là et vérifié : le bouton l'ouvre
var apk_rate := false ## 📱 le dernier essai a échoué : « Plus tard » devient « Ouvrir le site »
var url_apk := ""
var taille_apk := 0
var sha_apk := ""
var version_ecartee := "" ## 📱 « Plus tard » : on ne redemande pas pour cette version avant le prochain lancement
var attente := DELAI_VERIFICATION ## 🔁 s avant le prochain regard sur le site
var echecs := 0 ## 🔁 téléchargements ratés d'affilée
var taille_zip := 0 ## 📦 octets annoncés par version.json pour le zip choisi (0 : inconnu), pour le pourcentage avec curl
var sha_zip := "" ## 🔎 empreinte du zip annoncée par version.json ("" : inconnue)
var code_curl := 0 ## 🛡️ code de sortie du dernier curl
var sha_exe := "" ## 📦 empreinte de notre exe, calculée dans un fil à part
var tache_sha := -1
var version_en_attente := "" ## 📦 version.json lu avant la fin du calcul de l'empreinte

var version_distante := ""
var url_zip := ""
var http: HTTPRequest
var etiquette: Label
var bouton: Button
var bouton_plus_tard: Button
var en_telechargement := false
var via_curl := false ## 🛡️ la connexion directe a échoué : tout passe par curl.exe
var pid_curl := -1 ## 🛡️ le curl.exe en cours (-1 : aucun)
var fichier_curl := "" ## 🛡️ où curl écrit
var suite_curl: Callable ## 🛡️ quoi faire quand curl a fini (reçoit true si ça a marché)
var tic := 0.0
var souhaite_visible := false ## 🔄 le panneau a quelque chose à dire : il ne s'affiche que sur le menu principal
var http_essaye := false ## 🛡️ la connexion directe a été tentée (après curl.exe)


## 🔄 Le panneau vit sous Partie (créé dans partie.gd), pas dans le menu : un téléchargement lancé
## continue pendant un combat ; le panneau ne s'affiche que sur le menu principal.
func _ready() -> void:
	visible = false
	if android and not OS.has_feature("editor"):
		_ranger_vieux_apk()
		_construire()
		http = HTTPRequest.new()
		http.timeout = 20.0
		add_child(http)
		http.request_completed.connect(_sur_derniere_version)
		http.request(_url_fraiche(), ["Cache-Control: no-cache"])
		return
	if not OS.has_feature("windows") or OS.has_feature("editor") or OS.has_feature("web"):
		return # 🔄 (seule la version Windows installée se met à jour toute seule)
	_construire()
	if _installer_version_en_attente():
		return
	http = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(_sur_derniere_version)
	tache_sha = WorkerThreadPool.add_task(_calculer_sha_exe) # 📦 (sans bloquer le menu)
	# 🛡️ curl.exe (celui de Windows) d'abord : sur certains PC la connexion directe à GitHub est
	# refusée et mettait 20 s à échouer ; si curl manque, la connexion directe prend le relais
	_curl(_url_fraiche(), FICHIER_VERSION, _sur_version_curl, 20)


## 🔁 L'heure dans l'adresse : sinon le site peut resservir pendant 10 min l'ancien version.json
static func _url_fraiche() -> String:
	return URL_DERNIERE + "?t=%d" % int(Time.get_unix_time_from_system())


## 🔁 Nouveau regard sur le site pendant que le jeu tourne
func _reverifier() -> void:
	attente = DELAI_VERIFICATION
	if http == null or pid_curl > 0 or en_telechargement or Partie.maj_prete != "":
		return
	if android:
		if apk_pret or apk_rate:
			return # 📱 (le panneau attend déjà une réponse du joueur)
		http.cancel_request()
		http.request(_url_fraiche(), ["Cache-Control: no-cache"])
		return
	if http.request_completed.is_connected(_sur_zip_recu):
		# 🛡️ (le dernier téléchargement direct a été coupé : la connexion sert de nouveau à version.json)
		http.request_completed.disconnect(_sur_zip_recu)
		http.request_completed.connect(_sur_derniere_version)
		http.download_file = ""
		http.timeout = 20.0
	http.cancel_request()
	http_essaye = false
	via_curl = false
	_curl(_url_fraiche(), FICHIER_VERSION, _sur_version_curl, 20)


## 🔄 Une version téléchargée et décompressée lors d'une session précédente mais jamais installée
## (le jeu s'est fermé brutalement, l'installation à la fermeture n'a pas eu lieu) : on l'installe
## tout de suite au lancement, et le jeu se relance. Un seul essai par version (marque), pour ne
## pas tourner en rond si la copie échoue.
func _installer_version_en_attente() -> bool:
	var dossier := ProjectSettings.globalize_path(DOSSIER_MAJ)
	var fichier := dossier.path_join(FICHIER_VERSION_PRETE)
	if not FileAccess.file_exists(fichier):
		return false
	var prete := FileAccess.get_file_as_string(fichier).strip_edges()
	var source := dossier_jeu(dossier)
	if source == "" or not plus_recente(prete, Partie.reseau.VERSION_JEU):
		return false
	var marque := dossier.path_join("tentative.txt")
	if FileAccess.file_exists(marque) and FileAccess.get_file_as_string(marque).strip_edges() == prete:
		return false # (déjà essayé pour cette version : on laisse faire le chemin normal)
	var f := FileAccess.open(marque, FileAccess.WRITE)
	if f != null:
		f.store_string(prete)
		f.close()
	version_distante = prete
	etiquette.text = "Installation de la version %s…" % prete
	visible = true
	_installer_et_relancer(source)
	return true


func _exit_tree() -> void:
	if pid_curl > 0:
		OS.kill(pid_curl) # 🛡️ (le jeu se ferme pendant un téléchargement)
		pid_curl = -1


func _construire() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.13, 0.92)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12.0)
	add_theme_stylebox_override("panel", style)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -384.0
	offset_right = -24.0
	offset_top = -118.0
	offset_bottom = -44.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 6)
	add_child(colonne)
	etiquette = Label.new()
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.add_theme_font_size_override("font_size", 16)
	etiquette.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(etiquette)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 10)
	colonne.add_child(rangee)
	bouton = Button.new()
	bouton.text = "Installer maintenant"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_installer_maintenant)
	rangee.add_child(bouton)
	bouton_plus_tard = Button.new()
	bouton_plus_tard.text = "D'accord"
	bouton_plus_tard.focus_mode = Control.FOCUS_NONE
	bouton_plus_tard.pressed.connect(func() -> void:
		if apk_rate:
			OS.shell_open(url_page_android()) # 📱 (« Ouvrir le site »)
			return
		version_ecartee = version_distante
		souhaite_visible = false
		hide()
	)
	rangee.add_child(bouton_plus_tard)


func _sur_derniere_version(resultat: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	if resultat != HTTPRequest.RESULT_SUCCESS or code != 200:
		return # (site injoignable, et curl.exe avait déjà échoué : on ne dit rien)
	_traiter_version(corps.get_string_from_utf8())


## 🛡️ version.json est arrivé par curl.exe : la suite passera aussi par lui. Sans curl.exe (ou
## s'il a échoué), la connexion directe est tentée une fois.
func _sur_version_curl(ok: bool) -> void:
	if not ok or not FileAccess.file_exists(fichier_curl):
		if not http_essaye and http != null:
			http_essaye = true
			http.request(_url_fraiche(), ["User-Agent: RealmsVersus", "Cache-Control: no-cache"])
		return
	via_curl = true
	_traiter_version(FileAccess.get_file_as_string(fichier_curl))


## 🔄 Lit version.json ; si le site a une version plus récente que la nôtre, elle se télécharge
## en silence
func _traiter_version(texte: String) -> void:
	if tache_sha >= 0 and not WorkerThreadPool.is_task_completed(tache_sha):
		version_en_attente = texte # 📦 (l'empreinte de l'exe n'est pas encore calculée : _process reprendra)
		return
	version_en_attente = ""
	var json: Variant = JSON.parse_string(texte)
	if not (json is Dictionary):
		return
	version_distante = String(json.get("version", "")).trim_prefix("v").trim_prefix("V")
	if android:
		url_apk = _url(String(json.get("android", "")))
		taille_apk = int(json.get("taille_android", 0))
		sha_apk = String(json.get("sha256_android", ""))
		_prevenir_android()
		return
	url_zip = _url(String(json.get("windows", "")))
	taille_zip = int(json.get("taille_windows", 0))
	sha_zip = String(json.get("sha256_windows", ""))
	# 📦 Même exe que sur le site : seul le fichier du jeu (deux fois plus léger) est téléchargé
	var url_pck := _url(String(json.get("pck", "")))
	var sha_site := String(json.get("exe_sha256", ""))
	if url_pck != "" and sha_site != "" and sha_exe != "" and sha_site == sha_exe:
		url_zip = url_pck
		taille_zip = int(json.get("taille_pck", 0))
		sha_zip = String(json.get("sha256_pck", ""))
		# ⚡ Depuis la 1.44 : le fichier du jeu tel quel, sans zip (rien à décompresser)
		var url_brut := _url(String(json.get("pck_brut", "")))
		if url_brut != "":
			url_zip = url_brut
			taille_zip = int(json.get("taille_pck_brut", 0))
			sha_zip = String(json.get("sha256_pck_brut", ""))
	if url_zip == "" or not plus_recente(version_distante, Partie.reseau.VERSION_JEU):
		return
	_telecharger()


## 📱 Une version plus récente est sur le site : on le dit, et le bouton la télécharge
func _prevenir_android() -> void:
	if version_distante == version_ecartee or not plus_recente(version_distante, Partie.reseau.VERSION_JEU):
		return
	var poids := " (%d Mo)" % roundi(taille_apk / 1048576.0) if taille_apk > 0 else ""
	_panneau_android("La version %s est sortie%s, tu as la %s. Ta progression reste." % [version_distante, poids, Partie.reseau.VERSION_JEU], "Mettre à jour", "Plus tard")


## 📱 Le panneau avec ses deux boutons, assez grands pour un doigt
func _panneau_android(texte: String, oui: String, non: String, couleur := ACCENT) -> void:
	etiquette.text = texte
	etiquette.add_theme_color_override("font_color", couleur)
	bouton.text = oui
	bouton_plus_tard.text = non
	for b: Button in [bouton, bouton_plus_tard]:
		b.custom_minimum_size = Vector2(150.0, 52.0)
		b.visible = true
	souhaite_visible = true
	visible = _au_menu()


## 📱 Télécharge l'apk (ou la suite d'un apk commencé)
func _telecharger_apk() -> void:
	if en_telechargement:
		return
	if url_apk == "" or taille_apk <= 0 or sha_apk == "":
		OS.shell_open(url_page_android()) # (site sans les informations de l'apk : comme avant)
		return
	if apk == null:
		apk = APK.new()
		add_child(apk)
		apk.avance.connect(_sur_avance_apk)
		apk.fini.connect(_sur_apk_fini)
		apk.rate.connect(_sur_apk_rate)
	apk_rate = false
	en_telechargement = true
	bouton.visible = false
	bouton_plus_tard.visible = false
	etiquette.add_theme_color_override("font_color", ACCENT)
	# 🌍 (le numéro dans l'adresse : sinon un relais peut resservir l'apk d'avant)
	apk.demarrer(url_apk + "?v=" + version_distante.uri_encode(), version_distante, taille_apk, sha_apk)


func _sur_avance_apk(recu: int, total: int) -> void:
	_montrer_avancement(recu, total)


## 📱 L'apk est complet. Au menu, la fenêtre d'Android s'ouvre tout de suite ; en plein combat, on attend
func _sur_apk_fini(_chemin: String) -> void:
	en_telechargement = false
	apk_pret = true
	_panneau_android("La version %s est prête à installer." % version_distante, "Installer", "Plus tard", VERT)
	if _au_menu():
		_installer_apk()


func _sur_apk_rate(texte: String) -> void:
	en_telechargement = false
	apk_rate = true
	_panneau_android(texte + ".", "Réessayer", "Ouvrir le site", ROUGE)


func _installer_apk() -> void:
	Partie.enregistrer_choix() # 💾 (Android ferme le jeu pendant l'installation)
	if not apk.ouvrir():
		apk_pret = false
		_sur_apk_rate("Android n'a pas ouvert l'installation")


## 🧹 La version téléchargée est installée : son apk ne sert plus
func _ranger_vieux_apk() -> void:
	for nom in DirAccess.get_files_at("user://"):
		if nom.begins_with(APK.DEBUT_APK) and nom.ends_with(".apk"):
			if not plus_recente(nom.trim_prefix(APK.DEBUT_APK).trim_suffix(".apk"), Partie.reseau.VERSION_JEU):
				DirAccess.remove_absolute("user://" + nom)


## 📱 La page du site et pas l'apk directement : le fichier y porte le numéro de sa version, on ne
## risque plus d'ouvrir un vieux RealmsVersus.apk resté dans les téléchargements
func url_page_android() -> String:
	return SITE + "/?v=" + version_distante.uri_encode() + "#telecharger"


## 🔄 Une adresse de version.json, complète ou relative au site ; "" si vide
func _url(brute: String) -> String:
	if brute == "":
		return ""
	return brute if brute.begins_with("http") else SITE + "/" + brute.trim_prefix("/")


## ⏯️ Où va le zip de la version en cours de téléchargement (à moitié reçu ou entier)
func chemin_zip() -> String:
	if pck_brut():
		return "user://%s%s_brut.pck" % [DEBUT_ZIP, version_distante.validate_filename()]
	return "user://%s%s_%s.zip" % [DEBUT_ZIP, version_distante.validate_filename(), "pck" if url_zip.ends_with("-pck.zip") else "complet"]


## ⚡ Le téléchargement en cours est le fichier du jeu seul, sans zip
func pck_brut() -> bool:
	return url_zip.ends_with(".pck")


## ⏯️ Efface les morceaux des versions précédentes (et l'ancien « mise_a_jour.zip »)
static func nettoyer_morceaux(garder: String) -> void:
	for nom in DirAccess.get_files_at("user://"):
		if nom != garder and (nom.ends_with(".zip") or nom.ends_with(".pck")) and (nom.begins_with(DEBUT_ZIP) or nom == "mise_a_jour.zip"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + nom))


static func taille_fichier(chemin: String) -> int:
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	return fichier.get_length() if fichier != null else 0


## 📊 Les Mo reçus avec le pourcentage : sur une connexion lente, « 0 % » semblait bloqué
func _montrer_avancement(recu: int, total := taille_zip) -> void:
	var mo := recu / 1048576.0
	if total > 0:
		etiquette.text = "Téléchargement de la version %s… %d %%  (%.1f sur %d Mo)" % [version_distante, mini(100, int(100.0 * recu / total)), mo, ceili(total / 1048576.0)]
	else:
		etiquette.text = "Téléchargement de la version %s… %.1f Mo" % [version_distante, mo]


## 📦 Empreinte SHA-256 de notre exe (dans un fil du WorkerThreadPool)
func _calculer_sha_exe() -> void:
	var exe := OS.get_executable_path()
	if FileAccess.file_exists(exe):
		sha_exe = FileAccess.get_sha256(exe)


## 🔄 « 1.10 » est plus récente que « 1.9 » : on compare nombre par nombre
static func plus_recente(distante: String, locale: String) -> bool:
	var a := distante.split(".")
	var b := locale.split(".")
	for i in maxi(a.size(), b.size()):
		var x := int(a[i]) if i < a.size() else 0
		var y := int(b[i]) if i < b.size() else 0
		if x != y:
			return x > y
	return false


## 🔄 Télécharge la nouvelle version en silence (rien à l'écran), pendant qu'on joue
func _telecharger() -> void:
	if en_telechargement or Partie.maj_prete != "":
		return
	if http == null or OS.has_feature("editor"):
		# 🧪 (tests, éditeur : on ne télécharge rien, on dit juste ce qu'on ferait)
		etiquette.text = "Nouvelle version %s disponible (tu as la %s) : elle se téléchargerait en silence" % [version_distante, Partie.reseau.VERSION_JEU]
		souhaite_visible = true
		visible = true
		return
	# 🔄 Déjà téléchargée et décompressée lors d'un lancement précédent : rien à refaire
	var dossier := ProjectSettings.globalize_path(DOSSIER_MAJ)
	var deja := dossier.path_join(FICHIER_VERSION_PRETE)
	if FileAccess.file_exists(deja) and FileAccess.get_file_as_string(deja).strip_edges() == version_distante and dossier_jeu(dossier) != "":
		_prete(dossier_jeu(dossier))
		return
	nettoyer_morceaux(chemin_zip().get_file())
	var recu := taille_fichier(chemin_zip())
	if taille_zip > 0 and recu == taille_zip:
		_preparer() # ⏯️ (tout était arrivé, le jeu s'est fermé juste avant la décompression)
		return
	if taille_zip > 0 and recu > taille_zip:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin_zip()))
	en_telechargement = true
	_montrer_avancement(recu)
	etiquette.add_theme_color_override("font_color", ACCENT) # (rouge après un échec)
	bouton.visible = false
	bouton_plus_tard.visible = false
	souhaite_visible = true
	if via_curl:
		_curl(url_zip, chemin_zip(), _sur_zip_curl, 900, true)
		return
	http.request_completed.disconnect(_sur_derniere_version)
	http.request_completed.connect(_sur_zip_recu)
	http.timeout = 0.0
	http.download_file = ProjectSettings.globalize_path(chemin_zip())
	var erreur := http.request(url_zip, ["User-Agent: RealmsVersus"])
	if erreur != OK:
		_echec("Impossible de lancer le téléchargement (%d)" % erreur)


func _process(delta: float) -> void:
	if souhaite_visible:
		visible = _au_menu() # 🔄 (jamais par-dessus un combat : il vit sous Partie, pas dans le menu)
	if version_en_attente != "" and tache_sha >= 0 and WorkerThreadPool.is_task_completed(tache_sha):
		WorkerThreadPool.wait_for_task_completion(tache_sha)
		tache_sha = -1
		_traiter_version(version_en_attente)
	if http != null and pid_curl <= 0 and not en_telechargement and Partie.maj_prete == "":
		attente -= delta
		if attente <= 0.0:
			_reverifier()
	if pid_curl > 0:
		tic += delta
		if not OS.is_process_running(pid_curl):
			code_curl = OS.get_process_exit_code(pid_curl)
			pid_curl = -1
			suite_curl.call(code_curl == 0)
		elif en_telechargement and tic > 0.5:
			tic = 0.0
			_montrer_avancement(taille_fichier(fichier_curl))
	elif en_telechargement and not android and http != null and http.get_body_size() > 0:
		_montrer_avancement(http.get_downloaded_bytes(), http.get_body_size())


func _sur_zip_recu(resultat: int, code: int, _entetes: PackedStringArray, _corps: PackedByteArray) -> void:
	if resultat != HTTPRequest.RESULT_SUCCESS and not via_curl:
		via_curl = true # 🛡️ même repli que pour version.json
		_curl(url_zip, chemin_zip(), _sur_zip_curl)
		return
	en_telechargement = false
	if resultat != HTTPRequest.RESULT_SUCCESS or code != 200:
		_echec("Téléchargement raté (%s)." % ("code %d" % code if code > 0 else "réseau"))
		return
	_preparer()


func _sur_zip_curl(ok: bool) -> void:
	en_telechargement = false
	if not ok:
		if code_curl == 33:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin_zip())) # (reprise refusée : on repartira de zéro)
		_echec("Téléchargement interrompu : il reprendra tout seul dans un instant.")
		return
	_preparer()


## 🛡️ Lance curl.exe (celui de Windows) pour écrire l'adresse dans le fichier ; « suite » est
## appelée à la fin avec true si tout s'est bien passé. Rien ne bloque : on surveille dans _process.
## ⏯️ « reprendre » : garde le morceau déjà présent et ne demande que la suite.
func _curl(url: String, fichier: String, suite: Callable, max_temps := 900, reprendre := false) -> void:
	if pid_curl > 0:
		return
	fichier_curl = ProjectSettings.globalize_path(fichier)
	if not reprendre and FileAccess.file_exists(fichier_curl):
		DirAccess.remove_absolute(fichier_curl) # (un vieux reste ne doit pas passer pour la réponse)
	suite_curl = suite
	tic = 0.0
	var exe := OS.get_environment("SystemRoot").path_join("System32/curl.exe")
	if not FileAccess.file_exists(exe):
		exe = "curl.exe"
	var options := PackedStringArray(["-sSL", "--fail", "--max-time", str(max_temps), "-A", "RealmsVersus", "-H", "Cache-Control: no-cache"])
	if reprendre:
		options.append_array(["-C", "-"])
	options.append_array(["-o", fichier_curl, url])
	pid_curl = OS.create_process(exe, options)
	if pid_curl <= 0:
		pid_curl = -1
		suite.call(false)


## 🔄 Décompresse le zip reçu ; la version est alors prête à être installée à la fermeture
func _preparer() -> void:
	var dossier := ProjectSettings.globalize_path(DOSSIER_MAJ)
	var zip := ProjectSettings.globalize_path(chemin_zip())
	# 🔎 Un zip repris en plusieurs fois (ou coupé) ne s'installe que s'il est exactement celui du site
	if sha_zip != "" and FileAccess.get_sha256(zip) != sha_zip:
		DirAccess.remove_absolute(zip)
		_echec("Téléchargement abîmé : il recommencera tout seul dans un instant.")
		return
	if pck_brut():
		# ⚡ Pas de zip : le fichier reçu est rangé tel quel dans le dossier de la mise à jour
		if DirAccess.dir_exists_absolute(dossier):
			OS.move_to_trash(dossier)
		DirAccess.make_dir_recursive_absolute(dossier)
		if DirAccess.rename_absolute(zip, dossier.path_join(NOM_PCK)) != OK:
			_echec("Impossible de ranger la mise à jour")
			return
	elif not extraire(zip, dossier):
		DirAccess.remove_absolute(zip)
		_echec("Le zip de la mise à jour est illisible")
		return
	var source := dossier_jeu(dossier)
	if source == "":
		_echec("Pas de jeu dans ce zip")
		return
	if FileAccess.file_exists(zip):
		DirAccess.remove_absolute(zip) # (le zip ne sert plus)
	var marque := FileAccess.open(dossier.path_join(FICHIER_VERSION_PRETE), FileAccess.WRITE)
	if marque != null:
		marque.store_string(version_distante)
		marque.close()
	_prete(source)


## 🔄 La nouvelle version est prête : Partie l'installera à la fermeture ; le petit panneau le dit
func _prete(source: String) -> void:
	echecs = 0
	Partie.maj_prete = source
	Partie.maj_version = version_distante
	etiquette.text = "Version %s téléchargée : elle s'installera toute seule quand tu fermeras le jeu." % version_distante
	etiquette.remove_theme_color_override("font_color")
	etiquette.add_theme_color_override("font_color", VERT)
	bouton.disabled = false
	bouton_plus_tard.disabled = false
	bouton.visible = true
	bouton_plus_tard.visible = true
	souhaite_visible = true
	visible = _au_menu()


## 🔄 Le panneau n'a sa place que sur le menu principal (le jeu continue de télécharger ailleurs)
func _au_menu() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == "res://scenes/menu_principal.tscn"


## 🔄 « Installer maintenant » : on ferme le jeu, le script copie les fichiers et le relance
func _installer_maintenant() -> void:
	if android:
		if apk_pret:
			_installer_apk()
		else:
			_telecharger_apk()
		return
	if Partie.maj_prete == "":
		return
	bouton.disabled = true
	bouton_plus_tard.disabled = true
	etiquette.text = "Installation…"
	_installer_et_relancer(Partie.maj_prete)


## 🔄 Décompresse le zip dans le dossier donné (vidé avant). Renvoie false si le zip est illisible.
static func extraire(zip: String, dossier: String) -> bool:
	var lecteur := ZIPReader.new()
	if lecteur.open(zip) != OK:
		return false
	if DirAccess.dir_exists_absolute(dossier):
		OS.move_to_trash(dossier)
	DirAccess.make_dir_recursive_absolute(dossier)
	for nom in lecteur.get_files():
		if nom.ends_with("/"):
			continue
		var cible := dossier.path_join(nom)
		DirAccess.make_dir_recursive_absolute(cible.get_base_dir())
		var fichier := FileAccess.open(cible, FileAccess.WRITE)
		if fichier == null:
			lecteur.close()
			return false
		fichier.store_buffer(lecteur.read_file(nom))
		fichier.close()
	lecteur.close()
	return true


## 🔄 Le dossier (dans l'arborescence décompressée) qui contient le jeu : son exe, ou seulement
## son fichier .pck (mise à jour légère, l'exe installé n'ayant pas changé) ; "" sinon
static func dossier_jeu(dossier: String) -> String:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return ""
	for fichier in acces.get_files():
		if fichier.to_lower().ends_with(".exe") or fichier == NOM_PCK:
			return dossier
	for sous in acces.get_directories():
		var trouve := dossier_jeu(dossier.path_join(sous))
		if trouve != "":
			return trouve
	return ""


## 🔄 Un petit script attend que le jeu se ferme, copie les nouveaux fichiers par-dessus, relance
func _installer_et_relancer(source: String) -> void:
	if lancer_script(source, true) <= 0:
		_echec("Impossible de lancer l'installation")
		return
	Partie.maj_prete = "" # (Partie ne doit pas relancer l'installation en se fermant)
	Partie.enregistrer_choix() # 💾 (les réglages sont écrits avant de fermer)
	get_tree().quit()


## 🔄 À la fermeture du jeu (appelé par Partie) : le script copie les nouveaux fichiers, sans relancer
static func installer_a_la_fermeture(source: String) -> void:
	if OS.has_feature("editor") or not OS.has_feature("windows") or source == "":
		return
	lancer_script(source, false)


## 🔄 Écrit et lance le script .bat : il attend 2 s que le jeu soit fermé, copie le dossier source
## par-dessus celui de l'exe, et relance le jeu si demandé. Renvoie le pid (<= 0 : raté).
static func lancer_script(source: String, relancer: bool) -> int:
	var exe := OS.get_executable_path()
	var destination := exe.get_base_dir()
	var script_path := ProjectSettings.globalize_path("user://mise_a_jour.bat")
	var contenu := "@echo off\r\n"
	contenu += "timeout /t 2 /nobreak >nul\r\n"
	contenu += "xcopy /E /Y /I /Q \"%s\" \"%s\"\r\n" % [source.replace("/", "\\"), destination.replace("/", "\\")]
	if relancer:
		contenu += "start \"\" \"%s\"\r\n" % exe.replace("/", "\\")
	var fichier := FileAccess.open(script_path, FileAccess.WRITE)
	if fichier == null:
		return -1
	fichier.store_string(contenu)
	fichier.close()
	return OS.create_process("cmd.exe", ["/C", script_path.replace("/", "\\")])


## 🔄 Un raté reste discret : une ligne dans la console, et le panneau (s'il est visible) le dit
func _echec(texte: String) -> void:
	en_telechargement = false
	attente = minf(DELAI_REESSAI * pow(2.0, echecs), DELAI_VERIFICATION) # 🔁
	echecs = mini(echecs + 1, 10)
	print("🔄 Mise à jour : " + texte)
	etiquette.text = texte
	etiquette.add_theme_color_override("font_color", ROUGE)
	bouton.visible = false # (rien à installer)
	bouton_plus_tard.visible = true
	bouton.disabled = false
	bouton_plus_tard.disabled = false
	souhaite_visible = true
	visible = _au_menu()
