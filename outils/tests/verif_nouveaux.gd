extends SceneTree
## 🧪 Zahir et Sélène : animations, nom, poids, réglages, nuée guidée de Sélène, tempête de
## Zahir, et leur place dans le menu. Captures de la nuée, de la tempête et de la grille.

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const ANIMS := ["repos", "course", "saut", "chute", "atterrissage", "bord", "attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "projectile_neutre", "special_bas", "special_cote", "special_haut", "ultime", "victoire", "garde"]

var tick := 0
var phase := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var degats_avant := 0.0
var x_avant := 0.0
var max_papillons := 0


func _charger(moi: String, autre: String) -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 2 # 🎯 l'autre est un mannequin
	partie.effets_coups = false
	partie.joueur1 = moi
	partie.pnjs.assign([autre])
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
	scene.cristaux_restants = 0
	var camera: Camera2D = scene.get_node("Monde2D/Camera2D")
	camera.position = Vector2(0.0, -150.0)
	tick = 0


func _papillons() -> int:
	var n := 0
	for enfant in scene.get_node("Monde2D").get_children():
		if enfant is Area2D and enfant.get("guidage") != null and enfant.guidage > 0.0:
			n += 1
	return n


func _manquantes(p: Node) -> Array:
	var manque: Array = []
	for a in ANIMS:
		if not p.sprite.sprite_frames.has_animation(a):
			manque.append(a)
	return manque


func _physics_process(_delta: float) -> bool:
	tick += 1
	match phase:
		0:
			_charger("selene", "zahir")
			phase = 1
		1:
			if tick == 2:
				_verifier("Sélène : toutes ses animations (%s)" % [_manquantes(j1)], _manquantes(j1).is_empty() and j1.sprite.sprite_frames.has_animation("projectile_ultime"))
				_verifier("Zahir : toutes ses animations (%s)" % [_manquantes(pnj)], _manquantes(pnj).is_empty())
				_verifier("nom affiché avec ses accents (%s)" % j1.nom_affiche(), j1.nom_affiche() == "Sélène" and pnj.nom_affiche() == "Zahir")
				_verifier("Sélène légère et voltigeuse (poids %.2f, %d sauts en l'air)" % [j1.poids, j1.sauts_en_air], j1.poids < 0.9 and j1.sauts_en_air == 3)
				_verifier("Zahir lourd et lent (poids %.2f, vitesse %.0f)" % [pnj.poids, pnj.vitesse_course], pnj.poids > 1.2 and pnj.vitesse_course < 350.0)
				_verifier("ultimes : nuée pour Sélène, tempête tenue pour Zahir", j1.ultime_config.get("type") == "essaim" and pnj.ultime_config.get("type") == "devant" and float(pnj.ultime_config.get("duree", 0.0)) > 1.0)
			if tick == 60:
				# ⚖️ Le même coup sur les deux
				j1.subir_coup(10.0, -1, 30.0, 1.0, pnj)
				pnj.subir_coup(10.0, 1, 30.0, 1.0, j1)
				_verifier("même coup : Sélène part plus vite que Zahir (%.0f contre %.0f px/s)" % [j1.velocity.length(), pnj.velocity.length()], j1.velocity.length() > pnj.velocity.length() * 1.3)
			if tick == 200:
				j1.position = Vector2(-250.0, -40.0)
				j1.velocity = Vector2.ZERO
				pnj.position = Vector2(250.0, -40.0)
				pnj.velocity = Vector2.ZERO
				j1.regard = 1
			if tick == 240:
				degats_avant = pnj.degats
				j1.preparer_ultime()
				Input.action_press("p1_ultime")
			if tick == 243:
				Input.action_release("p1_ultime")
				_verifier("l'ultime de Sélène part (état %s)" % j1.etat, j1.etat == "ultime")
			if tick > 243 and tick < 700:
				max_papillons = maxi(max_papillons, _papillons())
			if tick == 320:
				_capture("nuee_selene.png")
			if tick == 700:
				_verifier("une nuée de papillons guidés a volé (jusqu'à %d à la fois)" % max_papillons, max_papillons >= 4)
				_verifier("ils ont piqué le mannequin (%.0f %% de dégâts)" % (pnj.degats - degats_avant), pnj.degats - degats_avant >= 9.0 and pnj.degats - degats_avant <= 36.5)
				_verifier("plus aucun papillon à la fin (%d)" % _papillons(), _papillons() == 0)
				_verifier("Sélène a repris le contrôle (%s)" % j1.etat, j1.etat != "ultime")
				phase = 2
		2:
			_charger("zahir", "selene")
			phase = 3
		3:
			if tick == 60:
				j1.position = Vector2(-150.0, -40.0)
				pnj.position = Vector2(60.0, -40.0)
				j1.regard = 1
			if tick == 100:
				x_avant = pnj.position.x
				degats_avant = pnj.degats
				j1.preparer_ultime()
				Input.action_press("p1_ultime")
			if tick == 103:
				Input.action_release("p1_ultime")
				_verifier("l'ultime de Zahir part (état %s)" % j1.etat, j1.etat == "ultime")
			if tick == 175:
				_capture("tempete_zahir.png")
			if tick == 400:
				var pousse: bool = pnj.position.x - x_avant > 250.0 or pnj.ko_recus >= 1
				_verifier("la tempête a repoussé le mannequin (x %.0f → %.0f, KO %d)" % [x_avant, pnj.position.x, pnj.ko_recus], pousse)
				_verifier("Zahir a repris le contrôle (%s)" % j1.etat, j1.etat != "ultime")
				phase = 4
		4:
			root.remove_child(scene)
			scene.free()
			var partie: Node = root.get_node("Partie")
			partie.mode_jeu = 0
			partie.nombre_joueurs = 2
			scene = load("res://scenes/menu.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			tick = 0
			phase = 5
		5:
			if tick == 10:
				scene._valider()
				scene._valider()
				_verifier("le menu propose les débloqués + « ? » (%d tuiles, %d colonnes)" % [scene.tuiles.size(), scene.grille.columns], scene.tuiles.size() == root.get_node("Partie").personnages_debloques().size() + 1)
				scene._poser_jeton(0, scene.ids.find("neree")) # 🛒 (un combattant offert : les payants ne sont pas dans la grille)
				scene._poser_jeton(1, scene.ids.find("grondar"))
				_verifier("nom de la tuile et de la pancarte : « %s »" % scene.cartes[0]["nom"].text, scene.cartes[0]["nom"].text == "Nérée")
			if tick == 40:
				_capture("menu_10.png")
				print("Nouveaux : %d test(s) rate(s)" % rates)
				return true
	return false


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var image := root.get_texture().get_image()
	image.save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
