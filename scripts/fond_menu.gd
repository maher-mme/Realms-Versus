@tool
extends Node2D
## 🎨 Fond du menu, entièrement dessiné par code : ciel bleu de jour (plus clair vers le bas),
## quelques étoiles discrètes, halo de soleil, îles volantes qui dérivent sur trois plans,
## et petits cubes colorés qui flottent, clin d'œil aux combattants. (@tool : il se dessine
## aussi dans l'éditeur, vue 2D, pour que les scènes de menu n'y paraissent pas vides.)
## ⚡ Chaque élément est un petit nœud dessiné UNE fois, puis simplement déplacé : redessiner
## les 170 formes à chaque image coûtait 8 ms par image (menu à 40 images par seconde, musique
## qui saccadait sur une carte modeste).

const HAUT := Color("2f72d6") ## 🎨 bleu franc en haut
const MILIEU := Color("79bdf2") ## 🎨 bleu clair (à la place du violet du crépuscule)
const BAS := Color("d9f1ff") ## 🎨 bleu encore plus clair vers le bas (à la place de l'orangé)
const PALETTE := [Color("6cc24a"), Color("3b78d4"), Color("f2c14e"), Color("e8742a"), Color("c8352e"), Color("a86fd6")]
# 🎨 Terre brune et herbe verte comme dans le jeu, voilées de bleu au loin (un ton par plan)
const TEINTES_CORPS := [Color(0.55, 0.62, 0.78, 0.55), Color(0.5, 0.4, 0.33, 0.9), Color(0.42, 0.3, 0.22, 1.0)]
const TEINTES_HERBE := [Color(0.62, 0.8, 0.7, 0.6), Color(0.45, 0.72, 0.36, 0.95), Color(0.36, 0.66, 0.28, 1.0)]

var taille := Vector2(1152.0, 648.0)
var iles: Array[Node2D] = [] ## chaque île : un nœud, avec ses métadonnées l (largeur) et v (vitesse)
var cubes: Array[Node2D] = [] ## chaque cube : un nœud, avec v (vitesse de montée) et w (vitesse de rotation)
var rng := RandomNumberGenerator.new()


## 🎨 Un nœud qui se dessine une seule fois avec la fonction donnée, puis ne bouge que par
## sa position et sa rotation (aucun nouveau dessin envoyé à la carte graphique)
class Calque extends Node2D:
	var dessin: Callable

	func _draw() -> void:
		if dessin.is_valid():
			dessin.call(self)


func _ready() -> void:
	rng.seed = 3
	_dimensionner()
	get_viewport().size_changed.connect(_dimensionner)


func _dimensionner() -> void:
	taille = get_viewport_rect().size
	for enfant in get_children():
		enfant.queue_free()
	iles.clear()
	cubes.clear()
	# 🎨 Ciel, soleil et étoiles : un seul calque fixe
	var ciel := Calque.new()
	ciel.name = "Ciel"
	ciel.dessin = _dessiner_ciel
	add_child(ciel)
	# 🎨 Îles volantes, du plan le plus lointain au plus proche
	for plan in 3:
		for i in 3:
			var ile := Calque.new()
			ile.name = "Ile%d_%d" % [plan, i]
			var l := 110.0 + plan * 110.0 + rng.randf_range(-30.0, 40.0)
			ile.set_meta("l", l)
			ile.set_meta("v", 5.0 + plan * 7.0)
			ile.position = Vector2(rng.randf() * taille.x, taille.y * (0.4 + 0.17 * plan) + rng.randf_range(-30.0, 30.0))
			ile.dessin = _dessiner_ile.bind(l, plan)
			add_child(ile)
			iles.append(ile)
	# 🎨 Cubes qui flottent
	for i in 30:
		var cube := Calque.new()
		cube.name = "Cube%d" % i
		var t := rng.randf_range(8.0, 28.0)
		cube.set_meta("v", rng.randf_range(6.0, 20.0))
		cube.set_meta("w", rng.randf_range(-0.6, 0.6))
		cube.position = Vector2(rng.randf() * taille.x, rng.randf() * taille.y)
		cube.rotation = rng.randf() * TAU
		cube.dessin = _dessiner_cube.bind(t, PALETTE[rng.randi() % PALETTE.size()])
		add_child(cube)
		cubes.append(cube)


func _process(delta: float) -> void:
	for ile in iles:
		ile.position.x += float(ile.get_meta("v")) * delta
		if ile.position.x - float(ile.get_meta("l")) > taille.x:
			ile.position.x = -float(ile.get_meta("l"))
	for c in cubes:
		c.position.y -= float(c.get_meta("v")) * delta
		c.rotation += float(c.get_meta("w")) * delta
		if c.position.y < -40.0:
			c.position.y = taille.y + 40.0
			c.position.x = rng.randf() * taille.x


func _dessiner_ciel(c: CanvasItem) -> void:
	# 🎨 Dégradé vertical du ciel, en bandes
	var bandes := 40
	for i in bandes:
		var t := float(i) / float(bandes - 1)
		var couleur: Color
		if t < 0.6:
			couleur = HAUT.lerp(MILIEU, t / 0.6)
		else:
			couleur = MILIEU.lerp(BAS, (t - 0.6) / 0.4)
		c.draw_rect(Rect2(0.0, taille.y * i / bandes, taille.x, taille.y / bandes + 1.0), couleur)
	# 🎨 Halo du soleil
	var soleil := Vector2(taille.x * 0.7, taille.y * 0.66)
	for k in 6:
		c.draw_circle(soleil, 170.0 - k * 26.0, Color(1.0, 0.98, 0.85, 0.05 + k * 0.04))
	# 🎨 Étoiles discrètes, plus pâles vers l'horizon (le même tirage à chaque fois)
	var des := RandomNumberGenerator.new()
	des.seed = 7
	for i in 80:
		var pos := Vector2(des.randf() * taille.x, des.randf() * taille.y * 0.5)
		var alpha := des.randf_range(0.35, 0.9) * (1.0 - pos.y / (taille.y * 0.55)) * 0.7
		c.draw_circle(pos, des.randf_range(1.0, 2.6), Color(1.0, 1.0, 1.0, alpha))


## 🎨 Une île dessinée autour de son origine (le milieu de sa surface)
func _dessiner_ile(c: CanvasItem, l: float, plan: int) -> void:
	var corps: Color = TEINTES_CORPS[plan]
	var herbe: Color = TEINTES_HERBE[plan]
	var h := l * 0.42
	var points := PackedVector2Array([
		Vector2(-l * 0.5, 0.0), Vector2(l * 0.5, 0.0),
		Vector2(l * 0.42, h * 0.3), Vector2(l * 0.22, h * 0.7),
		Vector2(0.0, h), Vector2(-l * 0.25, h * 0.68), Vector2(-l * 0.44, h * 0.28),
	])
	c.draw_colored_polygon(points, corps)
	c.draw_rect(Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), herbe)
	# 🎨 Deux petites plateformes au-dessus, comme dans le jeu
	c.draw_rect(Rect2(-l * 0.33, -l * 0.2, l * 0.26, l * 0.04), herbe)
	c.draw_rect(Rect2(l * 0.07, -l * 0.2, l * 0.26, l * 0.04), herbe)


## 🎨 Un cube translucide avec son contour, centré sur son origine
func _dessiner_cube(c: CanvasItem, t: float, couleur: Color) -> void:
	c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(couleur, 0.2))
	c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(couleur, 0.55), false, 2.0)
