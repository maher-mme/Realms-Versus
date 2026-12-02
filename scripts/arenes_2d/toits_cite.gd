extends "res://scripts/arenes_2d/arene_2d.gd"
## 🏙️ Toits de la cité (terrain 2D) : un grand toit de tuiles rouges au crépuscule, la ville en
## silhouettes sur deux plans en parallaxe, des nuages roses, le soleil qui rase, deux terrasses
## en plateformes avec du linge qui flotte, un château d'eau, de la fumée et des oiseaux.

const CIEL_HAUT := Color("2b1d4e")
const CIEL_MILIEU := Color("b4466a")
const CIEL_BAS := Color("f0a35a")
const TUILE := Color("b8452e")
const TUILE_CLAIRE := Color("d9603f")
const TUILE_SOMBRE := Color("7e2d1e")
const MUR := Color("d9c4a3")
const MUR_OMBRE := Color("b89a74")
const FENETRE := Color("ffd27a")
const FENETRE_SOMBRE := Color("3a2a3e")
const BOIS := Color("5a3a25")
const CORDE := Color("e8dcc8")
const SOLEIL := Vector2(760.0, -120.0)

var immeubles: Array = [] ## {x, l, h, plan, fenetres: [bool], antenne}
var linges: Array = [] ## {x, y, l, h, couleur, phase}
var oiseaux: Array = [] ## {y, vitesse, decalage, phase}
var nuages: Array = [] ## {x, y, l}
var etoiles: Array = []


func _preparer() -> void:
	for plan in 2:
		var x := -3000.0
		while x < 3000.0:
			var l := graine.randf_range(120.0, 300.0)
			var h := graine.randf_range(140.0, 420.0) * (0.7 + 0.5 * plan) # (assez bas pour laisser voir le couchant)
			var fenetres: Array = []
			for i in 40:
				fenetres.append(graine.randf() < 0.45)
			immeubles.append({"x": x, "l": l, "h": h, "plan": plan, "fenetres": fenetres, "antenne": graine.randf() < 0.3})
			x += l + graine.randf_range(10.0, 60.0)
	var couleurs := [Color("f7f3e8"), Color("8fc1e3"), Color("f2b8c6"), Color("b8e0a8"), Color("f9e27a")]
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		for k in 4:
			linges.append({"x": r.position.x + 30.0 + k * (r.size.x - 60.0) / 3.0, "y": r.position.y - 118.0, "l": 30.0 + 10.0 * (k % 2), "h": 36.0 + 12.0 * ((k + 1) % 2), "couleur": couleurs[(k + int(r.position.x > 0.0)) % couleurs.size()], "phase": graine.randf() * TAU})
	for i in 6:
		oiseaux.append({"y": graine.randf_range(-900.0, -500.0), "vitesse": graine.randf_range(40.0, 70.0), "decalage": graine.randf_range(0.0, 2400.0), "phase": graine.randf() * TAU})
	for i in 9:
		nuages.append({"x": graine.randf_range(-2400.0, 2400.0), "y": graine.randf_range(-1100.0, -450.0), "l": graine.randf_range(220.0, 520.0)})
	for i in 40:
		etoiles.append({"p": Vector2(graine.randf_range(-3000.0, 3000.0), graine.randf_range(-3000.0, -1200.0)), "phase": graine.randf() * TAU})


func _dessiner() -> void:
	_fixe("ciel", func() -> void:
		_ciel(CIEL_HAUT, CIEL_MILIEU, -3200.0, -700.0)
		_ciel(CIEL_MILIEU, CIEL_BAS, -700.0, 60.0)
		_rect(Rect2(-6000.0, 60.0, 12000.0, 5000.0), Color("3a2237"))
	)
	# 🌌 Les premières étoiles tout en haut, puis le soleil couchant et ses rayons
	_plan(0.85)
	for e in etoiles:
		_cercle(e["p"], 1.8, Color(1.0, 0.95, 0.9, 0.3 + 0.4 * absf(sin(temps + float(e["phase"])))))
	_plan(0.7)
	_rayons(SOLEIL, PI * 1.15, 1.4, 9, 1700.0, Color(1.0, 0.85, 0.55, 0.09))
	_fixe("soleil", func() -> void:
		_halo(SOLEIL, 460.0, Color(1.0, 0.75, 0.4, 0.6))
		_cercle(SOLEIL, 110.0, Color("ffd98a"))
	)
	# ☁️ Nuages roses éclairés par en dessous, qui dérivent lentement
	_plan(0.6)
	for n in nuages:
		var x := fmod(float(n["x"]) + temps * 9.0 + 3000.0, 6000.0) - 3000.0
		_nuage(Vector2(x, float(n["y"]) + 6.0), float(n["l"]), Color("f7b8a0"))
		_nuage(Vector2(x, float(n["y"])), float(n["l"]), Color("fde0c8"))
	# 🐦 Oiseaux en « v » qui traversent
	for o in oiseaux:
		var x := fmod(float(o["decalage"]) + temps * float(o["vitesse"]), 2400.0) - 1200.0
		var y := float(o["y"]) + sin(temps * 2.0 + float(o["phase"])) * 6.0
		_oiseau(Vector2(x, y), 12.0, Color(0.2, 0.12, 0.2), float(o["phase"]))
	# 🏙️ La ville en silhouettes, deux plans en parallaxe (les feux des antennes clignotent)
	for plan in 2:
		_plan([0.45, 0.25][plan])
		var teinte: Color = [Color("5d3a63"), Color("3c2545")][plan]
		var sol_y: float = [120.0, 60.0][plan]
		_fixe("ville%d" % plan, func() -> void:
			for im in immeubles:
				if int(im["plan"]) != plan:
					continue
				var rect := Rect2(float(im["x"]), sol_y - float(im["h"]), float(im["l"]), float(im["h"]))
				_rect(rect, teinte)
				_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), teinte.lightened(0.12))
				if im["antenne"]:
					_ligne(rect.position + Vector2(rect.size.x * 0.5, 0.0), rect.position + Vector2(rect.size.x * 0.5, -40.0), teinte.darkened(0.2), 3.0)
				var colonnes := int(rect.size.x / 34.0)
				var rangees := int(rect.size.y / 44.0)
				var f: Array = im["fenetres"]
				for c in colonnes:
					for r in rangees:
						if f[(c * 7 + r * 3) % f.size()]:
							var allumee := Color(FENETRE, 0.75 if plan == 1 else 0.45)
							_rect(Rect2(rect.position + Vector2(10.0 + c * 34.0, 12.0 + r * 44.0), Vector2(12.0, 16.0)), allumee)
		)
		for im in immeubles:
			if int(im["plan"]) == plan and im["antenne"]:
				var sommet := Vector2(float(im["x"]) + float(im["l"]) * 0.5, sol_y - float(im["h"]) - 42.0)
				_cercle(sommet, 3.0, Color(1.0, 0.2, 0.2, 0.5 + 0.5 * sin(temps * 3.0 + float(im["x"]))))
	_premier_plan()
	# 🏠 L'immeuble du combat : façade claire sous le toit, fenêtres, gouttière, le toit de tuiles
	var demi := _demi_largeur()
	_fixe("facade", func() -> void:
		var ile := _points_ile()
		_plein(ile, MUR)
		_rect_degrade(Rect2(-demi, 20.0, 2.0 * demi, 460.0), MUR, MUR.darkened(0.35), 10)
		_rect(Rect2(-demi, 20.0, 2.0 * demi, 24.0), MUR_OMBRE)
		for c in 12:
			for r in 3:
				var p := Vector2(-demi + 50.0 + c * (2.0 * demi - 100.0) / 11.0, 70.0 + r * 120.0)
				_rect(Rect2(p - Vector2(22.0, 0.0), Vector2(44.0, 64.0)), FENETRE_SOMBRE)
				_rect(Rect2(p - Vector2(18.0, -4.0), Vector2(16.0, 26.0)), Color(FENETRE, 0.9) if (c + r) % 3 != 0 else FENETRE_SOMBRE.lightened(0.1))
				_rect(Rect2(p + Vector2(2.0, 4.0), Vector2(16.0, 26.0)), Color(FENETRE, 0.9) if (c * r) % 2 == 0 else FENETRE_SOMBRE.lightened(0.1))
				_rect(Rect2(p - Vector2(26.0, -66.0), Vector2(52.0, 6.0)), MUR_OMBRE)
		# 🧱 Le toit : une bande de tuiles rouges sur toute la largeur, cheminée à droite
		_rect(Rect2(-demi - 14.0, -8.0, 2.0 * demi + 28.0, 26.0), TUILE_SOMBRE)
		_rect(Rect2(-demi - 14.0, -12.0, 2.0 * demi + 28.0, 10.0), TUILE)
		for i in int(2.0 * demi / 24.0) + 1:
			var x := -demi + i * 24.0
			_arc(Vector2(x, -2.0), 12.0, PI, TAU, 10, TUILE_CLAIRE, 4.0)
		var cheminee := Vector2(demi - 90.0, -12.0)
		_rect(Rect2(cheminee + Vector2(-22.0, -70.0), Vector2(44.0, 70.0)), TUILE_SOMBRE)
		_rect(Rect2(cheminee + Vector2(-26.0, -78.0), Vector2(52.0, 12.0)), TUILE_CLAIRE)
		# 💧 Un château d'eau sur pilotis, à gauche
		var tour := Vector2(-demi + 100.0, -12.0)
		for k: float in [-1.0, 1.0]:
			_ligne(tour + Vector2(k * 30.0, 0.0), tour + Vector2(k * 22.0, -70.0), Color("6a4a35"), 5.0)
		_ligne(tour + Vector2(-28.0, -30.0), tour + Vector2(28.0, -30.0), Color("6a4a35"), 3.0)
		_rect(Rect2(tour + Vector2(-34.0, -150.0), Vector2(68.0, 82.0)), Color("8a6a4a"))
		_rect(Rect2(tour + Vector2(-34.0, -150.0), Vector2(14.0, 82.0)), Color("a3805c"))
		for k in 3:
			_ligne(tour + Vector2(-36.0, -140.0 + k * 30.0), tour + Vector2(36.0, -140.0 + k * 30.0), Color("4a3222"), 2.0)
		_plein(PackedVector2Array([tour + Vector2(-40.0, -150.0), tour + Vector2(40.0, -150.0), tour + Vector2(0.0, -192.0)]), Color("5a3a25"))
		# 🏗️ Terrasses-plateformes : dalle, garde-corps, deux poteaux, pot de fleurs
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			_rect(Rect2(r.position + Vector2(-6.0, 0.0), Vector2(r.size.x + 12.0, 18.0)), MUR_OMBRE)
			_rect(Rect2(r.position + Vector2(-6.0, 0.0), Vector2(r.size.x + 12.0, 6.0)), MUR)
			for k in int(r.size.x / 40.0) + 1:
				var x := r.position.x + k * 40.0
				_ligne(Vector2(x, r.position.y), Vector2(x, r.position.y - 34.0), Color("8a6a4a"), 3.0)
			_ligne(Vector2(r.position.x, r.position.y - 34.0), Vector2(r.end.x, r.position.y - 34.0), Color("8a6a4a"), 4.0)
			var g := Vector2(r.position.x + 16.0, r.position.y)
			var d := Vector2(r.end.x - 16.0, r.position.y)
			_ligne(g, g + Vector2(0.0, -130.0), BOIS, 6.0)
			_ligne(d, d + Vector2(0.0, -130.0), BOIS, 6.0)
			_rect(Rect2(r.end.x - 40.0, r.position.y - 18.0, 20.0, 18.0), Color("b8452e"))
			_cercle(Vector2(r.end.x - 30.0, r.position.y - 24.0), 10.0, Color("3f8a3a"))
			_cercle(Vector2(r.end.x - 34.0, r.position.y - 28.0), 4.0, Color("ff6b8a"))
	)
	# 💨 La fumée de la cheminée, le fil à linge qui bouge
	var cheminee := Vector2(demi - 90.0, -12.0)
	for i in 6:
		var t := fmod(temps * 0.5 + i * 0.37, 2.2)
		var p := cheminee + Vector2(-24.0 + sin(t * 3.0 + i) * 18.0 + t * 20.0, -84.0 - t * 90.0)
		_cercle(p, 10.0 + t * 14.0, Color(0.9, 0.88, 0.92, 0.35 * (1.0 - t / 2.2)))
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		var corde_y := r.position.y - 118.0
		_ligne(Vector2(r.position.x + 16.0, corde_y), Vector2(r.end.x - 16.0, corde_y + 6.0 * sin(temps)), CORDE, 2.0)
	# 👕 Le linge qui flotte au vent
	for li in linges:
		var vent: float = sin(temps * 2.3 + float(li["phase"])) * 14.0 + 8.0
		var x := float(li["x"])
		var y := float(li["y"])
		var l := float(li["l"])
		var h := float(li["h"])
		_polygone(PackedVector2Array([Vector2(x - l * 0.5, y + 2.0), Vector2(x + l * 0.5, y + 2.0), Vector2(x + l * 0.5 + vent, y + h), Vector2(x - l * 0.5 + vent * 0.8, y + h + 4.0)]), li["couleur"])
		_rect(Rect2(x - l * 0.5 - 2.0, y - 2.0, 5.0, 8.0), BOIS)
		_rect(Rect2(x + l * 0.5 - 3.0, y - 2.0, 5.0, 8.0), BOIS)
