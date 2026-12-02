extends SceneTree
## 🧪 Lot « personnages » : fiche au survol dans le menu, teinte du deuxième exemplaire d'un même
## combattant, garde accroupie sans pose dessinée (Obstinate), cube qui penche à l'éjection
## (Sylvain), pose du spécial côté pour le coup final (Cernal). Avec fenêtre : captures PNG.
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/verif_persos.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var tick := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var tick_ejecte := -1
var rotation_max := 0.0
var degats_avant := 0.0


func _partie() -> Node:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.couleur_joueur1 = 0 # 🎨 (les couleurs choisies dans le menu ne doivent pas fausser le test des doublons)
	partie.couleurs_bots.assign([0, 0, 0])
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 2
	partie.mode_mannequin = 0
	partie.effets_coups = false
	partie.terrain = "terrain_de_base"
	return partie


func _combat(id1: String, id2: String) -> void:
	_liberer()
	var partie := _partie()
	partie.joueur1 = id1
	partie.pnjs.assign([id2])
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	pnj = scene.get_node("Monde2D/Joueur2")
	scene.cristaux_restants = 0
	j1.position = Vector2(-120.0, -40.0)
	pnj.position = Vector2(60.0, -40.0)
	j1.regard = 1


func _liberer() -> void:
	if scene != null:
		root.remove_child(scene)
		scene.free()
		scene = null


func _remettre_pnj() -> void:
	pnj.position = Vector2(j1.position.x + 70.0, -40.0)
	pnj.velocity = Vector2.ZERO
	pnj.etat = "repos"
	pnj.etourdi = 0.0
	pnj.invulnerable = 0.0


func _physics_process(_delta: float) -> bool:
	tick += 1
	# ───── A. Les fiches de tous les combattants, et le menu qui en montre une ─────
	if tick == 1:
		var partie := _partie()
		var sans: Array = []
		var longue: Array = []
		for id in partie.personnages_disponibles():
			var instance: Node = partie.scene_personnage(id).instantiate()
			var fiche := String(instance.get("fiche"))
			if fiche == "":
				sans.append(id)
			if fiche.length() > 100:
				longue.append(id)
			instance.free()
		_verifier("une fiche pour chacun des %d combattants (sans : %s, trop longues : %s)" % [partie.personnages_disponibles().size(), sans, longue], sans.is_empty() and longue.is_empty())
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 20:
		scene._afficher_page(2)
		scene._montrer_fiche("neree")
	if tick == 30:
		var texte: String = scene.sous_titre.text
		_verifier("menu : la ligne du haut présente Nérée (« %s »)" % texte, texte.begins_with("Nérée — ") and texte.contains("Ultime"))
		_capture("fiche_menu.png")
		scene._cacher_fiche()
		_verifier("menu : la ligne redevient la consigne", scene.sous_titre.text.begins_with("Pose les jetons"))
	# ───── B. Nérée contre Nérée : la seconde change de teinte ─────
	if tick == 40:
		_combat("neree", "neree")
	if tick == 100:
		_verifier("doublon : le 2e exemplaire a le numéro 1 et une matière de teinte (%d, %s)" % [pnj.variante, pnj.sprite.material != null], pnj.variante == 1 and pnj.sprite.material != null)
		_verifier("doublon : le 1er reste tel quel (%d, %s)" % [j1.variante, j1.sprite.material == null], j1.variante == 0 and j1.sprite.material == null)
		_verifier("doublon : sa couleur de menu a changé aussi (%s → %s)" % [j1.couleur.to_html(false), pnj.couleur.to_html(false)], not pnj.couleur.is_equal_approx(j1.couleur))
		_capture("doublon_neree.png")
	# ───── C. Obstinate se met en garde (accroupi), puis éjecte Sylvain (qui penche) ─────
	if tick == 120:
		_combat("obstinate", "sylvain")
	if tick == 180:
		Input.action_press("p1_garde")
	if tick == 195:
		_verifier("garde d'Obstinate : état garde, pose d'atterrissage figée (%s, %s, joue=%s)" % [j1.etat, j1.sprite.animation, j1.sprite.is_playing()], j1.etat == "garde" and String(j1.sprite.animation) == "atterrissage" and not j1.sprite.is_playing())
		_capture("garde_obstinate.png")
		Input.action_release("p1_garde")
	if tick == 230:
		_remettre_pnj()
		_verifier("Sylvain a une inclinaison d'éjection (%.0f°)" % pnj.inclinaison_ejection, pnj.inclinaison_ejection > 0.0)
		_verifier("Nérée n'en a pas (%.0f°)" % j1.inclinaison_ejection, j1.inclinaison_ejection == 0.0 or j1.id_personnage != "neree")
		Input.action_press("p1_attaque")
	if tick == 233:
		Input.action_release("p1_attaque")
	if tick > 233 and tick < 400 and pnj != null:
		if pnj.etat == "ejecte":
			if tick_ejecte < 0:
				tick_ejecte = tick
			rotation_max = maxf(rotation_max, absf(pnj.sprite.rotation))
			if tick == tick_ejecte + 6:
				_capture("cube_penche.png")
	if tick == 400:
		_verifier("Sylvain éjecté a penché (max %.1f°)" % rad_to_deg(rotation_max), tick_ejecte > 0 and rotation_max > deg_to_rad(8.0))
		_verifier("puis s'est redressé (%s, %.2f°, position %s)" % [pnj.etat, rad_to_deg(pnj.sprite.rotation), pnj.sprite.position], pnj.etat != "ejecte" and absf(pnj.sprite.rotation) < 0.01 and pnj.sprite.position.length() < 0.5)
	# ───── D. Cernal : le 3e coup prend la pose du spécial côté ─────
	if tick == 420:
		_combat("cernal", "petit_cube")
	if tick == 480 or tick == 520 or tick == 560:
		_remettre_pnj()
		degats_avant = pnj.degats
		Input.action_press("p1_attaque")
	if tick == 483 or tick == 523 or tick == 563:
		Input.action_release("p1_attaque")
	if tick == 500:
		_verifier("Cernal : 1er coup touché, enchaînement = 1 (%d)" % j1.enchainement, j1.enchainement == 1)
	if tick == 540:
		_verifier("Cernal : 2e coup touché, enchaînement = 2 (%d)" % j1.enchainement, j1.enchainement == 2)
	if tick == 564:
		_verifier("Cernal : coup final en état « attaque » avec la pose « special_cote » (%s, %s, final=%s)" % [j1.etat, j1.sprite.animation, j1.coup_final], j1.etat == "attaque" and String(j1.sprite.animation) == "special_cote" and j1.coup_final)
		_capture("finisher_cernal.png")
	if tick == 600:
		var recu: float = pnj.degats - degats_avant
		var attendu: float = float(j1._coup("attaque")["degats"]) * 1.6
		_verifier("Cernal : le coup final a touché fort (+%.1f, attendu %.1f × 1,6 = %.1f)" % [recu, attendu / 1.6, attendu], absf(recu - attendu) < 0.1)
		print("Personnages : %d test(s) rate(s)" % rates)
		_liberer()
		quit()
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
