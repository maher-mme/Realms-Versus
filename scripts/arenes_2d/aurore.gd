extends "res://scripts/arenes_2d/arene_2d.gd"
## ❄️ Toundra des aurores (terrain 2D) : une nuit polaire avec des aurores boréales qui ondulent,
## des montagnes et des sapins enneigés en parallaxe, la neige qui tombe, un igloo, deux
## plateformes de glace (glissantes !) avec des stalactites, et une plaque de verglas au centre.

const CIEL_HAUT := Color("020716")
const CIEL_BAS := Color("12264a")
const NEIGE := Color("f4f8ff")
const NEIGE_OMBRE := Color("b9cde6")
const ROCHE := Color("3a4a6a")
const ROCHE_SOMBRE := Color("22304a")
const GLACE := Color("a8e6ff")
const GLACE_CLAIRE := Color("e6f9ff")
const SAPIN := Color("1b3348")

var etoiles: Array = []
var flocons: Array = [] ## {x, y, vitesse, rayon}
var montagnes: Array = [] ## {x, l, h, plan}
var sapins: Array = [] ## {x, h, plan}


func _preparer() -> void:
	for i in 90:
		etoiles.append({"p": Vector2(graine.randf_range(-3000.0, 3000.0), graine.randf_range(-3000.0, -300.0)), "r": graine.randf_range(1.0, 2.4), "phase": graine.randf() * TAU})
	for i in 120:
		flocons.append({"x": graine.randf_range(-1400.0, 1400.0), "y": graine.randf_range(0.0, 1600.0), "vitesse": graine.randf_range(40.0, 90.0), "rayon": graine.randf_range(1.5, 4.0)})
	for plan in 2:
		var x := -3200.0
		while x < 3200.0:
			var l := graine.randf_range(400.0, 900.0)
			montagnes.append({"x": x, "l": l, "h": graine.randf_range(180.0, 400.0) * (0.7 + 0.4 * plan), "plan": plan})
			x += l * graine.randf_range(0.5, 0.8)
	for plan in 2:
		for i in [30, 20][plan]:
			sapins.append({"x": graine.randf_range(-2800.0, 2800.0), "h": graine.randf_range(120.0, 260.0) * (0.7 + 0.4 * plan), "plan": plan})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, 60.0))
	# 🌌 Étoiles, puis les aurores : trois rideaux qui ondulent, du vert au violet
	_plan(0.85)
	for e in etoiles:
		_cercle(e["p"], float(e["r"]), Color(1.0, 1.0, 1.0, 0.4 + 0.5 * absf(sin(temps * 1.3 + float(e["phase"])))))
	_plan(0.75)
	for rideau in 3:
		_rideau(rideau)
	# 🏔️ Montagnes enneigées et sapins sur deux plans
	for plan in 2:
		_plan([0.55, 0.38][plan])
		_fixe("montagnes%d" % plan, func() -> void:
			var teinte: Color = [Color("3a5078"), Color("26395c")][plan]
			var sol_y: float = [60.0, 50.0][plan]
			for m in montagnes:
				if int(m["plan"]) != plan:
					continue
				var x := float(m["x"])
				var l := float(m["l"])
				var h := float(m["h"])
				var sommet := Vector2(x + l * 0.5, sol_y - h)
				_plein(PackedVector2Array([Vector2(x, sol_y + 20.0), sommet, Vector2(x + l, sol_y + 20.0)]), teinte)
				_plein(PackedVector2Array([sommet + Vector2(-l * 0.14, h * 0.28), sommet, sommet + Vector2(l * 0.14, h * 0.28), sommet + Vector2(l * 0.06, h * 0.22), sommet + Vector2(0.0, h * 0.3), sommet + Vector2(-l * 0.06, h * 0.2)]), NEIGE.lerp(teinte, 0.2 + 0.2 * plan))
		)
	for plan in 2:
		_plan([0.3, 0.15][plan])
		var sol_y: float = [50.0, 30.0][plan]
		_fixe("sapins%d" % plan, func() -> void:
			for s in sapins:
				if int(s["plan"]) != plan:
					continue
				_sapin_neige(Vector2(float(s["x"]), sol_y), float(s["h"]), SAPIN.lightened(0.15 - 0.15 * plan))
		)
		_brume(sol_y - 30.0, 70.0, Color(0.7, 0.8, 1.0, 0.08), 6.0, plan)
	_premier_plan()
	# ❄️ L'île : roche sombre, neige épaisse dessus, plaque de verglas au centre, congères,
	# igloo à gauche, bonhomme de neige à droite, le corps des plateformes de glace
	var demi := _demi_largeur()
	var bonhomme := Vector2(demi - 150.0, -6.0)
	_fixe("sol", func() -> void:
		_rect(Rect2(-6000.0, 60.0, 12000.0, 5000.0), Color("1a2a48"))
		var ile := _points_ile()
		_plein(ile, ROCHE)
		_plein(_ile_reduite(ile, 0.9, 0.75, 100.0), ROCHE_SOMBRE)
		for i in 10:
			var x := -demi + 30.0 + i * (2.0 * demi - 60.0) / 9.0
			_plein(PackedVector2Array([Vector2(x - 10.0, 20.0), Vector2(x + 10.0, 20.0), Vector2(x + 2.0, 50.0 + 20.0 * (i % 3))]), GLACE_CLAIRE.lerp(ROCHE, 0.3))
		_plein(PackedVector2Array([Vector2(-demi - 20.0, -2.0), Vector2(-demi, -26.0), Vector2(-demi * 0.6, -16.0), Vector2(-demi * 0.3, -30.0), Vector2(0.0, -14.0), Vector2(demi * 0.4, -28.0), Vector2(demi * 0.7, -16.0), Vector2(demi, -24.0), Vector2(demi + 20.0, -2.0), Vector2(demi + 20.0, 22.0), Vector2(-demi - 20.0, 22.0)]), NEIGE_OMBRE)
		_plein(PackedVector2Array([Vector2(-demi - 20.0, 2.0), Vector2(-demi, -18.0), Vector2(-demi * 0.6, -8.0), Vector2(-demi * 0.3, -22.0), Vector2(0.0, -6.0), Vector2(demi * 0.4, -20.0), Vector2(demi * 0.7, -8.0), Vector2(demi, -16.0), Vector2(demi + 20.0, 2.0), Vector2(demi + 20.0, 12.0), Vector2(-demi - 20.0, 12.0)]), NEIGE)
		for g in get_meta("glace", []):
			var r := Rect2(float(g[0]) * K, -10.0, (float(g[1]) - float(g[0])) * K, 14.0)
			_rect(r, Color(GLACE, 0.85))
			_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), GLACE_CLAIRE)
			for k in 6:
				var x := r.position.x + 20.0 + k * (r.size.x - 40.0) / 5.0
				_trait(PackedVector2Array([Vector2(x, r.position.y + 2.0), Vector2(x + 12.0, r.position.y + 7.0), Vector2(x + 6.0, r.end.y - 2.0)]), Color(1.0, 1.0, 1.0, 0.6), 1.5)
		var igloo := Vector2(-demi + 110.0, -6.0)
		_arc(igloo, 60.0, PI, TAU, 24, NEIGE_OMBRE, 60.0)
		_arc(igloo, 60.0, PI, TAU, 24, NEIGE, 48.0)
		for k in 3:
			_arc(igloo, 20.0 + k * 16.0, PI, TAU, 16, NEIGE_OMBRE, 2.0)
		_arc(igloo + Vector2(30.0, 0.0), 22.0, PI, TAU, 12, Color("0d1a30"), 22.0)
		_cercle(bonhomme + Vector2(0.0, -24.0), 24.0, NEIGE)
		_cercle(bonhomme + Vector2(0.0, -60.0), 18.0, NEIGE)
		_cercle(bonhomme + Vector2(0.0, -88.0), 13.0, NEIGE)
		_cercle(bonhomme + Vector2(-4.0, -92.0), 2.0, Color("111111"))
		_cercle(bonhomme + Vector2(4.0, -92.0), 2.0, Color("111111"))
		_plein(PackedVector2Array([bonhomme + Vector2(0.0, -90.0), bonhomme + Vector2(16.0, -87.0), bonhomme + Vector2(0.0, -84.0)]), Color("ff8c42"))
		_ligne(bonhomme + Vector2(-16.0, -62.0), bonhomme + Vector2(-40.0, -78.0), Color("5a3a25"), 3.0)
		_rect(Rect2(bonhomme + Vector2(-14.0, -104.0), Vector2(28.0, 6.0)), Color("c43a2a"))
		_rect(Rect2(bonhomme + Vector2(-9.0, -118.0), Vector2(18.0, 14.0)), Color("c43a2a"))
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_plein(PackedVector2Array([r.position + Vector2(-10.0, 0.0), r.end + Vector2(10.0, -16.0), r.end + Vector2(-12.0, 24.0), r.position + Vector2(r.size.x * 0.5, 30.0), r.position + Vector2(16.0, 22.0)]), Color(GLACE, 0.8))
			_rect(Rect2(r.position + Vector2(-10.0, 0.0), Vector2(r.size.x + 20.0, 12.0)), Color(GLACE_CLAIRE, 0.95))
			_rect(Rect2(r.position + Vector2(-10.0, 0.0), Vector2(r.size.x + 20.0, 4.0)), Color.WHITE)
			for k in 6:
				var x := r.position.x + 14.0 + k * (r.size.x - 28.0) / 5.0
				_plein(PackedVector2Array([Vector2(x - 7.0, r.position.y + 20.0), Vector2(x + 7.0, r.position.y + 20.0), Vector2(x, r.position.y + 46.0 + 14.0 * (k % 2))]), Color(GLACE, 0.9))
	)
	# ✨ Reflet qui file sur le verglas, bras du bonhomme qui salue, gouttes et éclats des plateformes
	for g in get_meta("glace", []):
		var r := Rect2(float(g[0]) * K, -10.0, (float(g[1]) - float(g[0])) * K, 14.0)
		var reflet := fmod(temps * 120.0, r.size.x + 80.0) - 40.0
		_ligne(r.position + Vector2(reflet, 0.0), r.position + Vector2(reflet + 30.0, r.size.y), Color(1.0, 1.0, 1.0, 0.5), 3.0)
	_ligne(bonhomme + Vector2(16.0, -62.0), bonhomme + Vector2(40.0, -70.0 + 6.0 * sin(temps * 3.0)), Color("5a3a25"), 3.0)
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		for k in 6:
			var x := r.position.x + 14.0 + k * (r.size.x - 28.0) / 5.0
			var goutte := fposmod(temps * 0.7 + k * 0.4 + r.position.x * 0.001, 3.0)
			if goutte < 1.0:
				_cercle(Vector2(x, r.position.y + 50.0 + 14.0 * (k % 2) + goutte * 60.0), 2.5, Color(GLACE_CLAIRE, 1.0 - goutte))
		for k in 4:
			var p := r.position + Vector2(30.0 + k * (r.size.x - 60.0) / 3.0, 6.0)
			var scintille: float = 0.3 + 0.7 * absf(sin(temps * 2.5 + k + r.position.x))
			_ligne(p + Vector2(-5.0, 0.0), p + Vector2(5.0, 0.0), Color(1.0, 1.0, 1.0, scintille), 1.5)
			_ligne(p + Vector2(0.0, -5.0), p + Vector2(0.0, 5.0), Color(1.0, 1.0, 1.0, scintille), 1.5)
	# 🌨️ La neige qui tombe en dérivant
	for f in flocons:
		var y: float = fmod(float(f["y"]) + temps * float(f["vitesse"]), 1600.0) - 1100.0
		var x: float = float(f["x"]) + sin(temps * 0.8 + y * 0.01) * 30.0
		_cercle(Vector2(x, y), float(f["rayon"]), Color(1.0, 1.0, 1.0, 0.75))


## 🌌 Un rideau d'aurore : une bande de triangles dont les couleurs se fondent (transparent en
## haut et en bas, vif au milieu), en un seul tracé au lieu de milliers de rectangles
func _rideau(rideau: int) -> void:
	var base: float = -400.0 + rideau * 90.0
	var couleur_haut: Color = [Color("2bff9a"), Color("5cf0ff"), Color("c06bff")][rideau]
	var couleur_bas: Color = [Color("9bffd0"), Color("2bff9a"), Color("5cf0ff")][rideau]
	var colonnes := 72
	var points := PackedVector2Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for i in colonnes:
		var x := -2700.0 + i * 5400.0 / float(colonnes - 1)
		var y: float = base + sin(x * 0.0025 + temps * 0.35 + rideau) * 90.0 + sin(x * 0.007 - temps * 0.5) * 30.0
		var h: float = 170.0 + 60.0 * sin(x * 0.004 + temps * 0.6 + rideau * 2.0)
		var a: float = 0.1 + 0.12 * (0.5 + 0.5 * sin(x * 0.006 + temps * 1.2 + rideau))
		points.append(Vector2(x, y - h))
		points.append(Vector2(x, y))
		points.append(Vector2(x, y + h * 0.4))
		couleurs.append(Color(couleur_haut, 0.0))
		couleurs.append(Color(couleur_bas, a))
		couleurs.append(Color(couleur_bas, 0.0))
		if i > 0:
			var g := 3 * (i - 1)
			var d := 3 * i
			indices.append_array(PackedInt32Array([g, g + 1, d, g + 1, d + 1, d, g + 1, g + 2, d + 1, g + 2, d + 2, d + 1]))
	RenderingServer.canvas_item_add_triangle_array(_cible(), indices, points, couleurs)



## 🌲 Un sapin enneigé : trois étages sombres, dessus blanc
func _sapin_neige(pied: Vector2, hauteur: float, teinte: Color) -> void:
	var l := hauteur * 0.45
	_rect(Rect2(pied.x - l * 0.08, pied.y - hauteur * 0.2, l * 0.16, hauteur * 0.2), teinte.darkened(0.3))
	for e in 3:
		var y := pied.y - hauteur * (0.18 + 0.27 * e)
		var d := l * (0.5 - 0.12 * e)
		_plein(PackedVector2Array([Vector2(pied.x - d, y), Vector2(pied.x + d, y), Vector2(pied.x, y - hauteur * 0.36)]), teinte)
		_plein(PackedVector2Array([Vector2(pied.x - d * 0.5, y - hauteur * 0.18), Vector2(pied.x + d * 0.5, y - hauteur * 0.18), Vector2(pied.x, y - hauteur * 0.36)]), NEIGE.lerp(teinte, 0.35))
