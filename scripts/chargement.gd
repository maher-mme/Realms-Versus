extends Node
## ⏳ Écran de chargement, entre les menus et un combat : il charge en arrière-plan la
## scène demandée (Partie.scene_a_charger), le terrain choisi et les combattants, attend
## que les sons soient fabriqués, puis lance la scène. Ce qui est chargé reste en mémoire
## dans Partie.prechargees : le combat trouve tout prêt et démarre sans à-coup.

const ACCENT := Color("f2c14e")
const FOND := Color("0a0812")
const DUREE_MIN := 0.6 ## ⏳ secondes d'affichage au minimum, pour ne pas clignoter

var chemins: Array[String] = []
var temps := 0.0
var lance := false
var barre: ColorRect
var etiquette: Label
var anneau: Node2D


func _ready() -> void:
	var cible: String = Partie.scene_a_charger
	if cible == "":
		cible = "res://scenes/combat.tscn"
	chemins.append(cible)
	var terrain: String = Partie.DOSSIER_TERRAINS + Partie.terrain + ".tscn"
	if ResourceLoader.exists(terrain):
		chemins.append(terrain)
	var ids: Array[String] = [Partie.joueur1]
	for id in Partie.pnjs:
		if not ids.has(id):
			ids.append(id)
	for id in ids:
		var chemin: String = Partie.DOSSIER_PERSONNAGES + id + ".tscn"
		if ResourceLoader.exists(chemin):
			chemins.append(chemin)
	Partie.prechargees.clear()
	for c in chemins:
		if OS.has_feature("web"):
			Partie.prechargees[c] = load(c) # 🌐 pas de chargement en arrière-plan dans le navigateur
		else:
			ResourceLoader.load_threaded_request(c, "", true)
	_construire()


func _process(delta: float) -> void:
	if Partie.reseau.salon_a_rouvrir and not lance:
		# 🏷️ Un joueur est arrivé pendant le chargement du combat d'attente : retour au menu (salon)
		lance = true
		get_tree().change_scene_to_file("res://scenes/menu_principal.tscn")
		return
	temps += delta
	var total := 0.0
	var fini := true
	for c in chemins:
		if Partie.prechargees.has(c):
			total += 1.0
			continue
		var avancement: Array = []
		match ResourceLoader.load_threaded_get_status(c, avancement):
			ResourceLoader.THREAD_LOAD_LOADED:
				Partie.prechargees[c] = ResourceLoader.load_threaded_get(c)
				total += 1.0
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				total += float(avancement[0]) if not avancement.is_empty() else 0.0
				fini = false
			_:
				# ⏳ Échec ou chemin inconnu : on n'attend pas, la scène se débrouillera
				push_warning("Chargement impossible en arrière-plan : " + c)
				Partie.prechargees[c] = null
				total += 1.0
	var fraction := total / maxf(1.0, float(chemins.size()))
	if not Sons.pret and temps < 8.0:
		# ⏳ (au-delà de 8 s, on part quand même : les sons manquants seront ajoutés plus tard)
		fraction = minf(fraction, 0.92)
		fini = false
	barre.size.x = 420.0 * clampf(fraction, 0.0, 1.0)
	etiquette.text = "Chargement" + ".".repeat(int(temps * 3.0) % 4)
	anneau.rotation += delta * 4.0
	anneau.queue_redraw()
	if fini and temps >= DUREE_MIN and not lance:
		lance = true
		if not Sons.pret:
			push_warning("⏳ Les bruitages ne sont pas tous prêts, le combat démarre quand même")
		var scene: PackedScene = Partie.prechargees.get(chemins[0])
		if scene != null:
			get_tree().change_scene_to_packed(scene)
		else:
			get_tree().change_scene_to_file(chemins[0])


## ⏳ Fond sombre, anneau qui tourne, « Chargement... », barre, et le résumé du match
func _construire() -> void:
	var calque := CanvasLayer.new()
	calque.name = "Calque"
	add_child(calque)
	var fond := ColorRect.new()
	fond.name = "Fond"
	fond.color = FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(fond)

	var centre := Control.new()
	centre.name = "Centre"
	centre.set_anchors_preset(Control.PRESET_CENTER)
	calque.add_child(centre)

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
	fond_barre.color = Color(1.0, 1.0, 1.0, 0.12)
	fond_barre.position = Vector2(-210.0, 30.0)
	fond_barre.size = Vector2(420.0, 10.0)
	centre.add_child(fond_barre)
	barre = ColorRect.new()
	barre.name = "Barre"
	barre.color = ACCENT
	barre.position = Vector2(-210.0, 30.0)
	barre.size = Vector2(0.0, 10.0)
	centre.add_child(barre)

	var resume := Label.new()
	resume.name = "Resume"
	var noms: Array[String] = []
	for id in [Partie.joueur1] + Array(Partie.pnjs.slice(0, Partie.nombre_bots())):
		noms.append(String(id).capitalize())
	resume.text = " contre ".join(noms) + "  ·  " + String(Partie.NOMS_TERRAINS.get(Partie.terrain, Partie.terrain.capitalize()))
	resume.add_theme_font_size_override("font_size", 18)
	resume.add_theme_color_override("font_color", Color(0.8, 0.8, 0.86))
	resume.position = Vector2(-300.0, 56.0)
	resume.custom_minimum_size = Vector2(600.0, 0.0)
	resume.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centre.add_child(resume)
