extends Node3D
## 🌄 Décor lointain d'un terrain, construit par code au lancement : des îles volantes en
## silhouette qui dérivent très lentement loin derrière, fondues dans la couleur de
## l'horizon, et quelques nuages de boules blanches qui passent. Les couleurs viennent des
## métadonnées posées par outils/creation/generer_arene.gd (« couleurs » = herbe, terre, terre sombre ;
## « horizon » = couleur du ciel bas ; « graine »).

var couleurs: Array = [Color("6cc24a"), Color("8a5a35"), Color("5e3b22")]
var horizon := Color("bcd9f2")
var ciel := Color("bcd9f2")
var iles: Array = [] ## [noeud, vitesse, x_min, x_max]
var nuages: Array = [] ## [noeud, vitesse]
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	couleurs = get_meta("couleurs", couleurs)
	horizon = get_meta("horizon", horizon)
	ciel = get_meta("ciel", horizon)
	rng.seed = int(get_meta("graine", 11))
	for i in 7:
		_ile(i)
	if bool(get_meta("nuages", true)):
		for i in 5:
			_nuage(i)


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
