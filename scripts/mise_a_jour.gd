extends PanelContainer
## 🔄 Mise à jour automatique de la version Windows : au lancement, on demande à GitHub la
## dernière Release ; si son étiquette (v1.01…) est plus récente que VERSION_JEU, un petit panneau
## propose « Mettre à jour ». On télécharge alors le zip de la Release dans user://, on le
## décompresse, puis un petit script .bat attend que le jeu se ferme, copie les nouveaux fichiers
## par-dessus les anciens et relance le jeu. Rien ne se passe dans l'éditeur ni dans le navigateur.

const DEPOT := "maher-mme/jeu_combat"
const URL_DERNIERE := "https://api.github.com/repos/%s/releases/latest" % DEPOT
const ACCENT := Color("f2c14e")
const VERT := Color(0.5, 1.0, 0.6)
const ROUGE := Color("ff6b5e")
const FICHIER_ZIP := "user://mise_a_jour.zip"
const DOSSIER_MAJ := "user://mise_a_jour"

var version_distante := ""
var url_zip := ""
var http: HTTPRequest
var etiquette: Label
var bouton: Button
var bouton_plus_tard: Button
var en_telechargement := false


func _ready() -> void:
	visible = false
	if not OS.has_feature("windows") or OS.has_feature("editor") or OS.has_feature("web"):
		return # 🔄 (seule la version Windows installée se met à jour)
	_construire()
	http = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(_sur_derniere_release)
	http.request(URL_DERNIERE, ["User-Agent: RealmsVersus", "Accept: application/vnd.github+json"])


func _construire() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.13, 0.92)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12.0)
	add_theme_stylebox_override("panel", style)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -400.0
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
	bouton.text = "Mettre à jour"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_mettre_a_jour)
	rangee.add_child(bouton)
	bouton_plus_tard = Button.new()
	bouton_plus_tard.text = "Plus tard"
	bouton_plus_tard.focus_mode = Control.FOCUS_NONE
	bouton_plus_tard.pressed.connect(hide)
	rangee.add_child(bouton_plus_tard)


func _sur_derniere_release(resultat: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	if resultat != HTTPRequest.RESULT_SUCCESS or code != 200:
		return # (pas de réseau, ou pas encore de Release : on ne dit rien)
	var json: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if not (json is Dictionary):
		return
	version_distante = String(json.get("tag_name", "")).trim_prefix("v").trim_prefix("V")
	for actif in json.get("assets", []):
		if actif is Dictionary and String(actif.get("name", "")).to_lower().ends_with(".zip"):
			url_zip = String(actif.get("browser_download_url", ""))
			break
	if url_zip == "" or not plus_recente(version_distante, Partie.reseau.VERSION_JEU):
		return
	etiquette.text = "Nouvelle version %s disponible (tu as la %s)" % [version_distante, Partie.reseau.VERSION_JEU]
	visible = true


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


func _mettre_a_jour() -> void:
	if en_telechargement:
		return
	en_telechargement = true
	bouton.disabled = true
	bouton_plus_tard.disabled = true
	etiquette.text = "Téléchargement de la version %s…" % version_distante
	http.request_completed.disconnect(_sur_derniere_release)
	http.request_completed.connect(_sur_zip_recu)
	http.timeout = 0.0
	http.download_file = ProjectSettings.globalize_path(FICHIER_ZIP)
	var erreur := http.request(url_zip, ["User-Agent: RealmsVersus"])
	if erreur != OK:
		_echec("Impossible de lancer le téléchargement (%d)" % erreur)


func _process(_delta: float) -> void:
	if en_telechargement and http != null and http.get_body_size() > 0:
		etiquette.text = "Téléchargement de la version %s… %d %%" % [version_distante, int(100.0 * http.get_downloaded_bytes() / http.get_body_size())]


func _sur_zip_recu(resultat: int, code: int, _entetes: PackedStringArray, _corps: PackedByteArray) -> void:
	en_telechargement = false
	if resultat != HTTPRequest.RESULT_SUCCESS or code != 200:
		_echec("Téléchargement raté (%s). Réessaie plus tard, ou prends le zip sur le site." % ("code %d" % code if code > 0 else "réseau"))
		return
	etiquette.text = "Installation…"
	var dossier := ProjectSettings.globalize_path(DOSSIER_MAJ)
	if not extraire(ProjectSettings.globalize_path(FICHIER_ZIP), dossier):
		_echec("Le zip de la mise à jour est illisible")
		return
	var source := dossier_exe(dossier)
	if source == "":
		_echec("Pas de jeu dans ce zip")
		return
	_installer_et_relancer(source)


## 🔄 Décompresse le zip dans le dossier donné (vidé avant). Renvoie false si le zip est illisible.
static func extraire(chemin_zip: String, dossier: String) -> bool:
	var lecteur := ZIPReader.new()
	if lecteur.open(chemin_zip) != OK:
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


## 🔄 Le dossier (dans l'arborescence décompressée) qui contient l'exe du jeu, ou ""
static func dossier_exe(dossier: String) -> String:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return ""
	for fichier in acces.get_files():
		if fichier.to_lower().ends_with(".exe"):
			return dossier
	for sous in acces.get_directories():
		var trouve := dossier_exe(dossier.path_join(sous))
		if trouve != "":
			return trouve
	return ""


## 🔄 Un petit script attend que le jeu se ferme, copie les nouveaux fichiers par-dessus, relance
func _installer_et_relancer(source: String) -> void:
	var exe := OS.get_executable_path()
	var destination := exe.get_base_dir()
	var script_path := ProjectSettings.globalize_path("user://mise_a_jour.bat")
	var contenu := "@echo off\r\n"
	contenu += "timeout /t 2 /nobreak >nul\r\n"
	contenu += "xcopy /E /Y /I /Q \"%s\" \"%s\"\r\n" % [source.replace("/", "\\"), destination.replace("/", "\\")]
	contenu += "start \"\" \"%s\"\r\n" % exe.replace("/", "\\")
	var fichier := FileAccess.open(script_path, FileAccess.WRITE)
	if fichier == null:
		_echec("Impossible d'écrire le script d'installation")
		return
	fichier.store_string(contenu)
	fichier.close()
	var pid := OS.create_process("cmd.exe", ["/C", script_path.replace("/", "\\")])
	if pid <= 0:
		_echec("Impossible de lancer l'installation")
		return
	Partie.enregistrer_choix() # 💾 (les réglages sont écrits avant de fermer)
	get_tree().quit()


func _echec(texte: String) -> void:
	en_telechargement = false
	etiquette.text = texte
	etiquette.add_theme_color_override("font_color", ROUGE)
	bouton.disabled = false
	bouton_plus_tard.disabled = false
