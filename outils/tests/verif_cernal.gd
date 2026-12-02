extends SceneTree
## 🧪 Cernal : animations, réglages, lanterne lancée, ultime « racines » (retient puis projette)

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0


func _racines() -> Array:
	var liste: Array = []
	for enfant in scene.get_node("Monde2D").get_children():
		if enfant is Area2D and enfant.get("fixe") != null and enfant.fixe:
			liste.append(enfant)
	return liste


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.nombre_joueurs = 2
		partie.joueur2_actif = false
		partie.equipes = false
		partie.frequence_objets = 0
		partie.mode_jeu = 2
		partie.effets_coups = false
		partie.joueur1 = "cernal"
		partie.pnjs.assign(["petit_cube"])
		partie.terrain = "terrain_de_base"
		scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		for c in get_nodes_in_group("joueurs"):
			c.set_physics_process(true)
		j1 = scene.get_node("Monde2D/Joueur1")
		pnj = scene.get_node("Monde2D/Joueur2")
		scene.cristaux_restants = 0
		var manque: Array = []
		for a in ANIMS:
			if not j1.sprite.sprite_frames.has_animation(a):
				manque.append(a)
		_verifier("toutes ses animations (%s)" % [manque], manque.is_empty())
		_verifier("agile (vitesse %.0f, saut %.0f, poids %.2f)" % [j1.vitesse_course, j1.vitesse_saut, j1.poids], j1.vitesse_course >= 400.0 and j1.vitesse_saut > 820.0)
		_verifier("ultime de type racines", j1.ultime_config.get("type") == "racines")
		j1.position = Vector2(-150.0, -40.0)
		pnj.position = Vector2(100.0, -40.0)
		j1.regard = 1
	if tick == 60:
		degats_avant = pnj.degats
		Input.action_press("p1_special")
	if tick == 62:
		Input.action_release("p1_special")
	if tick == 66:
		_verifier("spécial : il souffle sa lanterne (état %s)" % j1.etat, j1.etat == "special_neutre")
	if tick == 150:
		_verifier("la lanterne a touché le mannequin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 6.0)
		pnj.position = Vector2(100.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		degats_avant = pnj.degats
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 153:
		Input.action_release("p1_ultime")
	if tick == 190:
		_verifier("ultime : des racines sous le mannequin (%d), retenu (%s)" % [_racines().size(), pnj.a_effet("colle")], _racines().size() == 1 and pnj.a_effet("colle"))
		_verifier("pas encore projeté (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant < 1.0)
		_capture("racines_cernal.png")
	if tick == 290:
		_verifier("éclosion : le mannequin est projeté (+%.0f, état %s)" % [pnj.degats - degats_avant, pnj.etat], pnj.degats - degats_avant >= 12.0)
	if tick == 360:
		_verifier("les racines ont disparu (%d)" % _racines().size(), _racines().is_empty())
		_verifier("Cernal a repris le contrôle (%s)" % j1.etat, j1.etat != "ultime")
		print("Cernal : %d test(s) rate(s)" % rates)
		return true
	return false


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
