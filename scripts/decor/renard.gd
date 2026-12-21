@tool
extends Node3D
## 🦊 Renard d'arrière-plan, construit en blocs et animé par code : il s'arrête, regarde
## autour de lui, court d'un bout à l'autre du plateau et saute de temps en temps.
## Il reste derrière le plan de jeu (z négatif) et ne touche jamais les combattants.

const ORANGE := Color("e8742a")
const BLANC := Color("f6efe6")
const SOMBRE := Color("3a2418")
const VITESSE := 3.6
const LIMITE := 9.5 ## bord du plateau où il fait demi-tour

var corps: Node3D
var tete: Node3D
var queue: Node3D
var pattes: Array = []
var etat := "arret"
var temps_etat := 0.0
var duree_etat := 1.5
var cible_x := 0.0
var direction := 1
var temps := 0.0
var hauteur_saut := 0.0
var vitesse_saut := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	rng.randomize()
	_construire()
	_changer_etat("arret")


func _construire() -> void:
	corps = Node3D.new()
	corps.name = "Corps"
	corps.position.y = 0.42
	add_child(corps)
	_boite(corps, "Tronc", Vector3(1.1, 0.46, 0.44), Vector3(0.0, 0.0, 0.0), ORANGE)
	_boite(corps, "Poitrail", Vector3(0.5, 0.3, 0.46), Vector3(0.32, -0.1, 0.0), BLANC)

	tete = Node3D.new()
	tete.name = "Tete"
	tete.position = Vector3(0.62, 0.22, 0.0)
	corps.add_child(tete)
	_boite(tete, "Crane", Vector3(0.46, 0.4, 0.42), Vector3.ZERO, ORANGE)
	_boite(tete, "Museau", Vector3(0.28, 0.2, 0.22), Vector3(0.34, -0.08, 0.0), BLANC)
	_boite(tete, "Truffe", Vector3(0.08, 0.08, 0.1), Vector3(0.5, -0.06, 0.0), SOMBRE)
	_boite(tete, "Oeil_G", Vector3(0.06, 0.08, 0.06), Vector3(0.2, 0.06, 0.14), SOMBRE)
	_boite(tete, "Oeil_D", Vector3(0.06, 0.08, 0.06), Vector3(0.2, 0.06, -0.14), SOMBRE)
	_oreille(Vector3(-0.05, 0.28, 0.13))
	_oreille(Vector3(-0.05, 0.28, -0.13))

	queue = Node3D.new()
	queue.name = "Queue"
	queue.position = Vector3(-0.55, 0.05, 0.0)
	corps.add_child(queue)
	_boite(queue, "Base", Vector3(0.5, 0.26, 0.26), Vector3(-0.25, 0.08, 0.0), ORANGE)
	_boite(queue, "Pointe", Vector3(0.24, 0.24, 0.24), Vector3(-0.58, 0.12, 0.0), BLANC)

	for place in [Vector3(0.38, -0.2, 0.15), Vector3(0.38, -0.2, -0.15), Vector3(-0.36, -0.2, 0.15), Vector3(-0.36, -0.2, -0.15)]:
		var hanche := Node3D.new()
		hanche.name = "Patte_%d" % (pattes.size() + 1)
		hanche.position = place
		corps.add_child(hanche)
		_boite(hanche, "Os", Vector3(0.14, 0.4, 0.14), Vector3(0.0, -0.2, 0.0), SOMBRE)
		pattes.append(hanche)


func _oreille(place: Vector3) -> void:
	var oreille := MeshInstance3D.new()
	oreille.name = "Oreille"
	var prisme := PrismMesh.new()
	prisme.size = Vector3(0.16, 0.24, 0.1)
	oreille.mesh = prisme
	oreille.material_override = _materiau(SOMBRE)
	oreille.position = place
	tete.add_child(oreille)


func _boite(parent: Node3D, nom: String, taille: Vector3, pos: Vector3, couleur: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var boite := BoxMesh.new()
	boite.size = taille
	mi.mesh = boite
	mi.material_override = _materiau(couleur)
	mi.position = pos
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
	temps_etat += delta
	match etat:
		"arret":
			# 🦊 Respiration et regard qui se promène
			corps.position.y = 0.42 + sin(temps * 3.0) * 0.015
			tete.rotation.y = sin(temps * 0.9) * 0.5
			queue.rotation.y = sin(temps * 2.2) * 0.25
			_pattes(0.0)
			if temps_etat >= duree_etat:
				_changer_etat("course")
		"course":
			position.x += direction * VITESSE * delta
			corps.position.y = 0.42 + absf(sin(temps * 12.0)) * 0.08
			corps.rotation.z = 0.0
			tete.rotation.y = 0.0
			queue.rotation.y = sin(temps * 9.0) * 0.3
			_pattes(sin(temps * 14.0) * 0.7)
			if (direction > 0 and position.x >= cible_x) or (direction < 0 and position.x <= cible_x):
				_changer_etat("arret")
			elif temps_etat > 0.4 and rng.randf() < 0.9 * delta:
				_changer_etat("saut")
		"saut":
			position.x += direction * VITESSE * delta
			vitesse_saut -= 14.0 * delta
			hauteur_saut += vitesse_saut * delta
			if hauteur_saut <= 0.0:
				hauteur_saut = 0.0
				etat = "course" # 🦊 (on reprend la course vers la même cible, sans demi-tour)
				temps_etat = 0.0
			corps.position.y = 0.42 + hauteur_saut
			corps.rotation.z = clampf(vitesse_saut * 0.08, -0.35, 0.35)
			_pattes(-0.6) # pattes repliées
	# 🦊 Toujours face à sa direction
	rotation.y = 0.0 if direction > 0 else PI


func _pattes(angle: float) -> void:
	for i in pattes.size():
		var signe := 1.0 if i % 2 == 0 else -1.0
		pattes[i].rotation.z = angle * signe if etat == "course" else angle


func _changer_etat(nouveau: String) -> void:
	etat = nouveau
	temps_etat = 0.0
	match nouveau:
		"arret":
			duree_etat = rng.randf_range(1.2, 3.5)
			corps.rotation.z = 0.0
		"course":
			# 🦊 Nouvelle destination à au moins 4 unités de distance, sur le plateau
			var essai := 0
			cible_x = position.x
			while absf(cible_x - position.x) < 4.0 and essai < 10:
				cible_x = rng.randf_range(-LIMITE, LIMITE)
				essai += 1
			direction = 1 if cible_x > position.x else -1
		"saut":
			vitesse_saut = 4.2
			hauteur_saut = 0.0
