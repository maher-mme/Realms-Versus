@tool
extends EditorScript
## 📣 Lit les messages « Signaler un problème » envoyés par les joueurs, dans Godot :
## ouvre ce fichier dans l'éditeur de script, puis Fichier → Exécuter (Ctrl+Maj+X). Les messages
## s'affichent dans le panneau « Sortie » en bas, du plus récent au plus ancien.
## Sans Godot : python outils/admin/lire_signalements.py (même lecture, dans une console).
## Il faut la clé secrète de la base (une seule fois) : console Firebase → ⚙️ Paramètres du projet →
## Comptes de service → Secrets de base de données → Afficher, à coller dans le fichier FICHIER_SECRET
## (hors du projet : il ne doit jamais aller sur GitHub).

const FICHIER_SECRET := "C:/Users/Essaf/AppData/Local/CuberraPublication/firebase-secret-realms-versus.txt"
const URL_FIREBASE := "https://realms-versus-default-rtdb.europe-west1.firebasedatabase.app"
const COMBIEN := 50 ## les derniers messages affichés
const EFFACER_APRES_LECTURE := false ## true : les messages lus sont supprimés de la base


func _run() -> void:
	var secret := _secret()
	if secret == "":
		return
	var http := HTTPRequest.new()
	EditorInterface.get_base_control().add_child(http)
	# 📣 Tout le nœud, trié ici (un tri côté serveur demanderait un index « date » dans les règles)
	var url := URL_FIREBASE + "/signalements.json?auth=%s" % secret
	if http.request(url) != OK:
		print("📣 Impossible de lancer la requête")
		http.queue_free()
		return
	var reponse: Array = await http.request_completed
	var corps: PackedByteArray = reponse[3]
	var code: int = reponse[1]
	if int(reponse[0]) != HTTPRequest.RESULT_SUCCESS or code != 200:
		print("📣 Lecture ratée (%s) : %s" % ["code %d" % code if code > 0 else "réseau", corps.get_string_from_utf8().left(200)])
		http.queue_free()
		return
	var d: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if not (d is Dictionary) or d.is_empty():
		print("📣 Aucun problème signalé pour l'instant.")
		http.queue_free()
		return
	# 📣 Du plus récent au plus ancien
	var ids: Array = d.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(d[a].get("date", 0.0)) > float(d[b].get("date", 0.0)))
	ids = ids.slice(0, COMBIEN)
	print("📣 %d problème(s) signalé(s) (les %d derniers au plus) :" % [ids.size(), COMBIEN])
	for id in ids:
		var m: Dictionary = d[id]
		var date := Time.get_datetime_dict_from_unix_time(int(float(m.get("date", 0.0)) / 1000.0))
		print("—————————————————————————————")
		print("🕒 %02d/%02d/%04d %02d:%02d  ·  version %s  ·  %s  ·  joueur %s" % [date["day"], date["month"], date["year"], date["hour"], date["minute"], m.get("version", "?"), m.get("plateforme", "?"), String(m.get("code", "")) if String(m.get("code", "")) != "" else "anonyme"])
		print(String(m.get("texte", "")))
	print("—————————————————————————————")
	if EFFACER_APRES_LECTURE:
		for id in ids:
			http.request(URL_FIREBASE + "/signalements/%s.json?auth=%s" % [id, secret], [], HTTPClient.METHOD_DELETE)
			await http.request_completed
		print("🧹 %d message(s) effacé(s)" % ids.size())
	http.queue_free()


func _secret() -> String:
	if not FileAccess.file_exists(FICHIER_SECRET):
		print("📣 Pas de clé : colle le secret de la base Firebase dans %s (console Firebase → Paramètres du projet → Comptes de service → Secrets de base de données)" % FICHIER_SECRET)
		return ""
	var f := FileAccess.open(FICHIER_SECRET, FileAccess.READ)
	var s := f.get_as_text().strip_edges()
	f.close()
	if s == "":
		print("📣 Le fichier %s est vide" % FICHIER_SECRET)
	return s
