extends "res://scripts/arenes_2d/arene_2d.gd"
## 🏖️ Plage des coraux (terrain 2D) : un îlot de sable en plein jour, la mer turquoise qui
## ondule, des îles au loin, un voilier, des mouettes, deux pontons en plateformes avec des
## palmiers qui se balancent, et des coraux sous l'eau.

const CIEL_HAUT := Color("2f8fe0")
const CIEL_BAS := Color("bfeeff")
const MER_HAUT := Color("3ec8d8")
const MER_BAS := Color("0b4f86")
const SABLE := Color("f3dca4")
const SABLE_OMBRE := Color("c9ad73")
const BOIS := Color("8a5a35")
const BOIS_CLAIR := Color("b07a48")
const PALME := Color("2f9a4a")
const PALME_CLAIRE := Color("5cc46a")
const SOLEIL := Vector2(-560.0, -620.0)
const HORIZON := -140.0

var nuages: Array = []
var mouettes: Array = []
var coraux: Array = [] ## {p, couleur, type}
var coquillages: Array = []


func _preparer() -> void:
	for i in 8:
		nuages.append({"x": graine.randf_range(-2400.0, 2400.0), "y": graine.randf_range(-900.0, -380.0), "l": graine.randf_range(200.0, 420.0)})
	for i in 5:
		mouettes.append({"y": graine.randf_range(-700.0, -350.0), "vitesse": graine.randf_range(50.0, 90.0), "decalage": graine.randf_range(0.0, 2600.0), "phase": graine.randf() * TAU})
	var demi := _demi_largeur()
	for i in 14:
		var cote: float = -1.0 if i % 2 == 0 else 1.0
		coraux.append({"p": Vector2(cote * (demi + 30.0 + graine.randf_range(0.0, 260.0)), graine.randf_range(80.0, 300.0)), "couleur": [Color("ff6b8a"), Color("ff9f43"), Color("c56cf0"), Color("ffd166")][i % 4], "type": i % 3})
	for i in 7:
		coquillages.append({"x": graine.randf_range(-demi + 40.0, demi - 40.0), "type": i % 3})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, HORIZON))
	# 🌞 Soleil et ses rayons, nuages
	_plan(0.8)
	_rayons(SOLEIL, PI * 0.5, 2.4, 10, 1600.0, Color(1.0, 1.0, 0.85, 0.08))
	_fixe("soleil", func() -> void:
		_halo(SOLEIL, 300.0, Color(1.0, 1.0, 0.8, 0.7))
		_cercle(SOLEIL, 80.0, Color("fff6c8"))
	)
	_plan(0.6)
	for n in nuages:
		var x := fmod(float(n["x"]) + temps * 12.0 + 3000.0, 6000.0) - 3000.0
		_nuage(Vector2(x, float(n["y"]) + 5.0), float(n["l"]), Color(0.75, 0.85, 0.95))
		_nuage(Vector2(x, float(n["y"])), float(n["l"]), Color.WHITE)
	for m in mouettes:
		var x := fmod(float(m["decalage"]) + temps * float(m["vitesse"]), 2600.0) - 1300.0
		_oiseau(Vector2(x, float(m["y"]) + sin(temps * 1.5 + float(m["phase"])) * 8.0), 11.0, Color(0.95, 0.97, 1.0), float(m["phase"]))
	# 🏝️ Îles lointaines et un voilier à l'horizon
	_plan(0.4)
	_fixe("iles", func() -> void:
		for k in 3:
			var cx: float = [-1500.0, 900.0, 2100.0][k]
			var l: float = [520.0, 300.0, 400.0][k]
			_plein(PackedVector2Array([Vector2(cx - l, HORIZON + 2.0), Vector2(cx - l * 0.4, HORIZON - l * 0.22), Vector2(cx + l * 0.1, HORIZON - l * 0.3), Vector2(cx + l, HORIZON + 2.0)]), Color("6aa6b8"))
			_plein(PackedVector2Array([Vector2(cx - l * 0.6, HORIZON + 2.0), Vector2(cx - l * 0.2, HORIZON - l * 0.16), Vector2(cx + l * 0.5, HORIZON + 2.0)]), Color("5a9a8a"))
	)
	var bateau := Vector2(fmod(temps * 18.0, 3600.0) - 1800.0, HORIZON - 4.0 + sin(temps * 1.2) * 3.0)
	_transformer(bateau, sin(temps * 1.2) * 0.04)
	_plein(PackedVector2Array([Vector2(-36.0, 0.0), Vector2(36.0, 0.0), Vector2(28.0, 12.0), Vector2(-30.0, 12.0)]), Color("5a3a25"))
	_ligne(Vector2(0.0, 0.0), Vector2(0.0, -58.0), Color("3a2a1a"), 3.0)
	_plein(PackedVector2Array([Vector2(2.0, -56.0), Vector2(34.0, -6.0), Vector2(2.0, -6.0)]), Color.WHITE)
	_plein(PackedVector2Array([Vector2(-2.0, -48.0), Vector2(-26.0, -6.0), Vector2(-2.0, -6.0)]), Color("ffd166"))
	_transformer(Vector2.ZERO)
	# 🌊 La mer : dégradé, lignes de houle, reflets du soleil
	_premier_plan()
	_fixe("mer", func() -> void:
		_degrade(HORIZON, 1400.0, MER_HAUT, MER_BAS, 30)
		_rect(Rect2(-6000.0, 1400.0, 12000.0, 4000.0), MER_BAS)
	)
	for i in 10:
		var y := HORIZON + 14.0 + i * i * 4.0
		var pts := PackedVector2Array()
		for k in 61:
			var x := -3000.0 + k * 100.0
			pts.append(Vector2(x, y + sin(x * 0.01 + temps * 1.3 + i) * (3.0 + i * 0.8)))
		_trait(pts, Color(1.0, 1.0, 1.0, 0.22 - i * 0.015), 2.0)
	for i in 30:
		var x := -400.0 + fmod(i * 73.0 + temps * 25.0, 800.0)
		var y := HORIZON + 30.0 + (i * 37) % 160
		_ligne(Vector2(x, y), Vector2(x + 24.0, y), Color(1.0, 1.0, 0.85, 0.3 + 0.3 * sin(temps * 4.0 + i)), 2.0)
	# 🏝️ L'île de sable, sa partie immergée plus sombre, les coraux autour
	var demi := _demi_largeur()
	_fixe("ile", func() -> void:
		var ile := _points_ile()
		_plein(ile, SABLE)
		_plein(_ile_reduite(ile, 0.92, 0.9, 48.0), SABLE_OMBRE)
	)
	for c in coraux:
		_corail(c["p"], c["couleur"], int(c["type"]))
	_fixe("eau_ile", func() -> void: _rect(Rect2(-6000.0, 36.0, 12000.0, 2000.0), Color(MER_HAUT.lerp(MER_BAS, 0.3), 0.5)))
	for i in 24:
		var x := -demi - 60.0 + i * (2.0 * demi + 120.0) / 23.0
		_cercle(Vector2(x, 38.0 + sin(temps * 2.0 + i) * 3.0), 8.0 + 4.0 * sin(temps * 3.0 + i * 2.0), Color(1.0, 1.0, 1.0, 0.55))
	_fixe("sable", func() -> void:
		_rect(Rect2(-demi, -6.0, 2.0 * demi, 12.0), SABLE.lightened(0.18))
		_rect(Rect2(-demi, 22.0, 2.0 * demi, 14.0), SABLE_OMBRE.lightened(0.1))
		for i in 60:
			_cercle(Vector2(-demi + 8.0 + i * (2.0 * demi - 16.0) / 59.0, 2.0 + 14.0 * ((i * 7) % 3) / 2.0), 2.0, SABLE_OMBRE)
		for co in coquillages:
			var x := float(co["x"])
			if int(co["type"]) == 0:
				_etoile_de_mer(Vector2(x, -10.0), 11.0, Color("ff7a5c"))
			elif int(co["type"]) == 1:
				_arc(Vector2(x, -4.0), 9.0, PI, TAU, 10, Color("f7e3d3"), 6.0)
				_arc(Vector2(x, -4.0), 9.0, PI, TAU, 10, Color("d9a89a"), 2.0)
			else:
				_cercle(Vector2(x, -8.0), 6.0, Color("9a8a7a"))
	)
	# 🌴 Deux palmiers aux bouts de l'île, qui se balancent
	_palmier(Vector2(-demi + 150.0, 0.0), -1.0, 1.0)
	_palmier(Vector2(demi - 150.0, 0.0), 1.0, 2.5)
	# 🪵 Pontons-plateformes sur pilotis, avec une corde et des fanions
	_fixe("pontons", func() -> void:
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			for k: float in [0.08, 0.5, 0.92]:
				var x := r.position.x + r.size.x * k
				_ligne(Vector2(x, r.position.y), Vector2(x, 36.0), BOIS.darkened(0.3), 10.0)
				_ligne(Vector2(x - 2.0, r.position.y), Vector2(x - 2.0, 36.0), BOIS, 4.0)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 16.0)), BOIS)
			for k in int(r.size.x / 28.0) + 1:
				_ligne(Vector2(r.position.x + k * 28.0, r.position.y), Vector2(r.position.x + k * 28.0, r.position.y + 16.0), BOIS.darkened(0.35), 2.0)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 4.0)), BOIS_CLAIR)
			var g := Vector2(r.position.x + 10.0, r.position.y)
			var d := Vector2(r.end.x - 10.0, r.position.y)
			_ligne(g, g + Vector2(0.0, -110.0), BOIS, 6.0)
			_ligne(d, d + Vector2(0.0, -110.0), BOIS, 6.0)
	)
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		var g := Vector2(r.position.x + 10.0, r.position.y)
		var d := Vector2(r.end.x - 10.0, r.position.y)
		var pts := PackedVector2Array()
		for k in 13:
			var t := k / 12.0
			pts.append(g.lerp(d, t) + Vector2(0.0, -106.0 + 22.0 * sin(t * PI) + 3.0 * sin(temps * 2.0 + k)))
		_trait(pts, Color("e8dcc8"), 2.0)
		for k in 6:
			var p := pts[2 * k + 1]
			var vent: float = 10.0 + 6.0 * sin(temps * 3.0 + k)
			_plein(PackedVector2Array([p, p + Vector2(vent, 6.0), p + Vector2(0.0, 14.0)]), [Color("ff6b8a"), Color("ffd166"), Color("5cc46a"), Color("4fc3f7")][k % 4])



## 🌴 Un palmier incliné vers l'extérieur, aux palmes qui ondulent
func _palmier(pied: Vector2, cote: float, phase: float) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(pied + Vector2(cote * 55.0 * t * t, -250.0 * t) + Vector2(sin(temps * 1.1 + phase) * 8.0 * t, 0.0))
	_trait(pts, BOIS.darkened(0.2), 20.0)
	_trait(pts, BOIS, 12.0)
	var sommet := pts[8]
	_cercle(sommet + Vector2(0.0, 6.0), 9.0, Color("6a4a2a"))
	_cercle(sommet + Vector2(cote * 8.0, 10.0), 7.0, Color("6a4a2a"))
	for k in 7:
		var a: float = -PI * 0.5 + (k - 3) * 0.45 + sin(temps * 1.4 + phase + k) * 0.08
		var d := Vector2(cos(a), sin(a))
		var bout := sommet + d * 120.0 + Vector2(0.0, 40.0 * absf(cos(a)))
		var milieu := sommet + d * 70.0
		_plein(PackedVector2Array([sommet, milieu + d.orthogonal() * 22.0, bout, milieu - d.orthogonal() * 22.0]), PALME if k % 2 == 0 else PALME_CLAIRE)
	for k in 3:
		_cercle(sommet + Vector2(cote * (-6.0 + k * 10.0), 16.0 + 4.0 * (k % 2)), 7.0, Color("7a5a2a"))


## 🪸 Un corail : branches, éventail ou anémone
func _corail(p: Vector2, couleur: Color, type: int) -> void:
	if type == 0:
		for k in 5:
			var a: float = -PI * 0.5 + (k - 2) * 0.4
			_ligne(p, p + Vector2(cos(a), sin(a)) * 40.0, couleur, 5.0)
			_cercle(p + Vector2(cos(a), sin(a)) * 40.0, 5.0, couleur.lightened(0.3))
	elif type == 1:
		_plein(PackedVector2Array([p, p + Vector2(-30.0, -40.0), p + Vector2(0.0, -52.0), p + Vector2(30.0, -40.0)]), Color(couleur, 0.85))
	else:
		for k in 9:
			var a: float = PI + k * PI / 8.0
			var ondule: float = 1.0 + 0.15 * sin(temps * 3.0 + k)
			_ligne(p, p + Vector2(cos(a), sin(a)) * 26.0 * ondule, couleur, 4.0)
		_cercle(p, 8.0, couleur.darkened(0.2))


## ⭐ Une étoile de mer à cinq branches
func _etoile_de_mer(centre: Vector2, rayon: float, couleur: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a: float = -PI * 0.5 + k * PI / 5.0
		var r: float = rayon if k % 2 == 0 else rayon * 0.45
		pts.append(centre + Vector2(cos(a), sin(a)) * r)
	_plein(pts, couleur)
