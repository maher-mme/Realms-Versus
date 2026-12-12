extends "res://scripts/arenes_2d/arene_2d.gd"
## 💾 Le Cœur de silicium (terrain 2D) : un processeur géant qui flotte dans une brume vert sauge,
## posé sur une dalle de circuit imprimé dont le dessous s'effile en étages de broches dorées.
## 🖼️ Le fond (galette de silicium, condensateurs, puces) est une image ; l'île et les trois
## plateformes sont dessinées par code pour tomber pile sur les collisions.

const FOND := preload("res://interface/terrains/coeur_silicium_fond.webp")
const CIRCUIT := Color("123b33") ## 🟢 corps de l'île
const CIRCUIT_CLAIR := Color("1d5547")
const CIRCUIT_SOMBRE := Color("0b2721")
const CUIVRE := Color("c9833f")
const OR := Color("f0c24b")
const OR_SOMBRE := Color("a87a2a")
const IVOIRE := Color("ede6cf")
const CORAIL := Color("e4573d")
## 🧱 Étages de l'île : [demi-largeur, y du haut, y du bas] en unités (y vers le bas), calés sur le profil
const ETAGES := [[11.0, 0.0, 1.2], [8.3, 1.2, 2.6], [5.5, 2.6, 4.2], [2.7, 4.2, 5.8]]
const LARGEUR_FOND := 4100.0 ## 🖼️ largeur du fond, en px du monde, quand la caméra est au plus loin
const VUE_LARGE := 3500.0 ## 🎥 largeur vue par la caméra au plus loin
const SUIVI_FOND := 0.9 ## 🎥 0 = collé au sol, 1 = infiniment loin

var fond: Sprite2D
var pistes: Array[PackedVector2Array] = [] ## ⚡ pistes de cuivre, où courent les impulsions
var poussieres: Array = [] ## ✨ {p, taille, vitesse, phase}


func _preparer() -> void:
	fond = Sprite2D.new()
	fond.name = "Fond"
	fond.texture = FOND
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fond.z_index = -1 # 🖼️ derrière tout ce que dessine le terrain
	add_child(fond)
	_placer_fond()
	# ⚡ Les pistes partent de la puce et descendent dans les étages, en miroir
	for cote: float in [-1.0, 1.0]:
		pistes.append(PackedVector2Array([Vector2(cote * 150.0, 24.0), Vector2(cote * 300.0, 24.0), Vector2(cote * 316.0, 40.0), Vector2(cote * 500.0, 40.0)]))
		pistes.append(PackedVector2Array([Vector2(cote * 150.0, 44.0), Vector2(cote * 250.0, 44.0), Vector2(cote * 290.0, 84.0), Vector2(cote * 372.0, 84.0)]))
		pistes.append(PackedVector2Array([Vector2(cote * 110.0, 78.0), Vector2(cote * 110.0, 100.0), Vector2(cote * 150.0, 140.0), Vector2(cote * 236.0, 140.0)]))
		pistes.append(PackedVector2Array([Vector2(cote * 50.0, 78.0), Vector2(cote * 50.0, 190.0), Vector2(cote * 90.0, 230.0), Vector2(cote * 90.0, 258.0)]))
	for i in 26:
		poussieres.append({"p": Vector2(graine.randf_range(-1500.0, 1500.0), graine.randf_range(0.0, 1500.0)), "taille": graine.randf_range(4.0, 10.0), "vitesse": graine.randf_range(12.0, 34.0), "phase": graine.randf() * TAU})


func _process(delta: float) -> void:
	super(delta)
	_placer_fond()


## 🖼️ Le fond suit presque la caméra et ne grossit qu'un peu quand elle zoome (il est très loin).
## Il reste toujours plus grand que la vue : on ne voit jamais son bord.
func _placer_fond() -> void:
	var camera := get_viewport().get_camera_2d()
	var vue := Vector2(1280.0, 720.0)
	if camera != null:
		vue = get_viewport_rect().size / camera.zoom / global_scale
	var taille_image := FOND.get_size()
	var largeur := LARGEUR_FOND * pow(minf(vue.x / VUE_LARGE, 1.0), 0.6)
	largeur = maxf(largeur, maxf(vue.x * 1.06, vue.y * 1.06 * taille_image.x / taille_image.y))
	var taille := Vector2(largeur, largeur * taille_image.y / taille_image.x)
	fond.scale = Vector2.ONE * (largeur / taille_image.x)
	var marge := (taille - vue) * 0.5
	var centre := centre_camera * SUIVI_FOND + Vector2(0.0, -60.0)
	fond.position = Vector2(
		clampf(centre.x, centre_camera.x - marge.x, centre_camera.x + marge.x),
		clampf(centre.y, centre_camera.y - marge.y, centre_camera.y + marge.y))


func _dessiner() -> void:
	# ✨ Petits carrés de silicium qui montent dans la brume
	_plan(0.45)
	for d in poussieres:
		var y: float = 500.0 - fposmod(float(d["p"].y) + temps * float(d["vitesse"]), 1500.0)
		var t: float = d["taille"]
		_transformer(Vector2(float(d["p"].x) + sin(temps * 0.4 + float(d["phase"])) * 20.0, y), temps * 0.2 + float(d["phase"]))
		_rect(Rect2(-t * 0.5, -t * 0.5, t, t), Color(IVOIRE, 0.55))
	_transformer(Vector2.ZERO)
	_premier_plan()
	_fixe("ile", _dessiner_ile)
	_fixe("plateformes", _dessiner_plateformes)
	_impulsions()
	_voyants()


# 🧱 --- L'île -----------------------------------------------------------------------------------

func _dessiner_ile() -> void:
	# 📌 Les broches d'abord : elles dépassent sous chaque étage
	for i in ETAGES.size():
		var demi: float = float(ETAGES[i][0]) * K
		var bas: float = float(ETAGES[i][2]) * K
		var suivant: float = (float(ETAGES[i + 1][0]) if i + 1 < ETAGES.size() else 0.0) * K
		var fin: float = (float(ETAGES[i + 1][2]) if i + 1 < ETAGES.size() else 6.6) * K
		var x := demi - 12.0
		while x > suivant + 4.0:
			# 📏 Plus longues vers le centre : elles suivent la pente de la collision
			var longueur := minf((fin - bas) * (demi - x) / (demi - suivant), 44.0)
			for cote: float in [-1.0, 1.0]:
				_rect(Rect2(cote * x - 4.0, bas, 8.0, longueur), OR_SOMBRE)
				_rect(Rect2(cote * x - 4.0, bas, 4.0, longueur), OR)
			x -= 15.0
	# 🟢 Les étages de circuit imprimé, chacun souligné de cuivre
	for i in range(ETAGES.size() - 1, -1, -1):
		var demi: float = float(ETAGES[i][0]) * K
		var haut: float = float(ETAGES[i][1]) * K
		var bas: float = float(ETAGES[i][2]) * K
		_rect_degrade(Rect2(-demi, haut, 2.0 * demi, bas - haut), CIRCUIT.lerp(CIRCUIT_SOMBRE, i * 0.2), CIRCUIT_SOMBRE, 6)
		_rect(Rect2(-demi, bas - 5.0, 2.0 * demi, 5.0), CUIVRE.darkened(0.15 + i * 0.08))
		if i > 0:
			_rect(Rect2(-demi, haut, 2.0 * demi, 9.0), Color(0.0, 0.0, 0.0, 0.28)) # 🌑 ombre de l'étage du dessus
	# ⚡ Pistes de cuivre et pastilles
	for piste in pistes:
		_trait(piste, CUIVRE.darkened(0.1), 3.0)
		_cercle(piste[piste.size() - 1], 6.0, CUIVRE)
		_cercle(piste[piste.size() - 1], 2.5, CIRCUIT_SOMBRE)
	# 💾 La puce, encastrée dans la tranche : le sol reste parfaitement plat
	for k in 9:
		var y := 18.0 + k * 6.5
		for cote: float in [-1.0, 1.0]:
			_rect(Rect2(cote * 146.0 - 8.0, y, 16.0, 3.0), OR)
	_rect(Rect2(-142.0, 12.0, 284.0, 66.0), Color("0a1a17"))
	_rect(Rect2(-142.0, 12.0, 284.0, 66.0), CIRCUIT_CLAIR, false, 2.0)
	_rect(Rect2(-96.0, 22.0, 192.0, 46.0), OR_SOMBRE)
	for c in 8:
		for l in 2:
			_rect(Rect2(-93.0 + c * 23.5, 25.0 + l * 21.0, 21.5, 19.0), OR.lerp(IVOIRE, 0.15 + 0.3 * float((c + l) % 2)))
	# 🟠 Le dessus du sol : un liseré de cuivre clair, net, d'un bord à l'autre
	var bord := _demi_largeur()
	_rect(Rect2(-bord, -2.0, 2.0 * bord, 10.0), CUIVRE)
	_rect(Rect2(-bord, -2.0, 2.0 * bord, 3.0), CUIVRE.lerp(IVOIRE, 0.6))


func _dessiner_plateformes() -> void:
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		# 📌 Barrette de broches dessous, dalle verte, bord doré
		var nombre := int((r.size.x - 40.0) / 18.0)
		for k in nombre:
			var x := r.get_center().x + (k - (nombre - 1) * 0.5) * 18.0
			_rect(Rect2(x - 3.0, r.end.y, 6.0, 14.0), OR_SOMBRE)
			_rect(Rect2(x - 3.0, r.end.y, 3.0, 14.0), OR)
		_rect(Rect2(r.position, Vector2(r.size.x, 22.0)), CIRCUIT)
		_rect(Rect2(r.position + Vector2(0.0, 18.0), Vector2(r.size.x, 4.0)), CIRCUIT_SOMBRE)
		_rect(Rect2(r.position + Vector2(0.0, -2.0), Vector2(r.size.x, 6.0)), OR)
		_rect(Rect2(r.position + Vector2(0.0, -2.0), Vector2(r.size.x, 2.0)), OR.lerp(IVOIRE, 0.6))


# ⚡ --- Ce qui bouge -----------------------------------------------------------------------------

## ⚡ Une impulsion lumineuse court sur chaque piste, de la puce vers sa pastille
func _impulsions() -> void:
	for i in pistes.size():
		var avance := fposmod(temps * 0.45 + (i / 2) * 0.23 + (i % 2) * 0.5, 1.6)
		if avance > 1.0:
			continue # ⏸️ un temps mort entre deux impulsions
		var p := _point_sur(pistes[i], avance)
		_halo(p, 18.0, Color(OR, 0.8))
		_cercle(p, 4.0, IVOIRE)


## 📏 Le point situé à une fraction (0 à 1) de la longueur d'une piste
func _point_sur(piste: PackedVector2Array, fraction: float) -> Vector2:
	var total := 0.0
	for k in piste.size() - 1:
		total += piste[k].distance_to(piste[k + 1])
	var reste := total * fraction
	for k in piste.size() - 1:
		var d := piste[k].distance_to(piste[k + 1])
		if reste <= d:
			return piste[k].lerp(piste[k + 1], reste / d)
		reste -= d
	return piste[piste.size() - 1]


## 🔴 Quelques voyants corail, aux bouts de l'île et des plateformes, qui respirent lentement
func _voyants() -> void:
	var points: Array[Vector2] = [Vector2(-_demi_largeur() + 14.0, 24.0), Vector2(_demi_largeur() - 14.0, 24.0)]
	for pf in get_meta("plateformes", []):
		var r := _rect_plateforme(pf)
		points.append(Vector2(r.position.x + 12.0, r.position.y + 11.0))
		points.append(Vector2(r.end.x - 12.0, r.position.y + 11.0))
	for i in points.size():
		var vif: float = 0.55 + 0.45 * sin(temps * 1.8 + (i / 2) * 1.3)
		_halo(points[i], 16.0, Color(CORAIL, 0.6 * vif))
		_cercle(points[i], 3.5, CORAIL.lerp(IVOIRE, 0.35 * vif))
