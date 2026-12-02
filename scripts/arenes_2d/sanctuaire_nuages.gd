extends "res://scripts/arenes_2d/arene_2d.gd"
## ☁️ Sanctuaire des nuages (terrain 2D) : un temple en ruine sur un rocher qui flotte au-dessus
## d'une mer de nuages, des colonnes, une arche, un arc-en-ciel, des éclats de pierre qui
## lévitent, deux dalles-plateformes qui flottent sur une lueur dorée, et des courants de vent.

const CIEL_HAUT := Color("2f6fd6")
const CIEL_BAS := Color("cbe9ff")
const PIERRE := Color("d6ccb8")
const PIERRE_OMBRE := Color("8f8574")
const PIERRE_SOMBRE := Color("6e6659")
const MOUSSE := Color("79be5a")
const OR := Color("ffd76a")
const SOLEIL := Vector2(640.0, -700.0)

var nuages_loin: Array = []
var nuages_mer: Array = []
var eclats: Array = [] ## {p, taille, phase}
var vents: Array = [] ## {y, phase, longueur}
var oiseaux: Array = []


func _preparer() -> void:
	for i in 10:
		nuages_loin.append({"x": graine.randf_range(-2600.0, 2600.0), "y": graine.randf_range(-1100.0, -300.0), "l": graine.randf_range(240.0, 560.0)})
	for i in 24:
		nuages_mer.append({"x": graine.randf_range(-3000.0, 3000.0), "y": graine.randf_range(260.0, 700.0), "l": graine.randf_range(320.0, 760.0)})
	for i in 12:
		eclats.append({"p": Vector2(graine.randf_range(-900.0, 900.0), graine.randf_range(-500.0, 200.0)), "taille": graine.randf_range(10.0, 26.0), "phase": graine.randf() * TAU})
	for i in 8:
		vents.append({"y": graine.randf_range(-600.0, 100.0), "phase": graine.randf() * 10.0, "longueur": graine.randf_range(80.0, 200.0)})
	for i in 4:
		oiseaux.append({"y": graine.randf_range(-800.0, -400.0), "vitesse": graine.randf_range(45.0, 80.0), "decalage": graine.randf_range(0.0, 2600.0), "phase": graine.randf() * TAU})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS, -3200.0, 500.0))
	# 🌞 Soleil, rayons, arc-en-ciel
	_plan(0.85)
	_rayons(SOLEIL, PI * 0.5, 2.8, 12, 1900.0, Color(1.0, 1.0, 0.9, 0.09))
	_fixe("soleil", func() -> void:
		_halo(SOLEIL, 360.0, Color(1.0, 1.0, 0.85, 0.8))
		_cercle(SOLEIL, 90.0, Color("fffbe0"))
	)
	_plan(0.7)
	_fixe("arc_en_ciel", func() -> void:
		var couleurs := [Color("ff5c5c"), Color("ffa84c"), Color("ffe85c"), Color("6ee07a"), Color("5cb8ff"), Color("9b7bff")]
		for k in couleurs.size():
			_arc(Vector2(-300.0, 500.0), 1100.0 - k * 26.0, PI * 1.08, PI * 1.92, 48, Color(couleurs[k], 0.28), 26.0)
	)
	# ☁️ Nuages lointains et oiseaux
	_plan(0.6)
	for n in nuages_loin:
		var x := fmod(float(n["x"]) + temps * 10.0 + 3000.0, 6000.0) - 3000.0
		_nuage(Vector2(x, float(n["y"]) + 8.0), float(n["l"]), Color(0.72, 0.82, 0.96))
		_nuage(Vector2(x, float(n["y"])), float(n["l"]), Color.WHITE)
	for o in oiseaux:
		var x := fmod(float(o["decalage"]) + temps * float(o["vitesse"]), 2600.0) - 1300.0
		_oiseau(Vector2(x, float(o["y"]) + sin(temps + float(o["phase"])) * 10.0), 10.0, Color(0.3, 0.35, 0.5), float(o["phase"]))
	# ☁️ La mer de nuages en dessous, sur deux plans
	_plan(0.4)
	for n in nuages_mer:
		if int(float(n["l"])) % 2 == 0:
			var x := fmod(float(n["x"]) + temps * 14.0 + 3000.0, 6000.0) - 3000.0
			_nuage(Vector2(x, float(n["y"]) + 120.0), float(n["l"]), Color("b9d4f0"))
	_rect(Rect2(-6000.0, 560.0, 12000.0, 4000.0), Color("b9d4f0"))
	_plan(0.2)
	for n in nuages_mer:
		if int(float(n["l"])) % 2 == 1:
			var x := fmod(float(n["x"]) + temps * 22.0 + 3000.0, 6000.0) - 3000.0
			_nuage(Vector2(x, float(n["y"]) + 60.0), float(n["l"]), Color("dbe9f8"))
			_nuage(Vector2(x, float(n["y"]) + 30.0), float(n["l"]) * 0.9, Color.WHITE)
	_rect(Rect2(-6000.0, 720.0, 12000.0, 4000.0), Color.WHITE)
	_premier_plan()
	# 🪨 Le rocher flottant : pierre claire, dessous sombre, mousse, lueur dorée en dessous,
	# l'arche, les colonnes brisées, le dallage, et le corps des dalles-plateformes
	_fixe("rocher", func() -> void:
		var ile := _points_ile()
		_halo(Vector2(0.0, 420.0), 500.0, Color(OR, 0.5), 5)
		_plein(ile, PIERRE_OMBRE)
		_plein(_ile_reduite(ile, 0.96, 0.62, 0.0), PIERRE)
		_plein(_ile_reduite(ile, 0.8, 0.5, 220.0), PIERRE_SOMBRE)
		var demi := _demi_largeur()
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 16.0), PIERRE.lightened(0.1))
		for k in 3:
			var y := 40.0 + k * 52.0
			_ligne(Vector2(-demi + 30.0 + k * 40.0, y), Vector2(demi - 30.0 - k * 40.0, y), PIERRE_OMBRE.darkened(0.2), 2.0)
			for i in 7:
				var x := -demi + 80.0 + i * (2.0 * demi - 160.0) / 6.0 + (26.0 if k % 2 == 1 else 0.0)
				_ligne(Vector2(x, y), Vector2(x, y + 52.0), PIERRE_OMBRE.darkened(0.2), 2.0)
		for i in 8:
			var x := -demi + 40.0 + i * (2.0 * demi - 80.0) / 7.0
			_cercle(Vector2(x, -6.0), 14.0 + 6.0 * (i % 2), MOUSSE)
			_cercle(Vector2(x + 12.0, -2.0), 9.0, MOUSSE.lightened(0.2))
		var arche := Vector2(0.0, -8.0)
		_arc(arche + Vector2(0.0, -190.0), 150.0, PI, TAU, 24, PIERRE_OMBRE, 42.0)
		_arc(arche + Vector2(0.0, -190.0), 150.0, PI, TAU, 24, PIERRE, 28.0)
		for cote: float in [-1.0, 1.0]:
			_colonne(arche + Vector2(cote * 150.0, 0.0), 190.0, 40.0)
		for k in 4:
			var x: float = [-demi + 110.0, -demi + 200.0, demi - 200.0, demi - 110.0][k]
			_colonne(Vector2(x, -8.0), [120.0, 70.0, 90.0, 150.0][k], 30.0)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 6.0), PIERRE_OMBRE)
		for i in int(2.0 * demi / 48.0) + 1:
			_ligne(Vector2(-demi + i * 48.0, -8.0), Vector2(-demi + i * 48.0, -2.0), PIERRE_OMBRE.darkened(0.2), 2.0)
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_halo(r.get_center() + Vector2(0.0, 30.0), 160.0, Color(OR, 0.6), 4)
			_plein(PackedVector2Array([r.position + Vector2(-8.0, 0.0), r.end + Vector2(8.0, -16.0), r.end + Vector2(-30.0, 30.0), r.position + Vector2(r.size.x * 0.5, 44.0), r.position + Vector2(26.0, 32.0)]), PIERRE_OMBRE)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 12.0)), PIERRE)
			_rect(Rect2(r.position + Vector2(-8.0, 0.0), Vector2(r.size.x + 16.0, 4.0)), PIERRE.lightened(0.2))
			for k in 3:
				var x := r.position.x + 20.0 + k * (r.size.x - 40.0) / 2.0
				_cercle(Vector2(x, r.position.y - 2.0), 8.0, MOUSSE)
	)
	# 🪨 Sous les dalles : chaîne cassée qui se balance, étincelles dorées
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		var chaine := Vector2(r.end.x - 30.0, r.position.y + 28.0)
		for k in 5:
			var balance: float = sin(temps * 1.6 + k * 0.5 + r.position.x) * 3.0 * k
			_arc(chaine + Vector2(balance, k * 14.0), 6.0, 0.0, TAU, 10, PIERRE_SOMBRE, 3.0)
		for k in 4:
			var t := fposmod(temps * 0.5 + k * 0.25 + r.position.x * 0.0001, 1.0)
			var p := r.get_center() + Vector2(-r.size.x * 0.4 + k * r.size.x * 0.26, 36.0 + t * 50.0)
			_cercle(p, 3.0, Color(OR, 1.0 - t))
	# ✨ Éclats de pierre qui lévitent, et courants de vent qui filent
	for e in eclats:
		var p: Vector2 = e["p"] + Vector2(0.0, sin(temps * 1.2 + float(e["phase"])) * 14.0)
		var t := float(e["taille"])
		_transformer(p, temps * 0.3 + float(e["phase"]))
		_plein(PackedVector2Array([Vector2(-t, 0.0), Vector2(-t * 0.3, -t * 0.8), Vector2(t * 0.8, -t * 0.4), Vector2(t * 0.6, t * 0.7), Vector2(-t * 0.4, t * 0.6)]), PIERRE_OMBRE)
		_plein(PackedVector2Array([Vector2(-t * 0.6, 0.0), Vector2(-t * 0.2, -t * 0.5), Vector2(t * 0.4, -t * 0.2)]), PIERRE)
		_transformer(Vector2.ZERO)
	for v in vents:
		var x := fmod(temps * 260.0 + float(v["phase"]) * 300.0, 2600.0) - 1300.0
		var y := float(v["y"]) + sin(x * 0.01) * 20.0
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(Vector2(x + k * float(v["longueur"]) / 7.0, y + sin(k * 0.9 + temps * 3.0) * 6.0))
		_trait(pts, Color(1.0, 1.0, 1.0, 0.45), 2.0)
		_cercle(pts[7], 3.0, Color(1.0, 1.0, 1.0, 0.6))



## 🏛️ Une colonne cannelée (brisée si elle est basse)
func _colonne(pied: Vector2, hauteur: float, largeur: float) -> void:
	_rect(Rect2(pied + Vector2(-largeur * 0.6, -10.0), Vector2(largeur * 1.2, 10.0)), PIERRE_OMBRE)
	_rect(Rect2(pied + Vector2(-largeur * 0.5, -hauteur), Vector2(largeur, hauteur - 10.0)), PIERRE)
	for k in 4:
		_ligne(pied + Vector2(-largeur * 0.3 + k * largeur * 0.2, -hauteur + 4.0), pied + Vector2(-largeur * 0.3 + k * largeur * 0.2, -12.0), PIERRE_OMBRE, 2.0)
	if hauteur >= 150.0:
		_rect(Rect2(pied + Vector2(-largeur * 0.65, -hauteur - 12.0), Vector2(largeur * 1.3, 12.0)), PIERRE_OMBRE)
	else:
		_plein(PackedVector2Array([pied + Vector2(-largeur * 0.5, -hauteur), pied + Vector2(-largeur * 0.1, -hauteur - 14.0), pied + Vector2(largeur * 0.3, -hauteur + 4.0), pied + Vector2(largeur * 0.5, -hauteur - 8.0), pied + Vector2(largeur * 0.5, -hauteur + 10.0), pied + Vector2(-largeur * 0.5, -hauteur + 10.0)]), PIERRE)
