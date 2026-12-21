@tool
extends Node3D
## 🔥 Torche murale animée par code : un manche de bois incliné, une flamme qui vacille et
## une lumière orange qui tremble. Elle se construit toute seule au lancement (sa couleur
## voyage dans la métadonnée « couleur »), derrière le plan de jeu.

var temps := 0.0
var flamme: MeshInstance3D
var lumiere: OmniLight3D
var couleur := Color("ff9a3c")


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	couleur = get_meta("couleur", couleur)
	_construire()


func _construire() -> void:
	var manche := MeshInstance3D.new()
	manche.name = "Manche"
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.07
	cylindre.bottom_radius = 0.05
	cylindre.height = 0.65
	cylindre.radial_segments = 6
	cylindre.rings = 1
	manche.mesh = cylindre
	manche.position = Vector3(0.0, -0.05, 0.12)
	manche.rotation.x = -0.4
	manche.material_override = _materiau(Color("4a3326"), false)
	add_child(manche)

	var anneau := MeshInstance3D.new()
	anneau.name = "Anneau"
	var boite := BoxMesh.new()
	boite.size = Vector3(0.2, 0.1, 0.2)
	anneau.mesh = boite
	anneau.position = Vector3(0.0, 0.12, 0.2)
	anneau.material_override = _materiau(Color("2a2a30"), false)
	add_child(anneau)

	flamme = MeshInstance3D.new()
	flamme.name = "Flamme"
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 0.56
	sphere.radial_segments = 8
	sphere.rings = 5
	flamme.mesh = sphere
	flamme.position = Vector3(0.0, 0.48, 0.22)
	flamme.material_override = _materiau(couleur, true)
	add_child(flamme)

	var coeur := MeshInstance3D.new()
	coeur.name = "Coeur"
	var petite := SphereMesh.new()
	petite.radius = 0.09
	petite.height = 0.26
	petite.radial_segments = 8
	petite.rings = 4
	coeur.mesh = petite
	coeur.position = Vector3(0.0, 0.4, 0.26)
	coeur.material_override = _materiau(Color("fff0a8"), true)
	add_child(coeur)

	lumiere = OmniLight3D.new()
	lumiere.name = "Lumiere"
	lumiere.position = Vector3(0.0, 0.55, 0.7)
	lumiere.light_color = couleur
	lumiere.light_energy = 2.4
	lumiere.omni_range = 10.0
	lumiere.omni_attenuation = 1.2
	add_child(lumiere)


func _materiau(teinte: Color, lumineux: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = teinte
	m.roughness = 1.0
	if lumineux:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = teinte
		m.emission_energy_multiplier = 1.5
	return m


func _process(delta: float) -> void:
	if flamme == null or lumiere == null:
		return
	temps += delta
	# 🔥 Deux ondulations superposées : la flamme respire et la lumière tremble
	var v := 0.85 + 0.2 * sin(temps * 9.0 + position.x) + 0.1 * sin(temps * 23.0 + position.x * 2.0)
	lumiere.light_energy = 2.4 * v
	flamme.scale = Vector3(1.0, 0.8 + 0.35 * v, 1.0)
