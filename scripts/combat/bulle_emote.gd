extends Node2D
## 💬 La bulle d'émoji du jeu en ligne : un petit dessin (pas un émoji Unicode, qui s'affiche mal
## selon la plateforme) dans une bulle au liseré de la couleur du joueur. Elle surgit avec un
## rebond, flotte, puis s'efface et se libère toute seule, en 2 secondes de temps réel (elle vit
## même si le jeu est en pause ou ralenti).
## Emploi :
##   var b := BULLE.new(); b.numero = n; b.couleur = couleur_du_joueur
##   perso.get_parent().add_child(b); b.global_position = tete
## La pointe de la bulle est à l'origine du nœud : « tete » est donc le point juste au-dessus
## de la tête. Facultatif : b.cible = perso, et la bulle suit le combattant.
## L'icône seule (bouton tactile, sélecteur) : dessiner_icone(c, centre, taille, n).

const NOMBRE := 4
const NOMS: Array[String] = ["Bien joué", "Rire", "Grr", "Oups"]
const DUREE := 2.0 ## ⏱️ vie totale, en secondes réelles
const ENTREE := 0.22 ## ⏱️ le rebond d'apparition
const SORTIE := 0.25 ## ⏱️ l'effacement final
const TAILLE_ICONE := 42.0
const LARGEUR := 62.0
const HAUTEUR := 58.0
const QUEUE := 11.0 ## 📐 hauteur de la pointe, sous la bulle
const ENCRE := Color(0.1, 0.03, 0.08) ## 🎨 la même encre que les chiffres de dégâts
const PAPIER := Color("fff8e6")
const JAUNE := Color("ffd23f")
const ROUGE := Color("ff5a45")
const BLEU := Color("6ec3ff")

## 💬 Quel émoji : 1 « Bien joué », 2 « Rire », 3 « Grr », 4 « Oups »
var numero := 1
## 🎨 La couleur du joueur qui parle : le liseré de la bulle
var couleur := Color.WHITE
## 🏃 Facultatif : le combattant à suivre (la bulle garde l'écart qu'elle avait au départ)
var cible: Node2D = null

var _depart := 0
var _ecart := Vector2.ZERO
var _ecart_pris := false


## 💬 Le nom court de l'émoji (pour l'écran d'aide), n de 1 à NOMBRE
static func nom(n: int) -> String:
	return NOMS[clampi(n, 1, NOMBRE) - 1]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 7
	_depart = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	# 🏃 Suit le combattant, s'il a été donné et qu'il existe encore
	if cible != null and is_instance_valid(cible):
		if not _ecart_pris:
			_ecart = global_position - cible.global_position
			_ecart_pris = true
		global_position = cible.global_position + _ecart
	if _age() >= DUREE:
		queue_free()
		return
	queue_redraw()


## ⏱️ L'âge en secondes réelles (l'horloge du système : ni la pause ni le ralenti ne comptent)
func _age() -> float:
	return float(Time.get_ticks_msec() - _depart) / 1000.0


func _draw() -> void:
	var t := _age()
	# 🎈 Apparition : grossit en dépassant un peu (rebond) ; sortie : rétrécit et s'efface
	var grosseur := 1.0
	var opacite := 1.0
	if t < ENTREE:
		var k := t / ENTREE
		grosseur = maxf(0.05, 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0))
		opacite = minf(1.0, k * 3.0)
	elif t > DUREE - SORTIE:
		var k := clampf((DUREE - t) / SORTIE, 0.0, 1.0)
		grosseur = 0.7 + 0.3 * k
		opacite = k
	modulate.a = opacite
	# 🎈 Flotte : monte doucement et se balance un peu
	var montee := -8.0 * smoothstep(0.0, DUREE, t) + 1.5 * sin(t * 5.0)
	var penche := 0.05 * sin(t * 3.4)
	draw_set_transform(Vector2(0.0, montee), penche, Vector2(grosseur, grosseur))
	_dessiner_bulle()
	# 🎭 Chaque émoji a son petit geste : le pouce se dresse, le rire sautille, la colère
	# tremble, la gêne se balance
	var milieu := Vector2(0.0, -QUEUE - HAUTEUR * 0.5)
	var geste := Vector2.ZERO
	var angle := 0.0
	match clampi(numero, 1, NOMBRE):
		1:
			angle = -0.35 * maxf(0.0, 1.0 - t / 0.45) + 0.06 * sin(t * 7.0)
		2:
			geste.y = -2.2 * absf(sin(t * 13.0))
			angle = 0.06 * sin(t * 13.0)
		3:
			geste.x = 1.6 * sin(t * 46.0)
		_:
			angle = 0.1 * sin(t * 6.0)
	var base := Transform2D(penche, Vector2(grosseur, grosseur), 0.0, Vector2(0.0, montee))
	draw_set_transform_matrix(base * Transform2D(angle, milieu + geste))
	dessiner_icone(self, Vector2.ZERO, TAILLE_ICONE, numero)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 💬 La bulle : ombre, trait d'encre, papier, puis le liseré à la couleur du joueur
func _dessiner_bulle() -> void:
	var forme := _forme_bulle()
	var ombre := PackedVector2Array()
	for p in forme:
		ombre.append(p + Vector2(0.0, 4.0))
	draw_colored_polygon(ombre, Color(0.0, 0.0, 0.0, 0.28))
	_contour(self, forme, ENCRE, 11.0)
	draw_colored_polygon(forme, PAPIER)
	_contour(self, forme, couleur, 6.0)


## 📐 Le tour de la bulle : un rectangle très arrondi et sa pointe, qui touche l'origine
static func _forme_bulle() -> PackedVector2Array:
	var f := PackedVector2Array()
	var coin := 20.0
	var bas := -QUEUE
	var haut := -QUEUE - HAUTEUR
	var demi := LARGEUR * 0.5
	var centres: Array[Vector2] = [
		Vector2(demi - coin, haut + coin), Vector2(demi - coin, bas - coin),
		Vector2(-demi + coin, bas - coin), Vector2(-demi + coin, haut + coin),
	]
	for k in 4:
		for i in 8:
			var a := -PI * 0.5 + PI * 0.5 * float(k) + PI * 0.5 * float(i) / 7.0
			f.append(centres[k] + Vector2(cos(a), sin(a)) * coin)
		if k == 1:
			# 📐 (la pointe, entre les deux coins du bas, un peu de travers)
			f.append(Vector2(10.0, bas))
			f.append(Vector2(0.0, 0.0))
			f.append(Vector2(-4.0, bas))
	return f


## 🎨 Dessine l'icône seule de l'émoji n (1 à NOMBRE) sur « c », dans un carré de côté
## « taille » centré sur « centre » : pour la bulle, un bouton tactile, un sélecteur
static func dessiner_icone(c: CanvasItem, centre: Vector2, taille: float, n: int) -> void:
	var r := taille * 0.5
	var epais := maxf(1.5, r * 0.11)
	var petit := taille < 30.0
	match clampi(n, 1, NOMBRE):
		1:
			_pouce(c, centre, r, epais, petit)
		2:
			_rire(c, centre, r, epais, petit)
		3:
			_colere(c, centre, r, epais, petit)
		_:
			_oups(c, centre, r, epais, petit)


## 👍 « Bien joué » : un pouce levé, la manchette bleue
static func _pouce(c: CanvasItem, o: Vector2, r: float, epais: float, petit: bool) -> void:
	var manchette := _pts(PackedVector2Array([Vector2(-0.9, -0.02), Vector2(-0.46, -0.02), Vector2(-0.46, 0.84), Vector2(-0.9, 0.84)]), o, r)
	c.draw_colored_polygon(manchette, BLEU)
	_contour(c, manchette, ENCRE, epais)
	var main := _pts(_lisse(PackedVector2Array([
		Vector2(-0.46, 0.0), Vector2(-0.2, -0.2), Vector2(-0.08, -0.56), Vector2(-0.06, -0.86),
		Vector2(0.14, -1.0), Vector2(0.36, -0.86), Vector2(0.36, -0.5), Vector2(0.3, -0.24),
		Vector2(0.76, -0.24), Vector2(0.92, -0.08), Vector2(0.84, 0.1), Vector2(0.9, 0.28),
		Vector2(0.8, 0.46), Vector2(0.8, 0.64), Vector2(0.64, 0.84), Vector2(-0.46, 0.84),
	]), 2), o, r)
	c.draw_colored_polygon(main, JAUNE)
	_contour(c, main, ENCRE, epais)
	# 👍 Les doigts repliés
	var fin := epais * (1.0 if petit else 0.8)
	for d: Vector2 in [Vector2(0.1, 0.84), Vector2(0.34, 0.82), Vector2(0.58, 0.74)]:
		c.draw_line(o + Vector2(0.34, d.x) * r, o + Vector2(d.y, d.x) * r, ENCRE, fin, true)
	if not petit:
		# ✨ Un reflet sur le pouce
		c.draw_line(o + Vector2(0.1, -0.78) * r, o + Vector2(0.08, -0.5) * r, Color(1.0, 1.0, 1.0, 0.7), epais * 0.8, true)


## 😆 « Rire » : les yeux plissés, la bouche grande ouverte, deux larmes de rire
static func _rire(c: CanvasItem, o: Vector2, r: float, epais: float, petit: bool) -> void:
	_visage(c, o, r, JAUNE, epais)
	# 😆 Les yeux fermés en chevrons : > <
	for cote: float in [-1.0, 1.0]:
		var oeil := PackedVector2Array([Vector2(0.6 * cote, -0.42), Vector2(0.22 * cote, -0.22), Vector2(0.6 * cote, -0.04)])
		c.draw_polyline(_pts(oeil, o, r), ENCRE, epais * 1.15, true)
	# 😆 La bouche : un demi-disque, les dents en haut, la langue en bas
	var bouche := PackedVector2Array()
	for i in 17:
		var a := PI * float(i) / 16.0
		bouche.append(Vector2(0.56 * cos(a), 0.08 + 0.56 * sin(a)))
	c.draw_colored_polygon(_pts(bouche, o, r), Color("5a1220"))
	c.draw_colored_polygon(_pts(_ovale(Vector2(0.0, 0.47), 0.3, 0.15), o, r), Color("ff6f7d"))
	c.draw_rect(Rect2(o + Vector2(-0.5, 0.08) * r, Vector2(1.0, 0.15) * r), Color.WHITE)
	_contour(c, _pts(bouche, o, r), ENCRE, epais)
	# 💧 Les larmes de rire, qui débordent du visage
	for cote: float in [-1.0, 1.0]:
		var larme := _pts(_goutte(Vector2(0.84 * cote, 0.02), 0.15, 0.5 * cote), o, r)
		c.draw_colored_polygon(larme, BLEU)
		if not petit:
			_contour(c, larme, ENCRE, epais * 0.7)


## 😠 « Grr » : tout rouge, les sourcils froncés, les dents serrées
static func _colere(c: CanvasItem, o: Vector2, r: float, epais: float, petit: bool) -> void:
	_visage(c, o, r, ROUGE, epais)
	for cote: float in [-1.0, 1.0]:
		c.draw_circle(o + Vector2(0.34 * cote, -0.08) * r, r * 0.19, Color.WHITE, true, -1.0, true)
		c.draw_circle(o + Vector2(0.3 * cote, -0.04) * r, r * 0.09, ENCRE, true, -1.0, true)
		# 😠 (le sourcil, épais, qui plonge vers le nez et coupe le haut de l'œil)
		c.draw_line(o + Vector2(0.66 * cote, -0.52) * r, o + Vector2(0.1 * cote, -0.2) * r, ENCRE, epais * 1.7, true)
	# 😬 Les dents serrées
	var dents := PackedVector2Array([Vector2(-0.44, 0.26), Vector2(0.44, 0.26), Vector2(0.5, 0.44), Vector2(0.44, 0.62), Vector2(-0.44, 0.62), Vector2(-0.5, 0.44)])
	c.draw_colored_polygon(_pts(dents, o, r), Color.WHITE)
	var fin := epais * 0.75
	c.draw_line(o + Vector2(-0.47, 0.44) * r, o + Vector2(0.47, 0.44) * r, ENCRE, fin, true)
	for x: float in ([0.0] if petit else [-0.2, 0.0, 0.2]):
		c.draw_line(o + Vector2(x, 0.28) * r, o + Vector2(x, 0.6) * r, ENCRE, fin, true)
	_contour(c, _pts(dents, o, r), ENCRE, epais)
	if not petit:
		# 💢 La veine de colère, en haut à droite : quatre crochets autour d'un vide
		var ou := o + Vector2(0.74, -0.74) * r
		for k in 4:
			var a := PI * 0.5 * float(k)
			var coude := PackedVector2Array([Vector2(0.07, 0.24), Vector2(0.07, 0.07), Vector2(0.24, 0.07)])
			var crochet := PackedVector2Array()
			for p in coude:
				crochet.append(ou + p.rotated(a) * r)
			c.draw_polyline(crochet, ENCRE, epais * 1.9, true)
			c.draw_polyline(crochet, Color("ffe14d"), epais * 0.8, true)


## 😅 « Oups » : le front qui pâlit, les yeux ronds, une petite bouche et la goutte de sueur
static func _oups(c: CanvasItem, o: Vector2, r: float, epais: float, petit: bool) -> void:
	var rayon := 0.86
	c.draw_circle(o, r * rayon, JAUNE, true, -1.0, true)
	# 😰 Le front bleu : la calotte du disque au-dessus d'une corde
	var calotte := PackedVector2Array()
	var ouverture := 1.12
	for i in 17:
		var a := -PI * 0.5 - ouverture + 2.0 * ouverture * float(i) / 16.0
		calotte.append(Vector2(cos(a), sin(a)) * rayon)
	c.draw_colored_polygon(_pts(calotte, o, r), Color("8fd0ff"))
	c.draw_arc(o, r * rayon, 0.0, TAU, 40, ENCRE, epais, true)
	for cote: float in [-1.0, 1.0]:
		c.draw_circle(o + Vector2(0.33 * cote, -0.1) * r, r * 0.23, ENCRE, true, -1.0, true)
		c.draw_circle(o + Vector2(0.33 * cote, -0.1) * r, r * 0.23 - epais * 0.6, Color.WHITE, true, -1.0, true)
		c.draw_circle(o + Vector2(0.33 * cote, -0.08) * r, r * 0.08, ENCRE, true, -1.0, true)
		# 😟 (le sourcil inquiet : il remonte vers le milieu)
		c.draw_line(o + Vector2(0.62 * cote, -0.44) * r, o + Vector2(0.22 * cote, -0.6) * r, ENCRE, epais * 1.2, true)
	# 😬 La bouche crispée : une petite vague
	var vague := PackedVector2Array()
	for i in 13:
		var x := lerpf(-0.36, 0.36, float(i) / 12.0)
		vague.append(Vector2(x, 0.46 + 0.07 * sin(x * 17.5)))
	c.draw_polyline(_pts(vague, o, r), ENCRE, epais * 1.15, true)
	# 💧 La grosse goutte de sueur, sur la tempe
	var goutte := _pts(_goutte(Vector2(0.76, -0.5), 0.2 if petit else 0.19, 0.0), o, r)
	c.draw_colored_polygon(goutte, Color("4aa8ff"))
	_contour(c, goutte, ENCRE, epais * 0.85)
	if not petit:
		c.draw_circle(o + Vector2(0.71, -0.47) * r, r * 0.05, Color(1.0, 1.0, 1.0, 0.85), true, -1.0, true)


## 🙂 Le rond d'un visage : la couleur, un reflet en haut, le trait d'encre
static func _visage(c: CanvasItem, o: Vector2, r: float, teinte: Color, epais: float) -> void:
	c.draw_circle(o, r * 0.86, teinte, true, -1.0, true)
	c.draw_arc(o, r * 0.68, PI * 1.12, PI * 1.42, 8, Color(1.0, 1.0, 1.0, 0.45), epais * 0.9, true)
	c.draw_arc(o, r * 0.86, 0.0, TAU, 40, ENCRE, epais, true)


## 💧 Une goutte : ronde en bas, pointue en haut, penchée de « angle »
static func _goutte(centre: Vector2, taille: float, angle: float) -> PackedVector2Array:
	var f := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		var haut := maxf(0.0, cos(a))
		var p := Vector2(sin(a) * (1.0 - 0.45 * haut * haut), -cos(a) * (1.0 + 0.9 * haut * haut * haut) + 0.3)
		f.append(centre + p.rotated(angle) * taille)
	return f


static func _ovale(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var f := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		f.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return f


## 📐 Des points en unités d'icône (demi-côté 1) vers l'écran
static func _pts(forme: PackedVector2Array, centre: Vector2, r: float) -> PackedVector2Array:
	var sortie := PackedVector2Array()
	for p in forme:
		sortie.append(centre + p * r)
	return sortie


## 📐 Arrondit les angles d'un polygone fermé (coins coupés au quart, « fois » passes)
static func _lisse(forme: PackedVector2Array, fois: int) -> PackedVector2Array:
	var actuel := forme
	for _k in fois:
		var suivant := PackedVector2Array()
		for i in actuel.size():
			var a := actuel[i]
			var b := actuel[(i + 1) % actuel.size()]
			suivant.append(a.lerp(b, 0.25))
			suivant.append(a.lerp(b, 0.75))
		actuel = suivant
	return actuel


static func _contour(c: CanvasItem, points: PackedVector2Array, teinte: Color, largeur: float) -> void:
	var ferme := points.duplicate()
	ferme.append(points[0])
	ferme.append(points[1]) # 📐 (un point de plus : le raccord du départ est net)
	c.draw_polyline(ferme, teinte, largeur, true)
