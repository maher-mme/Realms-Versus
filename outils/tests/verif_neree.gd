extends SceneTree
## 🧪 Nérée : animations, réglages, petite bulle, ultime « bulle » (capture, montée, éclatement)

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "projectile_ultime", "victoire", "garde"]

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0
var y_capture := 0.0


func _bulles() -> Array:
	var liste: Array = []
	for enfant in scene.get_node("Monde2D").get_children():
		if enfant is Area2D and enfant.get("porteur") != null and enfant.porteur:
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
		partie.joueur1 = "neree"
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
		_verifier("nom « %s », flottante (%d sauts en l'air, poids %.2f)" % [j1.nom_affiche(), j1.sauts_en_air, j1.poids], j1.nom_affiche() == "Nérée" and j1.sauts_en_air == 2 and j1.poids < 1.0)
		_verifier("ultime de type bulle", j1.ultime_config.get("type") == "bulle")
		j1.position = Vector2(-150.0, -40.0)
		pnj.position = Vector2(80.0, -40.0)
		j1.regard = 1
	if tick == 60:
		degats_avant = pnj.degats
		Input.action_press("p1_special")
	if tick == 62:
		Input.action_release("p1_special")
	if tick == 150:
		_verifier("la petite bulle a touché le mannequin (+%.0f)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 5.0)
		pnj.position = Vector2(140.0, -40.0)
		pnj.velocity = Vector2.ZERO
		pnj.etat = "repos"
		pnj.etourdi = 0.0
		pnj.invulnerable = 0.0
		degats_avant = pnj.degats
		j1.preparer_ultime()
		Input.action_press("p1_ultime")
	if tick == 153:
		Input.action_release("p1_ultime")
	if tick == 200:
		var bulles := _bulles()
		_verifier("ultime : une bulle en vol (%d)" % bulles.size(), bulles.size() == 1)
	if tick == 260:
		var bulles := _bulles()
		var capture: bool = not bulles.is_empty() and bulles[0].cible == pnj
		_verifier("le mannequin est capturé dans la bulle (%s)" % capture, capture)
		y_capture = pnj.position.y
		_capture("bulle_neree.png")
	if tick == 300:
		_verifier("la bulle l'emporte vers le haut (y %.0f → %.0f)" % [y_capture, pnj.position.y], pnj.position.y < y_capture - 80.0 and pnj.etat == "ejecte")
	if tick == 460:
		_verifier("la bulle a éclaté : projeté (+%.0f), plus de bulle (%d)" % [pnj.degats - degats_avant, _bulles().size()], pnj.degats - degats_avant >= 14.0 and _bulles().is_empty())
		_verifier("Nérée a repris le contrôle (%s)" % j1.etat, j1.etat != "ultime")
		print("Neree : %d test(s) rate(s)" % rates)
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
