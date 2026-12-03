extends SceneTree
## 🧪 Mise à jour automatique : comparaison de versions, décompression d'un zip de mise à jour et
## repérage du dossier qui contient l'exe. (Le téléchargement réel et le script .bat ne sont pas
## joués ici.)
##   Godot_console.exe --headless --path . --script res://outils/tests/verif_mise_a_jour.gd

var SCRIPT: GDScript = null ## (chargé une fois le jeu prêt : le script parle à l'autoload Partie)
var rates := 0


func _initialize() -> void:
	call_deferred("_lancer")


func _lancer() -> void:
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
	var trouve: String = SCRIPT.dossier_exe(dossier)
	_verifier("le dossier de l'exe est « export » (%s)" % trouve, trouve.ends_with("export"))
	_verifier("un zip illisible est refusé", not SCRIPT.extraire(ProjectSettings.globalize_path("user://inexistant.zip"), dossier))
	# 🧹 Ménage
	OS.move_to_trash(dossier)
	DirAccess.remove_absolute(zip)
	print("Mise à jour : %d test(s) raté(s)" % rates)
	quit()


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
