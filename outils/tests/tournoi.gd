extends SceneTree
## 🏆 Tournoi de bots : chaque combattant affronte chacun des autres deux fois (une fois de
## chaque côté), en bots Expert, 2 vies, objets normaux. Résultats à l'écran et dans
## user://tournoi.json. À lancer ainsi, depuis le dossier du projet, pour aller bien plus vite
## que le temps réel :
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://outils/tests/tournoi.gd
## (Les scripts du jeu ne sont chargés qu'une fois les autoloads en place : pas de preload ici.)

const TICKS_MAX := 9000 # 150 s de jeu : au-delà, match nul

var pret := false
var ids: Array = []
var paires: Array = [] ## [a, b] : a côté joueur 1, b côté bot
var numero := -1
var tick := 0
var scene: Node = null
var hud: Node = null
var victoires := {}
var matchs := {}
var nuls := 0
var matrice := {} ## "a>b" → victoires de a contre b
var temps_total := 0


func _preparer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.mode_jeu = 0
	partie.vies = 2
	partie.frequence_objets = 2
	partie.effets_coups = false
	partie.niveaux_bots[0] = 4
	partie.terrain = "terrain_de_base"
	ids = partie.personnages_disponibles()
	for i in ids.size():
		victoires[ids[i]] = 0
		matchs[ids[i]] = 0
		for j in range(i + 1, ids.size()):
			paires.append([ids[i], ids[j]])
			paires.append([ids[j], ids[i]])
	print("Tournoi : %d combattants, %d matchs" % [ids.size(), paires.size()])
	_suivant()


func _suivant() -> void:
	numero += 1
	if numero >= paires.size():
		_bilan()
		quit()
		return
	var partie: Node = root.get_node("Partie")
	paused = false
	Engine.time_scale = 1.0
	if scene != null:
		root.remove_child(scene)
		scene.free()
	partie.joueur1 = paires[numero][0]
	partie.pnjs.assign([paires[numero][1]])
	partie.choix_bots.assign([paires[numero][1], "?", "?"])
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	hud = scene.get_node("HUD")
	# 🤖 Le joueur 1 devient un bot Expert lui aussi
	var j1: Node = scene.get_node("Monde2D/Joueur1")
	j1.ia = true
	j1.niveau_ia = 4
	var cerveau: Node = load("res://scripts/combat/ia_simple.gd").new()
	cerveau.name = "IA"
	j1.cerveau = cerveau
	j1.add_child(cerveau)
	tick = 0


func _physics_process(_delta: float) -> bool:
	if not pret:
		pret = true
		_preparer()
		return false
	if scene == null:
		return false
	tick += 1
	var fini: bool = hud.fini or tick >= TICKS_MAX
	if not fini:
		return false
	var a: String = paires[numero][0]
	var b: String = paires[numero][1]
	var j1: Node = scene.get_node("Monde2D/Joueur1")
	var j2: Node = scene.get_node("Monde2D/Joueur2")
	matchs[a] += 1
	matchs[b] += 1
	temps_total += tick
	var gagnant := ""
	if hud.fini and j2.est_elimine and not j1.est_elimine:
		gagnant = a
	elif hud.fini and j1.est_elimine and not j2.est_elimine:
		gagnant = b
	if gagnant == "":
		nuls += 1
	else:
		victoires[gagnant] += 1
		var cle := "%s>%s" % [gagnant, b if gagnant == a else a]
		matrice[cle] = int(matrice.get(cle, 0)) + 1
	print("match %d/%d : %s contre %s -> %s (%d s)" % [numero + 1, paires.size(), a, b, gagnant if gagnant != "" else "nul", tick / 60])
	_suivant()
	return false


func _bilan() -> void:
	var classement: Array = ids.duplicate()
	classement.sort_custom(func(x: String, y: String) -> bool: return float(victoires[x]) / maxf(matchs[x], 1.0) > float(victoires[y]) / maxf(matchs[y], 1.0))
	print("\n=== Classement (victoires / matchs) ===")
	for id in classement:
		print("%-14s %2d / %2d  (%3.0f %%)" % [id, victoires[id], matchs[id], 100.0 * victoires[id] / maxf(matchs[id], 1.0)])
	print("matchs nuls : %d, duree moyenne : %d s" % [nuls, temps_total / maxi(paires.size(), 1) / 60])
	var resultat := {"classement": classement, "victoires": victoires, "matchs": matchs, "nuls": nuls, "matrice": matrice}
	var fichier := FileAccess.open("user://tournoi.json", FileAccess.WRITE)
	fichier.store_string(JSON.stringify(resultat, "\t"))
	fichier.close()
