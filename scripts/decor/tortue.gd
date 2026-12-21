@tool
extends Node3D
## 🐢 Tortue d'arrière-plan, construite en blocs et animée par code : elle avance très
## lentement sur l'herbe, fait demi-tour au bout de sa promenade, et s'arrête parfois.
## Elle reste derrière le plan de jeu et ne touche jamais les combattants.

const VERT := Color("4e8a3c")
const VERT_SOMBRE := Color("2f5a28")
const PEAU := Color("9bb86a")
const VITESSE := 0.35
const PORTEE := 2.2 ## distance parcourue de chaque côté du point de départ

var corps: Node3D
var tete: Node3D
var pattes: Array = []
var origine_x := 0.0
var direction := 1
var temps := 0.0
var pause := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	rng.seed = int(get_meta("graine", 1)) * 101
	origine_x = position.x
	direction = 1 if rng.randf() < 0.5 else -1
	_construire()


func _construire() -> void:
	corps = Node3D.new()
	corps.name = "Corps"
	corps.position.y = 0.2
	add_child(corps)
	# 🐢 Carapace : une sphère aplatie, et un dessous plus clair
	var carapace := MeshInstance3D.new()
	carapace.name = "Carapace"
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 0.5
	sphere.radial_segments = 10
	sphere.rings = 5
	carapace.mesh = sphere
	carapace.scale = Vector3(1.0, 1.0, 0.85)
	carapace.position.y = 0.1
	carapace.material_override = _materiau(VERT_SOMBRE)
	corps.add_child(carapace)
	_boite(corps, "Plastron", Vector3(0.8, 0.14, 0.64), Vector3(0.0, -0.05, 0.0), PEAU)
	# 🐢 Écailles : quelques petites bosses sur la carapace
	for k in 5:
		var angle := TAU * k / 5.0
		_boite(corps, "Ecaille_%d" % (k + 1), Vector3(0.16, 0.06, 0.14), Vector3(cos(angle) * 0.22, 0.4, sin(angle) * 0.18), VERT)

	tete = Node3D.new()
	tete.name = "Tete"
	tete.position = Vector3(0.5, 0.05, 0.0)
	corps.add_child(tete)
	_boite(tete, "Crane", Vector3(0.3, 0.22, 0.22), Vector3(0.1, 0.0, 0.0), PEAU)
	_boite(tete, "Oeil_G", Vector3(0.05, 0.06, 0.05), Vector3(0.2, 0.05, 0.1), Color("2a2a2a"))
	_boite(tete, "Oeil_D", Vector3(0.05, 0.06, 0.05), Vector3(0.2, 0.05, -0.1), Color("2a2a2a"))

	for position_patte in [Vector3(0.3, -0.1, 0.3), Vector3(0.3, -0.1, -0.3), Vector3(-0.3, -0.1, 0.3), Vector3(-0.3, -0.1, -0.3)]:
		var patte := Node3D.new()
		patte.name = "Patte_%d" % (pattes.size() + 1)
		patte.position = position_patte
		corps.add_child(patte)
		_boite(patte, "Os", Vector3(0.18, 0.12, 0.14), Vector3(0.06, -0.06, 0.0), PEAU)
		pattes.append(patte)


func _boite(parent: Node3D, nom: String, taille: Vector3, position_boite: Vector3, couleur: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var boite := BoxMesh.new()
	boite.size = taille
	mi.mesh = boite
	mi.material_override = _materiau(couleur)
	mi.position = position_boite
	parent.add_child(mi)


func _materiau(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = 1.0
	return m


func _process(delta: float) -> void:
	if corps == null:
		return
	temps += delta
	if pause > 0.0:
		pause -= delta
		tete.rotation.y = sin(temps * 0.8) * 0.4
		return
	position.x += direction * VITESSE * delta
	tete.rotation.y = 0.0
	# 🐢 Pattes qui rament en alternance
	for i in pattes.size():
		var signe := 1.0 if i % 2 == 0 else -1.0
		pattes[i].rotation.y = sin(temps * 4.0) * 0.5 * signe
	corps.position.y = 0.2 + absf(sin(temps * 4.0)) * 0.015
	if direction * (position.x - origine_x) > PORTEE: # 🐢 (dans le sens de la marche seulement)
		direction = -direction
		pause = rng.randf_range(1.5, 4.0)
	rotation.y = 0.0 if direction > 0 else PI
