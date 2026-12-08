@tool
extends Node2D
## 🎨 Fond du menu, entièrement dessiné par code : ciel bleu de jour (plus clair vers le bas),
## quelques étoiles discrètes, halo de soleil, îles volantes qui dérivent sur trois plans,
## et petits cubes colorés qui flottent, clin d'œil aux combattants. (@tool : il se dessine
## aussi dans l'éditeur, vue 2D, pour que les scènes de menu n'y paraissent pas vides.)

const HAUT := Color("2f72d6") ## 🎨 bleu franc en haut
const MILIEU := Color("79bdf2") ## 🎨 bleu clair (à la place du violet du crépuscule)
const BAS := Color("d9f1ff") ## 🎨 bleu encore plus clair vers le bas (à la place de l'orangé)
const PALETTE := [Color("6cc24a"), Color("3b78d4"), Color("f2c14e"), Color("e8742a"), Color("c8352e"), Color("a86fd6")]

var temps := 0.0
var taille := Vector2(1152.0, 648.0)
var etoiles := [] ## [position, rayon, phase]
var iles := [] ## {x, y, l (largeur), plan, v (vitesse)}
var cubes := [] ## {p (position), t (taille), v (vitesse), r (rotation), w (vitesse de rotation), c (couleur)}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 3
	_dimensionner()
	get_viewport().size_changed.connect(_dimensionner)


func _dimensionner() -> void:
	taille = get_viewport_rect().size
	etoiles.clear()
	iles.clear()
	cubes.clear()
	for i in 80:
		etoiles.append([Vector2(rng.randf() * taille.x, rng.randf() * taille.y * 0.5), rng.randf_range(1.0, 2.6), rng.randf() * TAU])
	for plan in 3:
		for i in 3:
			iles.append({
				"x": rng.randf() * taille.x,
				"y": taille.y * (0.4 + 0.17 * plan) + rng.randf_range(-30.0, 30.0),
				"l": 110.0 + plan * 110.0 + rng.randf_range(-30.0, 40.0),
				"plan": plan,
				"v": 5.0 + plan * 7.0,
			})
	for i in 30:
		cubes.append({
			"p": Vector2(rng.randf() * taille.x, rng.randf() * taille.y),
			"t": rng.randf_range(8.0, 28.0),
			"v": rng.randf_range(6.0, 20.0),
			"r": rng.randf() * TAU,
			"w": rng.randf_range(-0.6, 0.6),
			"c": PALETTE[rng.randi() % PALETTE.size()],
		})


func _process(delta: float) -> void:
	temps += delta
	for ile in iles:
		ile["x"] += ile["v"] * delta
		if ile["x"] - ile["l"] > taille.x:
			ile["x"] = -ile["l"]
	for c in cubes:
		c["p"].y -= c["v"] * delta
		c["r"] += c["w"] * delta
		if c["p"].y < -40.0:
			c["p"].y = taille.y + 40.0
			c["p"].x = rng.randf() * taille.x
	queue_redraw()


func _draw() -> void:
	# 🎨 Dégradé vertical du ciel, en bandes
	var bandes := 40
	for i in bandes:
		var t := float(i) / float(bandes - 1)
		var couleur: Color
		if t < 0.6:
			couleur = HAUT.lerp(MILIEU, t / 0.6)
		else:
			couleur = MILIEU.lerp(BAS, (t - 0.6) / 0.4)
		draw_rect(Rect2(0.0, taille.y * i / bandes, taille.x, taille.y / bandes + 1.0), couleur)

	# 🎨 Halo du soleil
	var soleil := Vector2(taille.x * 0.7, taille.y * 0.66)
	for k in 6:
		draw_circle(soleil, 170.0 - k * 26.0, Color(1.0, 0.98, 0.85, 0.05 + k * 0.04))

	# 🎨 Étoiles qui scintillent, plus discrètes vers l'horizon
	for e in etoiles:
		var pos: Vector2 = e[0]
		var scintille := 0.5 + 0.5 * sin(temps * 1.7 + e[2])
		var alpha := (0.3 + 0.7 * scintille) * (1.0 - pos.y / (taille.y * 0.55)) * 0.7
		draw_circle(pos, e[1], Color(1.0, 1.0, 1.0, alpha))

	# 🎨 Îles volantes, du plan le plus lointain au plus proche
	for plan in 3:
		for ile in iles:
			if ile["plan"] == plan:
				_dessiner_ile(ile)

	# 🎨 Cubes qui flottent
	for c in cubes:
		var t: float = c["t"]
		draw_set_transform(c["p"], c["r"], Vector2.ONE)
		draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(c["c"], 0.2))
		draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(c["c"], 0.55), false, 2.0)
		draw_set_transform(Vector2.ZERO)


func _dessiner_ile(ile: Dictionary) -> void:
	var x: float = ile["x"]
	var y: float = ile["y"]
	var l: float = ile["l"]
	var plan: int = ile["plan"]
	# 🎨 Terre brune et herbe verte comme dans le jeu, voilées de bleu au loin
	var teintes_corps := [Color(0.55, 0.62, 0.78, 0.55), Color(0.5, 0.4, 0.33, 0.9), Color(0.42, 0.3, 0.22, 1.0)]
	var teintes_herbe := [Color(0.62, 0.8, 0.7, 0.6), Color(0.45, 0.72, 0.36, 0.95), Color(0.36, 0.66, 0.28, 1.0)]
	var corps: Color = teintes_corps[plan]
	var herbe: Color = teintes_herbe[plan]
	var h := l * 0.42
	var points := PackedVector2Array([
		Vector2(x - l * 0.5, y), Vector2(x + l * 0.5, y),
		Vector2(x + l * 0.42, y + h * 0.3), Vector2(x + l * 0.22, y + h * 0.7),
		Vector2(x, y + h), Vector2(x - l * 0.25, y + h * 0.68), Vector2(x - l * 0.44, y + h * 0.28),
	])
	draw_colored_polygon(points, corps)
	draw_rect(Rect2(x - l * 0.5, y - l * 0.035, l, l * 0.06), herbe)
	# 🎨 Deux petites plateformes au-dessus, comme dans le jeu
	draw_rect(Rect2(x - l * 0.33, y - l * 0.2, l * 0.26, l * 0.04), herbe)
	draw_rect(Rect2(x + l * 0.07, y - l * 0.2, l * 0.26, l * 0.04), herbe)
