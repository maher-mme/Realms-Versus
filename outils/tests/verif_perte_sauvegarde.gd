extends SceneTree
## 🧪 Perte de progression : une sauvegarde bloquée, coupée, vide ou illisible ne doit jamais être
## écrasée par celle d'un joueur tout neuf. Utilise ses propres fichiers (user://test_perte*.cfg).
##   Godot_console.exe --headless --audio-driver Dummy --path . --script res://outils/tests/verif_perte_sauvegarde.gd

const F := "user://test_perte.cfg"
const D := "user://test_perte_secours.cfg"
const A := "user://test_perte_abime.cfg"
const V := "user://test_perte_verrou.txt"
const CODE := "TESTTESTTESTTEST"
var partie: Node
var rates := 0


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	partie = root.get_node("Partie")
	partie.sauvegarde_active = false
	await create_timer(1.3).timeout # ☁️ (le départ de la sauvegarde en ligne est passé, sans rien envoyer)
	partie.sauvegarde_en_ligne.code = "" # ☁️ rien ne part en ligne pendant ce test
	partie.fichier_reglages = F
	partie.fichier_secours = D
	partie.fichier_abime = A
	_menage()

	# 🆕 Nouveau joueur
	var r := ConfigFile.new()
	_verifier("aucun fichier : nouveau joueur, l'écriture reste permise", not partie._lire_reglages(r) and not partie.lecture_ratee)

	# 💾 Enregistrer écrit le fichier et son double
	_progression(777)
	_sauver()
	_verifier("enregistrer écrit le fichier et son double", _pieces(F) == 777 and _pieces(D) == 777)

	# ✂️ Fichier vide, puis coupé en route : le double est repris
	_ecrire(F, "")
	r = ConfigFile.new()
	_verifier("fichier vide : le double est repris", partie._lire_reglages(r, 2) and int(r.get_value("progression", "pieces", 0)) == 777)
	_ecrire(F, "[tutoriel]\n\nfait=true\n\n[stats]\n\nvictoires=0\n")
	r = ConfigFile.new()
	_verifier("fichier coupé en route : le double, plus récent, est repris", partie._lire_reglages(r) and int(r.get_value("progression", "pieces", 0)) == 777)

	# 🗑️ Illisible et sans double : mis de côté, le code est sauvé
	DirAccess.remove_absolute(ProjectSettings.globalize_path(D))
	_ecrire(F, "[progression]\n\npieces=777\ncode_sauvegarde=\"%s\"\n[cassé\nx=" % CODE)
	r = ConfigFile.new()
	_verifier("fichier abîmé : le code de sauvegarde est retrouvé", partie._lire_reglages(r, 2) and String(r.get_value("progression", "code_sauvegarde", "")) == CODE)
	_verifier("fichier abîmé : il est gardé de côté", FileAccess.file_exists(A))

	# 🔒 Bloqué par un autre programme (un vrai verrou Windows), sans double
	if OS.get_name() == "Windows":
		_progression(777)
		_sauver()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(D))
		var chemin := ProjectSettings.globalize_path(F)
		var signal_verrou := ProjectSettings.globalize_path(V)
		# 🔒 (PowerShell peut mettre dix secondes à démarrer : il prévient quand le verrou est posé)
		var pid := OS.create_process("powershell.exe", ["-NoProfile", "-Command", "$h=[IO.File]::Open('%s','Open','Read','None'); [IO.File]::WriteAllText('%s','x'); Start-Sleep 60" % [chemin, signal_verrou]])
		var attente := 0.0
		while not FileAccess.file_exists(V) and attente < 60.0:
			await create_timer(0.2).timeout
			attente += 0.2
		_verifier("(le verrou est posé)", FileAccess.file_exists(V))
		r = ConfigFile.new()
		_verifier("fichier bloqué : la lecture échoue et le jeu le sait", not partie._lire_reglages(r, 3) and partie.lecture_ratee)
		_progression(0) # (ce que verrait un joueur tout neuf)
		partie.code_sauvegarde = ""
		_sauver()
		partie._reessayer_lecture()
		OS.kill(pid)
		attente = 0.0
		while partie.lecture_ratee and attente < 15.0:
			await create_timer(0.2).timeout
			attente += 0.2
		_verifier("fichier libéré : la vraie progression revient en jeu", partie.pieces == 777 and partie.code_sauvegarde == CODE)
		_verifier("et le fichier n'a pas été écrasé", _pieces(F) == 777)
	_menage()
	print("Perte de sauvegarde : %d test(s) raté(s)" % rates)
	quit(1 if rates > 0 else 0)


func _progression(n: int) -> void:
	partie.pieces = n
	partie.code_sauvegarde = CODE


func _sauver() -> void:
	partie.sauvegarde_active = true
	partie._sauver_reglages()
	partie.sauvegarde_active = false


func _pieces(chemin: String) -> int:
	var c := ConfigFile.new()
	return int(c.get_value("progression", "pieces", -1)) if c.load(chemin) == OK else -1


func _ecrire(chemin: String, texte: String) -> void:
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(texte)
	f.close()


func _menage() -> void:
	for chemin: String in [F, D, A, V]:
		if FileAccess.file_exists(chemin):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin))


func _verifier(texte: String, ok: bool) -> void:
	if not ok:
		rates += 1
	print(("OK   " if ok else "RATE ") + texte)
