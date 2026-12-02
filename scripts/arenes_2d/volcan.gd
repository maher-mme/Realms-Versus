extends "res://scripts/arenes_2d/arene_2d.gd"
## 🌋 Cœur du volcan (terrain 2D) : une île de basalte au-dessus d'un lac de lave, le volcan
## qui gronde au loin, des nuages de cendre, des fissures qui rougeoient, des braises qui
## montent, deux dalles de roche en plateformes avec de la lave qui goutte.

const CIEL_HAUT := Color("120406")
const CIEL_BAS := Color("5a1a10")
const LAVE_CLAIRE := Color("ffd166")
const LAVE := Color("ff7a1a")
const LAVE_SOMBRE := Color("b3260a")
const BASALTE := Color("2a2426")
const BASALTE_CLAIR := Color("4a4044")
const CENDRE := Color("2b1c1e")
const LAC_Y := 200.0

var braises: Array = [] ## {x, y, vitesse, phase}
var cendres: Array = [] ## {x, y, l}
var bulles: Array = [] ## {x, phase}
var fissures: Array = [] ## [PackedVector2Array]
var pics: Array = [] ## {x, h, plan}


func _preparer() -> void:
	for i in 60:
		braises.append({"x": graine.randf_range(-1100.0, 1100.0), "y": graine.randf_range(0.0, 1200.0), "vitesse": graine.randf_range(40.0, 110.0), "phase": graine.randf() * TAU})
	for i in 10:
		cendres.append({"x": graine.randf_range(-2600.0, 2600.0), "y": graine.randf_range(-1300.0, -500.0), "l": graine.randf_range(300.0, 700.0)})
	for i in 16:
		bulles.append({"x": graine.randf_range(-1300.0, 1300.0), "phase": graine.randf() * 6.0})
	var demi := _demi_largeur()
	for i in 7:
		var pts := PackedVector2Array()
		var x := -demi + 70.0 + i * (2.0 * demi - 140.0) / 6.0
		var y := -2.0
		for k in 5:
			pts.append(Vector2(x, y))
			x += graine.randf_range(-22.0, 22.0)
			y += graine.randf_range(16.0, 34.0)
		fissures.append(pts)
	for plan in 2:
		for i in 18:
			pics.append({"x": graine.randf_range(-2800.0, 2800.0), "h": graine.randf_range(180.0, 460.0) * (0.7 + 0.5 * plan), "plan": plan})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, LAC_Y))
	# 🌋 Le volcan au loin, sa lueur, ses coulées, et les pics de roche noire
	_plan(0.65)
	var sommet := Vector2(700.0, -520.0)
	var gronde: float = 0.6 + 0.4 * absf(sin(temps * 0.7))
	_halo(sommet, 420.0 * gronde, Color(1.0, 0.4, 0.1, 0.5))
	_fixe("volcan", func() -> void:
		_plein(PackedVector2Array([sommet + Vector2(-60.0, 0.0), sommet + Vector2(60.0, 0.0), sommet + Vector2(640.0, 600.0), sommet + Vector2(-640.0, 600.0)]), Color("1c1214"))
	)
	for k in 3:
		var pts := PackedVector2Array([sommet + Vector2(-30.0 + k * 30.0, 4.0)])
		for j in 6:
			pts.append(sommet + Vector2(-30.0 + k * 30.0 + (j + 1) * (k - 1) * 40.0 + sin(j * 2.0 + k) * 20.0, 4.0 + (j + 1) * 70.0))
		_trait(pts, Color(LAVE, 0.6 + 0.4 * gronde), 6.0)
	for j in 8:
		var t := fmod(temps * 0.25 + j * 0.3, 2.4)
		_cercle(sommet + Vector2(-20.0 + sin(t * 2.0 + j) * 60.0 + t * 30.0, -10.0 - t * 160.0), 30.0 + t * 50.0, Color(0.3, 0.2, 0.2, 0.35 * (1.0 - t / 2.4)))
	for plan in 2:
		_plan([0.5, 0.3][plan])
		_fixe("pics%d" % plan, func() -> void:
			var teinte: Color = [Color("1a1012"), Color("0f0a0b")][plan]
			for p in pics:
				if int(p["plan"]) != plan:
					continue
				var x := float(p["x"])
				var h := float(p["h"])
				_plein(PackedVector2Array([Vector2(x - h * 0.5, LAC_Y + 10.0), Vector2(x - h * 0.1, LAC_Y - h), Vector2(x + h * 0.15, LAC_Y - h * 0.8), Vector2(x + h * 0.5, LAC_Y + 10.0)]), teinte)
		)
	# ☁️ Nuages de cendre, éclairés par en dessous
	_plan(0.7)
	for c in cendres:
		var x := fmod(float(c["x"]) + temps * 6.0 + 3000.0, 6000.0) - 3000.0
		_nuage(Vector2(x, float(c["y"])), float(c["l"]), CENDRE)
		_nuage(Vector2(x, float(c["y"]) + 12.0), float(c["l"]) * 0.9, Color("4a2420"))
	_premier_plan()
	# 🔥 Le lac de lave : dégradé, vagues de lumière, bulles qui éclatent
	_fixe("lac", func() -> void:
		_degrade(LAC_Y, 700.0, LAVE_CLAIRE, LAVE_SOMBRE, 16)
		_rect(Rect2(-6000.0, 700.0, 12000.0, 4000.0), LAVE_SOMBRE.darkened(0.3))
		_rect_degrade(Rect2(-6000.0, LAC_Y - 90.0, 12000.0, 90.0), Color(1.0, 0.5, 0.1, 0.0), Color(1.0, 0.6, 0.2, 0.45), 8)
	)
	for i in 6:
		var pts := PackedVector2Array()
		for k in 61:
			var x := -3000.0 + k * 100.0
			pts.append(Vector2(x, LAC_Y + 20.0 + i * 50.0 + sin(x * 0.006 + temps * 0.8 + i) * 10.0))
		_trait(pts, Color(LAVE_CLAIRE, 0.35 - i * 0.05), 4.0)
	for b in bulles:
		var t := fmod(temps * 0.8 + float(b["phase"]), 6.0)
		if t < 1.4:
			var r := 10.0 + t * 24.0
			_arc(Vector2(float(b["x"]), LAC_Y + 30.0), r, PI, TAU, 14, Color(LAVE_CLAIRE, 1.0 - t / 1.4), 5.0)
	# 🏝️ L'île de basalte, éclairée par la lave en dessous, avec ses fissures qui rougeoient
	var demi := _demi_largeur()
	_fixe("ile", func() -> void:
		var ile := _points_ile()
		_plein(ile, BASALTE)
		var dessous := PackedVector2Array()
		for p in ile:
			if p.y > 1.0:
				dessous.append(p)
		if dessous.size() >= 2:
			_trait(dessous, Color(1.0, 0.45, 0.1, 0.25), 36.0)
			_trait(dessous, Color(1.0, 0.55, 0.15, 0.6), 12.0)
			_trait(dessous, Color(LAVE_CLAIRE, 0.8), 4.0)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 14.0), BASALTE_CLAIR)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 4.0), BASALTE_CLAIR.lightened(0.15))
		for i in 10:
			var x := -demi + 20.0 + i * (2.0 * demi - 40.0) / 9.0
			_plein(PackedVector2Array([Vector2(x - 14.0, -6.0), Vector2(x - 3.0, -28.0 - 10.0 * (i % 3)), Vector2(x + 12.0, -6.0)]), BASALTE_CLAIR.darkened(0.1))
	)
	var chaleur: float = 0.7 + 0.3 * sin(temps * 2.5)
	for f in fissures:
		_trait(f, Color(LAVE, 0.9 * chaleur), 5.0)
		_trait(f, Color(LAVE_CLAIRE, 0.8 * chaleur), 2.0)
		_halo(f[0] + Vector2(0.0, 8.0), 40.0, Color(1.0, 0.5, 0.1, 0.5 * chaleur), 3)
	# 🪨 Dalles de roche en plateformes, lave qui goutte en dessous
	_fixe("dalles", func() -> void:
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_plein(PackedVector2Array([r.position + Vector2(-10.0, 0.0), r.position + Vector2(r.size.x + 10.0, 0.0), r.position + Vector2(r.size.x - 20.0, 40.0), r.position + Vector2(r.size.x * 0.5, 54.0), r.position + Vector2(24.0, 42.0)]), BASALTE)
			_rect(Rect2(r.position + Vector2(-10.0, 0.0), Vector2(r.size.x + 20.0, 8.0)), BASALTE_CLAIR)
	)
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		_ligne(r.position + Vector2(-6.0, 14.0), r.position + Vector2(r.size.x + 6.0, 14.0), Color(LAVE, 0.8 * chaleur), 3.0)
		for k in 4:
			var x := r.position.x + r.size.x * (0.15 + 0.23 * k)
			var t := fposmod(temps * 0.6 + k * 0.7 + r.position.x * 0.001, 2.0)
			_ligne(Vector2(x, r.position.y + 30.0), Vector2(x, r.position.y + 30.0 + t * 26.0), Color(LAVE, 0.9), 4.0)
			_cercle(Vector2(x, r.position.y + 30.0 + t * 26.0), 5.0, LAVE_CLAIRE)
	# 🔥 Braises qui montent en vacillant
	for b in braises:
		var y: float = LAC_Y - fmod(float(b["y"]) + temps * float(b["vitesse"]), 1200.0)
		var x: float = float(b["x"]) + sin(temps * 2.0 + float(b["phase"])) * 20.0
		var vie: float = clampf((LAC_Y - y) / 1200.0, 0.0, 1.0)
		_cercle(Vector2(x, y), 3.5 - 2.0 * vie, Color(1.0, 0.6 - 0.3 * vie, 0.1, 1.0 - vie))
