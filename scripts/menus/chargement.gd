extends Node
## ⏳ Écran de chargement, entre les menus et un combat : il charge en arrière-plan la
## scène demandée (Partie.scene_a_charger), le terrain choisi et les combattants, attend
## que les sons soient fabriqués, puis lance la scène. Ce qui est chargé reste en mémoire
## dans Partie.prechargees : le combat trouve tout prêt et démarre sans à-coup.
## 🔥 Dans le navigateur, les shaders d'un terrain 3D se compilent au premier dessin et figent
## la page quelques secondes : l'arène est donc dessinée une fois ici, cachée derrière cet écran,
## pour que ce temps passe pendant « Chargement… » et non au « Prêt ? » du combat.

const COULEURS_EQUIPES: Dictionary = preload("res://scripts/combat/hud_combat.gd").COULEURS_EQUIPES ## 🤝 les mêmes que dans le combat
const ACCENT := Color("f2c14e")
const FOND := Color("0a0812")
const BLEU_JAUGE := Color("4fc3ff") ## 📊 couleur de la jauge de chargement (demande : en bleu)
const DUREE_MIN := 0.6 ## ⏳ secondes d'affichage au minimum, pour ne pas clignoter
const CHAUFFE_IMAGES := 3 ## 🔥 images dessinées avec l'arène cachée (la première compile les shaders)

var chemins: Array[String] = []
var demandes := 0 ## ⏳ nombre de chemins déjà demandés au chargement en arrière-plan (un à la fois)
var temps := 0.0
var lance := false
var fraction_affichee := 0.0 ## 📊 la jauge rattrape l'avancement réel en douceur, pour qu'on la voie se remplir
var images := 0 ## 🌐 images écoulées (sur le web, on charge une scène par image à partir de la deuxième)
var barre: ColorRect
var etiquette: Label
var anneau: Node2D
var terrain_chemin := "" ## 🔥 scène du terrain à chauffer ("" : aucune)
var chauffe: Node3D = null ## 🔥 l'arène cachée et sa caméra, le temps de quelques images
var chauffe_images := 0
var chauffe_faite := false
var tutoriel := false ## 🎓 on charge le tutoriel : son terrain et son mannequin, pas ceux du dernier match
var demarrage := false ## 🚀 premier écran du jeu : on charge le menu principal (jauge au lancement, comme sur le web)
var fiches: Array[Dictionary] = [] ## 🪪 par combattant du match : {id, chemin, carte, scene (Control du dessin), lignes (Label), remplie}


func _ready() -> void:
	var cible: String = Partie.scene_a_charger
	demarrage = cible == ""
	if demarrage:
		# 🚀 Première scène du jeu (run/main_scene) : on charge le menu principal et on attend les
		# bruitages, jauge visible, au lieu de rester figé sur l'affiche de démarrage
		cible = "res://scenes/menu_principal.tscn"
	tutoriel = cible.ends_with("tutoriel.tscn")
	chemins.append(cible)
	chauffe_faite = demarrage or not _chauffe_voulue()
	if not demarrage:
		var terrain: String = Partie.DOSSIER_TERRAINS + _terrain() + ".tscn"
		if ResourceLoader.exists(terrain):
			chemins.append(terrain)
			terrain_chemin = terrain
		var ids: Array[String] = [Partie.joueur1]
		if tutoriel:
			ids.append(Partie.mannequin_du_tutoriel())
		elif Partie.nombre_humains() >= 2 and not ids.has(Partie.joueur2):
			# 🌐 Le 2e humain (en ligne ou au même clavier) : sans ça, son combattant se chargeait
			# d'un coup au démarrage du combat, pendant que cet écran restait affiché (long sur le web)
			ids.append(Partie.joueur2)
		for id in Partie.pnjs:
			if not tutoriel and not ids.has(id):
				ids.append(id)
		for id in ids:
			var chemin: String = Partie.DOSSIER_PERSONNAGES + id + ".tscn"
			if ResourceLoader.exists(chemin):
				chemins.append(chemin)
	Partie.prechargees.clear()
	if not OS.has_feature("web"): # 🌐 (dans le navigateur, _process charge une scène par image)
		_demander_suivant()
	_construire()


## ⏳ Demande le chemin suivant au chargement en arrière-plan. Un seul à la fois : deux
## demandes en parallèle (ou des sous-fils) faisaient parfois lire la même ressource deux fois
## en même temps par Godot 4.8, et l'une des lectures échouait en « Parse Error » (carte vide)
func _demander_suivant() -> void:
	if demandes < chemins.size():
		ResourceLoader.load_threaded_request(chemins[demandes], "", false)
		demandes += 1


func _terrain() -> String:
	return Partie.terrain_jouable("terrain_de_base") if tutoriel else Partie.terrain


func _process(delta: float) -> void:
	if Partie.reseau.salon_a_rouvrir and not lance:
		# 🏷️ Un joueur est arrivé pendant le chargement du combat d'attente : retour au menu (salon)
		lance = true
		get_tree().change_scene_to_file("res://scenes/menu_principal.tscn")
		return
	temps += delta
	images += 1
	var total := 0.0
	var fini := true
	var web_charge_une := false
	for c in chemins:
		if Partie.prechargees.has(c):
			total += 1.0
			continue
		if OS.has_feature("web"):
			# 🌐 Pas de chargement en arrière-plan dans le navigateur : une scène par image, après
			# que l'écran a été dessiné une fois, pour voir la jauge avancer entre deux
			if images >= 2 and not web_charge_une:
				Partie.prechargees[c] = load(c)
				web_charge_une = true
				total += 1.0
			fini = false
			continue
		if chemins.find(c) >= demandes:
			fini = false # ⏳ pas encore demandé : il attend son tour
			continue
		var avancement: Array = []
		match ResourceLoader.load_threaded_get_status(c, avancement):
			ResourceLoader.THREAD_LOAD_LOADED:
				Partie.prechargees[c] = ResourceLoader.load_threaded_get(c)
				total += 1.0
				_demander_suivant()
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				total += float(avancement[0]) if not avancement.is_empty() else 0.0
				fini = false
			_:
				# ⏳ Échec ou chemin inconnu : on n'attend pas, la scène se débrouillera
				push_warning("Chargement impossible en arrière-plan : " + c)
				Partie.prechargees[c] = null
				total += 1.0
				_demander_suivant()
	if not chauffe_faite:
		fini = false
		_chauffer()
	var fraction := total / maxf(1.0, float(chemins.size()))
	if not Sons.pret and temps < 8.0:
		# ⏳ (au-delà de 8 s, on part quand même : les sons manquants seront ajoutés plus tard)
		fraction = minf(fraction, 0.92)
		fini = false
	_remplir_fiches()
	fraction_affichee = move_toward(fraction_affichee, clampf(fraction, 0.0, 1.0), delta * 2.5)
	barre.size.x = 420.0 * fraction_affichee
	etiquette.text = "Chargement" + ".".repeat(int(temps * 3.0) % 4)
	anneau.rotation += delta * 4.0
	anneau.queue_redraw()
	# ⏳ (la jauge doit être pleine à l'écran, mais jamais plus de 3 s d'attente pour ça)
	if fini and temps >= DUREE_MIN and (fraction_affichee >= 0.999 or temps > 3.0) and not lance:
		lance = true
		if not Sons.pret:
			push_warning("⏳ Les bruitages ne sont pas tous prêts, le combat démarre quand même")
		var scene: PackedScene = Partie.prechargees.get(chemins[0])
		if scene != null:
			get_tree().change_scene_to_packed(scene)
		else:
			get_tree().change_scene_to_file(chemins[0])


## 🪪 Une carte par combattant du match, dans l'ordre du combat (toi, le joueur 2, les bots) :
## qui le dirige, son nom, puis, dès que sa scène est chargée, son dessin et sa fiche
func _construire_fiches(calque: CanvasLayer) -> void:
	var ids: Array[String] = [Partie.joueur1]
	var sous_titres: Array[String] = ["Joueur 1"]
	var couleurs: Array[int] = [Partie.couleur_joueur1]
	if tutoriel:
		ids.append(Partie.mannequin_du_tutoriel())
		sous_titres.append("Mannequin")
		couleurs.append(0)
	elif Partie.nombre_humains() >= 2:
		ids.append(Partie.joueur2)
		sous_titres.append("Joueur 2")
		couleurs.append(Partie.couleur_joueur2)
	for b in Partie.nombre_bots():
		if tutoriel or b >= Partie.pnjs.size():
			break
		ids.append(Partie.pnjs[b])
		sous_titres.append("Mannequin" if Partie.en_entrainement() else "Bot  ·  " + Partie.nom_du_niveau(Partie.niveaux_bots[b] if b < Partie.niveaux_bots.size() else 2))
		couleurs.append(Partie.couleurs_bots[b] if b < Partie.couleurs_bots.size() else 0)
	if Partie.en_ligne:
		# 🌐 En ligne : « toi » est le joueur 1 chez l'hôte, le joueur 2 chez l'invité
		var moi := Partie.indice_local()
		for k in sous_titres.size():
			sous_titres[k] += "  (toi)" if k == moi else ""
	var porte := Control.new()
	porte.name = "Fiches"
	porte.set_anchors_preset(Control.PRESET_CENTER)
	calque.add_child(porte)
	var largeur_vue := get_viewport().get_visible_rect().size.x
	var pas := 268.0
	var echelle := clampf(largeur_vue / (pas * float(ids.size()) + 40.0), 0.6, 1.0)
	porte.scale = Vector2(echelle, echelle)
	for k in ids.size():
		var carte := PanelContainer.new()
		carte.name = "Fiche%d" % (k + 1)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.07, 0.05, 0.13, 0.9)
		# 🤝 En équipes : le cadre prend la couleur de l'équipe (les deux premiers contre les deux autres)
		style.border_color = COULEURS_EQUIPES[1 if k < 2 else 2] if Partie.en_equipes() and not tutoriel else ACCENT
		style.set_border_width_all(2)
		style.set_corner_radius_all(14)
		style.set_content_margin_all(10.0)
		carte.add_theme_stylebox_override("panel", style)
		carte.position = Vector2((float(k) - float(ids.size() - 1) * 0.5) * pas - 125.0, -250.0)
		carte.custom_minimum_size = Vector2(250.0, 300.0)
		porte.add_child(carte)
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 4)
		carte.add_child(colonne)
		var sous_titre := Label.new()
		sous_titre.text = sous_titres[k]
		sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sous_titre.add_theme_font_size_override("font_size", 14)
		sous_titre.add_theme_color_override("font_color", Color(0.8, 0.8, 0.86))
		colonne.add_child(sous_titre)
		var scene := Control.new()
		scene.name = "Dessin"
		scene.custom_minimum_size = Vector2(230.0, 130.0)
		colonne.add_child(scene)
		var nom := Label.new()
		nom.text = Partie.nom_affiche(ids[k])
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.add_theme_font_size_override("font_size", 24)
		nom.add_theme_color_override("font_color", ACCENT)
		colonne.add_child(nom)
		var lignes: Array[Label] = []
		for l in 3:
			var ligne := Label.new()
			ligne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ligne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ligne.custom_minimum_size = Vector2(230.0, 0.0)
			ligne.add_theme_font_size_override("font_size", 13)
			ligne.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9))
			colonne.add_child(ligne)
			lignes.append(ligne)
		fiches.append({"id": ids[k], "chemin": Partie.DOSSIER_PERSONNAGES + ids[k] + ".tscn", "scene": scene, "lignes": lignes, "couleur": couleurs[k], "remplie": false})


## 🪪 Dès qu'une scène de combattant est chargée, sa fiche reçoit son dessin (au repos, dans sa
## couleur) et les trois morceaux de sa ligne « fiche » (style · coups · ultime)
func _remplir_fiches() -> void:
	for f in fiches:
		if f["remplie"] or not Partie.prechargees.has(f["chemin"]):
			continue
		f["remplie"] = true
		var paquet: PackedScene = Partie.prechargees[f["chemin"]]
		if paquet == null:
			continue
		var instance: Node = paquet.instantiate()
		var original: AnimatedSprite2D = instance.get_node_or_null("Sprite")
		var zone: Control = f["scene"]
		if original != null:
			var sprite: AnimatedSprite2D = original.duplicate()
			sprite.flip_h = false
			sprite.rotation = 0.0
			sprite.material = Personnage.materiau_variante(int(f["couleur"]))
			# 📐 Les pieds en bas de la zone, à la même échelle qu'en combat (le plus grand, environ
			# 155 px en jeu, fait 118 px sur la carte) : la hauteur de l'image, vide compris, rendait
			# minuscules ceux dont le dessin a beaucoup de marge (Nitro)
			sprite.scale = original.scale * (118.0 / 155.0)
			sprite.position = Vector2(zone.custom_minimum_size.x * 0.5, zone.custom_minimum_size.y - 6.0)
			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("repos"):
				sprite.play("repos")
			zone.add_child(sprite)
		var fiche := String(instance.get("fiche")) if instance.get("fiche") != null else ""
		var morceaux := fiche.split(" · ")
		var lignes: Array[Label] = f["lignes"]
		for l in lignes.size():
			lignes[l].text = morceaux[l].strip_edges() if l < morceaux.size() else ""
		instance.free()


## 🔥 Seulement dans le navigateur (le PC compile ses shaders sans figer) ; REALMS_CHAUFFE force
## pour les tests
func _chauffe_voulue() -> bool:
	return OS.has_feature("web") or OS.has_environment("REALMS_CHAUFFE")


## 🔥 Une fois le terrain chargé : l'arène est posée sous l'écran avec une caméra, tous ses maillages
## forcés visibles (marge de rognage maximale), dessinée CHAUFFE_IMAGES images, puis retirée.
## Un terrain 2D n'a rien à compiler.
func _chauffer() -> void:
	if chauffe != null:
		if chauffe_images > 0:
			chauffe_images -= 1
			return
		chauffe.queue_free()
		chauffe = null
		chauffe_faite = true
		return
	if terrain_chemin == "" or not Partie.prechargees.has(terrain_chemin):
		chauffe_faite = terrain_chemin == "" # (terrain pas encore chargé : on attend)
		return
	var scene: PackedScene = Partie.prechargees[terrain_chemin]
	if scene == null:
		chauffe_faite = true
		return
	var arene: Node = scene.instantiate()
	if not (arene is Node3D):
		arene.free()
		chauffe_faite = true
		return
	chauffe = Node3D.new()
	chauffe.name = "Chauffe"
	add_child(chauffe)
	chauffe.add_child(arene)
	for m in arene.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).extra_cull_margin = 16384.0
	var camera := Camera3D.new()
	camera.name = "CameraChauffe"
	camera.fov = 45.0
	camera.position = Vector3(0.0, 0.0, 60.0)
	chauffe.add_child(camera)
	camera.current = true
	chauffe_images = CHAUFFE_IMAGES


## ⏳ Affiche assombrie en fond, anneau qui tourne, « Chargement... », barre, et le résumé du match
func _construire() -> void:
	var calque := CanvasLayer.new()
	calque.name = "Calque"
	add_child(calque)
	var fond := ColorRect.new()
	fond.name = "Fond"
	fond.color = FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(fond)
	# 🖼️ L'affiche du jeu en fond (la même image que l'écran de démarrage), assombrie
	# pour que l'anneau, le texte et la barre restent lisibles par-dessus
	var affiche := TextureRect.new()
	affiche.name = "Affiche"
	affiche.texture = load("res://interface/splash.png")
	affiche.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	affiche.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	affiche.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(affiche)
	var voile := ColorRect.new()
	voile.name = "Voile"
	voile.color = Color(FOND, 0.62)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(voile)

	var centre := Control.new()
	centre.name = "Centre"
	centre.set_anchors_preset(Control.PRESET_CENTER)
	calque.add_child(centre)
	if not demarrage:
		# 🪪 Les fiches des combattants occupent le milieu ; l'anneau, le texte et la jauge
		# descendent sous elles
		_construire_fiches(calque)
		centre.offset_top = 170.0
		centre.offset_bottom = 170.0

	anneau = Node2D.new()
	anneau.name = "Anneau"
	anneau.position = Vector2(0.0, -90.0)
	anneau.draw.connect(func() -> void:
		anneau.draw_arc(Vector2.ZERO, 30.0, 0.0, TAU * 0.72, 40, ACCENT, 6.0)
		anneau.draw_arc(Vector2.ZERO, 30.0, TAU * 0.78, TAU * 0.94, 20, Color(ACCENT, 0.4), 6.0)
	)
	centre.add_child(anneau)

	etiquette = Label.new()
	etiquette.name = "Texte"
	etiquette.text = "Chargement"
	etiquette.add_theme_font_size_override("font_size", 40)
	etiquette.add_theme_color_override("font_color", ACCENT)
	etiquette.position = Vector2(-150.0, -40.0)
	etiquette.custom_minimum_size = Vector2(300.0, 0.0)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(etiquette)

	var fond_barre := ColorRect.new()
	fond_barre.name = "FondBarre"
	fond_barre.color = Color(0.0, 0.0, 0.0, 0.55)
	fond_barre.position = Vector2(-212.0, 28.0)
	fond_barre.size = Vector2(424.0, 18.0)
	centre.add_child(fond_barre)
	barre = ColorRect.new()
	barre.name = "Barre"
	barre.color = BLEU_JAUGE
	barre.position = Vector2(-210.0, 30.0)
	barre.size = Vector2(0.0, 14.0)
	centre.add_child(barre)

	var resume := Label.new()
	resume.name = "Resume"
	var noms: Array[String] = []
	var combattants: Array = [Partie.joueur1]
	if not tutoriel:
		if Partie.nombre_humains() >= 2:
			combattants.append(Partie.joueur2)
		combattants.append_array(Partie.pnjs.slice(0, Partie.nombre_bots()))
	for id in combattants:
		noms.append(Partie.nom_affiche(String(id)))
	resume.text = "Version " + Partie.reseau.VERSION_JEU if demarrage else ("Tutoriel" if tutoriel else " contre ".join(noms)) + "  ·  " + Partie.nom_terrain(_terrain())
	resume.add_theme_font_size_override("font_size", 18)
	resume.add_theme_color_override("font_color", Color(0.8, 0.8, 0.86))
	resume.position = Vector2(-300.0, 62.0)
	resume.custom_minimum_size = Vector2(600.0, 0.0)
	resume.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(resume)
