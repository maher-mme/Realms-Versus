extends SceneTree
## 🧪 Modes : mort subite à égalité en mode temps (et match nul si elle est désactivée),
## entraînement (mannequin, vies sans fin, pas de fin), sensations de coup (et leur réglage)

var tick := 0
var phase := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var hud: Node = null
var rates := 0
var x_mannequin := 0.0
var etiquettes := 0


func _charger(mode: int) -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = mode
	partie.duree_match = 0
	partie.joueur1 = "astra"
	partie.pnjs.assign(["petit_cube"])
	partie.terrain = "terrain_de_base"
	paused = false
	if scene != null:
		root.remove_child(scene)
		scene.free()
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	pnj = scene.get_node("Monde2D/Joueur2")
	hud = scene.get_node("HUD")
	tick = 0


func _trouver_texte(noeud: Node, texte: String) -> bool:
	if noeud is Label and String(noeud.text).contains(texte):
		return true
	for enfant in noeud.get_children():
		if _trouver_texte(enfant, texte):
			return true
	return false


func _compter_etiquettes(noeud: Node) -> int:
	var n := 0
	for enfant in noeud.get_children():
		if enfant is Label:
			n += 1
	return n


func _physics_process(_delta: float) -> bool:
	tick += 1
	var partie: Node = root.get_node("Partie")
	match phase:
		0:
			partie.mort_subite = true
			partie.effets_coups = false
			_charger(1)
			pnj.cerveau.queue_free()
			pnj.cerveau = null
			pnj.mannequin = true
			phase = 1
		1:
			if tick == 5:
				hud.chrono_actif = true
				hud.temps_restant = 0.05
			if tick == 25:
				_verifier("mode temps, égalité : mort subite, le match continue (vies %d et %d)" % [j1.vies, pnj.vies], hud.prolongation and not hud.fini and j1.vies == 1 and pnj.vies == 1)
				_verifier("l'annonce « Mort subite » est affichée", _trouver_texte(hud, "Mort subite"))
				j1.position = Vector2(6000.0, 0.0) # 🧪 hors de la zone : KO
			if tick == 35:
				_verifier("premier KO : le match se termine", hud.fini and j1.est_elimine and not pnj.est_elimine)
				phase = 2
		2:
			partie.mort_subite = false
			_charger(1)
			pnj.cerveau.queue_free()
			pnj.cerveau = null
			pnj.mannequin = true
			phase = 3
		3:
			if tick == 5:
				hud.chrono_actif = true
				hud.temps_restant = 0.05
			if tick == 25:
				_verifier("mort subite désactivée : match nul tout de suite", hud.fini and not hud.prolongation)
				phase = 4
		4:
			partie.mort_subite = true
			partie.effets_coups = true
			_charger(2)
			phase = 5
		5:
			if tick == 2:
				_verifier("entraînement : le bot est un mannequin sans IA", pnj.mannequin and not pnj.ia and pnj.cerveau == null)
				_verifier("vies sans fin (%d, %d), cristaux à volonté (%d)" % [j1.vies, pnj.vies, scene.cristaux_restants], j1.vies == 99 and pnj.vies == 99 and scene.cristaux_restants == 99)
				_verifier("pas de chrono, le rappel « Entraînement » et la mention « Mannequin »", hud.chrono == null and _trouver_texte(hud, "Entraînement") and _trouver_texte(hud, "Mannequin"))
			if tick == 60:
				x_mannequin = pnj.position.x
			if tick == 150:
				_verifier("le mannequin ne bouge pas (%.1f → %.1f)" % [x_mannequin, pnj.position.x], absf(pnj.position.x - x_mannequin) < 1.0 and pnj.is_on_floor())
				# 💥 Sensations de coup
				etiquettes = _compter_etiquettes(scene.get_node("Monde2D"))
				pnj.subir_coup(15.0, 1, 30.0, 1.0, j1)
				var camera: Node = scene.get_node("Monde2D/Camera2D")
				_verifier("coup : arrêt sur image (vitesse du temps %.2f)" % Engine.time_scale, Engine.time_scale < 1.0)
				_verifier("coup : secousse de caméra (%.1f px)" % camera.secousse, camera.secousse > 4.0)
				_verifier("coup : un chiffre de dégâts apparaît", _compter_etiquettes(scene.get_node("Monde2D")) == etiquettes + 1 and _trouver_texte(scene.get_node("Monde2D"), "15"))
			if tick == 190:
				_verifier("le temps est reparti (%.2f)" % Engine.time_scale, is_equal_approx(Engine.time_scale, 1.0))
				pnj.position = Vector2(6000.0, 0.0) # 🧪 KO du mannequin
			if tick == 215:
				_verifier("KO à l'entraînement : il revient, le match continue, vies sans fin (vies %d)" % pnj.vies, not hud.fini and not pnj.est_elimine and pnj.vies == 99)
			if tick == 300:
				partie.effets_coups = false
				etiquettes = _compter_etiquettes(scene.get_node("Monde2D"))
				var camera: Node = scene.get_node("Monde2D/Camera2D")
				camera.secousse = 0.0
				pnj.invulnerable = 0.0
				pnj.subir_coup(15.0, 1, 30.0, 1.0, j1)
				_verifier("réglage coupé : ni arrêt, ni secousse, ni chiffre", is_equal_approx(Engine.time_scale, 1.0) and camera.secousse == 0.0 and _compter_etiquettes(scene.get_node("Monde2D")) == etiquettes)
				print("Modes : %d test(s) rate(s)" % rates)
				return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
