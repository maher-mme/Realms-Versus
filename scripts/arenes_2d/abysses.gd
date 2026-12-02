extends "res://scripts/arenes_2d/arene_2d.gd"
## 🌊 Abysses (terrain 2D) : le fond de la mer, des rayons de lumière qui descendent, des bulles
## qui montent, une épave derrière le récif, des bancs de poissons, des méduses, des algues qui
## ondulent, des coraux, deux pièces de l'épave en plateformes, et un poisson-lanterne tout en bas.

const EAU_HAUT := Color("1a8ab8")
const EAU_MILIEU := Color("0a4a7a")
const EAU_BAS := Color("03142a")
const ROCHE := Color("2c3f52")
const ROCHE_CLAIRE := Color("4a6478")
const SABLE := Color("6f8a7e")
const BOIS := Color("4a3a2a")
const BOIS_CLAIR := Color("6a5438")
const ALGUE := Color("1f7a4a")
const ALGUE_CLAIRE := Color("3aa86a")

var bulles: Array = [] ## {x, y, vitesse, rayon}
var algues: Array = [] ## {x, y, h, phase}
var poissons: Array = [] ## {y, vitesse, decalage, phase, couleur, nombre}
var meduses: Array = [] ## {x, y, phase, taille}
var coraux: Array = []
var recifs: Array = [] ## {x, l, h, plan}


func _preparer() -> void:
	for i in 50:
		bulles.append({"x": graine.randf_range(-1200.0, 1200.0), "y": graine.randf_range(0.0, 1600.0), "vitesse": graine.randf_range(30.0, 80.0), "rayon": graine.randf_range(2.0, 6.0)})
	var demi := _demi_largeur()
	for i in 14:
		var cote: float = -1.0 if i % 2 == 0 else 1.0
		algues.append({"x": cote * (demi + 20.0 + graine.randf_range(0.0, 400.0)), "y": 60.0 + graine.randf_range(0.0, 300.0), "h": graine.randf_range(90.0, 220.0), "phase": graine.randf() * TAU})
	for i in 4:
		poissons.append({"y": graine.randf_range(-700.0, -150.0), "vitesse": graine.randf_range(30.0, 70.0) * (1.0 if i % 2 == 0 else -1.0), "decalage": graine.randf_range(0.0, 2800.0), "phase": graine.randf() * TAU, "couleur": [Color("ffb347"), Color("5cd6ff"), Color("ff6b8a"), Color("ffe66d")][i], "nombre": graine.randi_range(6, 11)})
	for i in 5:
		meduses.append({"x": graine.randf_range(-1000.0, 1000.0), "y": graine.randf_range(0.0, 1000.0), "phase": graine.randf() * TAU, "taille": graine.randf_range(18.0, 36.0)})
	for i in 10:
		coraux.append({"p": Vector2(-demi + 30.0 + i * (2.0 * demi - 60.0) / 9.0, -4.0), "couleur": [Color("ff6b8a"), Color("ff9f43"), Color("c56cf0"), Color("ffd166"), Color("5cd6ff")][i % 5], "type": i % 3})
	for plan in 2:
		for i in 12:
			recifs.append({"x": graine.randf_range(-2800.0, 2800.0), "l": graine.randf_range(200.0, 600.0), "h": graine.randf_range(120.0, 380.0) * (0.7 + 0.5 * plan), "plan": plan})


func _dessiner() -> void:
	_fixe("eau", func() -> void:
		_degrade(-3200.0, -600.0, EAU_HAUT, EAU_MILIEU, 20)
		_degrade(-600.0, 900.0, EAU_MILIEU, EAU_BAS, 24)
		_rect(Rect2(-6000.0, 900.0, 12000.0, 5000.0), EAU_BAS)
	)
	# 🌞 Rayons de lumière qui descendent de la surface et bougent lentement
	_plan(0.7)
	for i in 7:
		var x: float = -1500.0 + i * 500.0 + sin(temps * 0.2 + i) * 80.0
		_plein(PackedVector2Array([Vector2(x - 40.0, -1400.0), Vector2(x + 40.0, -1400.0), Vector2(x + 260.0 + sin(temps * 0.3 + i) * 40.0, 500.0), Vector2(x + 100.0, 500.0)]), Color(0.7, 0.9, 1.0, 0.05 + 0.03 * sin(temps * 0.7 + i)))
	# 🪨 Récifs lointains et l'épave couchée, sur deux plans
	for plan in 2:
		_plan([0.5, 0.3][plan])
		var teinte: Color = [Color("0f3450"), Color("0a2740")][plan]
		_fixe("recifs%d" % plan, func() -> void:
			for r in recifs:
				if int(r["plan"]) != plan:
					continue
				var x := float(r["x"])
				var l := float(r["l"])
				var h := float(r["h"])
				_plein(PackedVector2Array([Vector2(x - l * 0.5, 400.0), Vector2(x - l * 0.3, 400.0 - h * 0.7), Vector2(x - l * 0.05, 400.0 - h), Vector2(x + l * 0.25, 400.0 - h * 0.6), Vector2(x + l * 0.5, 400.0)]), teinte)
		)
		if plan == 1:
			_epave(Vector2(-520.0, 380.0), teinte.lightened(0.08))
	# 🐟 Bancs de poissons qui ondulent, méduses qui montent en pulsant
	_plan(0.35)
	for p in poissons:
		var v := float(p["vitesse"])
		var tete := fmod(float(p["decalage"]) + temps * absf(v), 2800.0) - 1400.0
		for k in int(p["nombre"]):
			var x: float = (tete if v > 0.0 else -tete) - signf(v) * k * 22.0
			var y: float = float(p["y"]) + sin(temps * 2.0 + k * 0.6 + float(p["phase"])) * 14.0 + (k % 3) * 12.0
			_poisson(Vector2(x, y), signf(v), p["couleur"], k)
	_premier_plan()
	for m in meduses:
		var t := fmod(temps * 18.0 + float(m["y"]), 1400.0)
		var p := Vector2(float(m["x"]) + sin(temps * 0.6 + float(m["phase"])) * 40.0, 700.0 - t)
		var taille := float(m["taille"])
		var pulse: float = 1.0 + 0.12 * sin(temps * 3.0 + float(m["phase"]))
		_halo(p, taille * 2.4, Color(1.0, 0.6, 0.9, 0.5), 3)
		for k in 5:
			var pts := PackedVector2Array()
			for j in 6:
				pts.append(p + Vector2(-taille * 0.6 + k * taille * 0.3 + sin(temps * 2.5 + j * 0.8 + k) * 6.0 * j / 5.0, j * taille * 0.45))
			_trait(pts, Color(1.0, 0.75, 0.95, 0.5), 2.0)
		_arc(p, taille * pulse, PI, TAU, 16, Color(1.0, 0.7, 0.95, 0.75), taille * 0.5)
		_arc(p + Vector2(0.0, -taille * 0.2), taille * 0.45 * pulse, PI, TAU, 10, Color(1.0, 0.9, 1.0, 0.6), 5.0)
	# 🪨 Le récif du combat : roche, sable dessus, coraux, algues
	var demi := _demi_largeur()
	_fixe("recif", func() -> void:
		var ile := _points_ile()
		_plein(ile, ROCHE)
		_plein(_ile_reduite(ile, 0.9, 0.7, 120.0), ROCHE.darkened(0.35))
		for i in 8:
			var x := -demi + 40.0 + i * (2.0 * demi - 80.0) / 7.0
			_cercle(Vector2(x, 60.0 + 40.0 * (i % 3)), 26.0 + 10.0 * (i % 2), ROCHE_CLAIRE.darkened(0.2))
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 18.0), SABLE)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 5.0), SABLE.lightened(0.2))
		for i in 20:
			_cercle(Vector2(-demi + 15.0 + i * (2.0 * demi - 30.0) / 19.0, 4.0), 3.0, SABLE.darkened(0.25))
	)
	for c in coraux:
		_corail(c["p"], c["couleur"], int(c["type"]))
	for al in algues:
		_algue(Vector2(float(al["x"]), float(al["y"])), float(al["h"]), float(al["phase"]))
	# 🚢 Pièces de l'épave en plateformes : planches moussues, barnacles, une ancre qui pend
	_fixe("epave_pf", func() -> void:
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 22.0)), BOIS)
			for k in int(r.size.x / 32.0) + 1:
				_ligne(Vector2(r.position.x + k * 32.0, r.position.y), Vector2(r.position.x + k * 32.0 + 3.0, r.position.y + 22.0), BOIS.darkened(0.4), 2.0)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 5.0)), BOIS_CLAIR)
			for k in 4:
				var x := r.position.x + 20.0 + k * (r.size.x - 40.0) / 3.0
				_cercle(Vector2(x, r.position.y - 2.0), 10.0 + 4.0 * (k % 2), ALGUE)
				_cercle(Vector2(x + 8.0, r.position.y + 24.0), 5.0, Color("c9c2a6"))
	)
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		for k in 3:
			_algue(Vector2(r.position.x + 40.0 + k * (r.size.x - 80.0) / 2.0, r.position.y), 60.0, float(k) + r.position.x)
		if r.get_center().x > 0.0:
			var ancre := Vector2(r.end.x - 40.0, r.position.y + 22.0)
			_ligne(ancre, ancre + Vector2(sin(temps) * 4.0, 60.0), Color("8a8a8a"), 3.0)
			var bas := ancre + Vector2(sin(temps) * 4.0, 60.0)
			_ligne(bas, bas + Vector2(0.0, 40.0), Color("5a5a5a"), 6.0)
			_arc(bas + Vector2(0.0, 30.0), 22.0, 0.2, PI - 0.2, 12, Color("5a5a5a"), 6.0)
			_ligne(bas + Vector2(-16.0, 8.0), bas + Vector2(16.0, 8.0), Color("5a5a5a"), 5.0)
	# 🫧 Bulles qui montent, et le poisson-lanterne dans le noir en bas
	for b in bulles:
		var y: float = 700.0 - fmod(float(b["y"]) + temps * float(b["vitesse"]), 1600.0)
		var x: float = float(b["x"]) + sin(temps * 1.5 + y * 0.02) * 10.0
		_arc(Vector2(x, y), float(b["rayon"]), 0.0, TAU, 10, Color(0.8, 0.95, 1.0, 0.5), 1.5)
	var lanterne := Vector2(demi + 300.0 + sin(temps * 0.4) * 60.0, 700.0 + sin(temps * 0.7) * 30.0)
	_halo(lanterne, 90.0, Color(0.6, 1.0, 0.9, 0.9), 5)
	_cercle(lanterne, 6.0, Color("d9fff5"))
	_ligne(lanterne, lanterne + Vector2(30.0, 40.0), Color("0a1f2e"), 3.0)
	_cercle(lanterne + Vector2(60.0, 60.0), 40.0, Color("081a28"))
	_cercle(lanterne + Vector2(42.0, 50.0), 5.0, Color(0.8, 1.0, 0.9, 0.8))
	for k in 5:
		_ligne(lanterne + Vector2(28.0 + k * 10.0, 72.0), lanterne + Vector2(30.0 + k * 10.0, 88.0 + 6.0 * (k % 2)), Color("d9fff5"), 2.0)



## 🚢 Une épave couchée : coque, mât penché, voile déchirée
func _epave(p: Vector2, teinte: Color) -> void:
	_plein(PackedVector2Array([p + Vector2(-320.0, 0.0), p + Vector2(-280.0, -120.0), p + Vector2(260.0, -150.0), p + Vector2(340.0, -40.0), p + Vector2(320.0, 0.0)]), teinte)
	_ligne(p + Vector2(-40.0, -130.0), p + Vector2(60.0, -520.0), teinte.lightened(0.1), 12.0)
	_ligne(p + Vector2(-80.0, -400.0), p + Vector2(200.0, -440.0), teinte.lightened(0.1), 8.0)
	_plein(PackedVector2Array([p + Vector2(-70.0, -395.0), p + Vector2(150.0, -430.0), p + Vector2(120.0 + sin(temps) * 10.0, -300.0), p + Vector2(20.0, -340.0), p + Vector2(-30.0, -250.0)]), Color(teinte.lightened(0.25), 0.8))
	for k in 5:
		_cercle(p + Vector2(-200.0 + k * 100.0, -70.0), 12.0, teinte.darkened(0.4))


## 🐟 Un petit poisson : corps en losange, queue, œil
func _poisson(p: Vector2, sens: float, couleur: Color, k: int) -> void:
	var t := 10.0 + 2.0 * (k % 3)
	_plein(PackedVector2Array([p + Vector2(sens * t * 1.2, 0.0), p + Vector2(0.0, -t * 0.5), p + Vector2(-sens * t, 0.0), p + Vector2(0.0, t * 0.5)]), couleur)
	_plein(PackedVector2Array([p + Vector2(-sens * t * 0.9, 0.0), p + Vector2(-sens * t * 1.5, -t * 0.5), p + Vector2(-sens * t * 1.5, t * 0.5)]), couleur.darkened(0.2))
	_cercle(p + Vector2(sens * t * 0.7, -t * 0.1), 1.8, Color("0a1a2a"))


## 🌿 Une algue qui ondule : une bande de segments décalés par une sinusoïde
func _algue(pied: Vector2, hauteur: float, phase: float) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var t := k / 7.0
		pts.append(pied + Vector2(sin(temps * 1.6 + phase + t * 3.0) * 14.0 * t, -hauteur * t))
	_trait(pts, ALGUE, 9.0)
	_trait(pts, ALGUE_CLAIRE, 3.0)


## 🪸 Un corail : branches, éventail ou anémone
func _corail(p: Vector2, couleur: Color, type: int) -> void:
	if type == 0:
		for k in 5:
			var a: float = -PI * 0.5 + (k - 2) * 0.4
			_ligne(p, p + Vector2(cos(a), sin(a)) * 34.0, couleur, 5.0)
			_cercle(p + Vector2(cos(a), sin(a)) * 34.0, 5.0, couleur.lightened(0.3))
	elif type == 1:
		_plein(PackedVector2Array([p, p + Vector2(-26.0, -34.0), p + Vector2(0.0, -46.0), p + Vector2(26.0, -34.0)]), Color(couleur, 0.85))
	else:
		for k in 9:
			var a: float = PI + k * PI / 8.0
			var ondule: float = 1.0 + 0.15 * sin(temps * 3.0 + k)
			_ligne(p, p + Vector2(cos(a), sin(a)) * 24.0 * ondule, couleur, 4.0)
		_cercle(p, 7.0, couleur.darkened(0.2))
