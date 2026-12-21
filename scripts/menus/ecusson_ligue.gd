extends RefCounted
## 🎨 L'écusson d'une ligue, dessiné par code : chaque ligue a sa silhouette et son motif, tirés
## de son royaume (feuille et pousse, coquille et vague, arche et dunes, cristal, flamme, enseigne
## au néon, soleil d'éclipse, blason couronné). La division se lit sur la plaque du bas : trois,
## deux puis une barre (III, II, I), avec un liseré clair à partir de II et un éclat en I.
## Tout tient dans un cercle de 1,1 fois le rayon autour du centre.
## Utilisé par scripts/menus/panneau_ligues.gd (et le menu principal, à 18 px de rayon).

const LIGUES := preload("res://scripts/coeur/ligues.gd")
const NUIT := Color(0.06, 0.04, 0.12)
## 🎨 Le fond du médaillon (derrière le motif) et la teinte claire du motif, ligue par ligue
const FONDS := [Color("2a5426"), Color("124a73"), Color("8f4720"), Color("275f8a"), Color("741a12"), Color("1c0b33"), Color("191240"), Color("74460c")]
const CLAIRS := [Color("e6f8b4"), Color("dcf5ff"), Color("ffe4a0"), Color("ffffff"), Color("ffd35a"), Color("7df6ff"), Color("fff0c2"), Color("fff3c0")]


## 🎨 Dessine l'écusson du palier donné (1 = Brindille III) ; « eteint » = ligue pas encore
## atteinte, réduite à une silhouette sombre
static func dessiner(c: CanvasItem, centre: Vector2, rayon: float, palier: int, eteint := false) -> void:
	var ligue: int = LIGUES.indice(palier)
	var division: int = LIGUES.division(palier)
	var base: Color = _e(LIGUES.couleur(palier), eteint)
	var fond: Color = _e(FONDS[ligue], eteint)
	var clair: Color = _e(CLAIRS[ligue], eteint)
	var encre: Color = _e(Color(LIGUES.couleur(palier)).darkened(0.8), eteint)
	var petit := rayon < 26.0
	var epais := maxf(1.5, rayon * 0.085)
	var forme := _silhouette(ligue)
	var coeur := Vector2(0.0, 0.12) if ligue == 4 else Vector2.ZERO
	var champ := _echelle(forme, 0.74, coeur)
	if ligue == 6:
		champ = _cercle(0.64, 0.64, 28)
	elif ligue == 4:
		champ = _echelle(_flamme(false), 0.72, Vector2(0.0, 0.16))
	# 🎨 Ombre portée, corps, médaillon, contour
	c.draw_colored_polygon(_pts(forme, centre + Vector2(0.0, rayon * 0.08), rayon), Color(0.0, 0.0, 0.0, 0.35))
	c.draw_colored_polygon(_pts(forme, centre, rayon), fond if ligue == 5 else base)
	if ligue != 5:
		c.draw_colored_polygon(_pts(champ, centre, rayon), fond)
	_contour(c, _pts(forme, centre, rayon), encre, epais)
	if ligue == 7:
		# 👑 Les perles au bout des trois pointes
		for p: Vector2 in [Vector2(-0.84, -0.98), Vector2(0.0, -1.06), Vector2(0.84, -0.98)]:
			c.draw_circle(centre + p * rayon, rayon * 0.1, encre)
			c.draw_circle(centre + p * rayon, rayon * 0.1 - epais * 0.5, clair)
	_motif(c, centre, rayon, ligue, base, clair, fond, petit, eteint)
	# 🏅 Divisions II et I : un liseré clair autour du médaillon ; division I : un éclat en plus
	if division <= 2 and ligue != 5:
		_contour(c, _pts(champ, centre, rayon), clair, maxf(1.0, rayon * 0.045))
	elif division <= 2:
		_contour(c, _pts(_echelle(forme, 0.7, coeur), centre, rayon), Color(clair, clair.a * 0.8), maxf(1.0, rayon * 0.035))
	_plaque(c, centre, rayon, division, base, clair, petit)
	if division == 1 and not eteint:
		_eclat(c, centre + (Vector2(0.45, -0.92) if ligue == 7 else Vector2(0.72, -0.7)) * rayon, rayon * 0.3)


## 🎨 La couleur telle quelle, ou sa version éteinte : un violet-nuit plus ou moins sombre
static func _e(couleur: Color, eteint: bool) -> Color:
	if not eteint:
		return couleur
	var t := Color(0.11, 0.09, 0.19).lerp(Color(0.3, 0.27, 0.43), couleur.get_luminance())
	t.a = couleur.a
	return t


## 📐 Des points en unités d'écusson (rayon 1) vers l'écran
static func _pts(forme: PackedVector2Array, centre: Vector2, rayon: float) -> PackedVector2Array:
	var sortie := PackedVector2Array()
	for p in forme:
		sortie.append(centre + p * rayon)
	return sortie


static func _echelle(forme: PackedVector2Array, facteur: float, autour: Vector2) -> PackedVector2Array:
	var sortie := PackedVector2Array()
	for p in forme:
		sortie.append(autour + (p - autour) * facteur)
	return sortie


static func _cercle(rx: float, ry: float, n: int) -> PackedVector2Array:
	var sortie := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		sortie.append(Vector2(cos(a) * rx, sin(a) * ry))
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


static func _contour(c: CanvasItem, points: PackedVector2Array, couleur: Color, largeur: float) -> void:
	var ferme := points.duplicate()
	ferme.append(points[0])
	ferme.append(points[1]) # (un point de plus : le raccord du départ est net)
	c.draw_polyline(ferme, couleur, largeur, true)


## 🎨 La silhouette de chaque ligue, en unités d'écusson (y vers le bas)
static func _silhouette(ligue: int) -> PackedVector2Array:
	var f := PackedVector2Array()
	match ligue:
		0: # 🌱 Brindille : une feuille, pointes légèrement penchées
			var n := 14
			for i in n + 1:
				var t := lerpf(-1.0, 1.0, float(i) / float(n))
				f.append(Vector2(0.8 * pow(cos(t * PI * 0.5), 0.75) - 0.1 * t * t * t, t))
			for i in range(n - 1, 0, -1):
				var t := lerpf(-1.0, 1.0, float(i) / float(n))
				f.append(Vector2(-0.8 * pow(cos(t * PI * 0.5), 0.75) - 0.1 * t * t * t, t))
		1: # 🌊 Marée : une coquille ronde au bord festonné
			for i in 64:
				var a := TAU * float(i) / 64.0
				var r := 0.9 + 0.07 * cos(a * 8.0)
				f.append(Vector2(cos(a), sin(a)) * r)
		2: # 🏜️ Dunes : une arche en ogive, comme une porte du désert
			f.append(Vector2(-0.8, 0.9))
			for i in 21:
				var a := PI - PI * float(i) / 20.0
				f.append(Vector2(0.8 * cos(a), -0.15 - 0.72 * sin(a) - 0.13 * pow(1.0 - absf(cos(a)), 2.0)))
			f.append(Vector2(0.8, 0.9))
		3: # ❄️ Givre : un cristal à six côtés
			for i in 6:
				var a := -PI * 0.5 + TAU * float(i) / 6.0
				f.append(Vector2(0.9 * cos(a), sin(a)))
		4: # 🔥 Braise : une flamme, avec une petite langue sur le côté
			f = _flamme(true)
		5: # 💡 Néon : une enseigne aux coins arrondis
			var coins := [Vector2(0.66, -0.52), Vector2(0.66, 0.52), Vector2(-0.66, 0.52), Vector2(-0.66, -0.52)]
			for k in 4:
				for i in 7:
					var a := -PI * 0.5 + PI * 0.5 * float(k) + PI * 0.5 * float(i) / 6.0
					f.append(Vector2(coins[k]) + Vector2(cos(a), sin(a)) * 0.28)
		6: # 🌘 Éclipse : un soleil à douze rayons
			for i in 24:
				var a := -PI * 0.5 + TAU * float(i) / 24.0
				f.append(Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.76))
		_: # 👑 Couronne : un blason dont le haut est une couronne à trois pointes
			f = PackedVector2Array([
				Vector2(-0.84, -0.98), Vector2(-0.44, -0.58), Vector2(0.0, -1.06), Vector2(0.44, -0.58),
				Vector2(0.84, -0.98), Vector2(0.84, 0.1), Vector2(0.72, 0.48), Vector2(0.44, 0.78),
				Vector2(0.0, 1.0), Vector2(-0.44, 0.78), Vector2(-0.72, 0.48), Vector2(-0.84, 0.1),
			])
	return f


## 🎨 Le motif au cœur de l'écusson
static func _motif(c: CanvasItem, centre: Vector2, r: float, ligue: int, base: Color, clair: Color, fond: Color, petit: bool, eteint: bool) -> void:
	match ligue:
		0: # 🌱 Une pousse : la tige et ses deux feuilles
			c.draw_polyline(_pts(PackedVector2Array([Vector2(0.03, 0.52), Vector2(0.0, 0.25), Vector2(-0.02, -0.02)]), centre, r), clair, maxf(1.5, r * 0.09), true)
			c.draw_colored_polygon(_pts(_feuille(Vector2(-0.02, 0.06), -2.5, 0.5, 0.15), centre, r), base.lightened(0.25))
			c.draw_colored_polygon(_pts(_feuille(Vector2(-0.02, 0.02), -0.8, 0.62, 0.17), centre, r), clair)
		1: # 🌊 Une grande vague qui s'enroule, son écume, et l'eau dessous
			var vague := _lisse(PackedVector2Array([
				Vector2(-0.56, 0.4), Vector2(-0.52, 0.14), Vector2(-0.4, -0.16), Vector2(-0.2, -0.4),
				Vector2(0.08, -0.5), Vector2(0.34, -0.42), Vector2(0.5, -0.24), Vector2(0.52, -0.04),
				Vector2(0.38, -0.2), Vector2(0.2, -0.27), Vector2(0.02, -0.2), Vector2(-0.08, -0.04),
				Vector2(-0.06, 0.14), Vector2(0.08, 0.27), Vector2(0.3, 0.34), Vector2(0.56, 0.4),
			]), 2)
			c.draw_colored_polygon(_pts(vague, centre, r), clair)
			if not petit:
				c.draw_circle(centre + Vector2(0.34, -0.02) * r, r * 0.05, clair)
				c.draw_circle(centre + Vector2(0.24, 0.1) * r, r * 0.035, clair)
			var eau := PackedVector2Array()
			for i in 13:
				var x := lerpf(-0.5, 0.5, float(i) / 12.0)
				eau.append(Vector2(x, 0.47 + 0.03 * sin(x * 12.0)))
			c.draw_polyline(_pts(eau, centre, r), base.lightened(0.2), maxf(1.2, r * 0.07), true)
		2: # 🏜️ Le soleil et deux dunes
			c.draw_circle(centre + Vector2(0.2, -0.4) * r, r * 0.17, clair)
			var loin := PackedVector2Array([Vector2(0.59, 0.66), Vector2(-0.59, 0.66)])
			var pres := PackedVector2Array([Vector2(0.59, 0.66), Vector2(-0.59, 0.66)])
			for i in 13:
				var x := lerpf(-0.59, 0.59, float(i) / 12.0)
				loin.append(Vector2(x, 0.05 - 0.15 * cos((x + 0.3) * 3.4)))
				pres.append(Vector2(x, 0.3 - 0.16 * cos((x - 0.38) * 3.0)))
			c.draw_colored_polygon(_pts(loin, centre, r), base.darkened(0.12))
			c.draw_colored_polygon(_pts(pres, centre, r), clair.darkened(0.06))
		3: # ❄️ Trois cristaux, le grand au milieu
			var haut := Vector2(0.0, -0.08)
			for cote: float in [-1.0, 1.0]:
				var eclat := PackedVector2Array([Vector2(0.38, -0.12), Vector2(0.5, 0.04), Vector2(0.5, 0.36), Vector2(0.38, 0.48), Vector2(0.26, 0.36), Vector2(0.26, 0.04)])
				for i in eclat.size():
					eclat[i] = Vector2(eclat[i].x * cote, eclat[i].y + (0.0 if cote < 0.0 else 0.06)) + haut
				c.draw_colored_polygon(_pts(eclat, centre, r), base)
			c.draw_colored_polygon(_pts(PackedVector2Array([Vector2(0.0, -0.56), Vector2(0.21, -0.28), Vector2(0.21, 0.3), Vector2(0.0, 0.52), Vector2(-0.21, 0.3), Vector2(-0.21, -0.28)]), centre + haut * r, r), clair)
			c.draw_colored_polygon(_pts(PackedVector2Array([Vector2(0.0, -0.56), Vector2(0.0, 0.52), Vector2(-0.21, 0.3), Vector2(-0.21, -0.28)]), centre + haut * r, r), base.lerp(fond, 0.15))
		4: # 🔥 La flamme du dedans, et son cœur
			var flamme := _flamme(false)
			c.draw_colored_polygon(_pts(_echelle(flamme, 0.5, Vector2(0.0, 0.3)), centre, r), clair)
			c.draw_colored_polygon(_pts(_echelle(flamme, 0.25, Vector2(0.02, 0.44)), centre, r), _e(Color("fff6d8"), eteint))
		5: # 💡 Le tube du cadre et un éclair, allumés
			var rose := _e(Color("ff9ce9"), eteint)
			var cadre := _pts(_echelle(_silhouette(5), 0.86, Vector2.ZERO), centre, r)
			if not eteint:
				_contour(c, cadre, Color(base, 0.3), r * 0.2)
			_contour(c, cadre, base, maxf(1.5, r * 0.08))
			if not petit:
				_contour(c, cadre, rose, r * 0.025)
			var trace := PackedVector2Array([Vector2(0.12, -0.6), Vector2(-0.3, -0.02), Vector2(-0.04, -0.02), Vector2(-0.14, 0.42), Vector2(0.3, -0.18), Vector2(0.04, -0.18)])
			var eclair := _pts(trace, centre, r)
			if not eteint:
				c.draw_colored_polygon(_pts(_echelle(trace, 1.35, Vector2(0.0, -0.09)), centre, r), Color(clair, 0.16))
			c.draw_colored_polygon(eclair, Color(clair, clair.a * (0.9 if petit else 0.3)))
			_contour(c, eclair, clair, maxf(1.2, r * 0.065))
		6: # 🌘 La lune devant le soleil : il n'en reste qu'un croissant de lumière
			var milieu := centre + Vector2(0.0, -0.06) * r
			c.draw_circle(milieu, r * 0.56, Color(base, base.a * 0.55))
			c.draw_circle(milieu, r * 0.48, clair)
			c.draw_circle(milieu + Vector2(0.09, -0.07) * r, r * 0.43, _e(Color("0d0921"), eteint))
			if not petit and not eteint:
				_eclat(c, milieu + Vector2(-0.36, 0.3) * r, r * 0.16)
		_: # 👑 La couronne et ses pierres
			var bas := Vector2(0.0, 0.1)
			var couronne := PackedVector2Array([Vector2(-0.38, 0.3), Vector2(-0.44, -0.24), Vector2(-0.2, 0.0), Vector2(0.0, -0.36), Vector2(0.2, 0.0), Vector2(0.44, -0.24), Vector2(0.38, 0.3)])
			c.draw_colored_polygon(_pts(couronne, centre + bas * r, r), clair)
			c.draw_line(centre + (bas + Vector2(-0.36, 0.2)) * r, centre + (bas + Vector2(0.36, 0.2)) * r, base.darkened(0.25), maxf(1.0, r * 0.05), true)
			if not petit:
				c.draw_circle(centre + (bas + Vector2(0.0, 0.07)) * r, r * 0.06, _e(Color("ff6b5e"), eteint))
				for p: Vector2 in [Vector2(-0.44, -0.24), Vector2(0.0, -0.36), Vector2(0.44, -0.24)]:
					c.draw_circle(centre + (bas + p) * r, r * 0.055, clair)


## 🔥 La flamme : avec sa petite langue sur le côté (silhouette) ou toute simple (dedans)
static func _flamme(langue: bool) -> PackedVector2Array:
	var f := PackedVector2Array([
		Vector2(0.14, -1.06), Vector2(0.3, -0.72), Vector2(0.56, -0.38), Vector2(0.78, 0.0),
		Vector2(0.84, 0.36), Vector2(0.7, 0.72), Vector2(0.4, 0.95), Vector2(0.0, 1.02),
		Vector2(-0.4, 0.95), Vector2(-0.7, 0.72), Vector2(-0.84, 0.36), Vector2(-0.8, 0.02),
	])
	if langue:
		f.append_array(PackedVector2Array([Vector2(-0.74, -0.3), Vector2(-0.66, -0.62), Vector2(-0.6, -0.86), Vector2(-0.52, -0.6), Vector2(-0.4, -0.4), Vector2(-0.24, -0.6), Vector2(-0.04, -0.86)]))
	else:
		f.append_array(PackedVector2Array([Vector2(-0.62, -0.32), Vector2(-0.32, -0.62), Vector2(-0.04, -0.86)]))
	return _lisse(f, 2)


## 🌱 Une feuille en amande : part de « pied », dans la direction « angle »
static func _feuille(pied: Vector2, angle: float, longueur: float, largeur: float) -> PackedVector2Array:
	var f := PackedVector2Array()
	var axe := Vector2(cos(angle), sin(angle))
	var travers := Vector2(-axe.y, axe.x)
	var n := 8
	for i in n + 1:
		var t := float(i) / float(n)
		f.append(pied + axe * longueur * t + travers * largeur * sin(t * PI))
	for i in range(n - 1, 0, -1):
		var t := float(i) / float(n)
		f.append(pied + axe * longueur * t - travers * largeur * sin(t * PI))
	return f


## 🏅 La plaque du bas et ses barres : III, II ou I
static func _plaque(c: CanvasItem, centre: Vector2, r: float, division: int, base: Color, clair: Color, petit: bool) -> void:
	var plaque := _pts(PackedVector2Array([Vector2(-0.46, 0.53), Vector2(0.46, 0.53), Vector2(0.62, 0.81), Vector2(0.46, 1.09), Vector2(-0.46, 1.09), Vector2(-0.62, 0.81)]), centre, r)
	c.draw_colored_polygon(plaque, NUIT)
	_contour(c, plaque, base, maxf(1.0, r * 0.05))
	var large := maxf(1.6, r * 0.085)
	var haut := r * 0.3
	var pas := maxf(large * 2.1, r * 0.21)
	for k in division:
		var x := centre.x + (float(k) - float(division - 1) * 0.5) * pas
		c.draw_rect(Rect2(x - large * 0.5, centre.y + r * 0.81 - haut * 0.5, large, haut), clair)
	if not petit:
		# 🏅 (les empattements du chiffre romain, seulement quand il y a la place)
		var demi := float(division - 1) * 0.5 * pas + large * 1.1
		var fin := maxf(1.0, r * 0.035)
		for cote: float in [-1.0, 1.0]:
			var y := centre.y + r * 0.81 + cote * haut * 0.5
			c.draw_line(Vector2(centre.x - demi, y), Vector2(centre.x + demi, y), clair, fin)


## ✨ Un éclat à quatre branches
static func _eclat(c: CanvasItem, ou: Vector2, taille: float) -> void:
	var etoile := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		etoile.append(ou + Vector2(cos(a), sin(a)) * (taille if i % 2 == 0 else taille * 0.28))
	c.draw_colored_polygon(etoile, Color(0.2, 0.12, 0.02, 0.55))
	for i in 8:
		etoile[i] = ou + (etoile[i] - ou) * 0.78
	c.draw_colored_polygon(etoile, Color.WHITE)
