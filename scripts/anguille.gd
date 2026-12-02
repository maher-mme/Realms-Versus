@tool
extends Node3D
## ⚡ Anguille électrique qui nage dans le lac, en arrière-plan : une chaîne de segments
## qui ondule en suivant une boucle, avec une lueur jaune-vert qui pulse.
## Réglages attendus en métadonnées : rayon_x, rayon_z, profondeur, indice.

const SEGMENTS := 8
const COULEUR := Color("6fe3a3")
const LUEUR := Color("c8ff5a")

var segments: Array = []
var lumiere: OmniLight3D
var materiau: StandardMaterial3D
var temps := 0.0
var rayon_x := 3.0
var rayon_z := 1.2
var profondeur_nage := 1.6
var vitesse := 0.6
var phase := 0.0
var trace: Array = [] ## positions récentes de la tête, pour que le corps suive


func _ready() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.free()
	var indice := int(get_meta("indice", 0))
	rayon_x = float(get_meta("rayon_x", 3.0)) * (1.0 - 0.18 * indice)
	rayon_z = float(get_meta("rayon_z", 1.2))
	var profondeur := float(get_meta("profondeur", 3.0))
	profondeur_nage = 0.8 + 0.55 * indice
	profondeur_nage = minf(profondeur_nage, profondeur - 0.6)
	vitesse = 0.5 + 0.15 * indice
	phase = indice * 2.1
	_construire()


func _construire() -> void:
	materiau = StandardMaterial3D.new()
	materiau.albedo_color = COULEUR
	materiau.emission_enabled = true
	materiau.emission = LUEUR
	materiau.emission_energy_multiplier = 0.5
	materiau.roughness = 0.4
	for i in SEGMENTS:
		var segment := MeshInstance3D.new()
		segment.name = "Segment_%d" % (i + 1)
		var boite := BoxMesh.new()
		var t := float(i) / float(SEGMENTS - 1)
		boite.size = Vector3(0.34, lerpf(0.22, 0.08, t), lerpf(0.2, 0.06, t))
		segment.mesh = boite
		segment.material_override = materiau
		add_child(segment)
		segments.append(segment)
	# ⚡ Yeux sur la tête
	for cote in [-1.0, 1.0]:
		var oeil := MeshInstance3D.new()
		oeil.name = "Oeil"
		var boite := BoxMesh.new()
		boite.size = Vector3(0.05, 0.05, 0.05)
		oeil.mesh = boite
		var noir := StandardMaterial3D.new()
		noir.albedo_color = Color(0.05, 0.05, 0.08)
		oeil.material_override = noir
		oeil.position = Vector3(0.12, 0.06, cote * 0.09)
		segments[0].add_child(oeil)
	lumiere = OmniLight3D.new()
	lumiere.name = "Lueur"
	lumiere.light_color = LUEUR
	lumiere.light_energy = 2.5
	lumiere.omni_range = 7.0
	lumiere.omni_attenuation = 1.2
	lumiere.shadow_enabled = false
	segments[0].add_child(lumiere)


func _process(delta: float) -> void:
	if segments.is_empty():
		return
	temps += delta
	# ⚡ La tête parcourt une boucle dans le lac, derrière le plan de jeu (z négatif)
	var angle := temps * vitesse + phase
	var tete := Vector3(cos(angle) * rayon_x, -profondeur_nage + sin(temps * 1.3 + phase) * 0.25, -0.55 - rayon_z * 0.5 + sin(angle) * rayon_z * 0.5)
	trace.push_front(tete)
	if trace.size() > SEGMENTS * 4:
		trace.resize(SEGMENTS * 4)
	for i in segments.size():
		var k := mini(i * 3, trace.size() - 1)
		var pos: Vector3 = trace[k]
		segments[i].position = pos + Vector3(0.0, sin(temps * 6.0 - i * 0.7) * 0.05, 0.0)
		# ⚡ Chaque segment regarde celui qui le précède
		if k > 0:
			var devant: Vector3 = trace[maxi(k - 3, 0)]
			if devant.distance_to(pos) > 0.001:
				segments[i].look_at(to_global(devant), Vector3.UP) # (look_at attend un point global)
	# ⚡ Lueur qui pulse : le corps brille un peu, la lumière autour beaucoup
	var pulsation := 0.5 + 0.5 * sin(temps * 3.0 + phase)
	materiau.emission_energy_multiplier = 0.6 + 0.9 * pulsation
	lumiere.light_energy = 1.8 + 3.2 * pulsation
