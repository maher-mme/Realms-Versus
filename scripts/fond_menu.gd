@tool
extends Node2D
## 🎨 Fond du menu, entièrement dessiné par code : ciel bleu de jour (plus clair vers le bas),
## quelques étoiles discrètes, halo de soleil, îles volantes de quatre formes qui dérivent sur trois plans,
## et petits cubes colorés qui flottent, clin d'œil aux combattants. (@tool : il se dessine
## aussi dans l'éditeur, vue 2D, pour que les scènes de menu n'y paraissent pas vides.)
## ⚡ Chaque élément est un petit nœud dessiné UNE fois, puis simplement déplacé : redessiner
## les 170 formes à chaque image coûtait 8 ms par image (menu à 40 images par seconde, musique
## qui saccadait sur une carte modeste).
## ❄️ Mode neige : tout le mois de décembre, le même fond passe en hiver (ciel de givre, soleil
## bas et pâle, îles enneigées avec leurs glaçons, cubes givrés, flocons sur trois plans, congère
## en bas). Il s'enlève tout seul le 1er janvier et revient chaque décembre. Pour l'essayer hors
## saison : variable d'environnement REALMS_NEIGE=1 (forcé) ou REALMS_NEIGE=0 (interdit).

const HAUT := Color("2f72d6") ## 🎨 bleu franc en haut
const MILIEU := Color("79bdf2") ## 🎨 bleu clair (à la place du violet du crépuscule)
const BAS := Color("d9f1ff") ## 🎨 bleu encore plus clair vers le bas (à la place de l'orangé)
const PALETTE := [Color("6cc24a"), Color("3b78d4"), Color("f2c14e"), Color("e8742a"), Color("c8352e"), Color("a86fd6")]
# 🎨 Terre brune et herbe verte comme dans le jeu, voilées de bleu au loin (un ton par plan)
const TEINTES_CORPS := [Color(0.55, 0.62, 0.78, 0.55), Color(0.5, 0.4, 0.33, 0.9), Color(0.42, 0.3, 0.22, 1.0)]
const TEINTES_HERBE := [Color(0.62, 0.8, 0.7, 0.6), Color(0.45, 0.72, 0.36, 0.95), Color(0.36, 0.66, 0.28, 1.0)]

# ❄️ Hiver : ciel plus froid et plus sourd (le texte blanc des menus reste lisible dessus,
# et les flocons s'y détachent), neige un peu bleutée au loin, blanche au premier plan
const HIVER_HAUT := Color("24457c")
const HIVER_MILIEU := Color("6690c4")
const HIVER_BAS := Color("bcd3ea")
const GIVRE := Color(0.82, 0.91, 0.97)
const TEINTES_NEIGE := [Color(0.84, 0.9, 0.97, 0.7), Color(0.92, 0.95, 1.0, 0.97), Color(0.98, 0.99, 1.0, 1.0)]
# ❄️ Flocons par plan : nombre, rayon mini et maxi, vitesse de chute mini et maxi, opacité
const PLANS_FLOCONS := [
	[46, 1.0, 1.7, 16.0, 26.0, 0.5],
	[30, 1.9, 2.7, 30.0, 44.0, 0.75],
	[14, 3.0, 4.2, 52.0, 70.0, 0.92],
]
const PAR_FLOCON := 5 ## ❄️ cinq nombres par flocon dans « reglages_flocons »

var taille := Vector2(1152.0, 648.0)
var neige := false ## ❄️ vrai en décembre (ou REALMS_NEIGE=1) : décidé à chaque _dimensionner()
var flocons: Array[Node2D] = [] ## ❄️ chaque flocon : un nœud dessiné une fois, puis déplacé
var reglages_flocons := PackedFloat32Array() ## ❄️ par flocon : chute, x de base, ampleur, rythme et phase du balancement
var temps := 0.0 ## ❄️ horloge du balancement des flocons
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


## ❄️ Le mode neige est-il actif ? Décembre seulement, sauf si REALMS_NEIGE le force (1) ou
## l'interdit (0) pour les essais
static func mode_neige() -> bool:
	var force := OS.get_environment("REALMS_NEIGE")
	if force == "1":
		return true
	if force == "0":
		return false
	return int(Time.get_date_dict_from_system().month) == 12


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
	flocons.clear()
	reglages_flocons.clear()
	neige = mode_neige()
	# ❄️ Les flocons ont leur propre tirage : celui des îles et des cubes reste le même qu'hors saison
	var des_neige := RandomNumberGenerator.new()
	des_neige.seed = 12
	# 🎨 Ciel, soleil et étoiles : un seul calque fixe
	var ciel := Calque.new()
	ciel.name = "Ciel"
	ciel.dessin = _dessiner_ciel
	add_child(ciel)
	if neige:
		_semer_flocons(0, des_neige) # ❄️ les plus lointains passent derrière les îles
	# 🎨 Îles volantes, du plan le plus lointain au plus proche
	for plan in 3:
		for i in 3:
			var ile := Calque.new()
			ile.name = "Ile%d_%d" % [plan, i]
			var l := 110.0 + plan * 110.0 + rng.randf_range(-30.0, 40.0)
			ile.set_meta("l", l)
			ile.set_meta("v", 5.0 + plan * 7.0)
			ile.position = Vector2(rng.randf() * taille.x, taille.y * (0.4 + 0.17 * plan) + rng.randf_range(-30.0, 30.0))
			ile.dessin = _dessiner_ile.bind(l, plan, (plan + i) % 4) # 🏝️ quatre silhouettes différentes
			add_child(ile)
			iles.append(ile)
	if neige:
		_semer_flocons(1, des_neige)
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
	if neige:
		_semer_flocons(2, des_neige) # ❄️ les plus gros tombent devant tout
		# ❄️ Congère au bas de l'écran : un seul calque fixe
		var congere := Calque.new()
		congere.name = "Congere"
		congere.dessin = _dessiner_congere
		add_child(congere)


## ❄️ Sème les flocons d'un plan (0 loin, 2 près). Au premier plan, un flocon sur trois est un
## cristal à six branches qui tourne lentement : c'est lui qu'on remarque.
func _semer_flocons(plan: int, des: RandomNumberGenerator) -> void:
	var p: Array = PLANS_FLOCONS[plan]
	# 📐 autant de flocons au mètre carré quelle que soit la fenêtre (plafonné pour les grands écrans)
	var nombre := int(clampf(float(p[0]) * taille.x * taille.y / (1152.0 * 648.0), 6.0, float(p[0]) * 2.0))
	for i in nombre:
		var flocon := Calque.new()
		flocon.name = "Flocon%d_%d" % [plan, i]
		var r := des.randf_range(p[1], p[2])
		var cristal := plan == 2 and i % 3 == 0
		var x := des.randf() * taille.x
		flocon.position = Vector2(x, des.randf() * taille.y)
		flocon.modulate.a = float(p[5]) * des.randf_range(0.75, 1.0)
		if cristal:
			flocon.rotation = des.randf() * TAU
			flocon.set_meta("w", des.randf_range(-0.5, 0.5))
			flocon.dessin = _dessiner_cristal.bind(r * 2.2)
		else:
			flocon.dessin = _dessiner_flocon.bind(r)
		add_child(flocon)
		flocons.append(flocon)
		reglages_flocons.append_array(PackedFloat32Array([
			des.randf_range(p[3], p[4]), x, des.randf_range(6.0, 14.0) * (1.0 + plan * 0.6),
			des.randf_range(0.5, 1.1), des.randf() * TAU,
		]))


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
	if flocons.is_empty():
		return
	# ❄️ Flocons : chute, léger balancement, et retour en haut une fois sortis par le bas
	temps += delta
	for i in flocons.size():
		var f := flocons[i]
		var k := i * PAR_FLOCON
		var y := f.position.y + reglages_flocons[k] * delta
		if y > taille.y + 12.0:
			y = -12.0
			reglages_flocons[k + 1] = rng.randf() * taille.x
		f.position = Vector2(reglages_flocons[k + 1] + sin(temps * reglages_flocons[k + 3] + reglages_flocons[k + 4]) * reglages_flocons[k + 2], y)
		if f.has_meta("w"):
			f.rotation += float(f.get_meta("w")) * delta


func _dessiner_ciel(c: CanvasItem) -> void:
	if neige:
		_dessiner_ciel_hiver(c)
		return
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


## ❄️ Ciel d'hiver : dégradé froid, soleil bas et pâle (un disque net et deux anneaux, pas de
## grand halo), pas d'étoiles (on les confondrait avec les flocons)
func _dessiner_ciel_hiver(c: CanvasItem) -> void:
	var bandes := 40
	for i in bandes:
		var t := float(i) / float(bandes - 1)
		var couleur: Color
		if t < 0.6:
			couleur = HIVER_HAUT.lerp(HIVER_MILIEU, t / 0.6)
		else:
			couleur = HIVER_MILIEU.lerp(HIVER_BAS, (t - 0.6) / 0.4)
		c.draw_rect(Rect2(0.0, taille.y * i / bandes, taille.x, taille.y / bandes + 1.0), couleur)
	var soleil := Vector2(taille.x * 0.72, taille.y * 0.74)
	c.draw_circle(soleil, 150.0, Color(0.95, 0.97, 1.0, 0.07))
	c.draw_circle(soleil, 96.0, Color(0.97, 0.98, 1.0, 0.1))
	c.draw_circle(soleil, 52.0, Color(1.0, 0.99, 0.95, 0.55))


## ❄️ Congère au bas de l'écran : deux rangées de bosses, bleutée derrière, blanche devant
func _dessiner_congere(c: CanvasItem) -> void:
	for rang in 2:
		var points := PackedVector2Array([Vector2(0.0, taille.y)])
		var pas := 24
		for i in pas + 1:
			var x := taille.x * i / pas
			var u := float(i) / pas * TAU
			var h := (30.0 - rang * 12.0) + sin(u * (1.5 + rang) + rang * 2.1) * (11.0 - rang * 3.0) + sin(u * 4.0 + 1.3 + rang) * 4.0
			points.append(Vector2(x, taille.y - h))
		points.append(Vector2(taille.x, taille.y))
		c.draw_colored_polygon(points, Color(0.8, 0.88, 0.97, 0.85) if rang == 0 else Color(0.96, 0.98, 1.0, 0.95))


## ❄️ Un flocon simple : un petit disque (l'opacité vient du nœud)
func _dessiner_flocon(c: CanvasItem, r: float) -> void:
	c.draw_circle(Vector2.ZERO, r, Color.WHITE)


## ❄️ Un cristal à six branches, avec un petit cœur
func _dessiner_cristal(c: CanvasItem, r: float) -> void:
	for k in 3:
		var d := Vector2.from_angle(k * PI / 3.0) * r
		c.draw_line(-d, d, Color.WHITE, 1.6, true)
	c.draw_circle(Vector2.ZERO, r * 0.28, Color.WHITE)


## ❄️ Manteau de neige sur une bande d'herbe : un bourrelet arrondi qui déborde un peu, et, sous
## les plateformes en l'air (glacons vrai), trois glaçons qui pendent
func _enneiger(c: CanvasItem, bande: Rect2, l: float, couleur: Color, glacons: bool) -> void:
	var e := l * 0.04
	var g := bande.position.x - l * 0.012
	var d := bande.end.x + l * 0.012
	var y := bande.position.y
	# ⚠️ un seul polygone (pas de formes qui se chevauchent : la neige du lointain est translucide)
	var points := PackedVector2Array([Vector2(g, y + e * 0.45)])
	var pas := maxi(4, int(bande.size.x / (l * 0.07)))
	for i in pas + 1:
		var t := float(i) / pas
		var bosse := sin(t * PI) ** 0.35 * (0.75 + 0.25 * sin(t * 9.0 + bande.position.x))
		points.append(Vector2(lerpf(g, d, t), y - e * bosse))
	points.append(Vector2(d, y + e * 0.45))
	c.draw_colored_polygon(points, couleur)
	if not glacons:
		return
	var bas := bande.end.y
	var long: Array[float] = [0.07, 0.045, 0.085]
	var places: Array[float] = [0.14, 0.52, 0.8]
	for i in 3:
		var x := bande.position.x + bande.size.x * places[i]
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x - l * 0.012, bas), Vector2(x + l * 0.012, bas), Vector2(x, bas + l * long[i]),
		]), Color(GIVRE, couleur.a * 0.9))


## 🏝️ Une île volante en quatre silhouettes (0 classique, 1 pointue, 2 large et plate, 3 à deux
## étages), pour que le ciel ne montre pas neuf fois la même île
func _dessiner_ile(c: CanvasItem, l: float, plan: int, variante: int) -> void:
	var corps: Color = TEINTES_CORPS[plan]
	var herbe: Color = TEINTES_HERBE[plan]
	if neige:
		herbe = Color(herbe.lerp(GIVRE, 0.6), herbe.a) # ❄️ herbe givrée sous la neige
	var blanc: Color = TEINTES_NEIGE[plan]
	var roche := Color(corps.r * 0.7, corps.g * 0.7, corps.b * 0.7, corps.a)
	match variante:
		1:
			# 🏔️ Pointue : un long cône de terre, une butte, une plateforme perchée au milieu
			var h := l * 0.62
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-l * 0.5, 0.0), Vector2(l * 0.5, 0.0), Vector2(l * 0.3, h * 0.35),
				Vector2(l * 0.08, h * 0.8), Vector2(-l * 0.02, h), Vector2(-l * 0.12, h * 0.75), Vector2(-l * 0.36, h * 0.3),
			]), corps)
			c.draw_rect(Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), herbe)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-l * 0.22, -l * 0.03), Vector2(-l * 0.06, -l * 0.13), Vector2(l * 0.1, -l * 0.03)]), roche)
			c.draw_rect(Rect2(-l * 0.14, -l * 0.3, l * 0.28, l * 0.04), herbe)
			if neige:
				_enneiger(c, Rect2(-l * 0.5, -l * 0.035, l * 0.27, l * 0.06), l, blanc, false)
				_enneiger(c, Rect2(l * 0.11, -l * 0.035, l * 0.39, l * 0.06), l, blanc, false)
				# ❄️ sommet de la butte poudré
				c.draw_colored_polygon(PackedVector2Array([Vector2(-l * 0.124, -l * 0.09), Vector2(-l * 0.06, -l * 0.135), Vector2(0.004, -l * 0.09), Vector2(-l * 0.03, -l * 0.075), Vector2(-l * 0.06, -l * 0.095), Vector2(-l * 0.09, -l * 0.075)]), blanc)
				_enneiger(c, Rect2(-l * 0.14, -l * 0.3, l * 0.28, l * 0.04), l, blanc, true)
		2:
			# 🏝️ Large et plate : un socle mince hérissé de pointes, une colline avec sa grotte, une plateforme à gauche
			var h := l * 0.28
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-l * 0.5, 0.0), Vector2(l * 0.5, 0.0), Vector2(l * 0.44, h * 0.5), Vector2(l * 0.3, h * 0.9),
				Vector2(l * 0.22, h * 0.5), Vector2(l * 0.05, h), Vector2(-l * 0.08, h * 0.55), Vector2(-l * 0.25, h * 0.85), Vector2(-l * 0.42, h * 0.45),
			]), corps)
			c.draw_rect(Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), herbe)
			c.draw_circle(Vector2(l * 0.24, -l * 0.03), l * 0.17, herbe)
			c.draw_circle(Vector2(l * 0.2, -l * 0.09), l * 0.05, roche)
			c.draw_rect(Rect2(-l * 0.42, -l * 0.17, l * 0.24, l * 0.04), herbe)
			if neige:
				_enneiger(c, Rect2(-l * 0.5, -l * 0.035, l * 0.57, l * 0.06), l, blanc, false)
				# ❄️ calotte de neige sur la colline
				var calotte := PackedVector2Array()
				for i in 13:
					calotte.append(Vector2(l * 0.24, -l * 0.03) + Vector2.from_angle(PI * (1.12 + 0.76 * i / 12.0)) * l * 0.175)
				calotte.append(Vector2(l * 0.31, -l * 0.135))
				calotte.append(Vector2(l * 0.24, -l * 0.155))
				calotte.append(Vector2(l * 0.17, -l * 0.135))
				c.draw_colored_polygon(calotte, blanc)
				_enneiger(c, Rect2(-l * 0.42, -l * 0.17, l * 0.24, l * 0.04), l, blanc, true)
		3:
			# 🏯 À deux étages : une petite île posée sur la grande, une plateforme et un cristal
			var h := l * 0.4
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-l * 0.5, 0.0), Vector2(l * 0.5, 0.0), Vector2(l * 0.38, h * 0.45), Vector2(l * 0.1, h * 0.75),
				Vector2(-l * 0.15, h), Vector2(-l * 0.4, h * 0.4),
			]), corps)
			c.draw_rect(Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), herbe)
			var e := l * 0.2
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-l * 0.4, -e), Vector2(l * 0.1, -e), Vector2(l * 0.02, -e + l * 0.12),
				Vector2(-l * 0.15, -e + l * 0.2), Vector2(-l * 0.32, -e + l * 0.1),
			]), corps)
			c.draw_rect(Rect2(-l * 0.4, -e - l * 0.035, l * 0.5, l * 0.06), herbe)
			c.draw_rect(Rect2(l * 0.2, -l * 0.14, l * 0.24, l * 0.04), herbe)
			var cristal := Vector2(l * 0.32, -l * 0.14)
			c.draw_colored_polygon(PackedVector2Array([cristal + Vector2(0.0, -l * 0.1), cristal + Vector2(l * 0.035, -l * 0.03), cristal, cristal + Vector2(-l * 0.035, -l * 0.03)]), Color(PALETTE[1], 0.85))
			if neige:
				_enneiger(c, Rect2(l * 0.1, -l * 0.035, l * 0.4, l * 0.06), l, blanc, false)
				_enneiger(c, Rect2(-l * 0.4, -e - l * 0.035, l * 0.5, l * 0.06), l, blanc, false)
				_enneiger(c, Rect2(l * 0.2, -l * 0.14, l * 0.09, l * 0.04), l, blanc, true)
		_:
			# 🏞️ Classique : le socle du jeu et ses deux petites plateformes
			var h := l * 0.42
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(-l * 0.5, 0.0), Vector2(l * 0.5, 0.0),
				Vector2(l * 0.42, h * 0.3), Vector2(l * 0.22, h * 0.7),
				Vector2(0.0, h), Vector2(-l * 0.25, h * 0.68), Vector2(-l * 0.44, h * 0.28),
			]), corps)
			c.draw_rect(Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), herbe)
			c.draw_rect(Rect2(-l * 0.33, -l * 0.2, l * 0.26, l * 0.04), herbe)
			c.draw_rect(Rect2(l * 0.07, -l * 0.2, l * 0.26, l * 0.04), herbe)
			if neige:
				_enneiger(c, Rect2(-l * 0.5, -l * 0.035, l, l * 0.06), l, blanc, false)
				_enneiger(c, Rect2(-l * 0.33, -l * 0.2, l * 0.26, l * 0.04), l, blanc, true)
				_enneiger(c, Rect2(l * 0.07, -l * 0.2, l * 0.26, l * 0.04), l, blanc, true)


## 🎨 Un cube translucide avec son contour, centré sur son origine
func _dessiner_cube(c: CanvasItem, t: float, couleur: Color) -> void:
	if neige:
		# ❄️ Cube pris dans la glace : couleur givrée, et un reflet en biais dans un coin
		var glace := couleur.lerp(GIVRE, 0.45)
		c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(glace, 0.26))
		c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(glace, 0.7), false, 2.0)
		c.draw_line(Vector2(-t * 0.3, -t * 0.08), Vector2(-t * 0.08, -t * 0.3), Color(1.0, 1.0, 1.0, 0.7), 1.5, true)
		return
	c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(couleur, 0.2))
	c.draw_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(couleur, 0.55), false, 2.0)
