extends Node3D
## 🌄 Décor lointain d'un terrain, construit par code au lancement : des îles volantes en
## silhouette qui dérivent très lentement loin derrière, fondues dans la couleur de
## l'horizon, et quelques nuages de boules blanches qui passent. Les couleurs viennent des
## métadonnées posées par outils/creation/generer_arene.gd (« couleurs » = herbe, terre, terre sombre ;
## « horizon » = couleur du ciel bas ; « graine »).
##
## 🌄 Une métadonnée « extras » (facultative, voir la clé « lointain » des terrains dans
## generer_arene.gd) ajoute des arbres sur les îles lointaines (« iles_garnies »), une chaîne
## de montagnes (« montagnes »), des étoiles (« etoiles ») et un vol d'oiseaux (« oiseaux »).
## Sans elle, rien ne change. Les extras ont leur propre tirage au sort.

var couleurs: Array = [Color("6cc24a"), Color("8a5a35"), Color("5e3b22")]
var horizon := Color("bcd9f2")
var ciel := Color("bcd9f2")
var iles: Array = [] ## [noeud, vitesse, x_min, x_max]
var nuages: Array = [] ## [noeud, vitesse]
var rng := RandomNumberGenerator.new()
var extras: Dictionary = {}
var rng_extras := RandomNumberGenerator.new()
var vol: MultiMeshInstance3D = null ## 🐦 le vol d'oiseaux (un seul nœud)
var oiseaux: Array = [] ## 🐦 [décalage, phase, vitesse des ailes] par oiseau
var vol_reglages: Dictionary = {}
var temps := 0.0


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	couleurs = get_meta("couleurs", couleurs)
	horizon = get_meta("horizon", horizon)
	ciel = get_meta("ciel", horizon)
	rng.seed = int(get_meta("graine", 11))
	extras = get_meta("extras", {})
	rng_extras.seed = int(get_meta("graine", 11)) + 77
	for i in 7:
		_ile(i)
	if bool(get_meta("nuages", true)):
		for i in 5:
			_nuage(i)
	if extras.has("montagnes"):
		_montagnes(extras["montagnes"])
	if extras.has("etoiles"):
		_etoiles(extras["etoiles"])
	if extras.has("oiseaux"):
		_oiseaux(extras["oiseaux"])


func _process(delta: float) -> void:
	for ile in iles:
		var n: Node3D = ile[0]
		n.position.x += ile[1] * delta
		if n.position.x > ile[3]:
			n.position.x = ile[2]
	for nuage in nuages:
		var n: Node3D = nuage[0]
		n.position.x += nuage[1] * delta
		if n.position.x > 90.0:
			n.position.x = -90.0
	if vol != null:
		temps += delta
		_animer_oiseaux()


## 🌄 Une île lointaine : plus elle est loin, plus elle est petite, pâle et fondue dans l'horizon
func _ile(i: int) -> void:
	var profondeur := rng.randf_range(0.0, 1.0) # 0 = la plus proche des lointaines, 1 = la plus loin
	var z := -40.0 - profondeur * 70.0
	var echelle := rng.randf_range(0.7, 1.5) * (1.6 - profondeur * 0.7)
	var brume := 0.45 + profondeur * 0.4
	var noeud := Node3D.new()
	noeud.name = "Ile_%d" % (i + 1)
	noeud.position = Vector3(rng.randf_range(-80.0, 80.0), rng.randf_range(-10.0, 9.0) - profondeur * 6.0, z)
	noeud.scale = Vector3.ONE * echelle
	add_child(noeud)
	var herbe: Color = (couleurs[0] as Color).lerp(horizon, brume)
	var terre: Color = (couleurs[1] as Color).lerp(horizon, brume)
	var sombre: Color = (couleurs[2] as Color).lerp(horizon, brume + 0.05)
	var anneaux := [
		{"y": 0.0, "rx": 7.0, "rz": 3.0, "c": herbe, "bruit": 0.0},
		{"y": -0.5, "rx": 7.2, "rz": 3.1, "c": herbe.darkened(0.12), "bruit": 0.0},
		{"y": -2.0, "rx": 6.0, "rz": 2.6, "c": terre, "bruit": 0.08},
		{"y": -4.2, "rx": 3.4, "rz": 1.5, "c": sombre, "bruit": 0.14},
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 14
	var positions: Array = []
	for a in anneaux:
		var pts := PackedVector3Array()
		for k in segments:
			var angle := TAU * float(k) / float(segments)
			var f := 1.0 + rng.randf_range(-a["bruit"], a["bruit"])
			pts.append(Vector3(cos(angle) * a["rx"] * f, a["y"], sin(angle) * a["rz"] * f))
		positions.append(pts)
	var sommet := Vector3(0.0, 0.0, 0.0)
	for k in segments:
		var j := (k + 1) % segments
		_tri(st, sommet, positions[0][k], positions[0][j], herbe)
	for r in range(anneaux.size() - 1):
		for k in segments:
			var j := (k + 1) % segments
			_tri(st, positions[r][k], positions[r + 1][k], positions[r + 1][j], anneaux[r]["c"])
			_tri(st, positions[r][k], positions[r + 1][j], positions[r][j], anneaux[r]["c"])
	var pointe := Vector3(0.0, -6.0, 0.0)
	for k in segments:
		var j := (k + 1) % segments
		_tri(st, positions[positions.size() - 1][k], pointe, positions[positions.size() - 1][j], sombre)
	if extras.has("iles_garnies"):
		_garnir(st, extras["iles_garnies"], brume)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Corps"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	noeud.add_child(mi)
	iles.append([noeud, rng.randf_range(0.15, 0.5) * (1.3 - profondeur), -95.0, 95.0])


func _tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, c: Color) -> void:
	st.set_smooth_group(-1)
	st.set_color(c)
	st.add_vertex(p0)
	st.set_color(c)
	st.add_vertex(p1)
	st.set_color(c)
	st.add_vertex(p2)


## 🌄 Un nuage : quelques boules un peu translucides, blanches le jour, gris-bleu la nuit (la
## teinte suit la clarté du ciel), fondues vers l'horizon
func _nuage(i: int) -> void:
	var noeud := Node3D.new()
	noeud.name = "Nuage_%d" % (i + 1)
	var profondeur := rng.randf_range(0.0, 1.0)
	noeud.position = Vector3(rng.randf_range(-80.0, 80.0), rng.randf_range(6.0, 18.0), -30.0 - profondeur * 50.0)
	add_child(noeud)
	var m := StandardMaterial3D.new()
	var base := ciel.lerp(Color.WHITE, clampf(ciel.v, 0.3, 0.6))
	m.albedo_color = Color(base, 0.85).lerp(Color(ciel, 0.7), profondeur * 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var nb := rng.randi_range(4, 6)
	for k in nb:
		var mi := MeshInstance3D.new()
		mi.name = "Boule_%d" % (k + 1)
		var s := SphereMesh.new()
		var r := rng.randf_range(1.6, 3.2) * (1.4 - profondeur * 0.5)
		s.radius = r
		s.height = r * 1.4
		s.radial_segments = 10
		s.rings = 5
		mi.mesh = s
		mi.material_override = m
		mi.position = Vector3((k - nb * 0.5) * r * 1.1, rng.randf_range(-0.4, 0.6) * r, rng.randf_range(-0.5, 0.5))
		noeud.add_child(mi)
	nuages.append([noeud, rng.randf_range(0.4, 1.0)])


# 🌄 --- Extras (seulement pour les terrains qui les demandent) -------------------------

## 🌲 Quelques arbres sur une île lointaine, dans le même maillage qu'elle (aucun nœud en
## plus) : {"couleur", "forme" : "cone" (sapin) ou "boule", "tronc"}
func _garnir(st: SurfaceTool, g: Dictionary, brume: float) -> void:
	var couleur: Color = (g.get("couleur", couleurs[0]) as Color).lerp(horizon, brume)
	var tronc: Color = (g.get("tronc", couleurs[2]) as Color).lerp(horizon, brume)
	var cone: bool = String(g.get("forme", "boule")) == "cone"
	for n in rng_extras.randi_range(2, 4):
		var a := rng_extras.randf_range(0.0, TAU)
		var d := rng_extras.randf_range(0.0, 0.75)
		var pied := Vector3(cos(a) * 6.0 * d, 0.0, sin(a) * 2.4 * d)
		var h := rng_extras.randf_range(1.3, 2.2)
		var seg := 6
		# 🌲 Profil du feuillage [hauteur, rayon] en fraction de h : un cône, ou une boule sur son tronc
		var profil := [[0.22, 0.3]] if cone else [[0.86, 0.26], [0.62, 0.4], [0.4, 0.26]]
		var anneaux: Array = []
		for pr in profil:
			var pts := PackedVector3Array()
			for k in seg:
				var ang := TAU * float(k) / float(seg)
				pts.append(pied + Vector3(cos(ang) * h * float(pr[1]), h * float(pr[0]), sin(ang) * h * float(pr[1])))
			anneaux.append(pts)
		var sommet := pied + Vector3(0.0, h, 0.0)
		var dessous := pied + Vector3(0.0, h * float(profil[profil.size() - 1][0]) - (0.0 if cone else h * 0.1), 0.0)
		for k in seg:
			var j := (k + 1) % seg
			var c := couleur if k % 2 == 0 else couleur.darkened(0.08)
			# 🌲 Le tronc : un éclat fin sous le feuillage
			_tri(st, dessous, pied + Vector3(cos(TAU * float(k) / float(seg)), 0.0, sin(TAU * float(k) / float(seg))) * 0.12, pied + Vector3(cos(TAU * float(j) / float(seg)), 0.0, sin(TAU * float(j) / float(seg))) * 0.12, tronc)
			_tri(st, sommet, anneaux[0][k], anneaux[0][j], c.lightened(0.06))
			for r in range(anneaux.size() - 1):
				_tri(st, anneaux[r][k], anneaux[r + 1][k], anneaux[r + 1][j], c)
				_tri(st, anneaux[r][k], anneaux[r + 1][j], anneaux[r][j], c)
			_tri(st, anneaux[anneaux.size() - 1][k], dessous, anneaux[anneaux.size() - 1][j], couleur.darkened(0.2))


## 🏔️ Chaîne de montagnes très loin derrière, pics à facettes coiffés de neige. Sans ombrage
## ni brume du moteur : les couleurs sont posées aux sommets pour que le pied de chaque pic
## se fonde exactement dans le ciel (couleur de l'horizon à hauteur d'œil, puis couleur du
## bas du ciel « pied »). {"roche", "neige", "pied", "voile", "nombre", "hauteur": [min, max], "z"}
func _montagnes(m: Dictionary) -> void:
	var voile_base: float = m.get("voile", 0.45)
	var roche: Color = (m.get("roche", Color("7f8ea6")) as Color).lerp(ciel, voile_base)
	var neige: Color = (m.get("neige", Color("f4f7fb")) as Color).lerp(ciel, voile_base * 0.5)
	var pied: Color = m.get("pied", horizon)
	var hauteurs: Array = m.get("hauteur", [16.0, 34.0])
	var z0: float = m.get("z", -140.0)
	var nombre: int = m.get("nombre", 9)
	var base_y := -170.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nombre:
		var loin := i % 2 == 1 # 🏔️ un pic sur deux est en retrait, plus pâle
		var x := lerpf(-190.0, 190.0, (float(i) + rng_extras.randf_range(0.1, 0.9)) / float(nombre))
		var h := rng_extras.randf_range(hauteurs[0], hauteurs[1]) * (0.8 if loin else 1.0)
		var z := z0 - (30.0 if loin else 0.0)
		var pente := rng_extras.randf_range(0.6, 0.95) # 🏔️ largeur du pied pour une unité de hauteur
		var large := (h - base_y) * pente
		var voile := 0.3 if loin else 0.0
		var sommet := Vector3(x, h, z)
		var gauche := Vector3(x - large, base_y, z)
		var droite := Vector3(x + large, base_y, z)
		var avant := Vector3(x + rng_extras.randf_range(-0.3, 0.3) * large, base_y, z + large * 0.8)
		# 🏔️ Deux versants : celui de gauche au soleil, celui de droite à l'ombre
		for versant in 2:
			var a := gauche if versant == 0 else avant
			var b := avant if versant == 0 else droite
			var c_roche := (roche.lightened(0.1) if versant == 0 else roche.darkened(0.12)).lerp(ciel, voile)
			var c_neige := (neige if versant == 0 else neige.darkened(0.1)).lerp(ciel, voile)
			# 🏔️ Niveaux le long du versant (fraction du sommet vers le pied) : ligne de neige
			# en biais, hauteur d'œil (couleur de l'horizon), un peu dessous (bas du ciel), pied
			var t_neige_a := rng_extras.randf_range(0.2, 0.38) * h / (h - base_y)
			var t_oeil := (h - 5.0) / (h - base_y)
			t_neige_a = minf(t_neige_a, t_oeil * 0.8)
			var t_neige_b := minf(t_neige_a * rng_extras.randf_range(0.6, 1.3), t_oeil * 0.9)
			var t_mi := (h + 1.0) / (h - base_y)
			var t_bas := (h + 12.0) / (h - base_y)
			var niveaux := [[t_neige_a, t_neige_b, c_roche], [t_oeil, t_oeil, horizon], [t_mi, t_mi, horizon.lerp(pied, 0.65)], [t_bas, t_bas, pied], [1.0, 1.0, pied]]
			_tri(st, sommet, sommet.lerp(a, t_neige_a), sommet.lerp(b, t_neige_b), c_neige)
			for k in range(niveaux.size() - 1):
				var a0 := sommet.lerp(a, niveaux[k][0])
				var b0 := sommet.lerp(b, niveaux[k][1])
				var a1 := sommet.lerp(a, niveaux[k + 1][0])
				var b1 := sommet.lerp(b, niveaux[k + 1][1])
				var c0: Color = niveaux[k][2]
				var c1: Color = niveaux[k + 1][2]
				_tri3(st, a0, a1, b1, c0, c1, c1)
				_tri3(st, a0, b1, b0, c0, c1, c0)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Montagnes"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _tri3(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	st.set_smooth_group(-1)
	st.set_color(c0)
	st.add_vertex(p0)
	st.set_color(c1)
	st.add_vertex(p1)
	st.set_color(c2)
	st.add_vertex(p2)


## ✨ Étoiles : de petits losanges clairs semés sur le haut du ciel, en un seul maillage
## {"nombre", "couleur"} ; quelques-unes plus grosses et plus chaudes
func _etoiles(e: Dictionary) -> void:
	var couleur: Color = e.get("couleur", Color("dfe8ff"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in int(e.get("nombre", 90)):
		var azimut := rng_extras.randf_range(-1.15, 1.15)
		var elevation := rng_extras.randf_range(0.03, 0.75)
		var p := Vector3(sin(azimut) * cos(elevation), sin(elevation), -cos(azimut) * cos(elevation)) * 320.0
		var grosse := rng_extras.randf() < 0.12
		var t := rng_extras.randf_range(0.35, 0.6) * (1.9 if grosse else 1.0)
		var c := couleur.lerp(Color("ffe9b8"), 0.6) if grosse else couleur
		c = c * rng_extras.randf_range(0.45, 1.0)
		var haut := p + Vector3(0.0, t, 0.0)
		var bas := p - Vector3(0.0, t, 0.0)
		var g := p - Vector3(t, 0.0, 0.0)
		var d := p + Vector3(t, 0.0, 0.0)
		_tri(st, haut, g, d, c)
		_tri(st, bas, d, g, c)
	var mi := MeshInstance3D.new()
	mi.name = "Etoiles"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## 🐦 Vol d'oiseaux en silhouette, loin derrière : un seul MultiMesh, les ailes battent.
## {"nombre", "couleur", "hauteur", "z", "taille", "cercle" : ils tournent en rond (vautours)
## au lieu de traverser le ciel, "x" : centre du cercle}
func _oiseaux(o: Dictionary) -> void:
	vol_reglages = o
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 🐦 Deux ailes en accent circonflexe, dans le plan face à la caméra
	for cote in [-1.0, 1.0]:
		st.add_vertex(Vector3(0.0, 0.0, 0.0))
		st.add_vertex(Vector3(cote * 0.5, 0.3, 0.0))
		st.add_vertex(Vector3(cote * 0.42, 0.12, 0.0))
		st.add_vertex(Vector3(cote * 0.5, 0.3, 0.0))
		st.add_vertex(Vector3(cote * 1.0, 0.12, 0.0))
		st.add_vertex(Vector3(cote * 0.42, 0.12, 0.0))
		st.add_vertex(Vector3(0.0, 0.0, 0.0))
		st.add_vertex(Vector3(cote * 0.42, 0.12, 0.0))
		st.add_vertex(Vector3(0.0, -0.1, 0.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = (o.get("couleur", Color("2a2f3a")) as Color).lerp(horizon, 0.25)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var maillage := st.commit()
	maillage.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maillage
	mm.instance_count = int(o.get("nombre", 7))
	vol = MultiMeshInstance3D.new()
	vol.name = "Oiseaux"
	vol.multimesh = mm
	vol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vol.custom_aabb = AABB(Vector3(-120.0, -20.0, -80.0), Vector3(240.0, 70.0, 80.0))
	add_child(vol)
	for i in mm.instance_count:
		# 🐦 En V derrière le premier, chacun avec sa phase
		var rang := float((i + 1) / 2)
		var cote := -1.0 if i % 2 == 0 else 1.0
		oiseaux.append([Vector3(-rang * 2.3 + rng_extras.randf_range(-0.4, 0.4), cote * rang * 0.5 + rng_extras.randf_range(-0.5, 0.5), cote * rang * 1.6), rng_extras.randf_range(0.0, TAU), rng_extras.randf_range(5.0, 7.0)])
	temps = rng_extras.randf_range(0.0, 60.0)
	_animer_oiseaux()


func _animer_oiseaux() -> void:
	var taille: float = vol_reglages.get("taille", 1.0)
	var hauteur: float = vol_reglages.get("hauteur", 13.0)
	var z: float = vol_reglages.get("z", -40.0)
	var cercle: bool = vol_reglages.get("cercle", false)
	for i in oiseaux.size():
		var o: Array = oiseaux[i]
		var decalage: Vector3 = o[0]
		var pos: Vector3
		var battement: float
		if cercle:
			# 🦅 Ils planent en rond, à des rayons différents, en battant à peine des ailes
			var angle := temps * 0.16 + float(o[1])
			var rayon := 7.0 + float(i) * 2.2
			pos = Vector3(float(vol_reglages.get("x", 0.0)) + cos(angle) * rayon, hauteur + sin(angle) * rayon * 0.22 + float(i) * 0.8, z + sin(angle) * rayon * 0.5)
			battement = 0.75 + 0.25 * sin(temps * 1.3 + float(o[1]))
		else:
			var x := fposmod(temps * 2.2 + 100.0, 220.0) - 110.0
			pos = Vector3(x, hauteur + sin(temps * 0.5 + float(o[1])) * 0.35, z) + decalage
			battement = sin(temps * float(o[2]) + float(o[1]))
		vol.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(taille, taille * battement, taille)), pos))
