extends "res://scripts/arenes_2d/arene_2d.gd"
## 🏜️ Canyon ardent (terrain 2D) : un plateau de roche rouge en plein midi, des mesas sur trois
## plans en parallaxe, le soleil qui tape, des vautours qui tournent, des cactus, un virevoltant
## qui roule, deux corniches en plateformes, de la poussière et une chaleur qui tremble.

const CIEL_HAUT := Color("f39a4a")
const CIEL_BAS := Color("fde7bf")
const ROCHE := Color("b5452c")
const ROCHE_CLAIRE := Color("d5673e")
const ROCHE_SOMBRE := Color("7d2c1c")
const STRATE := Color("c97b45")
const CACTUS := Color("4e8a3a")
const CACTUS_CLAIR := Color("6daa52")
const SOLEIL := Vector2(-480.0, -640.0)
const HORIZON := 40.0

var mesas: Array = [] ## {x, l, h, plan}
var vautours: Array = [] ## {centre, rayon, phase}
var poussieres: Array = []
var cactus: Array = [] ## {x, h, bras}


func _preparer() -> void:
	for plan in 3:
		var x := -3200.0
		while x < 3200.0:
			var l := graine.randf_range(260.0, 700.0)
			mesas.append({"x": x, "l": l, "h": graine.randf_range(120.0, 360.0) * (0.6 + 0.35 * plan), "plan": plan})
			x += l + graine.randf_range(80.0, 400.0)
	for i in 3:
		vautours.append({"centre": Vector2(graine.randf_range(-600.0, 600.0), graine.randf_range(-800.0, -450.0)), "rayon": graine.randf_range(80.0, 180.0), "phase": graine.randf() * TAU})
	for i in 30:
		poussieres.append({"x": graine.randf_range(-1200.0, 1200.0), "y": graine.randf_range(-500.0, 100.0), "phase": graine.randf() * TAU})
	var demi := _demi_largeur()
	cactus.append({"x": -demi + 70.0, "h": 150.0, "bras": 2})
	cactus.append({"x": demi - 110.0, "h": 110.0, "bras": 1})
	cactus.append({"x": -160.0, "h": 60.0, "bras": 0})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, HORIZON))
	# 🌞 Un soleil blanc écrasant, ses rayons
	_plan(0.85)
	_rayons(SOLEIL, PI * 0.5, 2.6, 11, 1800.0, Color(1.0, 0.95, 0.8, 0.09))
	_fixe("soleil", func() -> void:
		_halo(SOLEIL, 420.0, Color(1.0, 0.95, 0.75, 0.9), 5)
		_cercle(SOLEIL, 76.0, Color("fffdf0"))
	)
	# 🦅 Vautours qui tournent en rond
	_plan(0.7)
	for v in vautours:
		var a: float = temps * 0.5 + float(v["phase"])
		var p: Vector2 = v["centre"] + Vector2(cos(a), sin(a) * 0.35) * float(v["rayon"])
		_oiseau(p, 16.0, Color(0.3, 0.15, 0.1), float(v["phase"]))
	# 🏔️ Les mesas sur trois plans, de plus en plus rouges en se rapprochant
	for plan in 3:
		_plan([0.6, 0.42, 0.25][plan])
		var sol_y: float = HORIZON + 20.0 * plan
		_fixe("mesas%d" % plan, func() -> void:
			var teinte: Color = [Color("f0b08a"), Color("d6805a"), Color("a84a30")][plan]
			for m in mesas:
				if int(m["plan"]) != plan:
					continue
				var x := float(m["x"])
				var l := float(m["l"])
				var h := float(m["h"])
				_plein(PackedVector2Array([Vector2(x, sol_y + 40.0), Vector2(x + l * 0.12, sol_y - h * 0.8), Vector2(x + l * 0.2, sol_y - h), Vector2(x + l * 0.8, sol_y - h), Vector2(x + l * 0.9, sol_y - h * 0.7), Vector2(x + l, sol_y + 40.0)]), teinte)
				_rect(Rect2(x + l * 0.2, sol_y - h, l * 0.6, 8.0), teinte.lightened(0.15))
				for k in 3:
					_ligne(Vector2(x + l * 0.14, sol_y - h * (0.55 - k * 0.15)), Vector2(x + l * 0.88, sol_y - h * (0.55 - k * 0.15)), teinte.darkened(0.12), 3.0)
		)
		_brume(sol_y + 30.0, 60.0, Color(1.0, 0.85, 0.6, 0.12), 20.0, plan)
	_premier_plan()
	# 🪨 Le plateau de roche rouge : strates, ombre, fissures, cactus, buissons, os, corniches
	var demi := _demi_largeur()
	_fixe("plateau", func() -> void:
		_rect(Rect2(-6000.0, HORIZON + 60.0, 12000.0, 5000.0), Color("8a3a26"))
		var ile := _points_ile()
		_plein(_ile_reduite(ile, 1.03, 1.0, 16.0), Color(0.3, 0.1, 0.05, 0.35))
		_plein(ile, ROCHE)
		for k in 7:
			var y := 14.0 + k * 48.0
			var pts := PackedVector2Array()
			for i in 25:
				var x := -demi + i * 2.0 * demi / 24.0
				pts.append(Vector2(x, y + sin(x * 0.02 + k) * 6.0))
			_trait(pts, [STRATE, ROCHE_SOMBRE, ROCHE_CLAIRE][k % 3], 10.0 if k % 2 == 0 else 5.0)
		_plein(_ile_reduite(ile, 0.85, 0.4, 290.0), Color(ROCHE_SOMBRE, 0.7))
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 14.0), ROCHE_CLAIRE)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 4.0), ROCHE_CLAIRE.lightened(0.25))
		for i in 7:
			var x := -demi + 50.0 + i * (2.0 * demi - 100.0) / 6.0
			_cercle(Vector2(x, -4.0), 8.0 + 4.0 * (i % 2), ROCHE_SOMBRE)
			_ligne(Vector2(x + 20.0, 4.0), Vector2(x + 34.0 + 10.0 * (i % 2), 30.0), ROCHE_SOMBRE, 2.0)
		# 🌵 Cactus, buissons secs, os blanchi
		for c in cactus:
			_cactus(Vector2(float(c["x"]), -6.0), float(c["h"]), int(c["bras"]))
		for i in 3:
			var x: float = [-demi + 200.0, 240.0, demi - 260.0][i]
			for k in 9:
				var a: float = PI + k * PI / 8.0
				_ligne(Vector2(x, -6.0), Vector2(x, -6.0) + Vector2(cos(a), sin(a)) * (22.0 + 8.0 * (k % 2)), Color("a88a5a"), 2.0)
		_arc(Vector2(demi - 180.0, -6.0), 14.0, PI, TAU, 10, Color("f3ead8"), 6.0)
		_ligne(Vector2(demi - 150.0, -8.0), Vector2(demi - 100.0, -8.0), Color("f3ead8"), 5.0)
		# 🪨 Corniches-plateformes en roche stratifiée
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_plein(PackedVector2Array([r.position + Vector2(-14.0, 0.0), r.end + Vector2(14.0, -16.0), r.end + Vector2(-6.0, 34.0), r.position + Vector2(r.size.x * 0.5, 46.0), r.position + Vector2(10.0, 30.0)]), ROCHE)
			_ligne(r.position + Vector2(0.0, 22.0), r.end + Vector2(0.0, 6.0), STRATE, 6.0)
			_rect(Rect2(r.position + Vector2(-14.0, 0.0), Vector2(r.size.x + 28.0, 10.0)), ROCHE_CLAIRE)
			_rect(Rect2(r.position + Vector2(-14.0, 0.0), Vector2(r.size.x + 28.0, 3.0)), ROCHE_CLAIRE.lightened(0.25))
			_cactus(Vector2(r.position.x + 30.0, r.position.y), 44.0, 1)
			_cercle(r.end + Vector2(-30.0, -6.0), 9.0, ROCHE_SOMBRE)
	)
	# 🌪️ Un virevoltant qui roule et rebondit, la poussière qui flotte dans la chaleur
	var vx := fmod(temps * 160.0, 2.0 * demi + 400.0) - demi - 200.0
	var saut: float = absf(sin(temps * 4.0)) * 24.0
	_transformer(Vector2(vx, -26.0 - saut), temps * 4.0)
	for k in 10:
		var a: float = k * TAU / 10.0
		_ligne(Vector2.ZERO, Vector2(cos(a), sin(a)) * 22.0, Color("b89a5a"), 2.0)
		_arc(Vector2.ZERO, 18.0 + 3.0 * (k % 2), a, a + 1.0, 6, Color("a0824a"), 2.0)
	_transformer(Vector2.ZERO)
	for p in poussieres:
		var x: float = float(p["x"]) + fmod(temps * 30.0 + float(p["phase"]) * 100.0, 600.0)
		var y: float = float(p["y"]) + sin(temps * 1.5 + float(p["phase"])) * 12.0
		_cercle(Vector2(x, y), 2.5, Color(1.0, 0.85, 0.6, 0.35 + 0.3 * sin(temps * 3.0 + float(p["phase"]))))



## 🌵 Un cactus : tronc, bras en « L », épines
func _cactus(pied: Vector2, hauteur: float, bras: int) -> void:
	var l := maxf(hauteur * 0.16, 10.0)
	_ligne(pied, pied + Vector2(0.0, -hauteur), CACTUS, l * 2.0)
	_cercle(pied + Vector2(0.0, -hauteur), l, CACTUS)
	_ligne(pied + Vector2(-l * 0.4, -4.0), pied + Vector2(-l * 0.4, -hauteur), CACTUS_CLAIR, l * 0.5)
	for k in bras:
		var cote: float = -1.0 if k == 0 else 1.0
		var y := -hauteur * (0.45 + 0.2 * k)
		_ligne(pied + Vector2(0.0, y), pied + Vector2(cote * l * 2.2, y), CACTUS, l * 1.4)
		_ligne(pied + Vector2(cote * l * 2.2, y), pied + Vector2(cote * l * 2.2, y - hauteur * 0.3), CACTUS, l * 1.4)
		_cercle(pied + Vector2(cote * l * 2.2, y - hauteur * 0.3), l * 0.7, CACTUS)
	for k in int(hauteur / 14.0):
		_ligne(pied + Vector2(-l - 4.0, -8.0 - k * 14.0), pied + Vector2(-l, -8.0 - k * 14.0), Color("e8e0b0"), 1.5)
		_ligne(pied + Vector2(l, -14.0 - k * 14.0), pied + Vector2(l + 4.0, -14.0 - k * 14.0), Color("e8e0b0"), 1.5)
	if bras == 2:
		_cercle(pied + Vector2(0.0, -hauteur - 6.0), 7.0, Color("ff6b8a"))
		_cercle(pied + Vector2(0.0, -hauteur - 6.0), 3.0, Color("ffe66d"))
