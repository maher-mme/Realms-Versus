extends SceneTree
## 🧪 Vaillance : animations, réglages, attaque + direction sans dessin d'attaque de côté,
## ultime en orbite (cinq pièces qui le suivent, frappent plusieurs fois, puis disparaissent)

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0


func _pieces() -> Array:
	var liste: Array = []
	for enfant in scene.get_node("Monde2D").get_children():
		if enfant is Area2D and enfant.get("orbite_rayon") != null and enfant.orbite_rayon > 0.0:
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
		partie.joueur1 = "vaillance"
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
		_verifier("le plus lourd et le plus lent (poids %.2f, vitesse %.0f)" % [j1.poids, j1.vitesse_course], j1.poids >= 1.3 and j1.vitesse_course < 330.0)
		_verifier("ultime en orbite, 5 pièces", j1.ultime_config.get("type") == "orbite" and int(j1.ultime_config["orbite"]["nombre"]) == 5)
		j1.position = Vector2(-120.0, -40.0)
		pnj.position = Vector2(0.0, -40.0)
	if tick == 60:
		Input.action_press("p1_droite")
		Input.action_press("p1_attaque")
	if tick == 63:
		Input.action_release("p1_droite")
		Input.action_release("p1_attaque")
		_verifier("attaque + direction : son coup normal (état %s)" % j1.etat, j1.etat == "attaque")
	if tick == 150:
		j1.position = Vector2(-120.0, -40.0)
		pnj.position = Vector2(0.0, -40.0)
		pnj.velocity = Vector2.ZERO
		degats_avant = pnj.degats
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 153:
		Input.action_release("p1_ultime")
	if tick == 200:
		var pieces := _pieces()
		_verifier("cinq pièces en orbite (%d)" % pieces.size(), pieces.size() == 5)
		var loin := 0.0
		for p in pieces:
			loin = maxf(loin, p.global_position.distance_to(j1.global_position + Vector2(0.0, -30.0)))
		_verifier("elles restent autour de lui (au plus à %.0f px)" % loin, loin < 135.0 and loin > 60.0)
		_verifier("il a repris le contrôle pendant qu'elles tournent (état %s)" % j1.etat, j1.etat != "ultime")
		_capture("orbite_vaillance.png")
		j1.position = Vector2(200.0, -40.0) # 🧪 il se déplace : elles suivent
	if tick == 204:
		var loin := 0.0
		for p in _pieces():
			loin = maxf(loin, p.global_position.distance_to(j1.global_position + Vector2(0.0, -30.0)))
		_verifier("elles le suivent quand il bouge (au plus à %.0f px)" % loin, loin < 135.0)
		pnj.position = Vector2(300.0, -40.0)
		pnj.velocity = Vector2.ZERO
	if tick == 330:
		_verifier("elles ont frappé le mannequin plusieurs fois (%.0f %%)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 6.0)
	if tick == 520:
		_verifier("au bout de 5 s elles disparaissent (%d)" % _pieces().size(), _pieces().is_empty())
		print("Vaillance : %d test(s) rate(s)" % rates)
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
