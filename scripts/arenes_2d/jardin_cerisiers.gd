extends "res://scripts/arenes_2d/arene_2d.gd"
## 🌸 Jardin des cerisiers (terrain 2D) : un matin de printemps dans un jardin suspendu, façon
## estampe. Ciel céladon qui tourne à la crème, grand soleil corail, pitons rocheux noyés de
## brume sur quatre plans, une pagode au loin. Sur la terrasse de dalles : un bosquet de bambous
## qui ploie au vent à gauche, un vieux cerisier en fleurs à droite, un torii au centre (sa
## poutre est la plateforme haute) et deux portiques à toit de tuiles (les plateformes basses).
## Les pétales tombent en tournoyant, les lanternes de papier se balancent.

const CIEL_HAUT := Color("8fc0c0")
const CIEL_BAS := Color("f7e6cc")
const SOLEIL := Color("f29a80")
const BRUME := Color("f8efe0")
const MONTS := [Color("b7d3ce"), Color("93b9b8"), Color("6f9fa0"), Color("5b8f7c")]
const PAGODE := Color("7ea5aa")
const PAGODE_TOIT := Color("5f8a93")
const TERRE := Color("6a5648")
const TERRE_SOMBRE := Color("524238")
const ROCHE := Color("8b7c6a")
const DALLE := Color("cbc2ad")
const DALLE_CLAIRE := Color("efe8d6")
const DALLE_JOINT := Color("9d927d")
const MOUSSE := Color("6fa04c")
const MOUSSE_CLAIRE := Color("9bc566")
const LAQUE := Color("cf3a2e")
const LAQUE_SOMBRE := Color("96261f")
const TUILE := Color("3d4c5a")
const TUILE_SOMBRE := Color("28323d")
const TUILE_CLAIRE := Color("8498a8")
const PIERRE := Color("a3a8a4")
const PIERRE_SOMBRE := Color("767d7c")
const PAPIER := Color("ffdc8c")
const ENCRE := Color("2c2629")
const TRONC := Color("3b2630")
const TRONC_CLAIR := Color("5e3d47")
const FLEUR_OMBRE := Color("d9719d")
const FLEUR := Color("f4a3c4")
const FLEUR_CLAIRE := Color("fcd3e2")
const BAMBOUS := [Color("2f6b3c"), Color("3f8a47"), Color("58a651")] ## 🎋 du fond du bosquet vers l'avant
const BAMBOU_NOEUD := Color("cfe08a")
const FEUILLES := [Color("3c7d40"), Color("57a04a"), Color("7dbb56")]
const CENTRE_SOLEIL := Vector2(40.0, -470.0)

var pics: Array = [] ## ⛰️ un tableau de pitons {x, l, h} par plan
var bambous: Array = [] ## 🎋 {x, h, ep, phase, penche, ton, feuilles}
var fleurs: Array = [] ## 🌸 {p, r} : disques du feuillage du cerisier
var petales: Array = [] ## 🌸 {x, y, phase, vitesse, teinte}
var lanternes: Array = [] ## 🏮 {haut, longueur, phase}
var nuages: Array = [] ## ☁️ {p, l, vitesse}
var arbres_loin: Array = [] ## 🌸 {x, r, rose} : petits arbres ronds sur les collines proches


func _preparer() -> void:
	# ⛰️ Pitons rocheux : trois plans de tours étroites, de plus en plus basses en approchant
	for plan in 3:
		var liste: Array = []
		var x := -3500.0
		while x < 3500.0:
			x += graine.randf_range(150.0, 380.0)
			liste.append({"x": x, "l": graine.randf_range(80.0, 190.0) * (1.0 + 0.15 * plan), "h": graine.randf_range(200.0, 520.0) * (1.0 - 0.2 * plan)})
		if plan == 1:
			liste.append({"x": -300.0, "l": 210.0, "h": 168.0}) # 🏯 le piton qui porte la pagode
		pics.append(liste)
	for i in 26:
		arbres_loin.append({"x": -3300.0 + i * 260.0 + graine.randf_range(-70.0, 70.0), "r": graine.randf_range(26.0, 44.0), "rose": i % 3 != 1})
	for i in 5:
		nuages.append({"p": Vector2(-2400.0 + i * 1100.0 + graine.randf_range(-200.0, 200.0), graine.randf_range(-900.0, -520.0)), "l": graine.randf_range(240.0, 420.0), "vitesse": graine.randf_range(5.0, 11.0)})
	# 🎋 Le bosquet de bambous, au bord gauche de la terrasse (les plus sombres derrière)
	var demi := _demi_largeur()
	for i in 10:
		var ton: int = 0 if i < 4 else (1 if i < 7 else 2)
		var h := graine.randf_range(430.0, 780.0)
		var feuilles: Array = []
		var sections := int(h / 72.0)
		for s in range(int(sections * 0.4), sections + 1):
			for k in (5 if s == sections else 2):
				var cote: float = -1.0 if (s + k + i) % 2 == 0 else 1.0
				feuilles.append({"s": s, "cote": cote, "angle": graine.randf_range(-0.9, 0.5) if s == sections else graine.randf_range(-0.15, 0.75), "long": graine.randf_range(44.0, 72.0), "teinte": graine.randi_range(0, 1) + (1 if ton == 2 else 0)})
		bambous.append({"x": -demi + 14.0 + graine.randf_range(0.0, 150.0), "h": h, "ep": graine.randf_range(9.0, 14.0), "phase": graine.randf() * TAU, "penche": graine.randf_range(-1.3, 0.5), "ton": ton, "sections": sections, "feuilles": feuilles})
	bambous.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["ton"]) < int(b["ton"]))
	# 🌸 Le feuillage du cerisier : des grappes de disques autour du bout des branches
	for g in [[Vector2(610.0, -430.0), 120.0], [Vector2(330.0, -500.0), 84.0], [Vector2(455.0, -590.0), 110.0], [Vector2(610.0, -640.0), 96.0], [Vector2(760.0, -520.0), 112.0], [Vector2(830.0, -360.0), 84.0], [Vector2(720.0, -262.0), 52.0]]:
		var c: Vector2 = g[0]
		var rayon: float = g[1]
		for k in 13:
			var a := graine.randf() * TAU
			var d := sqrt(graine.randf()) * rayon
			fleurs.append({"p": c + Vector2(cos(a) * d, sin(a) * d * 0.7), "r": rayon * graine.randf_range(0.3, 0.5)})
	for i in 38:
		petales.append({"x": graine.randf_range(-900.0, 1000.0), "y": graine.randf_range(0.0, 1150.0), "phase": graine.randf() * TAU, "vitesse": graine.randf_range(38.0, 70.0), "teinte": [FLEUR, FLEUR_CLAIRE, Color("fff1f5")][i % 3]})
	# 🏮 Une lanterne de papier sous chaque portique et sous la traverse du torii
	var plateformes: Array = get_meta("plateformes", [])
	for k in plateformes.size():
		var r := _rect_plateforme(plateformes[k])
		var torii: bool = absf(r.get_center().x) < 1.0
		lanternes.append({"haut": Vector2(r.get_center().x, r.position.y + (74.0 if torii else 60.0)), "longueur": 30.0 if torii else 26.0, "phase": 1.3 + k * 2.1})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS))
	# 🌅 Le soleil du matin, large et pâle, et des nuages qui dérivent
	_plan(0.88)
	_fixe("soleil", func() -> void:
		_cercle(CENTRE_SOLEIL, 250.0, Color(1.0, 0.9, 0.76, 0.5))
		_cercle(CENTRE_SOLEIL, 205.0, SOLEIL)
	)
	_plan(0.8)
	for n in nuages:
		var p: Vector2 = n["p"]
		_nuage(Vector2(fposmod(p.x + temps * float(n["vitesse"]) + 2800.0, 5600.0) - 2800.0, p.y), float(n["l"]), Color(1.0, 0.98, 0.93, 0.75))
	for i in 3:
		_oiseau(Vector2(fposmod(temps * 26.0 + i * 70.0 + 1500.0, 3000.0) - 1500.0, -700.0 + i * 34.0 + sin(temps * 0.6 + i) * 14.0), 9.0, Color("5b7f86"), i * 1.9)
	# ⛰️ Trois plans de pitons dans la brume, du plus pâle au plus net ; la pagode sur le deuxième
	for plan in 3:
		_plan([0.72, 0.55, 0.38][plan])
		var sol_y: float = [70.0, 130.0, 200.0][plan]
		_fixe("pitons%d" % plan, func() -> void:
			if plan == 1:
				_pagode(Vector2(-300.0, sol_y - 150.0), 1.0)
			_crete(func(x: float) -> float: return sol_y - _hauteur_pitons(x, pics[plan], plan), MONTS[plan])
			_voile(sol_y - 300.0, sol_y + 30.0, BRUME, 0.8)
		)
	# 🌸 Les collines du jardin, juste derrière : arbres ronds, quelques cerisiers pâles
	_plan(0.22)
	_fixe("collines", func() -> void:
		var relief := func(x: float) -> float: return 240.0 - 46.0 * sin(x * 0.0041 + 1.0) - 28.0 * sin(x * 0.0093 + 2.4)
		for a in arbres_loin:
			var pied := Vector2(float(a["x"]), float(relief.call(float(a["x"]))))
			var r: float = a["r"]
			_rect(Rect2(pied.x - 3.0, pied.y - r * 1.2, 6.0, r * 1.3), MONTS[3].darkened(0.25))
			_cercle(pied + Vector2(0.0, -r * 1.5), r, Color("e2a9bd") if a["rose"] else Color("4c7d68"))
			_cercle(pied + Vector2(-r * 0.3, -r * 1.75), r * 0.55, Color("efc3d1") if a["rose"] else Color("5f927a"))
		_crete(relief, MONTS[3])
		_voile(170.0, 420.0, BRUME, 0.92)
	)
	# 🌫️ La mer de brume sous le jardin
	_plan(0.12)
	_brume(410.0, 100.0, BRUME, 9.0, 0.0)
	_premier_plan()
	var demi := _demi_largeur()
	# 🌸 Le vieux cerisier, planté au bord droit de la terrasse (derrière tout le reste)
	_fixe("cerisier", _cerisier)
	# 🎋 Les bambous ploient au vent
	_fixe("bambous_fond", func() -> void:
		for b in bambous:
			if int(b["ton"]) == 0:
				_bambou(b)
	)
	for b in bambous:
		if int(b["ton"]) > 0:
			_bambou(b)
	# 🏝️ La terrasse : terre et roche dessous, dalles claires dessus, mousse sur les bords
	_fixe("ile", func() -> void:
		var ile := _points_ile()
		_plein(ile, TERRE)
		# 🪨 Deux strates plus sombres vers le bas, au bord en dents (découpées dans la forme de l'île)
		for strate in 2:
			var dents := PackedVector2Array()
			for i in 23:
				dents.append(Vector2(-demi - 20.0 + i * (2.0 * demi + 40.0) / 22.0, 92.0 + 96.0 * strate + (16.0 if i % 2 == 0 else -12.0) + 14.0 * sin(i * 1.7 + strate)))
			dents.append(Vector2(demi + 20.0, 600.0))
			dents.append(Vector2(-demi - 20.0, 600.0))
			for morceau in Geometry2D.intersect_polygons(ile, dents):
				_plein(morceau, TERRE_SOMBRE if strate == 0 else TERRE_SOMBRE.darkened(0.22))
		# 🪨 Quelques pierres anguleuses prises dans la terre
		for i in 7:
			var x := -demi * 0.8 + i * demi * 0.265
			var c := Vector2(x, 50.0 + 22.0 * (i % 3) + 50.0 * (1.0 - absf(x) / demi))
			var t := 15.0 + 5.0 * (i % 2)
			_polygone(PackedVector2Array([c + Vector2(-t, 2.0), c + Vector2(-t * 0.3, -t * 0.7), c + Vector2(t, -t * 0.2), c + Vector2(t * 0.5, t * 0.6)]), ROCHE)
			_polygone(PackedVector2Array([c + Vector2(-t, 2.0), c + Vector2(-t * 0.3, -t * 0.7), c + Vector2(t * 0.1, -t * 0.1)]), ROCHE.lightened(0.2))
		# 🪨 Les dalles : bord supérieur clair, joints, ombre portée dessous
		_rect(Rect2(-demi - 6.0, -3.0, 2.0 * demi + 12.0, 27.0), DALLE)
		_rect(Rect2(-demi - 6.0, -3.0, 2.0 * demi + 12.0, 7.0), DALLE_CLAIRE)
		_rect(Rect2(-demi - 6.0, 21.0, 2.0 * demi + 12.0, 5.0), DALLE_JOINT)
		_rect(Rect2(-demi, 26.0, 2.0 * demi, 8.0), TERRE_SOMBRE)
		for i in 13:
			var x := -demi - 6.0 + i * (2.0 * demi + 12.0) / 12.0
			_rect(Rect2(x - 1.5, 4.0, 3.0, 17.0), DALLE_JOINT)
		# 🌿 Mousse qui déborde aux deux bouts et pend sous les dalles
		for cote: float in [-1.0, 1.0]:
			for k in 4:
				_cercle(Vector2(cote * (demi + 2.0 - k * 20.0), 6.0 + 5.0 * (k % 2)), 15.0 - 2.0 * k, MOUSSE)
				_cercle(Vector2(cote * (demi - 2.0 - k * 20.0), 1.0 + 5.0 * (k % 2)), 8.0 - k, MOUSSE_CLAIRE)
		for i in 6:
			var x := -demi * 0.82 + i * demi * 0.33 + 40.0 * sin(i * 2.3)
			_cercle(Vector2(x, 27.0), 11.0, MOUSSE)
			_cercle(Vector2(x + 15.0, 30.0), 8.0, MOUSSE)
			_cercle(Vector2(x - 12.0, 29.0), 6.0, MOUSSE)
			_cercle(Vector2(x + 2.0, 24.0), 5.0, MOUSSE_CLAIRE)
			_rect(Rect2(x - 2.0 + 9.0 * (i % 2), 30.0, 4.0, 16.0 + 9.0 * (i % 3)), MOUSSE)
		# 🌸 Pétales déjà tombés sur les dalles
		for i in 26:
			var x := demi - 30.0 - pow(float(i) / 25.0, 1.6) * demi * 1.5
			_cercle(Vector2(x, -3.0 + 2.0 * (i % 2)), 3.0 + (i % 3), FLEUR if i % 2 == 0 else FLEUR_CLAIRE)
		_lanterne_pierre(Vector2(176.0, -3.0))
	)
	# ⛩️ Le torii (plateforme haute) et les deux portiques à toit de tuiles (plateformes basses)
	_fixe("plateformes", func() -> void:
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			if absf(r.get_center().x) < 1.0:
				_torii(r)
			else:
				_portique(r)
	)
	# 🏮 Lanternes de papier qui se balancent
	for l in lanternes:
		var balance: float = sin(temps * 1.3 + float(l["phase"])) * 0.2
		var haut: Vector2 = l["haut"]
		var bas := haut + Vector2(sin(balance), cos(balance)) * float(l["longueur"])
		var c := bas + Vector2(sin(balance), cos(balance)) * 13.0
		_ligne(haut, bas, ENCRE, 2.0)
		_cercle(c, 34.0, Color(PAPIER, 0.25))
		_cercle(c, 14.0, PAPIER)
		_cercle(c + Vector2(-3.0, -3.0), 7.0, Color("fff3cf"))
		_rect(Rect2(c + Vector2(-8.0, -15.0), Vector2(16.0, 5.0)), ENCRE)
		_rect(Rect2(c + Vector2(-8.0, 10.0), Vector2(16.0, 5.0)), ENCRE)
		_ligne(c + Vector2(0.0, 15.0), c + Vector2(-sin(balance) * 10.0, 28.0), LAQUE, 3.0)
	# 🌸 Pétales qui tombent en tournoyant, poussés vers la gauche par le vent
	for p in petales:
		var chute := fposmod(float(p["y"]) + temps * float(p["vitesse"]), 1150.0)
		var phase: float = p["phase"]
		var centre := Vector2(fposmod(float(p["x"]) - chute * 0.55 + 900.0, 1900.0) - 900.0 + sin(temps * 1.4 + phase) * 26.0, -760.0 + chute)
		var axe := Vector2.from_angle(temps * 1.9 + phase) * 6.5
		var travers := axe.orthogonal() * (0.25 + 0.45 * absf(sin(temps * 3.1 + phase * 2.0)))
		_polygone(PackedVector2Array([centre - axe, centre + travers, centre + axe, centre - travers]), p["teinte"])


# ⛰️ --- Lointains -----------------------------------------------------------------------------

## ⛰️ Hauteur des pitons à l'abscisse x : chaque piton est une tour aux flancs raides, au sommet rond
func _hauteur_pitons(x: float, liste: Array, plan: int) -> float:
	var h: float = 40.0 + 26.0 * sin(x * 0.0037 + plan * 2.0)
	for p in liste:
		var d: float = absf(x - float(p["x"])) / float(p["l"])
		if d < 1.0:
			h = maxf(h, float(p["h"]) * pow(1.0 - d * d, 0.6))
	return h


## ⛰️ Remplit tout ce qui est sous une ligne de crête (y en fonction de x), en colonnes de quads
func _crete(relief: Callable, couleur: Color) -> void:
	var pas := 16.0
	var x := -3600.0
	var y: float = relief.call(x)
	while x < 3600.0:
		var y2: float = relief.call(x + pas)
		_polygone(PackedVector2Array([Vector2(x, y), Vector2(x + pas, y2), Vector2(x + pas, 2600.0), Vector2(x, 2600.0)]), couleur)
		x += pas
		y = y2


## 🌫️ Un voile de brume immobile : transparent en haut, dense en bas, puis plein jusqu'au fond
func _voile(y_haut: float, y_bas: float, couleur: Color, densite: float) -> void:
	var bandes := 20
	var pas := (y_bas - y_haut) / bandes
	for i in bandes:
		_rect(Rect2(-6000.0, y_haut + i * pas, 12000.0, pas), Color(couleur, densite * float(i + 1) / float(bandes)))
	_rect(Rect2(-6000.0, y_bas, 12000.0, 2600.0), Color(couleur, densite))


## 🏯 Une pagode à cinq toits recourbés, en silhouette douce (pied au centre de sa base)
func _pagode(pied: Vector2, taille: float) -> void:
	var y := pied.y
	_rect(Rect2(pied.x - 74.0 * taille, y - 14.0 * taille, 148.0 * taille, 240.0 * taille), PAGODE_TOIT)
	y -= 14.0 * taille
	for e in 5:
		var l: float = (54.0 - 7.0 * e) * taille # 🏯 demi-largeur de l'étage
		var h: float = (44.0 - 3.0 * e) * taille
		_rect(Rect2(pied.x - l, y - h, 2.0 * l, h), PAGODE)
		_rect(Rect2(pied.x - l * 0.25, y - h * 0.7, l * 0.5, h * 0.7), PAGODE_TOIT)
		y -= h
		var debord := l + 34.0 * taille
		var toit := 18.0 * taille
		_polygone(PackedVector2Array([Vector2(pied.x - l * 0.8, y - toit), Vector2(pied.x + l * 0.8, y - toit), Vector2(pied.x + debord, y), Vector2(pied.x - debord, y)]), PAGODE_TOIT)
		for cote: float in [-1.0, 1.0]:
			_polygone(PackedVector2Array([Vector2(pied.x + cote * debord, y), Vector2(pied.x + cote * (debord + 16.0 * taille), y - 15.0 * taille), Vector2(pied.x + cote * (debord - 24.0 * taille), y - 7.0 * taille)]), PAGODE_TOIT)
		y -= toit
	_rect(Rect2(pied.x - 3.0 * taille, y - 56.0 * taille, 6.0 * taille, 56.0 * taille), PAGODE_TOIT)
	_cercle(Vector2(pied.x, y - 22.0 * taille), 7.0 * taille, PAGODE_TOIT)
	_cercle(Vector2(pied.x, y - 38.0 * taille), 5.0 * taille, PAGODE_TOIT)


# 🧱 --- Briques du jardin ---------------------------------------------------------------------

## 🧱 Un segment épais entre deux points (quad : regroupé par le moteur), largeurs de départ et d'arrivée
func _segment(a: Vector2, b: Vector2, largeur_a: float, largeur_b: float, couleur: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	_polygone(PackedVector2Array([a - n * largeur_a * 0.5, a + n * largeur_a * 0.5, b + n * largeur_b * 0.5, b - n * largeur_b * 0.5]), couleur)


## 🎋 Un bambou : tige en sections avec nœuds clairs, feuilles en lames ; le haut ploie au vent
func _bambou(b: Dictionary) -> void:
	var sections: int = b["sections"]
	var phase: float = b["phase"]
	var h: float = b["h"]
	var ep: float = b["ep"]
	var ton: int = b["ton"]
	var vent: float = float(b["penche"]) * 46.0 + (sin(temps * 0.8 + phase) * 0.7 + sin(temps * 1.9 + phase * 2.0) * 0.3) * 26.0
	var pied := Vector2(float(b["x"]), 0.0)
	var points: Array[Vector2] = []
	for i in sections + 1:
		var u := float(i) / float(sections)
		points.append(pied + Vector2(vent * u * u, -h * u))
	var tige: Color = BAMBOUS[ton]
	for i in sections:
		var l1: float = ep * (1.0 - 0.5 * float(i) / float(sections))
		var l2: float = ep * (1.0 - 0.5 * float(i + 1) / float(sections))
		var a := points[i]
		var c := points[i + 1]
		_segment(a, c, l1, l2, tige)
		_segment(a + Vector2(-l1 * 0.22, 0.0), c + Vector2(-l2 * 0.22, 0.0), l1 * 0.3, l2 * 0.3, tige.lightened(0.22))
		_rect(Rect2(c.x - l2 * 0.5 - 1.5, c.y - 2.0, l2 + 3.0, 4.0), BAMBOU_NOEUD if ton == 2 else tige.lightened(0.3))
	for f in b["feuilles"]:
		var base := points[int(f["s"])]
		var cote: float = f["cote"]
		var angle: float = float(f["angle"]) + sin(temps * 1.6 + phase + float(f["long"])) * 0.12
		var d := Vector2(cote * cos(angle), sin(angle)) * float(f["long"])
		var n := d.orthogonal().normalized() * 5.5
		_polygone(PackedVector2Array([base, base + d * 0.4 + n, base + d, base + d * 0.4 - n]), FEUILLES[mini(int(f["teinte"]), 2)] if ton > 0 else FEUILLES[0].darkened(0.12))


## 🌸 Le cerisier : tronc tortueux, branches, puis les fleurs en trois tons (ombre, rose, lumière)
func _cerisier() -> void:
	var tronc: Array[Vector2] = [Vector2(486.0, 0.0), Vector2(470.0, -110.0), Vector2(506.0, -215.0), Vector2(468.0, -320.0), Vector2(500.0, -420.0)]
	var largeurs := [46.0, 34.0, 30.0, 25.0, 19.0]
	_segment(Vector2(452.0, 0.0), Vector2(478.0, -40.0), 26.0, 20.0, TRONC) # 🌸 racines qui s'étalent
	_segment(Vector2(522.0, 0.0), Vector2(484.0, -46.0), 26.0, 20.0, TRONC)
	for i in tronc.size() - 1:
		_segment(tronc[i], tronc[i + 1], largeurs[i], largeurs[i + 1], TRONC)
		_cercle(tronc[i + 1], float(largeurs[i + 1]) * 0.5, TRONC)
		_segment(tronc[i] + Vector2(-float(largeurs[i]) * 0.2, 0.0), tronc[i + 1] + Vector2(-float(largeurs[i + 1]) * 0.2, 0.0), 5.0, 4.0, TRONC_CLAIR)
	for br in [[tronc[4], Vector2(610.0, -440.0), 16.0], [tronc[3], Vector2(350.0, -470.0), 15.0], [tronc[4], Vector2(455.0, -570.0), 15.0], [Vector2(455.0, -570.0), Vector2(600.0, -640.0), 9.0], [Vector2(610.0, -440.0), Vector2(760.0, -520.0), 11.0], [Vector2(610.0, -440.0), Vector2(820.0, -370.0), 11.0], [tronc[2], Vector2(640.0, -300.0), 13.0], [Vector2(640.0, -300.0), Vector2(725.0, -250.0), 8.0]]:
		_segment(br[0], br[1], float(br[2]), float(br[2]) * 0.5, TRONC)
		_cercle(br[0], float(br[2]) * 0.5, TRONC)
	for f in fleurs:
		_cercle(f["p"] + Vector2(7.0, 12.0), float(f["r"]) * 1.04, FLEUR_OMBRE)
	for f in fleurs:
		_cercle(f["p"], float(f["r"]), FLEUR)
	for f in fleurs:
		_cercle(f["p"] + Vector2(-0.24, -0.3) * float(f["r"]), float(f["r"]) * 0.52, FLEUR_CLAIRE)
	for i in fleurs.size():
		var f: Dictionary = fleurs[i]
		_cercle(f["p"] + Vector2.from_angle(i * 2.4) * float(f["r"]) * 0.75, 3.5 + (i % 3), Color("fff1f5"))


## ⛩️ Le torii : sa poutre faîtière est la plateforme (bord supérieur sombre et net sur le ciel clair)
func _torii(r: Rect2) -> void:
	var y := r.position.y
	var x0 := r.position.x
	var x1 := r.end.x
	for cote: float in [-1.0, 1.0]:
		var pied := Vector2(cote * 76.0, -3.0)
		var tete := Vector2(cote * 62.0, y + 20.0)
		_segment(pied, tete, 18.0, 15.0, LAQUE)
		_segment(pied + Vector2(5.5, 0.0), tete + Vector2(4.5, 0.0), 7.0, 6.0, LAQUE_SOMBRE)
		_rect(Rect2(pied.x - 13.0, -19.0, 26.0, 16.0), ENCRE)
	_rect(Rect2(-88.0, y + 62.0, 176.0, 12.0), LAQUE)
	_rect(Rect2(-88.0, y + 70.0, 176.0, 4.0), LAQUE_SOMBRE)
	_rect(Rect2(-8.0, y + 22.0, 16.0, 40.0), LAQUE_SOMBRE)
	_rect(Rect2(x0 + 8.0, y + 8.0, r.size.x - 16.0, 15.0), LAQUE)
	_rect(Rect2(x0 + 8.0, y + 19.0, r.size.x - 16.0, 4.0), LAQUE_SOMBRE)
	# ⛩️ La poutre faîtière : pile sur la collision, deux petites pointes relevées en plus
	_rect(Rect2(x0, y - 2.0, r.size.x, 11.0), TUILE_SOMBRE)
	_rect(Rect2(x0, y - 2.0, r.size.x, 3.0), TUILE_CLAIRE)
	_polygone(PackedVector2Array([Vector2(x0, y - 2.0), Vector2(x0 - 16.0, y - 10.0), Vector2(x0, y + 9.0)]), TUILE_SOMBRE)
	_polygone(PackedVector2Array([Vector2(x1, y - 2.0), Vector2(x1 + 16.0, y - 10.0), Vector2(x1, y + 9.0)]), TUILE_SOMBRE)


## 🏮 Un portique : deux poteaux laqués, une traverse, un toit de tuiles dont le faîte plat est la plateforme
func _portique(r: Rect2) -> void:
	var y := r.position.y
	var x0 := r.position.x
	var x1 := r.end.x
	var cx := r.get_center().x
	for cote: float in [-1.0, 1.0]:
		var px := cx + cote * 84.0
		_rect(Rect2(px - 7.0, y + 30.0, 14.0, -y - 33.0), LAQUE)
		_rect(Rect2(px + 2.0, y + 30.0, 5.0, -y - 33.0), LAQUE_SOMBRE)
		_rect(Rect2(px - 12.0, -17.0, 24.0, 14.0), PIERRE_SOMBRE)
		_rect(Rect2(px - 12.0, -17.0, 24.0, 4.0), PIERRE)
	_rect(Rect2(cx - 102.0, y + 50.0, 204.0, 10.0), LAQUE)
	_rect(Rect2(cx - 102.0, y + 57.0, 204.0, 3.0), LAQUE_SOMBRE)
	# 🏮 Le pan de toit : s'évase vers l'avant-toit, rangs de tuiles, pointes relevées
	var bas := y + 30.0
	var debord := 30.0
	_rect(Rect2(x0 - 12.0, bas, r.size.x + 24.0, 7.0), LAQUE_SOMBRE)
	_polygone(PackedVector2Array([Vector2(x0 + 4.0, y + 5.0), Vector2(x1 - 4.0, y + 5.0), Vector2(x1 + debord, bas), Vector2(x0 - debord, bas)]), TUILE)
	for i in 13:
		var u := float(i) / 12.0
		_segment(Vector2(lerpf(x0 + 4.0, x1 - 4.0, u), y + 6.0), Vector2(lerpf(x0 - debord, x1 + debord, u), bas), 2.5, 3.5, TUILE_SOMBRE)
	_rect(Rect2(x0 - debord, bas - 4.0, r.size.x + 2.0 * debord, 6.0), TUILE_CLAIRE.darkened(0.25))
	for cote: float in [-1.0, 1.0]:
		var bout := (x1 + debord) if cote > 0.0 else (x0 - debord)
		_polygone(PackedVector2Array([Vector2(bout - cote * 26.0, bas - 4.0), Vector2(bout + cote * 18.0, bas - 16.0), Vector2(bout, bas + 2.0)]), TUILE)
	# 🏮 Le faîte : pile sur la collision, sombre avec un filet clair
	_rect(Rect2(x0, y - 2.0, r.size.x, 10.0), TUILE_SOMBRE)
	_rect(Rect2(x0, y - 2.0, r.size.x, 3.0), TUILE_CLAIRE)
	_rect(Rect2(x0 - 4.0, y - 7.0, 10.0, 16.0), TUILE_SOMBRE)
	_rect(Rect2(x1 - 6.0, y - 7.0, 10.0, 16.0), TUILE_SOMBRE)


## 🪨 Une lanterne de pierre : socle, fût, chambre éclairée, chapeau recourbé
func _lanterne_pierre(pied: Vector2) -> void:
	_rect(Rect2(pied.x - 17.0, pied.y - 9.0, 34.0, 9.0), PIERRE_SOMBRE)
	_rect(Rect2(pied.x - 6.0, pied.y - 44.0, 12.0, 35.0), PIERRE)
	_rect(Rect2(pied.x + 2.0, pied.y - 44.0, 4.0, 35.0), PIERRE_SOMBRE)
	_rect(Rect2(pied.x - 16.0, pied.y - 51.0, 32.0, 7.0), PIERRE)
	_rect(Rect2(pied.x - 12.0, pied.y - 73.0, 24.0, 22.0), PIERRE_SOMBRE)
	_rect(Rect2(pied.x - 6.0, pied.y - 69.0, 12.0, 14.0), PAPIER)
	_polygone(PackedVector2Array([Vector2(pied.x - 8.0, pied.y - 88.0), Vector2(pied.x + 8.0, pied.y - 88.0), Vector2(pied.x + 25.0, pied.y - 73.0), Vector2(pied.x - 25.0, pied.y - 73.0)]), PIERRE)
	_polygone(PackedVector2Array([Vector2(pied.x - 25.0, pied.y - 73.0), Vector2(pied.x - 31.0, pied.y - 81.0), Vector2(pied.x - 14.0, pied.y - 76.0)]), PIERRE)
	_polygone(PackedVector2Array([Vector2(pied.x + 25.0, pied.y - 73.0), Vector2(pied.x + 31.0, pied.y - 81.0), Vector2(pied.x + 14.0, pied.y - 76.0)]), PIERRE)
	_cercle(Vector2(pied.x, pied.y - 92.0), 5.0, PIERRE_SOMBRE)
