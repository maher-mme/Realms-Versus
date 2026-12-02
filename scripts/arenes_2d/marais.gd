extends "res://scripts/arenes_2d/arene_2d.gd"
## 🪦 Marais hanté (terrain 2D) : une nuit de brume sur un marécage, une lune verte, des arbres
## morts tordus en parallaxe, des feux follets qui dérivent, des pierres tombales, deux vieux
## ponts de bois en plateformes, des chauves-souris, des nénuphars et des yeux dans l'eau.

const CIEL_HAUT := Color("070d0b")
const CIEL_BAS := Color("1e3028")
const EAU := Color("16301f")
const EAU_SOMBRE := Color("0a1a10")
const BOUE := Color("2b2217")
const BOUE_SOMBRE := Color("1a140d")
const HERBE := Color("3a5a2a")
const BOIS := Color("4a3a28")
const BOIS_CLAIR := Color("6a5a3c")
const PIERRE := Color("7a8278")
const FOLLET := Color("8affc8")
const LUNE := Vector2(-520.0, -680.0)

var arbres: Array = [] ## {x, h, plan, graine}
var follets: Array = [] ## {p, phase}
var chauves: Array = [] ## {y, vitesse, decalage, phase}
var tombes: Array = [] ## {x, type}
var nenuphars: Array = [] ## {x, r, fleur}
var bulles: Array = []


func _preparer() -> void:
	for plan in 2:
		for i in [16, 10][plan]:
			arbres.append({"x": graine.randf_range(-2800.0, 2800.0), "h": graine.randf_range(260.0, 520.0) * (0.75 + 0.3 * plan), "plan": plan, "graine": graine.randi()})
	for i in 12:
		follets.append({"p": Vector2(graine.randf_range(-800.0, 800.0), graine.randf_range(-500.0, -40.0)), "phase": graine.randf() * TAU})
	for i in 7:
		chauves.append({"y": graine.randf_range(-800.0, -350.0), "vitesse": graine.randf_range(80.0, 140.0), "decalage": graine.randf_range(0.0, 2600.0), "phase": graine.randf() * TAU})
	var demi := _demi_largeur()
	for i in 6:
		tombes.append({"x": -demi + 70.0 + i * (2.0 * demi - 140.0) / 5.0 + graine.randf_range(-20.0, 20.0), "type": i % 3})
	for i in 12:
		nenuphars.append({"x": graine.randf_range(-1300.0, 1300.0), "r": graine.randf_range(14.0, 30.0), "fleur": graine.randf() < 0.4})
	for i in 14:
		bulles.append({"x": graine.randf_range(-1300.0, 1300.0), "phase": graine.randf() * 5.0})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, 70.0))
	# 🌕 Une lune verdâtre voilée, ses rayons, et les chauves-souris devant
	_plan(0.85)
	_fixe("lune", func() -> void:
		_halo(LUNE, 320.0, Color(0.6, 1.0, 0.75, 0.5), 5)
		_cercle(LUNE, 70.0, Color("d8f0c8"))
		_cercle(LUNE + Vector2(-18.0, 10.0), 12.0, Color("b8d0a8"))
		_cercle(LUNE + Vector2(22.0, -20.0), 8.0, Color("b8d0a8"))
	)
	_rayons(LUNE, PI * 0.45, 1.0, 6, 1500.0, Color(0.6, 1.0, 0.7, 0.05))
	_plan(0.7)
	for c in chauves:
		var x := fmod(float(c["decalage"]) + temps * float(c["vitesse"]), 2600.0) - 1300.0
		var y := float(c["y"]) + sin(temps * 3.0 + float(c["phase"])) * 18.0
		var aile: float = 8.0 * sin(temps * 12.0 + float(c["phase"]))
		_plein(PackedVector2Array([Vector2(x, y), Vector2(x - 16.0, y - 8.0 + aile), Vector2(x - 8.0, y + 2.0), Vector2(x, y + 6.0), Vector2(x + 8.0, y + 2.0), Vector2(x + 16.0, y - 8.0 + aile)]), Color("0b0f0c"))
	# 🌳 Arbres morts tordus sur deux plans, avec de la brume entre
	for plan in 2:
		_plan([0.5, 0.28][plan])
		var sol_y: float = [70.0, 60.0][plan]
		_fixe("arbres%d" % plan, func() -> void:
			var teinte: Color = [Color("131e18"), Color("0a120d")][plan]
			for a in arbres:
				if int(a["plan"]) != plan:
					continue
				_arbre_mort(Vector2(float(a["x"]), sol_y), float(a["h"]), teinte, int(a["graine"]))
		)
		_brume(sol_y - 40.0, 80.0, Color(0.6, 0.8, 0.7, 0.07 + 0.03 * plan), 9.0 + 4.0 * plan, plan)
	_premier_plan()
	# 🌊 L'eau du marais : sombre, ondulations, nénuphars, bulles, deux yeux qui guettent
	_fixe("eau", func() -> void:
		_degrade(70.0, 600.0, EAU, EAU_SOMBRE, 12)
		_rect(Rect2(-6000.0, 600.0, 12000.0, 5000.0), EAU_SOMBRE)
	)
	for i in 5:
		var pts := PackedVector2Array()
		for k in 61:
			var x := -3000.0 + k * 100.0
			pts.append(Vector2(x, 90.0 + i * 40.0 + sin(x * 0.008 + temps * 0.6 + i) * 4.0))
		_trait(pts, Color(0.5, 0.8, 0.6, 0.12), 2.0)
	for n in nenuphars:
		var p := Vector2(float(n["x"]), 84.0 + sin(temps + float(n["x"])) * 2.0)
		var r := float(n["r"])
		_arc(p, r, 0.3, TAU - 0.3, 16, Color("3f7a3a"), r * 0.8)
		if n["fleur"]:
			for k in 6:
				var a: float = k * TAU / 6.0 + temps * 0.2
				_ligne(p, p + Vector2(cos(a), sin(a) * 0.5) * r * 0.7, Color("f2b8c6"), 4.0)
			_cercle(p, 3.0, Color("ffe27a"))
	for b in bulles:
		var t := fmod(temps * 0.6 + float(b["phase"]), 5.0)
		if t < 1.0:
			_arc(Vector2(float(b["x"]), 100.0 + float(b["phase"]) * 30.0), 4.0 + t * 12.0, 0.0, TAU, 10, Color(0.6, 0.9, 0.7, 0.4 * (1.0 - t)), 1.5)
	var yeux := Vector2(_demi_largeur() + 260.0, 112.0)
	var cligne: float = 1.0 if fmod(temps, 4.0) > 0.3 else 0.1
	for k: float in [-1.0, 1.0]:
		_cercle(yeux + Vector2(k * 14.0, 0.0), 6.0 * cligne, Color("ffe27a"))
		_cercle(yeux + Vector2(k * 14.0, 0.0), 2.5 * cligne, Color("111111"))
	_arc(yeux, 34.0, PI, TAU, 14, Color("1f4a2e"), 14.0)
	# 🏝️ L'île de boue, herbes sombres, racines, pierres tombales, poteau de la lanterne, ponts
	var demi := _demi_largeur()
	var poteau := Vector2(demi - 60.0, -6.0)
	_fixe("ile", func() -> void:
		var ile := _points_ile()
		_plein(ile, BOUE)
		_plein(_ile_reduite(ile, 0.9, 0.8, 70.0), BOUE_SOMBRE)
		for i in 8:
			var x := -demi + 40.0 + i * (2.0 * demi - 80.0) / 7.0
			_ligne(Vector2(x, 10.0), Vector2(x + 24.0 * sin(float(i) * 2.0), 60.0 + 30.0 * (i % 3)), BOUE_SOMBRE.lightened(0.12), 5.0)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 16.0), HERBE)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 5.0), HERBE.lightened(0.15))
	)
	for i in 50:
		var x := -demi + 6.0 + i * (2.0 * demi - 12.0) / 49.0
		_ligne(Vector2(x, -6.0), Vector2(x + 4.0 * sin(temps * 1.5 + i), -18.0 - 10.0 * (i % 3)), HERBE.lightened(0.2), 2.0)
	_fixe("tombes", func() -> void:
		for t in tombes:
			_tombe(Vector2(float(t["x"]), -6.0), int(t["type"]))
		_ligne(poteau, poteau + Vector2(0.0, -150.0), BOIS, 7.0)
		_ligne(poteau + Vector2(0.0, -150.0), poteau + Vector2(-40.0, -150.0), BOIS, 6.0)
		# 🌉 Vieux ponts de bois en plateformes : planches dépareillées, poteaux, lampe
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			for k: float in [0.1, 0.9]:
				_ligne(Vector2(r.position.x + r.size.x * k, r.position.y), Vector2(r.position.x + r.size.x * k, 10.0), BOIS.darkened(0.3), 9.0)
			var nb := int(r.size.x / 26.0)
			for k in nb:
				if k % 5 == 3:
					continue
				var x := r.position.x + k * 26.0
				_rect(Rect2(x, r.position.y + (2.0 if k % 3 == 0 else 0.0), 24.0, 14.0), BOIS if k % 2 == 0 else BOIS_CLAIR)
				_rect(Rect2(x, r.position.y + (2.0 if k % 3 == 0 else 0.0), 24.0, 3.0), BOIS_CLAIR.lightened(0.15))
			for k: float in [0.1, 0.9]:
				_ligne(Vector2(r.position.x + r.size.x * k, r.position.y), Vector2(r.position.x + r.size.x * k, r.position.y - 46.0), BOIS, 5.0)
			_cercle(Vector2(r.end.x - 20.0, r.position.y + 20.0), 10.0, Color("3f7a3a"))
	)
	# 🏮 La lanterne qui se balance au poteau, les cordes des ponts
	var lanterne := poteau + Vector2(-40.0 + sin(temps * 1.2) * 4.0, -120.0)
	_ligne(poteau + Vector2(-40.0, -150.0), lanterne, Color("222222"), 2.0)
	var flamme: float = 0.8 + 0.2 * sin(temps * 8.0)
	_halo(lanterne + Vector2(0.0, 10.0), 110.0 * flamme, Color(0.6, 1.0, 0.75, 0.8))
	_rect(Rect2(lanterne + Vector2(-9.0, 0.0), Vector2(18.0, 24.0)), Color("2a2a2a"))
	_rect(Rect2(lanterne + Vector2(-6.0, 4.0), Vector2(12.0, 16.0)), Color(FOLLET, 0.9 * flamme))
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		var pts := PackedVector2Array()
		for k in 11:
			var t := k / 10.0
			pts.append(Vector2(r.position.x + r.size.x * (0.1 + 0.8 * t), r.position.y - 44.0 + 12.0 * sin(t * PI) + 2.0 * sin(temps * 2.0 + k)))
		_trait(pts, Color("8a7a5a"), 2.5)
		for k in 4:
			_ligne(pts[2 + k * 2], Vector2(pts[2 + k * 2].x, r.position.y), Color("8a7a5a"), 1.5)
	# 👻 Feux follets qui dérivent en laissant une traînée
	for f in follets:
		var p: Vector2 = f["p"] + Vector2(sin(temps * 0.6 + float(f["phase"])) * 60.0, cos(temps * 0.8 + float(f["phase"]) * 2.0) * 30.0)
		var a: float = 0.5 + 0.5 * absf(sin(temps * 1.8 + float(f["phase"])))
		for k in 4:
			var q: Vector2 = f["p"] + Vector2(sin(temps * 0.6 + float(f["phase"]) - k * 0.15) * 60.0, cos(temps * 0.8 + float(f["phase"]) * 2.0 - k * 0.2) * 30.0)
			_cercle(q, 5.0 - k, Color(FOLLET, 0.25 * a * (1.0 - k * 0.2)))
		_halo(p, 36.0, Color(FOLLET, a))
		_cercle(p, 5.0, Color(0.9, 1.0, 0.95, a))



## 🌳 Un arbre mort : tronc puis branches tordues, tirées au sort d'après une graine
func _arbre_mort(pied: Vector2, hauteur: float, teinte: Color, germe: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = germe
	_ligne(pied, pied + Vector2(0.0, -hauteur * 0.55), teinte, hauteur * 0.09)
	_branche(pied + Vector2(0.0, -hauteur * 0.55), -PI * 0.5, hauteur * 0.45, hauteur * 0.06, teinte, g, 3)


func _branche(depart: Vector2, angle: float, longueur: float, epaisseur: float, teinte: Color, g: RandomNumberGenerator, niveau: int) -> void:
	var fin := depart + Vector2(cos(angle), sin(angle)) * longueur
	_ligne(depart, fin, teinte, maxf(epaisseur, 2.0))
	if niveau <= 0:
		return
	for k in 2:
		var a := angle + g.randf_range(0.25, 0.9) * (-1.0 if k == 0 else 1.0)
		_branche(fin, a, longueur * g.randf_range(0.55, 0.75), epaisseur * 0.6, teinte, g, niveau - 1)


## 🪦 Une pierre tombale : arrondie, croix ou dalle penchée
func _tombe(pied: Vector2, type: int) -> void:
	if type == 0:
		_rect(Rect2(pied + Vector2(-16.0, -40.0), Vector2(32.0, 40.0)), PIERRE)
		_arc(pied + Vector2(0.0, -40.0), 16.0, PI, TAU, 12, PIERRE, 16.0)
		_ligne(pied + Vector2(-8.0, -30.0), pied + Vector2(8.0, -30.0), PIERRE.darkened(0.3), 2.0)
		_ligne(pied + Vector2(-8.0, -22.0), pied + Vector2(8.0, -22.0), PIERRE.darkened(0.3), 2.0)
	elif type == 1:
		_ligne(pied, pied + Vector2(0.0, -56.0), PIERRE, 9.0)
		_ligne(pied + Vector2(-16.0, -40.0), pied + Vector2(16.0, -40.0), PIERRE, 9.0)
	else:
		_transformer(pied, -0.18)
		_rect(Rect2(-14.0, -46.0, 28.0, 46.0), PIERRE.darkened(0.15))
		_rect(Rect2(-14.0, -46.0, 28.0, 6.0), PIERRE)
		_transformer(Vector2.ZERO)
	_cercle(pied + Vector2(10.0, -4.0), 6.0, HERBE.lightened(0.1))
