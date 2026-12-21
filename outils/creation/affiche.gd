extends SceneTree
## 🖼️ L'affiche du jeu, composée par code avec le vrai fond du menu et les vrais combattants :
## titre doré, les 21 combattants en trois rangs de sept, accroche et date de sortie. Avec fenêtre uniquement :
##   Godot_console.exe --path . --resolution 1920x1080 --script res://outils/creation/affiche.gd
## Titre, combattants, accroche (sans date : l'utilisateur a déjà une affiche de sortie).
## Écrit « affiche.png » dans le scratchpad de Claude (puis convertie en docs/images/affiche.jpg pour le site).

const SORTIES := ["C:/Users/Essaf/AppData/Local/Temp/claude/s/719027594780/scratchpad/affiche.png"] # 🖼️ (plus sur le Bureau : l'utilisateur y garde sa propre affiche)
const ACCENT := Color("f2c14e")
## 🖼️ Ordre sur l'affiche : la mascotte au centre, les plus grands vers l'extérieur
const ORDRE := ["vaillance", "grondar", "zahir", "frimia", "roi_demon", "cernal", "nadir", "selene", "ghost", "griffe", "lyra", "gaiko", "neree", "demon_du_feu", "sylvain", "astra", "flora", "obstinate", "nitro", "petit_cube", "mere_gertrude"]

var tick := 0
var calque: CanvasLayer


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED # 🖼️ 1 unité = 1 pixel de l'affiche (le jeu, lui, étire 1280x720)
		var fond: Node2D = load("res://scripts/decor/fond_menu.gd").new()
		fond.name = "Fond"
		root.add_child(fond)
		_composer()
	if tick == 90: # (le fond a eu le temps de placer ses îles et ses cubes)
		var image := root.get_texture().get_image()
		for chemin in SORTIES:
			var erreur := image.save_png(chemin)
			print("affiche : ", chemin, " (", erreur, ")")
		quit()
		return true
	return false


func _composer() -> void:
	calque = CanvasLayer.new()
	root.add_child(calque)
	var taille := root.get_visible_rect().size
	# 🖼️ Voile sombre en bas pour que les combattants et le texte ressortent
	var voile := Control.new()
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.draw.connect(func() -> void:
		for i in 40:
			var y := taille.y * 0.45 + i * taille.y * 0.55 / 40.0
			voile.draw_rect(Rect2(0.0, y, taille.x, taille.y * 0.55 / 40.0 + 1.0), Color(0.03, 0.02, 0.07, 0.016 * i))
	)
	calque.add_child(voile)
	# 🏆 Titre
	var titre := Label.new()
	titre.text = "Realms Versus"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titre.offset_top = 60.0
	titre.offset_bottom = 300.0
	titre.add_theme_font_size_override("font_size", 215)
	titre.add_theme_color_override("font_color", ACCENT)
	titre.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.16))
	titre.add_theme_constant_override("outline_size", 34)
	titre.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	titre.add_theme_constant_override("shadow_offset_y", 12)
	calque.add_child(titre)
	var scene_persos := Node2D.new()
	calque.add_child(scene_persos)
	var partie: Node = root.get_node("Partie")
	# 📸 Photo de classe : trois rangs serrés au centre (7 derrière, 7 au milieu, 7 devant), les
	# rangs du fond un peu plus hauts et plus petits ; la mascotte Obstinate au milieu du premier rang
	var presents: Array = []
	for id in ORDRE:
		if partie.personnages_disponibles().has(id):
			presents.append(id)
	var rangs := [presents.slice(0, 7), presents.slice(7, 14), presents.slice(14, 21)]
	var ordre_dessin := []
	for r in rangs.size():
		var rang: Array = rangs[r]
		var ecart := 158.0 # (serrés les uns contre les autres, comme sur une vraie photo de classe)
		var y: float = [taille.y * 0.66, taille.y * 0.78, taille.y * 0.9][r]
		var echelle: float = [0.78, 0.9, 1.0][r]
		var largeur := ecart * (rang.size() - 1)
		var decalage := ecart * 0.5 if r == 1 else 0.0 # 📸 le rang du milieu en quinconce
		for k in rang.size():
			var id: String = rang[k]
			var x := taille.x * 0.5 - largeur * 0.5 + k * ecart + decalage
			var e := echelle
			if id == "obstinate":
				e = 1.15
			elif id in ["petit_cube", "sylvain", "mere_gertrude", "nadir", "demon_du_feu", "roi_demon"]:
				e *= 0.75 # 🟦 les cubes sont larges
			ordre_dessin.append({"id": id, "x": x, "y": y, "echelle": e, "profondeur": r})
	ordre_dessin.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["profondeur"] < b["profondeur"])
	for d in ordre_dessin:
		var sprite := _sprite_de(String(d["id"]))
		if sprite == null:
			continue
		sprite.position = Vector2(d["x"], d["y"])
		sprite.scale *= float(d["echelle"])
		# 🌑 Ombre au sol
		var ombre := Node2D.new()
		ombre.position = Vector2(d["x"], d["y"] + 4.0)
		var largeur: float = 60.0 * float(d["echelle"])
		ombre.draw.connect(func() -> void: ombre.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28)); ombre.draw_circle(Vector2.ZERO, largeur, Color(0.0, 0.0, 0.0, 0.35)))
		scene_persos.add_child(ombre)
		scene_persos.add_child(sprite)


## 🥊 Le sprite au repos d'un combattant, à l'échelle de son corps (comme dans le salon en ligne)
func _sprite_de(id: String) -> AnimatedSprite2D:
	var partie: Node = root.get_node("Partie")
	var scene: PackedScene = partie.scene_personnage(id)
	if scene == null:
		return null
	var instance := scene.instantiate()
	var original: AnimatedSprite2D = instance.get_node_or_null("Sprite")
	if original == null:
		instance.free()
		return null
	var sprite: AnimatedSprite2D = original.duplicate()
	var echelle_origine: Vector2 = original.scale
	instance.free()
	# 📏 Tous à la même hauteur (200 px de corps visible), les pieds posés sur « position » : on mesure
	# les pixels vraiment dessinés du premier dessin de repos (les cadres ont beaucoup de vide)
	var texture := sprite.sprite_frames.get_frame_texture("repos", 0)
	if texture != null:
		var image: Image = texture.get_image()
		if texture is AtlasTexture:
			image = texture.atlas.get_image().get_region(Rect2i(texture.region)) # (la bande entière sinon)
		var utile := image.get_used_rect()
		var pied := Vector2(utile.position.x + utile.size.x * 0.5, utile.position.y + utile.size.y)
		if texture is AtlasTexture:
			pied += texture.margin.position # (le découpeur cale chaque dessin dans un cadre commun par une marge)
		sprite.centered = false
		sprite.offset = -pied # (les sprites des combattants ne sont pas centrés : l'origine est leur coin haut-gauche)
		sprite.scale = echelle_origine * (200.0 / maxf(float(utile.size.y) * echelle_origine.y, 1.0))
	sprite.play("repos")
	sprite.frame = 0
	return sprite
