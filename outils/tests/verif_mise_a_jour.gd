extends SceneTree
## 🧪 Mise à jour automatique : comparaison de versions, lecture de version.json, décompression d'un
## zip de mise à jour, repérage du dossier qui contient l'exe, et le repli par curl.exe (celui de
## Windows) qui va vraiment chercher version.json sur le site. (Le script .bat n'est pas joué ici.)
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_mise_a_jour.gd

var SCRIPT: GDScript = null ## (chargé une fois le jeu prêt : le script parle à l'autoload Partie)
var rates := 0
var panneau: PanelContainer
var fichier_curl := ""
var entier_sha := ""
var attente := 0.0


func _initialize() -> void:
	call_deferred("_lancer")


func _lancer() -> void:
	root.get_node("Partie").sauvegarde_active = false # 💾 (jamais la vraie sauvegarde du joueur)
	SCRIPT = load("res://scripts/mise_a_jour.gd")
	_verifier("1.01 est plus récente que 1.00", SCRIPT.plus_recente("1.01", "1.00"))
	_verifier("1.10 est plus récente que 1.9", SCRIPT.plus_recente("1.10", "1.9"))
	_verifier("2 est plus récente que 1.99", SCRIPT.plus_recente("2", "1.99"))
	_verifier("1.00 n'est pas plus récente qu'elle-même", not SCRIPT.plus_recente("1.00", "1.00"))
	_verifier("1.00 n'est pas plus récente que 1.01", not SCRIPT.plus_recente("1.00", "1.01"))
	# 📦 Un faux zip de mise à jour : un dossier « export » avec l'exe et le pck
	var zip := ProjectSettings.globalize_path("user://test_maj.zip")
	var ecrivain := ZIPPacker.new()
	_verifier("zip de test créé", ecrivain.open(zip) == OK)
	for nom in ["export/RealmsVersus.exe", "export/RealmsVersus.pck", "export/lisez-moi.txt"]:
		ecrivain.start_file(nom)
		ecrivain.write_file(("contenu de " + nom).to_utf8_buffer())
		ecrivain.close_file()
	ecrivain.close()
	var dossier := ProjectSettings.globalize_path("user://test_maj")
	_verifier("zip décompressé", SCRIPT.extraire(zip, dossier))
	_verifier("les trois fichiers sont là", FileAccess.file_exists(dossier.path_join("export/RealmsVersus.exe")) and FileAccess.file_exists(dossier.path_join("export/RealmsVersus.pck")) and FileAccess.file_exists(dossier.path_join("export/lisez-moi.txt")))
	var trouve: String = SCRIPT.dossier_jeu(dossier)
	_verifier("le dossier de l'exe est « export » (%s)" % trouve, trouve.ends_with("export"))
	_verifier("un zip illisible est refusé", not SCRIPT.extraire(ProjectSettings.globalize_path("user://inexistant.zip"), dossier))
	# 📦 Un zip léger : le pck seul (l'exe installé n'a pas changé)
	var zip_pck := ProjectSettings.globalize_path("user://test_maj_pck.zip")
	ecrivain = ZIPPacker.new()
	ecrivain.open(zip_pck)
	ecrivain.start_file("RealmsVersus.pck")
	ecrivain.write_file("pck".to_utf8_buffer())
	ecrivain.close_file()
	ecrivain.close()
	var dossier_pck := ProjectSettings.globalize_path("user://test_maj_pck")
	_verifier("zip pck décompressé", SCRIPT.extraire(zip_pck, dossier_pck))
	_verifier("un dossier au pck seul vaut un dossier de jeu", SCRIPT.dossier_jeu(dossier_pck) == dossier_pck)
	_verifier("un dossier sans exe ni pck ne vaut rien", SCRIPT.dossier_jeu(dossier.path_join("inexistant")) == "")
	# 🧹 Ménage
	OS.move_to_trash(dossier)
	OS.move_to_trash(dossier_pck)
	DirAccess.remove_absolute(zip)
	DirAccess.remove_absolute(zip_pck)
	# 📄 Lecture de version.json (sans réseau : on donne le texte)
	panneau = SCRIPT.new()
	root.add_child(panneau)
	panneau._construire()
	var locale: String = root.get_node("Partie").reseau.VERSION_JEU
	panneau._traiter_version('{"version": "0.50", "windows": "telechargements/RealmsVersus-Windows.zip"}')
	_verifier("une version plus vieille (0.50) ne montre rien", not panneau.visible)
	panneau._traiter_version('{"version": "99.0", "windows": "telechargements/RealmsVersus-Windows.zip"}')
	_verifier("une version plus récente (99.0) montre le panneau", panneau.visible)
	_verifier("l'adresse du zip est complétée avec le site", panneau.url_zip == SCRIPT.SITE + "/telechargements/RealmsVersus-Windows.zip")
	_verifier("le texte cite les deux versions", panneau.etiquette.text.contains("99.0") and panneau.etiquette.text.contains(locale))
	panneau._traiter_version("pas du json")
	_verifier("un version.json illisible ne casse rien", panneau.url_zip.ends_with(".zip"))
	# 📦 Même exe que le site : le zip léger (pck seul) est choisi, sinon le zip complet
	panneau.sha_exe = "abc123"
	panneau._traiter_version('{"version": "99.0", "windows": "t/RealmsVersus-Windows.zip", "pck": "t/RealmsVersus-pck.zip", "exe_sha256": "abc123", "taille_pck": 42}')
	_verifier("même exe : le zip du pck seul est choisi (%s)" % panneau.url_zip, panneau.url_zip.ends_with("RealmsVersus-pck.zip") and panneau.taille_zip == 42)
	panneau._traiter_version('{"version": "99.0", "windows": "t/RealmsVersus-Windows.zip", "pck": "t/RealmsVersus-pck.zip", "exe_sha256": "autre", "taille_windows": 77}')
	_verifier("exe différent : le zip complet est choisi (%s)" % panneau.url_zip, panneau.url_zip.ends_with("RealmsVersus-Windows.zip") and panneau.taille_zip == 77)
	# ⏯️ Un morceau par version et par sorte de zip ; ceux des autres versions sont effacés
	_verifier("le morceau porte la version et la sorte (%s)" % panneau.chemin_zip(), panneau.chemin_zip() == "user://mise_a_jour_99.0_complet.zip")
	for nom: String in ["mise_a_jour_98.0_pck.zip", "mise_a_jour_99.0_complet.zip"]:
		var f := FileAccess.open("user://" + nom, FileAccess.WRITE)
		f.store_string("x")
		f.close()
	SCRIPT.nettoyer_morceaux("mise_a_jour_99.0_complet.zip")
	_verifier("le vieux morceau est effacé, le bon gardé", not FileAccess.file_exists("user://mise_a_jour_98.0_pck.zip") and FileAccess.file_exists("user://mise_a_jour_99.0_complet.zip"))
	# 🔎 Un zip qui n'a pas la bonne empreinte n'est jamais installé
	panneau.sha_zip = "0000"
	panneau._preparer()
	_verifier("un zip abîmé est refusé et effacé", not FileAccess.file_exists("user://mise_a_jour_99.0_complet.zip") and root.get_node("Partie").maj_prete == "")
	# 📱 Android : le panneau prévient, ne télécharge rien, et « Plus tard » est respecté
	var tel: PanelContainer = SCRIPT.new()
	root.add_child(tel)
	tel._construire()
	tel.android = true
	tel._traiter_version('{"version": "%s", "android": "t/RealmsVersus.apk"}' % locale)
	_verifier("Android : rien à dire quand on a la dernière version", not tel.souhaite_visible)
	tel._traiter_version('{"version": "99.0", "android": "t/RealmsVersus.apk"}')
	_verifier("Android : une version plus récente est annoncée", tel.souhaite_visible and tel.etiquette.text.contains("99.0") and tel.etiquette.text.contains(locale))
	_verifier("Android : rien n'est téléchargé", not tel.en_telechargement and tel.url_zip == "" and tel.pid_curl <= 0)
	_verifier("Android : le bouton mène à la page du site (%s)" % tel.url_page_android(), tel.url_page_android() == SCRIPT.SITE + "/?v=99.0#telecharger")
	tel.bouton_plus_tard.pressed.emit()
	tel._traiter_version('{"version": "99.0", "android": "t/RealmsVersus.apk"}')
	_verifier("Android : « Plus tard » ne redemande pas pour la même version", not tel.souhaite_visible)
	tel._traiter_version('{"version": "99.1", "android": "t/RealmsVersus.apk"}')
	_verifier("Android : la version suivante est annoncée", tel.souhaite_visible)
	tel.free()
	# 🛡️ Repli curl.exe : va chercher le vrai version.json du site (marche même derrière Avast)
	fichier_curl = ProjectSettings.globalize_path("user://test_version_curl.json")
	panneau._curl(SCRIPT.URL_DERNIERE, fichier_curl, _sur_curl)
	_verifier("curl.exe est lancé (pid > 0)", panneau.pid_curl > 0)


func _process(delta: float) -> bool:
	attente += delta
	if panneau != null and panneau.pid_curl > 0 and attente > 30.0:
		_verifier("curl a répondu en moins de 30 s", false)
		OS.kill(panneau.pid_curl)
		panneau.pid_curl = -1
		_terminer()
	return false


func _sur_curl(ok: bool) -> void:
	_verifier("curl a réussi", ok)
	var texte := FileAccess.get_file_as_string(fichier_curl)
	var json: Variant = JSON.parse_string(texte)
	_verifier("version.json reçu par curl est du json avec « version »", json is Dictionary and json.has("version"))
	if json is Dictionary:
		print("     (version en ligne : %s)" % json.get("version", "?"))
	DirAccess.remove_absolute(fichier_curl)
	# ⏯️ Reprise : le début du fichier est déjà là, curl ne va chercher que la suite
	var entier := FileAccess.get_file_as_bytes("res://docs/images/icone.svg")
	entier_sha = FileAccess.get_sha256("res://docs/images/icone.svg")
	fichier_curl = ProjectSettings.globalize_path("user://test_reprise.bin")
	var f := FileAccess.open(fichier_curl, FileAccess.WRITE)
	f.store_buffer(entier.slice(0, entier.size() / 2))
	f.close()
	attente = 0.0
	panneau._curl(SCRIPT.SITE + "/images/icone.svg", fichier_curl, _sur_reprise, 25, true)


func _sur_reprise(ok: bool) -> void:
	_verifier("la reprise à la moitié redonne le fichier entier (curl %d)" % panneau.code_curl, ok and FileAccess.get_sha256(fichier_curl) == entier_sha)
	DirAccess.remove_absolute(fichier_curl)
	_terminer()


func _terminer() -> void:
	print("Mise à jour : %d test(s) raté(s)" % rates)
	quit()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
