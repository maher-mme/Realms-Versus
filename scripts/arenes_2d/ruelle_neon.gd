extends "res://scripts/arenes_2d/arene_2d.gd"
## 🌆 Ruelle néon (terrain 2D) : une rue de nuit sous la pluie, des immeubles sombres couverts
## d'enseignes au néon qui clignotent, des flaques qui reflètent les couleurs, de la vapeur
## qui monte d'une bouche d'égout, deux panneaux publicitaires en plateformes, des drones.

const CIEL_HAUT := Color("04050d")
const CIEL_BAS := Color("1a1538")
const ASPHALTE := Color("1c1b26")
const TROTTOIR := Color("3a3848")
const IMMEUBLE := Color("12111c")
const IMMEUBLE_CLAIR := Color("1f1d2e")
const ROSE := Color("ff4fd8")
const CYAN := Color("3df2ff")
const JAUNE := Color("ffe14d")
const VERT := Color("5cff8a")

var immeubles: Array = [] ## {x, l, h, plan, fenetres}
var enseignes: Array = [] ## {p, type, couleur, phase, taille}
var gouttes: Array = [] ## {x, y, vitesse}
var flaques: Array = [] ## {x, l}
var drones: Array = [] ## {centre, rayon, phase}


func _preparer() -> void:
	for plan in 2:
		var x := -3000.0
		while x < 3000.0:
			var l := graine.randf_range(140.0, 320.0)
			var h := graine.randf_range(300.0, 900.0) * (0.6 + 0.4 * plan)
			var fenetres: Array = []
			for i in 50:
				fenetres.append(graine.randf() < 0.3)
			immeubles.append({"x": x, "l": l, "h": h, "plan": plan, "fenetres": fenetres})
			if plan == 1 and absf(x + l * 0.5) < 1400.0:
				for k in int(h / 230.0):
					enseignes.append({"p": Vector2(x + l * 0.5 + graine.randf_range(-l * 0.25, l * 0.25), 20.0 - h + 90.0 + k * 230.0 + graine.randf_range(-30.0, 30.0)), "type": graine.randi_range(0, 4), "couleur": [ROSE, CYAN, JAUNE, VERT][graine.randi_range(0, 3)], "phase": graine.randf() * 10.0, "taille": graine.randf_range(26.0, 48.0)})
			x += l + graine.randf_range(6.0, 30.0)
	for i in 160:
		gouttes.append({"x": graine.randf_range(-1400.0, 1400.0), "y": graine.randf_range(0.0, 1400.0), "vitesse": graine.randf_range(700.0, 1000.0)})
	var demi := _demi_largeur()
	for i in 5:
		flaques.append({"x": -demi + 80.0 + i * (2.0 * demi - 160.0) / 4.0 + graine.randf_range(-30.0, 30.0), "l": graine.randf_range(70.0, 150.0)})
	for i in 3:
		drones.append({"centre": Vector2(graine.randf_range(-700.0, 700.0), graine.randf_range(-700.0, -350.0)), "rayon": graine.randf_range(40.0, 120.0), "phase": graine.randf() * TAU})


func _dessiner() -> void:
	_fixe("ciel", func() -> void: _ciel(CIEL_HAUT, CIEL_BAS))
	# 🏙️ Les immeubles sur deux plans, fenêtres allumées, enseignes au néon sur le plan proche
	for plan in 2:
		_plan([0.5, 0.25][plan])
		_fixe("ville%d" % plan, func() -> void:
			var teinte: Color = [IMMEUBLE, IMMEUBLE_CLAIR][plan]
			var sol_y: float = [60.0, 20.0][plan]
			for im in immeubles:
				if int(im["plan"]) != plan:
					continue
				var rect := Rect2(float(im["x"]), sol_y - float(im["h"]), float(im["l"]), float(im["h"]) + 200.0)
				_rect(rect, teinte)
				_rect(Rect2(rect.position, Vector2(rect.size.x, 5.0)), teinte.lightened(0.15))
				var colonnes := int(rect.size.x / 30.0)
				var rangees := int(float(im["h"]) / 40.0)
				var f: Array = im["fenetres"]
				for c in colonnes:
					for r in rangees:
						var allumee: bool = f[(c * 11 + r * 5) % f.size()]
						var couleur := Color("ffe9b0") if (c + r) % 3 != 0 else Color("9ad7ff")
						_rect(Rect2(rect.position + Vector2(8.0 + c * 30.0, 12.0 + r * 40.0), Vector2(14.0, 18.0)), Color(couleur, 0.7 if plan == 1 else 0.4) if allumee else teinte.darkened(0.3))
		)
		if plan == 1:
			for e in enseignes:
				_enseigne(e)
	_premier_plan()
	# 🚧 La rue : asphalte, trottoirs, marquage, bouche d'égout, flaques qui reflètent les néons
	var demi := _demi_largeur()
	_fixe("rue", func() -> void:
		var ile := _points_ile()
		_plein(ile, ASPHALTE.darkened(0.4))
		_rect_degrade(Rect2(-demi, 0.0, 2.0 * demi, 300.0), ASPHALTE, ASPHALTE.darkened(0.6), 10)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 10.0), TROTTOIR)
		_rect(Rect2(-demi, -8.0, 2.0 * demi, 3.0), TROTTOIR.lightened(0.2))
		for i in int(2.0 * demi / 60.0):
			_rect(Rect2(-demi + 10.0 + i * 60.0, 30.0, 30.0, 5.0), Color(JAUNE, 0.6))
		for fl in flaques:
			var x := float(fl["x"])
			var l := float(fl["l"])
			var pts := PackedVector2Array()
			for k in 16:
				var a: float = k * TAU / 16.0
				pts.append(Vector2(x + cos(a) * l * 0.5, 14.0 + sin(a) * 7.0))
			_plein(pts, Color(0.35, 0.4, 0.6, 0.35))
		var egout := Vector2(demi * 0.3, 10.0)
		_rect(Rect2(egout + Vector2(-30.0, 0.0), Vector2(60.0, 8.0)), Color("0d0c14"))
		# 💡 Lampadaires aux deux bouts, cône de lumière
		for cote: float in [-1.0, 1.0]:
			var pied := Vector2(cote * (demi - 30.0), -6.0)
			_ligne(pied, pied + Vector2(0.0, -200.0), Color("2b2a36"), 6.0)
			_ligne(pied + Vector2(0.0, -200.0), pied + Vector2(-cote * 40.0, -200.0), Color("2b2a36"), 6.0)
			var lampe := pied + Vector2(-cote * 40.0, -194.0)
			_plein(PackedVector2Array([lampe, lampe + Vector2(-90.0, 200.0), lampe + Vector2(90.0, 200.0)]), Color(1.0, 0.95, 0.8, 0.08))
			_halo(lampe, 70.0, Color(1.0, 0.95, 0.8, 0.9))
			_rect(Rect2(lampe + Vector2(-10.0, -6.0), Vector2(20.0, 8.0)), Color("fff2c8"))
		# 🪧 Les poteaux et le cadre sombre des panneaux-plateformes
		for pf in get_meta("plateformes", []):
			var r := _rect_plateforme(pf)
			for k: float in [0.12, 0.88]:
				_ligne(Vector2(r.position.x + r.size.x * k, r.position.y), Vector2(r.position.x + r.size.x * k, -6.0), Color("2b2a36"), 8.0)
	)
	for fl in flaques:
		var x := float(fl["x"])
		var l := float(fl["l"])
		var ondes := fposmod(temps * 0.7 + x * 0.01, 1.0)
		_transformer(Vector2(x, 14.0), 0.0, Vector2(1.0, 0.3))
		_arc(Vector2.ZERO, l * 0.4 * ondes, 0.0, TAU, 20, Color(0.8, 0.9, 1.0, 0.4 * (1.0 - ondes)), 1.5)
		_transformer(Vector2.ZERO)
	for e in enseignes:
		if absf(float(e["p"].x)) < demi + 100.0:
			var vif: float = _eclat(e)
			_rect(Rect2(float(e["p"].x) + centre_camera.x * 0.25 - 14.0, 2.0, 28.0, 60.0), Color(e["couleur"], 0.12 * vif))
	var egout := Vector2(demi * 0.3, 10.0)
	for k in 5:
		var t := fmod(temps * 0.4 + k * 0.4, 2.0)
		_cercle(egout + Vector2(-20.0 + k * 10.0 + sin(t * 2.0 + k) * 12.0, -t * 70.0), 10.0 + t * 16.0, Color(0.8, 0.85, 0.95, 0.18 * (1.0 - t / 2.0)))
	# 🪧 Panneaux publicitaires en plateformes : tube néon tout autour, qui vibre
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		var couleur: Color = ROSE if r.get_center().x < 0.0 else CYAN
		var vif: float = 0.8 + 0.2 * sin(temps * 7.0 + r.position.x)
		_halo(r.get_center() + Vector2(0.0, 50.0), 220.0, Color(couleur, 0.5), 4)
		_rect(Rect2(r.position + Vector2(-6.0, 0.0), Vector2(r.size.x + 12.0, 90.0)), Color("0d0c14"))
		_rect(Rect2(r.position + Vector2(0.0, 6.0), Vector2(r.size.x, 78.0)), Color(couleur, 0.12 * vif))
		_rect(Rect2(r.position + Vector2(-6.0, 0.0), Vector2(r.size.x + 12.0, 90.0)), Color(couleur, vif), false, 4.0)
		_rect(Rect2(r.position + Vector2(-6.0, 0.0), Vector2(r.size.x + 12.0, 6.0)), Color(couleur.lightened(0.5), vif))
		for k in 3:
			var x := r.position.x + 30.0 + k * (r.size.x - 60.0) / 2.0
			_arc(Vector2(x, r.position.y + 45.0), 18.0, 0.0, TAU, 16, Color(couleur.lightened(0.3), vif), 3.0)
			_ligne(Vector2(x - 10.0, r.position.y + 45.0), Vector2(x + 10.0, r.position.y + 45.0), Color(couleur.lightened(0.3), vif), 3.0)
	# 🛸 Drones qui tournent avec leur feu clignotant
	for d in drones:
		var a: float = temps * 0.8 + float(d["phase"])
		var p: Vector2 = d["centre"] + Vector2(cos(a), sin(a) * 0.4) * float(d["rayon"])
		_rect(Rect2(p + Vector2(-10.0, -4.0), Vector2(20.0, 8.0)), Color("3a3848"))
		_ligne(p + Vector2(-16.0, -4.0), p + Vector2(16.0, -4.0), Color("55536a"), 2.0)
		var clignote: float = 1.0 if fmod(temps * 2.0 + float(d["phase"]), 1.0) < 0.5 else 0.2
		_cercle(p + Vector2(0.0, 4.0), 3.0, Color(1.0, 0.2, 0.3, clignote))
		_halo(p + Vector2(0.0, 30.0), 50.0, Color(CYAN, 0.3))
	# 🌧️ La pluie : des traits fins qui tombent en biais, et leurs éclaboussures sur la rue
	for g in gouttes:
		var y: float = fmod(float(g["y"]) + temps * float(g["vitesse"]), 1400.0) - 1000.0
		var x: float = float(g["x"]) - y * 0.12
		_ligne(Vector2(x, y), Vector2(x - 3.0, y + 26.0), Color(0.7, 0.8, 1.0, 0.35), 1.5)
	for k in 12:
		var t := fmod(temps * 3.0 + k * 0.37, 1.0)
		var x := -demi + 20.0 + fmod(k * 173.0, 2.0 * demi - 40.0)
		_arc(Vector2(x, -4.0), 4.0 + t * 10.0, PI, TAU, 8, Color(0.8, 0.9, 1.0, 0.5 * (1.0 - t)), 1.5)



## 💡 Combien l'enseigne brille en ce moment (certaines grésillent)
func _eclat(e: Dictionary) -> float:
	var phase := float(e["phase"])
	if int(e["type"]) == 3:
		return 1.0 if fmod(temps * 1.5 + phase, 2.0) < 1.4 or fmod(temps * 13.0, 1.0) < 0.5 else 0.15
	return 0.85 + 0.15 * sin(temps * 4.0 + phase)


## 🪧 Une enseigne au néon : contour, cercle, triangle, zigzag ou flèche
func _enseigne(e: Dictionary) -> void:
	var p: Vector2 = e["p"]
	var t := float(e["taille"])
	var c := Color(e["couleur"], _eclat(e))
	_halo(p, t * 2.6, Color(c, 0.6 * c.a), 3)
	match int(e["type"]):
		0:
			_rect(Rect2(p - Vector2(t * 1.4, t * 0.5), Vector2(t * 2.8, t)), Color("08070e"))
			_rect(Rect2(p - Vector2(t * 1.4, t * 0.5), Vector2(t * 2.8, t)), c, false, 3.0)
			for k in 4:
				_ligne(p + Vector2(-t * 1.1 + k * t * 0.7, t * 0.25), p + Vector2(-t * 0.9 + k * t * 0.7, -t * 0.25), c, 3.0)
		1:
			_arc(p, t * 0.6, 0.0, TAU, 20, c, 3.0)
			_arc(p, t * 0.3, 0.0, TAU, 12, c, 3.0)
		2:
			_trait(PackedVector2Array([p + Vector2(-t * 0.7, t * 0.5), p + Vector2(0.0, -t * 0.6), p + Vector2(t * 0.7, t * 0.5), p + Vector2(-t * 0.7, t * 0.5)]), c, 3.0)
		3:
			_trait(PackedVector2Array([p + Vector2(-t, -t * 0.4), p + Vector2(-t * 0.5, t * 0.4), p + Vector2(0.0, -t * 0.4), p + Vector2(t * 0.5, t * 0.4), p + Vector2(t, -t * 0.4)]), c, 3.0)
		_:
			_trait(PackedVector2Array([p + Vector2(-t, 0.0), p + Vector2(t * 0.6, 0.0), p + Vector2(t * 0.2, -t * 0.4), p + Vector2(t * 0.6, 0.0), p + Vector2(t * 0.2, t * 0.4)]), c, 3.0)
