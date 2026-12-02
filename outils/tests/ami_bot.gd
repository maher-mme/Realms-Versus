extends SceneTree
## 🤖 « Ami-robot » pour essayer le jeu en ligne tout seul : cette instance du jeu rejoint un hôte
## (toi, qui as cliqué sur Héberger), prend un combattant au hasard, se dit prête, et pendant le
## match c'est l'IA de l'hôte qui la joue (voir Reseau.lier_combat). Elle affiche le match de son
## côté, se remet prête après chaque relance, et se ferme quand l'hôte quitte.
##   Godot_console.exe --path . --resolution 960x540 --script res://outils/tests/ami_bot.gd -- [adresse] [niveau 0-4]

var reseau: Node
var partie: Node
var niveau := 2
var tick := 0
var attente_pret := -1 ## tics avant de se remettre prêt après un match


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var args := OS.get_cmdline_user_args()
		var adresse := String(args[0]) if args.size() > 0 else "127.0.0.1"
		if args.size() > 1:
			niveau = clampi(int(args[1]), 0, 4)
		var vide := Node.new()
		root.add_child(vide)
		current_scene = vide
		partie = root.get_node("Partie")
		partie.sauvegarde_active = false # 🧪 rien n'est écrit dans tes réglages
		partie.tutoriel_fait = true
		partie.effets_coups = true
		reseau = partie.reseau
		reseau.connecte.connect(_sur_connecte)
		reseau.deconnecte.connect(func(raison: String) -> void:
			print("Ami-robot : liaison coupée (%s)" % raison)
			quit()
		)
		reseau.salon_change.connect(_sur_salon)
		var erreur: String = reseau.rejoindre(adresse)
		if erreur != "":
			print("Ami-robot : ", erreur)
			quit()
			return true
		print("Ami-robot : connexion à %s…" % adresse)
		return false
	if attente_pret > 0:
		attente_pret -= 1
		if attente_pret == 0 and reseau.actif and not reseau.en_match:
			_choisir_et_se_preparer()
	return false


func _sur_connecte() -> void:
	print("Ami-robot : connecté ! Je choisis un combattant.")
	reseau.choisir("bot", true)
	reseau.choisir("niveau", niveau)
	_choisir_et_se_preparer()


## 🤖 Un combattant au hasard parmi tous (même ceux que tu n'as pas encore achetés : ça donne un aperçu)
func _choisir_et_se_preparer() -> void:
	var ids: Array = partie.personnages_disponibles()
	if ids.is_empty():
		return
	reseau.choisir("perso", ids[randi() % ids.size()])
	reseau.choisir("pret", true)
	print("Ami-robot : prêt avec %s." % reseau.salon["invite"]["perso"])


func _sur_salon() -> void:
	# 🔁 Après un match, l'hôte relance : les « prêt » retombent, je me remets prêt dans deux secondes
	if reseau.actif and not reseau.en_match and not reseau.salon["invite"]["pret"] and attente_pret < 0:
		attente_pret = 120
	elif reseau.en_match:
		attente_pret = -1
