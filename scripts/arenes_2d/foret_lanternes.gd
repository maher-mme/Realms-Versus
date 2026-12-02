extends "res://scripts/arenes_2d/arene_2d.gd"
## 🌲 Forêt des lanternes (terrain 2D) : une clairière la nuit, des sapins à perte de vue sur
## trois plans en parallaxe, de la brume entre les troncs, la lune qui perce en rayons, deux
## grosses branches en plateformes avec des lanternes accrochées, des lucioles qui dérivent.

const CIEL_HAUT := Color("070b1f")
const CIEL_BAS := Color("2a2352")
const TERRE := Color("3b2a1e")
const TERRE_SOMBRE := Color("261a12")
const HERBE := Color("3f7a3a")
const HERBE_CLAIRE := Color("5c9c4a")
const BOIS := Color("4a3222")
const BOIS_CLAIR := Color("6b4a32")
const FEUILLAGE := Color("1f4a2e")
const FEUILLAGE_CLAIR := Color("2d6b3c")
const LANTERNE := Color("ffb347")
const LUCIOLE := Color("d8ff7a")
const LUNE := Vector2(620.0, -760.0)

var sapins: Array = [] ## {x, h, plan} : silhouettes de sapins sur trois plans
var lucioles: Array = [] ## {p, phase, rayon}
var etoiles: Array = []
var lanternes: Array = [] ## {x, y, longueur, phase}
var feuilles: Array = [] ## {x, y, phase, teinte} : feuilles qui tombent


func _preparer() -> void:
	for plan in 3:
		var nombre: int = [26, 18, 12][plan]
		for i in nombre:
			sapins.append({"x": graine.randf_range(-2600.0, 2600.0), "h": graine.randf_range(260.0, 520.0) * (0.55 + 0.3 * plan), "plan": plan})
	for i in 70:
		etoiles.append({"p": Vector2(graine.randf_range(-3000.0, 3000.0), graine.randf_range(-3000.0, -400.0)), "r": graine.randf_range(1.0, 2.6), "phase": graine.randf() * TAU})
	for i in 28:
		lucioles.append({"p": Vector2(graine.randf_range(-700.0, 700.0), graine.randf_range(-420.0, -30.0)), "phase": graine.randf() * TAU, "rayon": graine.randf_range(2.0, 3.5)})
	for i in 14:
		feuilles.append({"x": graine.randf_range(-800.0, 800.0), "y": graine.randf_range(0.0, 900.0), "phase": graine.randf() * TAU, "teinte": [Color("c9772a"), Color("a8552a"), Color("d9a441")][i % 3]})
	# 🏮 Des lanternes sous chaque branche-plateforme, et deux au bord de la clairière
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		for k in 3:
			lanternes.append({"x": r.position.x + r.size.x * (0.2 + 0.3 * k), "y": r.end.y + 6.0, "longueur": 26.0 + 10.0 * (k % 2), "phase": graine.randf() * TAU})
	lanternes.append({"x": -_demi_largeur() + 40.0, "y": -150.0, "longueur": 40.0, "phase": 1.0})
	lanternes.append({"x": _demi_largeur() - 40.0, "y": -150.0, "longueur": 40.0, "phase": 2.0})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS))
	# 🌌 Ciel lointain : étoiles, lune et ses rayons
	_plan(0.8)
	for e in etoiles:
		var a: float = 0.5 + 0.5 * sin(temps * 1.7 + float(e["phase"]))
		_cercle(e["p"], float(e["r"]), Color(1.0, 1.0, 0.92, 0.35 + 0.5 * a))
	_fixe("lune", func() -> void:
		_halo(LUNE, 220.0, Color(0.85, 0.88, 1.0, 0.55))
		_cercle(LUNE, 46.0, Color(0.93, 0.94, 1.0))
		_cercle(LUNE + Vector2(16.0, -12.0), 40.0, CIEL_HAUT.lerp(Color(0.93, 0.94, 1.0), 0.15))
	)
	_rayons(LUNE, PI * 0.72, 0.9, 7, 1500.0, Color(0.8, 0.85, 1.0, 0.07))
	# 🌲 Trois plans de sapins en parallaxe, du plus lointain (clair, brumeux) au plus proche
	for plan in 3:
		_plan([0.55, 0.35, 0.18][plan])
		var sol_y: float = [40.0, 30.0, 20.0][plan]
		_fixe("sapins%d" % plan, func() -> void:
			var teinte: Color = [Color("1a2444"), Color("132036"), Color("0d1626")][plan]
			for s in sapins:
				if int(s["plan"]) != plan:
					continue
				_sapin(Vector2(float(s["x"]), sol_y), float(s["h"]), teinte)
		)
		_brume(sol_y - 60.0 - 40.0 * plan, 90.0, Color(0.45, 0.5, 0.75, 0.07 + 0.03 * plan), 8.0 + 5.0 * plan, plan)
	_premier_plan()
	# 🏝️ L'île : terre, racines, herbe
	var demi := _demi_largeur()
	_fixe("ile", func() -> void:
		var ile := _points_ile()
		_plein(_ile_reduite(ile, 1.02, 1.0, 14.0), Color(0.0, 0.0, 0.05, 0.35))
		_plein(ile, TERRE)
		_plein(_ile_reduite(ile, 0.9, 0.86, 70.0), TERRE_SOMBRE)
		for i in 9:
			var x := -demi + 60.0 + i * (2.0 * demi - 120.0) / 8.0
			_ligne(Vector2(x, 10.0), Vector2(x + 18.0 * sin(float(i)), 70.0 + 30.0 * (i % 3)), TERRE_SOMBRE.lightened(0.15), 5.0)
		for i in 5:
			_cercle(Vector2(-demi + 120.0 + i * (2.0 * demi - 240.0) / 4.0, 36.0 + 12.0 * (i % 2)), 14.0, Color("5a4634"))
		_rect(Rect2(-demi, -10.0, 2.0 * demi, 22.0), HERBE)
		_rect(Rect2(-demi, -10.0, 2.0 * demi, 7.0), HERBE_CLAIRE)
	)
	for i in 40:
		var x := -demi + 10.0 + i * (2.0 * demi - 20.0) / 39.0
		var h := 10.0 + 8.0 * sin(i * 1.3)
		_ligne(Vector2(x, -8.0), Vector2(x + 3.0 * sin(temps + i), -8.0 - h), HERBE_CLAIRE, 2.0)
	# 🍄 Champignons et fleurs dans l'herbe, les branches-plateformes et les deux gros troncs
	_fixe("decor", func() -> void:
		for i in 6:
			var x := -demi + 90.0 + i * (2.0 * demi - 180.0) / 5.0
			if i % 2 == 0:
				_rect(Rect2(x - 3.0, -22.0, 6.0, 14.0), Color("e8dcc8"))
				_cercle(Vector2(x, -22.0), 9.0, Color("c43a2a"))
				_cercle(Vector2(x - 3.0, -25.0), 2.0, Color.WHITE)
			else:
				_ligne(Vector2(x, -8.0), Vector2(x, -24.0), HERBE_CLAIRE, 2.0)
				_cercle(Vector2(x, -26.0), 5.0, Color("f2b8c6"))
				_cercle(Vector2(x, -26.0), 2.0, Color("ffe27a"))
		# 🌿 Deux branches-plateformes avec leur feuillage, qui partent de troncs hors champ
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			var vers_gauche := r.get_center().x < 0.0
			var depart := Vector2(-demi - 160.0 if vers_gauche else demi + 160.0, r.position.y - 90.0)
			_ligne(depart, Vector2(r.position.x if vers_gauche else r.end.x, r.position.y + 6.0), BOIS, 26.0)
			_rect(Rect2(r.position.x, r.position.y - 4.0, r.size.x, 20.0), BOIS)
			_rect(Rect2(r.position.x, r.position.y - 4.0, r.size.x, 6.0), BOIS_CLAIR)
			for k in 5:
				var cx := r.position.x + r.size.x * (0.1 + 0.2 * k)
				_cercle(Vector2(cx, r.position.y - 30.0 - 12.0 * (k % 2)), 42.0, FEUILLAGE)
				_cercle(Vector2(cx - 12.0, r.position.y - 42.0 - 12.0 * (k % 2)), 26.0, FEUILLAGE_CLAIR)
		# 🌳 Deux gros troncs au premier plan, de chaque côté, qui encadrent la clairière
		for cote: float in [-1.0, 1.0]:
			var x := cote * (demi + 30.0)
			_rect(Rect2(x - 44.0, -700.0, 88.0, 720.0), Color("17110c"))
			_rect(Rect2(x - 44.0 + (0.0 if cote < 0.0 else 70.0), -700.0, 18.0, 720.0), Color("241a12"))
			for k in 6:
				_ligne(Vector2(x, -680.0 + k * 110.0), Vector2(x - cote * 140.0, -740.0 + k * 110.0), Color("17110c"), 10.0)
	)
	# 🏮 Lanternes qui se balancent
	for l in lanternes:
		var balance: float = sin(temps * 1.4 + float(l["phase"])) * 0.18
		var haut := Vector2(float(l["x"]), float(l["y"]))
		var bas := haut + Vector2(sin(balance), cos(balance)) * float(l["longueur"])
		_ligne(haut, bas, Color(0.1, 0.08, 0.06), 2.0)
		var flamme: float = 0.85 + 0.15 * sin(temps * 9.0 + float(l["phase"]) * 3.0)
		_halo(bas + Vector2(0.0, 12.0), 90.0 * flamme, Color(LANTERNE, 0.9))
		_rect(Rect2(bas + Vector2(-9.0, 0.0), Vector2(18.0, 24.0)), Color("5a2d10"))
		_rect(Rect2(bas + Vector2(-6.0, 4.0), Vector2(12.0, 16.0)), LANTERNE.lightened(0.25 * flamme))
		_rect(Rect2(bas + Vector2(-11.0, -3.0), Vector2(22.0, 4.0)), Color("3a1c0a"))
		_rect(Rect2(bas + Vector2(-11.0, 23.0), Vector2(22.0, 4.0)), Color("3a1c0a"))
	# 🍂 Feuilles qui tombent en zigzag
	for f in feuilles:
		var t := fmod(temps * 40.0 + float(f["y"]), 900.0)
		var p := Vector2(float(f["x"]) + sin(temps * 1.5 + float(f["phase"])) * 30.0, -600.0 + t)
		_transformer(p, sin(temps * 3.0 + float(f["phase"])) * 0.8)
		_polygone(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(0.0, -4.0), Vector2(7.0, 0.0), Vector2(0.0, 4.0)]), f["teinte"])
		_transformer(Vector2.ZERO)
	# ✨ Lucioles qui dérivent
	for lu in lucioles:
		var p: Vector2 = lu["p"] + Vector2(sin(temps * 0.7 + float(lu["phase"])) * 40.0, cos(temps * 0.9 + float(lu["phase"]) * 2.0) * 22.0)
		var a: float = 0.4 + 0.6 * absf(sin(temps * 2.2 + float(lu["phase"])))
		_cercle(p, float(lu["rayon"]) * 3.0, Color(LUCIOLE, 0.12 * a))
		_cercle(p, float(lu["rayon"]), Color(LUCIOLE, a))



## 🌲 Un sapin : tronc et trois étages de triangles
func _sapin(pied: Vector2, hauteur: float, teinte: Color) -> void:
	var l := hauteur * 0.42
	_rect(Rect2(pied.x - l * 0.08, pied.y - hauteur * 0.2, l * 0.16, hauteur * 0.2), teinte.darkened(0.3))
	for e in 3:
		var y := pied.y - hauteur * (0.18 + 0.27 * e)
		var demi := l * (0.5 - 0.12 * e)
		_polygone(PackedVector2Array([Vector2(pied.x - demi, y), Vector2(pied.x + demi, y), Vector2(pied.x, y - hauteur * 0.36)]), teinte)
