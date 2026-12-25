class_name IleVolante
extends Node3D
## 🏝️ Île volante générée par code, façon Smash Bros, habillée par un thème (couleurs et décor).
##
## 🏝️ Repères pour le gameplay 2D, identiques pour tous les thèmes :
## - le dessus du plateau est à y = 0, de x = -12 à x = +12
## - les deux plateformes flottantes sont à y = 4, centrées en x = -7 et x = +7, larges de 7
## - le plan de jeu (où marchent les personnages) est z = 0 ; le décor est derrière (z < 0)

const SEGMENTS := 36
const GRAINE := 42
const SCRIPT_RENARD := preload("res://scripts/decor/renard.gd")
const SCRIPT_TORTUE := preload("res://scripts/decor/tortue.gd")
const SCRIPT_ANGUILLE := preload("res://scripts/decor/anguille.gd")
const SCRIPT_DETAILS := preload("res://scripts/decor/details_ile.gd")

## 🏝️ Thème par défaut (terrain de base). Un thème ne redéfinit que ce qu'il change.
const THEME_BASE := {
	"herbe": Color("6cc24a"),
	"herbe_sombre": Color("4f9a37"),
	"terre": Color("8a5a35"),
	"terre_sombre": Color("5e3b22"),
	"roche": Color("7d7a76"),
	"tronc": Color("f2efe9"),
	"feuillage": Color("d8342e"),
	"feuillage_sombre": Color("a3231f"),
	"buisson": Color("c42f2a"),
	"arbres": [], # [x, z, hauteur du tronc]
	"buissons": [], # [x, z, rayon]
	"rochers": true, # rochers qui flottent autour de l'île
	"feuilles": false, # feuilles qui tombent
	"renard": false, # renard animé en arrière-plan
	"lac": {}, # {"rayon_x", "rayon_z", "profondeur"} : un lac creusé au centre du plateau
	"sable": Color("a89468"), # parois du bassin du lac
	"sable_sombre": Color("7c6b47"), # bas des parois et fond du lac
	"eau": Color(0.25, 0.55, 0.95, 0.62), # couleur de la surface du lac
	"vitre": Color(0.2, 0.5, 0.95, 0.42), # couleur de l'eau vue en coupe
	"eau_lueur": Color(0.08, 0.25, 0.45), # lueur propre de l'eau (noir = aucune)
	"tortues": [], # [x, z] : tortues qui se promènent lentement sur l'herbe
	"fleurs": [], # [x, z] : fleurs bleues
	"anguilles": 0, # nombre d'anguilles électriques qui nagent dans le lac
	# 🌲 Grand arbre : {"x", "z", "hauteur"} : un arbre bien plus grand que les autres,
	# avec une entrée creusée à sa base, éclairée de l'intérieur
	"grand_arbre": {},
	"porte_lueur": Color("ffb347"), # lumière chaude qui sort de l'entrée
	"lucioles": false, # lucioles qui flottent derrière le plan de jeu
	# 🏜️ Désert : cactus [x, z, hauteur] sur le plateau, et canyons (mesas rouges étagées)
	# loin derrière l'île
	"cactus": [],
	"canyons": false,
	"canyon_clair": Color("e8a468"),
	"canyon": Color("c25e34"),
	"canyon_sombre": Color("76301c"),
	# ❄️ Neige : sapins enneigés [x, z, hauteur], flocons qui tombent, et plaques de glace
	# [x_min, x_max] sur le dessus du plateau (glissantes, voir scripts/combat/combat.gd)
	"sapins": [],
	"flocons": false,
	"glace": [],
	"glace_couleur": Color(0.78, 0.9, 1.0, 0.82),
	# 🏰 Château noir : la grande salle derrière le plan de jeu (mur du fond, fenêtres, torches,
	# colonnes, tours), escaliers en polygones [[x, y]...] (y vers le haut, voir rampes_2d) et
	# plateformes en dalles de pierre au lieu de petites îles
	"chateau": false,
	"rampes": [],
	"plateformes_pierre": false,
	# 🏰 Vrai sol au lieu d'une île volante : grande étendue de pierre sombre (la cour) qui
	# s'étend loin sur les côtés et derrière, avec le dallage de la salle au milieu
	"sol": false,
	"cour": Color("2e2d36"),
	"pierre": Color("34333d"),
	"pierre_claire": Color("4d4c58"),
	"pierre_sombre": Color("1d1c23"),
	"torche": Color("ff9a3c"),
	"fenetre": Color("9fb6ff"),
	# 🕳️ Grotte : île élargie (facteur sur la largeur du plateau et des flancs) coiffée d'une
	# arche de roche brune (mur à droite, plafond, ouverte à gauche), stalactites, et au
	# milieu une plaque de pierre avec une flaque bleue qui luit (le point de réapparition)
	"elargissement": 1.0,
	"finitions": true, # 🌄 touffes d'herbe, cailloux, racines sous le rebord (îles seulement)
	"grotte": false,
	"grotte_roche": Color("5a3a2a"),
	"grotte_sombre": Color("3d2619"),
	"grotte_claire": Color("7a5a44"),
	"plaque": Color("4a2e1f"),
	"plaque_claire": Color("6b4330"),
	"flaque": Color("7fd8ff"),
	# ❄️ Château noir : la cour autour de la salle est couverte de neige, avec des congères
	"neige_autour": false,
	"neige_couleur": Color("eef3f8"),
	# 💎 Île de cristal : grappes de cristaux lumineux [x, z, hauteur, teinte] sur le plateau
	# (teinte 0 = violet, 1 = turquoise), cristaux qui percent les flancs de l'île
	# [angle, niveau de la paroi (0 à 2), hauteur, teinte], cristaux qui lévitent autour
	# [x, y, z, hauteur, teinte], un cristal sous chaque plateforme, un immense cristal
	# loin derrière {"x", "y", "z", "hauteur"} et une poussière lumineuse qui monte
	"cristaux": [],
	"cristaux_flancs": [],
	"cristaux_flottants": [],
	"cristaux_plateformes": false,
	"cristal_geant": {},
	"poussiere_cristal": false,
	"cristal_violet": Color("7a3df0"),
	"cristal_turquoise": Color("12b8ac"),
	# 🏛️ Ruines célestes : pas de grande île mais des îlots séparés par du vide, chacun
	# [x_min, x_max] (dessus dallé à y = 0) ; plateformes en dalles de marbre (celles qui
	# bougent portent un liseré doré) ; ruines du temple (colonnes, arche, lierre, temple
	# lointain) ; mer de nuages sous les îlots
	"ilots": [],
	"plateformes_dalles": false,
	"ruines": false,
	"mer_nuages": false,
	"marbre": Color("efe9dc"),
	"marbre_ombre": Color("c9bfa8"),
	"lierre": Color("4c8a3c"),
	"lierre_sombre": Color("2f6230"),
	"dorure": Color("e0b04a"),
	"nuage": Color("fbeedb"),
	# 🌴 Jungle tropicale : sol sur plusieurs niveaux posé sur l'île, donné par la ligne du
	# sol [x, y] ou [x, y, true] (le tronçon qui part de ce point est un escalier de pierre),
	# y = 0 aux deux bouts ; plateformes en planches portées par les branches du grand arbre
	# {"x", "z", "hauteur"} ; palmiers [x, z, hauteur, penche], plantes à grandes feuilles
	# [x, z, taille] ; ruisseau et cascade qui tombe du bord gauche de l'île
	"relief": [],
	"plateformes_bois": false,
	"arbre_jungle": {},
	"palmiers": [],
	"plantes": [],
	"cascade": false,
	"marche": Color("9a9478"),
	"marche_sombre": Color("7d7a62"),
	"bois": Color("9a6a3c"),
	"bois_sombre": Color("6f4a2a"),
	"palme": Color("3fb44a"),
	"palme_sombre": Color("23873a"),
	"eau_vive": Color("2f9fe8"),
	"fleur": Color("ff4f6e"),
	# 🌿 Petits détails fusionnés en un seul maillage (herbes, fleurs, cailloux, rochers,
	# souches, champignons, lanternes...) : voir scripts/decor/details_ile.gd pour les clés.
	# Vide = aucun détail, le terrain ne change pas
	"details": {},
}

## 🕳️ Arche de la grotte : la ligne que suit la voûte (unités, y vers le haut), du pied du
## mur de droite au bout du plafond, à gauche. Les tubes de roche la suivent, et la
## collision 2D en découle (GROTTE_COLLISION : le dedans de l'arche, mur et plafond).
const GROTTE_COURBE := [
	Vector3(16.8, -1.5, -2.0), Vector3(17.6, 2.5, -2.0), Vector3(17.2, 7.0, -2.0), Vector3(15.0, 10.8, -2.0),
	Vector3(9.0, 12.4, -2.0), Vector3(1.0, 12.9, -2.0), Vector3(-6.0, 12.3, -2.0), Vector3(-10.5, 11.0, -2.0),
]
const GROTTE_RAYON := 2.3
const GROTTE_COLLISION := [
	[14.6, 0.0], [24.0, 0.0], [24.0, 30.0], [-10.5, 30.0], [-10.5, 8.8], [-6.0, 10.0], [1.0, 10.6], [9.0, 10.2],
	[13.0, 9.6], [14.8, 7.5], [15.2, 3.0],
]

## 🏝️ Rayons du bassin du lac, en fraction du rayon du lac, pour chaque palier de profondeur
## (fraction de profondeur, fraction de rayon). Partagé avec le profil 2D des collisions.
const PALIERS_LAC := [[0.0, 1.0], [0.23, 0.9], [0.67, 0.75], [1.0, 0.55]]

## 🏝️ Thème appliqué à la construction (à définir avant d'ajouter le nœud à la scène)
var theme := {}
## 🏝️ Plateformes flottantes [x, y, largeur, glissante (option)], en unités du générateur ;
## la scène de combat lit la même liste dans les métadonnées de l'arène
var plateformes := [[-7.0, 4.0, 7.0], [7.0, 4.0, 7.0]]
var rng := RandomNumberGenerator.new()
## 🏝️ Matériau partagé par toutes les pièces : les couleurs viennent des sommets.
var materiau: StandardMaterial3D
## 💎 Maillages et matériaux des cristaux, fabriqués une fois puis partagés
var maillages_cristal := {}
var materiaux_cristal := {}
## 🏛️ Matériaux unis des ruines, un par couleur (partagés entre toutes les pierres)
var materiaux_ruines := {}


func _ready() -> void:
	var complet := THEME_BASE.duplicate(true)
	complet.merge(theme, true)
	theme = complet
	rng.seed = GRAINE
	materiau = _materiau_vertex()
	_construire_ile()
	var numero := 1
	for p in plateformes:
		_construire_plateforme("Plateforme_%d" % numero, Vector3(p[0], p[1], 0.0), float(p[2]), p.size() > 3 and bool(p[3]), p.size() > 4 and float(p[4]) != 0.0)
		numero += 1
	if theme["rochers"]:
		_construire_rochers()
	if not theme["sol"] and theme["finitions"]:
		_construire_finitions()
	if not theme["relief"].is_empty():
		_construire_relief()
	_construire_decor()
	# 🌿 Les petits détails viennent tout à la fin, avec leur propre tirage au sort : ils ne
	# changent rien à ce qui précède
	if not (theme["details"] as Dictionary).is_empty():
		SCRIPT_DETAILS.new().construire(self, theme, materiau)


## 🌄 Finitions d'une île : touffes d'herbe au bord du plateau, cailloux, et racines qui
## pendent sous le rebord ; dans les couleurs du thème, donc neige, sable ou roche aussi
func _construire_finitions() -> void:
	var groupe := Node3D.new()
	groupe.name = "Finitions"
	add_child(groupe)
	var f: float = theme["elargissement"]
	var herbe: Color = theme["herbe"]
	var herbe_claire: Color = herbe.lightened(0.18)
	var terre_sombre: Color = theme["terre_sombre"]
	var roche: Color = theme["roche"]
	var numero := 1
	for i in 18:
		var angle := rng.randf_range(0.0, TAU)
		var rayon := rng.randf_range(0.82, 0.97)
		var pos := Vector3(cos(angle) * 12.0 * f * rayon, 0.0, sin(angle) * 5.0 * rayon)
		if pos.z < -1.5 and rng.randf() < 0.6:
			continue # les touffes du fond se voient peu : on en met moins
		var touffe := Node3D.new()
		touffe.name = "Touffe_%d" % numero
		touffe.position = pos
		groupe.add_child(touffe)
		for b in 3:
			var brin := _cone(touffe, "Brin_%d" % (b + 1), rng.randf_range(0.06, 0.1), rng.randf_range(0.35, 0.65), Vector3(rng.randf_range(-0.14, 0.14), 0.0, rng.randf_range(-0.1, 0.1)), _materiau_uni(herbe_claire if b == 1 else herbe))
			brin.position.y = brin.mesh.height * 0.5 - 0.02
			brin.rotation = Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.3, 0.3))
		numero += 1
	numero = 1
	for i in 10:
		var angle := rng.randf_range(0.0, TAU)
		var rayon := rng.randf_range(0.5, 0.95)
		var r := rng.randf_range(0.08, 0.2)
		var caillou := _boule(groupe, "Caillou_%d" % numero, r, Vector3(cos(angle) * 12.0 * f * rayon, r * 0.5, sin(angle) * 5.0 * rayon), _materiau_uni(roche.lerp(terre_sombre, rng.randf_range(0.0, 0.5))))
		caillou.scale = Vector3(1.0, 0.6, 0.8)
		numero += 1
	numero = 1
	# 🌄 Racines : fines, elles s'accrochent à la paroi et suivent le profil de l'île en serpentant
	# vers le bas (mêmes anneaux que le corps, légèrement en avant de la roche)
	var paroi := [[-0.9, 11.6, 4.8, 0.03], [-2.6, 10.6, 4.4, 0.08], [-4.6, 8.4, 3.5, 0.12], [-6.6, 5.6, 2.4, 0.15]]
	var avec_lac: bool = not (theme["lac"] as Dictionary).is_empty()
	for i in 6:
		var angle := rng.randf_range(0.5, PI - 0.5) # face avant (sur les côtés elles dépasseraient comme des brindilles)
		if avec_lac:
			angle = rng.randf_range(0.5, 0.8) if rng.randf() < 0.5 else rng.randf_range(PI - 0.8, PI - 0.5)
		var etapes := rng.randi_range(2, 3)
		var precedent := Vector3.ZERO
		for e in range(etapes + 1):
			var anneau: Array = paroi[e]
			var saillie: float = 1.0 + anneau[3] * 0.6 + 0.03 # à moitié prise dans la roche par endroits
			var point := Vector3(cos(angle) * anneau[1] * f * saillie, anneau[0] - rng.randf_range(0.0, 0.5), sin(angle) * anneau[2] * saillie)
			if e > 0:
				var r0 := lerpf(0.11, 0.03, float(e - 1) / float(etapes))
				var r1 := lerpf(0.11, 0.03, float(e) / float(etapes))
				groupe.add_child(_tube("Racine_%d_%d" % [numero, e], precedent, point, r0, r1, terre_sombre))
			precedent = point
			angle += rng.randf_range(-0.09, 0.09) # 🌄 la racine serpente un peu
		numero += 1


## 🏰 Sol plat et large (pas d'île) : le terrain pose sur de la terre ferme, la cour de pierre
## sombre file jusqu'à l'horizon, et la salle a son propre dallage un peu plus clair.
func _construire_sol() -> void:
	_boite(self, "Sol", Vector3(130.0, 12.0, 70.0), Vector3(0.0, -6.04, -29.0), theme["cour"])
	_boite(self, "Dallage", Vector3(26.0, 0.2, 12.5), Vector3(0.0, -0.1, -0.25), theme["herbe"])
	_boite(self, "Bordure", Vector3(26.4, 0.08, 12.9), Vector3(0.0, -0.17, -0.25), theme["herbe_sombre"])
	if theme["neige_autour"]:
		# ❄️ Neige sur toute la cour sauf le dallage de la salle : deux nappes de côté, une derrière,
		# et des congères arrondies ici et là (comme autour du château noir du nord de Cuberra Isles)
		var neige: Color = theme["neige_couleur"]
		_boite(self, "Neige_gauche", Vector3(52.0, 0.26, 70.0), Vector3(-39.2, 0.06, -29.0), neige)
		_boite(self, "Neige_droite", Vector3(52.0, 0.26, 70.0), Vector3(39.2, 0.06, -29.0), neige)
		_boite(self, "Neige_fond", Vector3(26.4, 0.26, 57.2), Vector3(0.0, 0.06, -35.4), neige)
		var congeres := [[-16.5, -2.0, 2.2], [-21.0, -9.0, 3.4], [-15.0, -16.0, 2.6], [17.0, -3.0, 2.4], [22.0, -11.0, 3.6], [15.5, -18.0, 2.8], [-6.0, -12.0, 2.0], [7.0, -14.0, 2.3], [-30.0, -20.0, 4.0], [31.0, -22.0, 4.2]]
		var numero := 1
		for c in congeres:
			var congere := _boule(self, "Congere_%d" % numero, c[2], Vector3(c[0], 0.1, c[1]), _materiau_uni(neige))
			congere.scale = Vector3(1.0, 0.32, 0.8)
			numero += 1


func _construire_ile() -> void:
	if theme["sol"]:
		_construire_sol()
		return
	if not theme["ilots"].is_empty():
		_construire_ilots()
		return
	# 🏝️ Chaque anneau, du haut vers le bas : hauteur, rayons gauche-droite (rx) et avant-arrière (rz),
	# couleur, irrégularité (bruit) et ombrage lisse ou à facettes pour la bande qui part de cet anneau.
	var anneaux := [
		{"y": 0.0, "rx": 12.0, "rz": 5.0, "couleur": theme["herbe"], "bruit": 0.0, "lisse": false},
		{"y": -0.5, "rx": 12.5, "rz": 5.4, "couleur": theme["herbe_sombre"], "bruit": 0.0, "lisse": false},
		{"y": -0.9, "rx": 11.6, "rz": 4.8, "couleur": theme["terre"], "bruit": 0.03, "lisse": false},
		{"y": -2.6, "rx": 10.6, "rz": 4.4, "couleur": theme["terre"], "bruit": 0.08, "lisse": false},
		{"y": -4.6, "rx": 8.4, "rz": 3.5, "couleur": theme["terre_sombre"], "bruit": 0.12, "lisse": false},
		{"y": -6.6, "rx": 5.6, "rz": 2.4, "couleur": theme["terre_sombre"], "bruit": 0.15, "lisse": false},
		{"y": -8.2, "rx": 2.6, "rz": 1.2, "couleur": theme["roche"], "bruit": 0.2, "lisse": false},
	]
	# 🕳️ Île élargie (grotte) : les anneaux s'étirent en largeur, pas en profondeur
	var f: float = theme["elargissement"]
	if f != 1.0:
		for a in anneaux:
			a["rx"] = a["rx"] * f
	var lac: Dictionary = theme["lac"]
	var mesh: ArrayMesh
	if lac.is_empty():
		mesh = _corps_de_revolution(anneaux, SEGMENTS, true, Vector3.ZERO, Vector3(0.0, -9.6, 0.0))
	else:
		mesh = _corps_avec_lac(anneaux, lac)
	var sol := _ajouter_mesh(self, "Sol", mesh, Vector3.ZERO)
	if not lac.is_empty():
		# 🏝️ Le devant de l'île est découpé à l'endroit du bassin : on voit dans le lac
		var vue := ShaderMaterial.new()
		vue.shader = load("res://shaders/ile_lac.gdshader")
		vue.set_shader_parameter("rayon_x", lac["rayon_x"])
		vue.set_shader_parameter("profondeur", lac["profondeur"])
		# 🏝️ Intérieur de la coque, visible sur les bords de la découpe : sable sombre
		vue.set_shader_parameter("interieur", theme["sable_sombre"].darkened(0.3))
		sol.material_override = vue
		_ajouter_eau(lac)
		_ajouter_vitre(lac)


## 🏝️ Île dont le plateau est creusé d'un bassin : couronne d'herbe, parois qui descendent,
## fond du lac. Les parois regardent vers l'intérieur du bassin.
func _corps_avec_lac(anneaux: Array, lac: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var exterieur := _emettre_corps(st, anneaux, SEGMENTS, false, Vector3.ZERO, Vector3(0.0, -9.6, 0.0))

	var rx: float = lac["rayon_x"]
	var rz: float = lac["rayon_z"]
	var profondeur: float = lac["profondeur"]
	var paliers: Array[PackedVector3Array] = []
	for p in PALIERS_LAC:
		paliers.append(_anneau(SEGMENTS, rx * p[1], rz * p[1], -profondeur * p[0], 0.0))

	# 🏝️ Couronne d'herbe entre le bord de l'île et le bord du lac
	var herbe: Color = theme["herbe"]
	var rive: PackedVector3Array = exterieur[0]
	var bord_lac: PackedVector3Array = paliers[0]
	for i in SEGMENTS:
		var j := (i + 1) % SEGMENTS
		_triangle(st, bord_lac[i], rive[i], rive[j], herbe, herbe, herbe, false)
		_triangle(st, bord_lac[i], rive[j], bord_lac[j], herbe, herbe, herbe, false)

	# 🏝️ Parois du bassin, tournées vers l'intérieur : du sable, pas de la terre
	var couleurs := [theme["sable"], theme["sable"], theme["sable_sombre"]]
	for k in range(paliers.size() - 1):
		var haut_p: PackedVector3Array = paliers[k]
		var bas_p: PackedVector3Array = paliers[k + 1]
		var ca: Color = couleurs[mini(k, couleurs.size() - 1)]
		var cb: Color = couleurs[mini(k + 1, couleurs.size() - 1)]
		for i in SEGMENTS:
			var j := (i + 1) % SEGMENTS
			_triangle(st, haut_p[i], bas_p[j], bas_p[i], ca, cb, cb, false)
			_triangle(st, haut_p[i], haut_p[j], bas_p[j], ca, ca, cb, false)

	# 🏝️ Fond du lac
	var fond: PackedVector3Array = paliers[paliers.size() - 1]
	var couleur_fond: Color = theme["sable_sombre"].darkened(0.15)
	var centre := Vector3(0.0, -profondeur, 0.0)
	for i in SEGMENTS:
		var j := (i + 1) % SEGMENTS
		_triangle(st, centre, fond[i], fond[j], couleur_fond, couleur_fond, couleur_fond, false)

	st.generate_normals()
	return st.commit()


## 🏝️ Surface de l'eau : un disque translucide un peu sous le niveau de l'herbe.
func _ajouter_eau(lac: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bord := _anneau(SEGMENTS, lac["rayon_x"] * 0.985, lac["rayon_z"] * 0.985, -0.3, 0.0)
	var centre := Vector3(0.0, -0.3, 0.0)
	var bleu := Color(0.3, 0.6, 1.0)
	for i in SEGMENTS:
		var j := (i + 1) % SEGMENTS
		_triangle(st, centre, bord[i], bord[j], bleu, bleu, bleu, false)
	st.generate_normals()
	var eau := MeshInstance3D.new()
	eau.name = "Eau"
	eau.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["eau"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.metallic = 0.25
	m.emission_enabled = true
	m.emission = theme["eau_lueur"]
	m.emission_energy_multiplier = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	eau.material_override = m
	add_child(eau)


## 🏝️ Vitre d'eau dans le plan de jeu : la coupe du bassin, remplie d'un bleu translucide,
## derrière laquelle on voit la paroi du fond et ce qui nage dans le lac.
func _ajouter_vitre(lac: Dictionary) -> void:
	var rx: float = lac["rayon_x"]
	var profondeur: float = lac["profondeur"]
	var contour := PackedVector2Array()
	# 🏝️ Dans le sens horaire vu de face : le haut de gauche à droite, puis la paroi droite,
	# le fond, et la paroi gauche en remontant
	contour.append(Vector2(-rx * 0.985, -0.3))
	contour.append(Vector2(rx * 0.985, -0.3))
	for p in PALIERS_LAC:
		if p[0] > 0.0:
			contour.append(Vector2(rx * p[1], -profondeur * p[0]))
	for k in range(PALIERS_LAC.size() - 1, 0, -1):
		var p: Array = PALIERS_LAC[k]
		contour.append(Vector2(-rx * p[1], -profondeur * p[0]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0.0, -profondeur * 0.5, 0.0)
	var bleu := Color(0.3, 0.6, 1.0)
	for i in contour.size():
		var a := contour[i]
		var b := contour[(i + 1) % contour.size()]
		_triangle(st, centre, Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0), bleu, bleu, bleu, false)
	st.generate_normals()
	var vitre := MeshInstance3D.new()
	vitre.name = "Vitre"
	vitre.mesh = st.commit()
	vitre.position.z = 0.02
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["vitre"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = theme["eau_lueur"]
	m.emission_energy_multiplier = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	vitre.material_override = m
	add_child(vitre)


## 🏝️ Coupe de l'île à z = 0, en unités, y vers le haut, pour fabriquer la collision 2D.
## Suit le même profil que le maillage : rive, bassin du lac s'il existe, flancs, pointe.
func profil_2d() -> PackedVector2Array:
	var pts := PackedVector2Array()
	if not theme["ilots"].is_empty():
		# 🏛️ Îlots : le « sol » est l'îlot du milieu, les autres passent par rampes_2d
		return _profil_ilot(theme["ilots"][_ilot_central()])
	if theme["sol"]:
		# 🏰 Sol plat sur toute la largeur : on ne tombe jamais, on est poussé par les côtés
		return PackedVector2Array([Vector2(-40.0, 0.0), Vector2(40.0, 0.0), Vector2(40.0, -12.0), Vector2(-40.0, -12.0)])
	var f: float = theme["elargissement"]
	pts.append(Vector2(-12.0 * f, 0.0))
	var lac: Dictionary = theme["lac"]
	if not lac.is_empty():
		var rx: float = lac["rayon_x"]
		var profondeur: float = lac["profondeur"]
		for p in PALIERS_LAC:
			pts.append(Vector2(-rx * p[1], -profondeur * p[0]))
		for k in range(PALIERS_LAC.size() - 1, -1, -1):
			var p: Array = PALIERS_LAC[k]
			pts.append(Vector2(rx * p[1], -profondeur * p[0]))
	pts.append(Vector2(12.0 * f, 0.0))
	for q in [[12.0, -0.6], [10.6, -2.6], [8.4, -4.6], [5.6, -6.6], [2.6, -8.2], [0.0, -9.6], [-2.6, -8.2], [-5.6, -6.6], [-8.4, -4.6], [-10.6, -2.6], [-12.0, -0.6]]:
		pts.append(Vector2(q[0] * f, q[1]))
	return pts


## 🏝️ Plateforme flottante : petite île (largeur donnée, 7 par défaut), ou dalle de pierre
## dans le château ; une plateforme glissante devient une dalle de glace translucide.
func _construire_plateforme(nom: String, pos: Vector3, largeur: float, glissante: bool, mobile: bool = false) -> void:
	var mi: MeshInstance3D
	if theme["plateformes_dalles"]:
		# 🏛️ Dalle de marbre : dessus clair, dessous en retrait ; celles qui montent et
		# descendent ont un liseré doré qui luit et un éclat de roche dessous
		mi = _boite(self, nom, Vector3(largeur, 0.28, 2.6), pos + Vector3(0.0, -0.14, 0.0), theme["marbre"])
		mi.material_override = _materiau_ruines(theme["marbre"])
		_pierre(mi, "Dessous", Vector3(largeur - 0.5, 0.18, 2.2), Vector3(0.0, -0.23, 0.0), theme["marbre_ombre"])
		if mobile:
			var lisere := _pierre(mi, "Lisere", Vector3(largeur + 0.05, 0.08, 2.65), Vector3(0.0, -0.04, 0.0), theme["dorure"])
			var or_luisant := StandardMaterial3D.new()
			or_luisant.albedo_color = theme["dorure"]
			or_luisant.roughness = 0.5
			or_luisant.emission_enabled = true
			or_luisant.emission = theme["dorure"]
			or_luisant.emission_energy_multiplier = 0.9
			lisere.material_override = or_luisant
			var eclat := _cone(mi, "Eclat", largeur * 0.3, 1.1, Vector3(0.0, -0.87, -0.1), _materiau_ruines(theme["terre"]))
			eclat.rotation.x = PI
	elif theme["plateformes_bois"]:
		# 🌴 Plancher de bois posé sur une branche : planches inégales, rondin dessous, touffes
		# de feuilles aux deux bouts
		mi = _boite(self, nom, Vector3(largeur, 0.16, 2.2), pos + Vector3(0.0, -0.08, 0.0), theme["bois_sombre"])
		mi.material_override = _materiau_ruines(theme["bois_sombre"])
		var planches := maxi(3, roundi(largeur / 0.6))
		var pas := largeur / float(planches)
		for i in planches:
			var teinte: Color = (theme["bois"] as Color).lerp(theme["bois_sombre"], rng.randf_range(0.0, 0.35))
			_pierre(mi, "Planche_%d" % (i + 1), Vector3(pas - 0.05, 0.1, 2.3 + rng.randf_range(-0.12, 0.12)), Vector3(-largeur * 0.5 + pas * (float(i) + 0.5), 0.035, 0.0), teinte)
		for cote in [-1.0, 1.0]:
			var feuille := _boule(mi, "Feuilles_%s" % ("G" if cote < 0.0 else "D"), 0.55, Vector3(cote * (largeur * 0.5 + 0.1), -0.12, -0.5), _materiau_ruines(theme["palme_sombre"]))
			feuille.scale = Vector3(1.0, 0.5, 1.5)
			var feuille_2 := _boule(mi, "Feuilles_%s_2" % ("G" if cote < 0.0 else "D"), 0.4, Vector3(cote * (largeur * 0.5 - 0.15), -0.2, 0.75), _materiau_ruines(theme["palme"]))
			feuille_2.scale = Vector3(1.2, 0.5, 1.0)
	elif theme["plateformes_pierre"]:
		# 🏰 Dalle épaisse, dessus en pierre claire
		mi = _boite(self, nom, Vector3(largeur, 0.5, 3.0), pos + Vector3(0.0, -0.25, 0.0), theme["pierre"])
		_boite(mi, "Dessus", Vector3(largeur, 0.06, 3.0), Vector3(0.0, 0.25, 0.0), theme["pierre_claire"])
	else:
		var f := largeur / 7.0
		var anneaux := [
			{"y": 0.0, "rx": 3.5 * f, "rz": 1.5, "couleur": theme["herbe"], "bruit": 0.0, "lisse": false},
			{"y": -0.25, "rx": 3.65 * f, "rz": 1.6, "couleur": theme["herbe_sombre"], "bruit": 0.0, "lisse": false},
			{"y": -0.5, "rx": 3.2 * f, "rz": 1.3, "couleur": theme["terre"], "bruit": 0.04, "lisse": false},
			{"y": -0.85, "rx": 2.0 * f, "rz": 0.8, "couleur": theme["terre_sombre"], "bruit": 0.08, "lisse": false},
		]
		var mesh := _corps_de_revolution(anneaux, 24, true, Vector3.ZERO, Vector3(0.0, -1.1, 0.0))
		mi = _ajouter_mesh(self, nom, mesh, pos)
	if glissante:
		# ❄️ Glace : translucide, lisse et un peu luisante
		mi.material_override = _materiau_glace()
	if theme["cristaux_plateformes"]:
		# 💎 Un cristal pend sous la plateforme, pointe en bas, avec deux éclats à côté
		var teinte := int(pos.x > 0.5) if absf(pos.x) > 0.5 else 1
		var sous := Vector3(0.0, -0.7, 0.0)
		_cristal(mi, "Cristal", sous, 1.2, 0.36, teinte, 0.32).rotation = Vector3(PI + 0.06, 0.4, 0.05)
		_cristal(mi, "Eclat_1", sous + Vector3(-0.75 * largeur / 7.0 * 1.4, 0.15, 0.1), 0.7, 0.22, teinte, 0.32).rotation = Vector3(PI, 0.0, -0.32)
		_cristal(mi, "Eclat_2", sous + Vector3(0.7 * largeur / 7.0 * 1.4, 0.15, -0.1), 0.55, 0.18, 1 - teinte, 0.32).rotation = Vector3(PI, 1.0, 0.3)


## 🏰 Escaliers du terrain (polygones [x, y] en unités, y vers le haut), pour la collision 2D
func rampes_2d() -> Array:
	var resultat := []
	# 🌴 Relief : la butte posée sur l'île est un polygone plein (pentes et escalier compris)
	if not theme["relief"].is_empty():
		resultat.append(relief_2d())
	# 🏛️ Îlots : tous sauf celui du milieu (lui, c'est le « sol », voir profil_2d)
	for i in theme["ilots"].size():
		if i != _ilot_central():
			resultat.append(_profil_ilot(theme["ilots"][i]))
	for r in theme["rampes"]:
		var poly := PackedVector2Array()
		for p in r:
			poly.append(Vector2(p[0], p[1]))
		resultat.append(poly)
	if theme["grotte"]:
		# 🕳️ Mur de droite et plafond de la grotte : un seul polygone plein
		var voute := PackedVector2Array()
		for p in GROTTE_COLLISION:
			voute.append(Vector2(p[0], p[1]))
		resultat.append(voute)
	return resultat


func _construire_rochers() -> void:
	var groupe := Node3D.new()
	groupe.name = "Decor_Rochers"
	add_child(groupe)
	# 🏝️ Position, puis échelle. Tous à z négatif : derrière le plan de jeu.
	var rochers := [
		[Vector3(-16.0, -2.0, -5.0), 1.4],
		[Vector3(17.0, -4.0, -6.0), 1.8],
		[Vector3(-12.0, -8.0, -7.0), 1.0],
		[Vector3(13.0, -10.0, -5.0), 1.2],
		[Vector3(-4.0, -13.0, -9.0), 0.8],
		[Vector3(6.0, -12.5, -8.0), 1.5],
	]
	var numero := 1
	var roche: Color = theme["roche"]
	for r in rochers:
		r[0] = Vector3(r[0].x * float(theme["elargissement"]), r[0].y, r[0].z) # 🕳️ île élargie : les rochers s'écartent aussi
		var anneaux := [
			{"y": 0.6, "rx": 0.8, "rz": 0.8, "couleur": roche, "bruit": 0.25, "lisse": false},
			{"y": 0.0, "rx": 1.0, "rz": 1.0, "couleur": roche, "bruit": 0.25, "lisse": false},
			{"y": -0.6, "rx": 0.7, "rz": 0.7, "couleur": roche.darkened(0.2), "bruit": 0.25, "lisse": false},
		]
		var mesh := _corps_de_revolution(anneaux, 7, false, Vector3(0.0, 1.1, 0.0), Vector3(0.0, -1.0, 0.0))
		var mi := _ajouter_mesh(groupe, "Rocher_%d" % numero, mesh, r[0])
		mi.scale = Vector3.ONE * r[1]
		mi.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		numero += 1


## 🏝️ Décor propre au thème : arbres, buissons, feuilles qui tombent, renard.
func _construire_decor() -> void:
	var vide: bool = theme["arbres"].is_empty() and theme["buissons"].is_empty() and not theme["feuilles"] \
		and not theme["renard"] and theme["tortues"].is_empty() and theme["fleurs"].is_empty() and theme["anguilles"] == 0 \
		and theme["grand_arbre"].is_empty() and not theme["lucioles"] and theme["cactus"].is_empty() and not theme["canyons"] \
		and theme["sapins"].is_empty() and not theme["flocons"] and theme["glace"].is_empty() and not theme["chateau"] \
		and theme["rampes"].is_empty() and not theme["grotte"] and theme["cristaux"].is_empty() \
		and theme["cristaux_flancs"].is_empty() and theme["cristaux_flottants"].is_empty() \
		and theme["cristal_geant"].is_empty() and not theme["poussiere_cristal"] \
		and not theme["ruines"] and not theme["mer_nuages"] and theme["arbre_jungle"].is_empty() \
		and theme["palmiers"].is_empty() and theme["plantes"].is_empty() and not theme["cascade"]
	if vide:
		return
	var decor := Node3D.new()
	decor.name = "Decor"
	add_child(decor)
	var numero := 1
	for a in theme["arbres"]:
		decor.add_child(_arbre(Vector3(a[0], 0.0, a[1]), a[2], numero))
		numero += 1
	numero = 1
	for b in theme["buissons"]:
		decor.add_child(_buisson(Vector3(b[0], 0.0, b[1]), b[2], numero))
		numero += 1
	numero = 1
	for f in theme["fleurs"]:
		decor.add_child(_fleur(Vector3(f[0], 0.0, f[1]), numero))
		numero += 1
	if theme["feuilles"]:
		decor.add_child(_feuilles())
	if theme["renard"]:
		var renard := Node3D.new()
		renard.name = "Renard"
		renard.set_script(SCRIPT_RENARD)
		renard.position = Vector3(0.0, 0.0, -2.6)
		decor.add_child(renard)
	# 🏝️ Les animaux animés se construisent eux-mêmes au lancement (voir leurs scripts) ;
	# leurs réglages voyagent en métadonnées, enregistrées avec la scène.
	numero = 1
	for t in theme["tortues"]:
		var tortue := Node3D.new()
		tortue.name = "Tortue_%d" % numero
		tortue.set_script(SCRIPT_TORTUE)
		tortue.position = Vector3(t[0], 0.0, t[1])
		tortue.set_meta("graine", numero)
		decor.add_child(tortue)
		numero += 1
	var lac: Dictionary = theme["lac"]
	for i in theme["anguilles"]:
		if lac.is_empty():
			break
		var anguille := Node3D.new()
		anguille.name = "Anguille_%d" % (i + 1)
		anguille.set_script(SCRIPT_ANGUILLE)
		anguille.set_meta("rayon_x", lac["rayon_x"] * 0.7)
		anguille.set_meta("rayon_z", lac["rayon_z"] * 0.55)
		anguille.set_meta("profondeur", lac["profondeur"])
		anguille.set_meta("indice", i)
		decor.add_child(anguille)
	# 🌲 Les grands décors viennent en dernier : ils ne changent rien aux terrains existants
	if not theme["grand_arbre"].is_empty():
		decor.add_child(_grand_arbre(theme["grand_arbre"]))
	if theme["lucioles"]:
		decor.add_child(_lucioles())
	numero = 1
	for c in theme["cactus"]:
		decor.add_child(_cactus(Vector3(c[0], 0.0, c[1]), c[2], numero))
		numero += 1
	if theme["canyons"]:
		decor.add_child(_canyons())
	# ❄️ Neige : sapins, flocons et plaques de glace
	numero = 1
	for s in theme["sapins"]:
		decor.add_child(_sapin(Vector3(s[0], 0.0, s[1]), s[2], numero))
		numero += 1
	if theme["flocons"]:
		decor.add_child(_flocons())
	numero = 1
	for g in theme["glace"]:
		decor.add_child(_plaque_glace(g[0], g[1], numero))
		numero += 1
	# 🏰 Château : escaliers en marches, puis la salle derrière
	numero = 1
	for r in theme["rampes"]:
		decor.add_child(_escalier(r, numero))
		numero += 1
	if theme["chateau"]:
		decor.add_child(_chateau())
	if theme["grotte"]:
		decor.add_child(_grotte())
	# 💎 Île de cristal : grappes sur le plateau, cristaux des flancs, cristaux qui lévitent,
	# immense cristal du fond, poussière lumineuse
	numero = 1
	for c in theme["cristaux"]:
		decor.add_child(_grappe_cristaux(Vector3(c[0], 0.0, c[1]), c[2], int(c[3]), numero))
		numero += 1
	if not theme["cristaux_flancs"].is_empty():
		decor.add_child(_cristaux_flancs())
	if not theme["cristaux_flottants"].is_empty():
		decor.add_child(_cristaux_flottants())
	if not theme["cristal_geant"].is_empty():
		decor.add_child(_cristal_geant(theme["cristal_geant"]))
	if theme["poussiere_cristal"]:
		decor.add_child(_poussiere_cristal())
	# 🏛️ Ruines célestes : le temple en ruines et la mer de nuages
	if theme["ruines"]:
		decor.add_child(_ruines())
	if theme["mer_nuages"]:
		decor.add_child(_mer_nuages())
	# 🌴 Jungle tropicale : grand arbre, palmiers, plantes, ruisseau et cascade
	if not theme["arbre_jungle"].is_empty():
		decor.add_child(_arbre_jungle(theme["arbre_jungle"]))
	numero = 1
	for p in theme["palmiers"]:
		decor.add_child(_palmier(Vector3(p[0], _hauteur_relief(p[0]), p[1]), p[2], p[3], numero))
		numero += 1
	numero = 1
	for p in theme["plantes"]:
		decor.add_child(_plante(Vector3(p[0], _hauteur_relief(p[0]), p[1]), p[2], numero))
		numero += 1
	if theme["cascade"]:
		decor.add_child(_cascade())


# 🕳️ --- Grotte ---------------------------------------------------------------------------

## 🕳️ Une arche de roche brune, épaisse, qui part du bord droit du plateau, monte en mur,
## court en plafond vers la gauche et s'arrête avant le bord gauche (la sortie) : gros
## tubes le long de GROTTE_COURBE, boules aux jointures, une seconde rangée plus sombre
## derrière pour l'épaisseur, un fond de roche, des stalactites, et au milieu la plaque
## de pierre avec sa flaque bleue qui luit, là où l'on réapparaît.
func _grotte() -> Node3D:
	var grotte := Node3D.new()
	grotte.name = "Grotte"
	var roche: Color = theme["grotte_roche"]
	var sombre: Color = theme["grotte_sombre"]
	var claire: Color = theme["grotte_claire"]
	var recul := Vector3(0.0, 0.0, -3.4)
	for i in GROTTE_COURBE.size() - 1:
		grotte.add_child(_tube("Arche_%d" % (i + 1), GROTTE_COURBE[i], GROTTE_COURBE[i + 1], GROTTE_RAYON, GROTTE_RAYON, roche))
		grotte.add_child(_tube("Arche_fond_%d" % (i + 1), GROTTE_COURBE[i] + recul, GROTTE_COURBE[i + 1] + recul, GROTTE_RAYON + 0.3, GROTTE_RAYON + 0.3, sombre))
	for i in GROTTE_COURBE.size():
		_boule(grotte, "Noeud_%d" % (i + 1), GROTTE_RAYON, GROTTE_COURBE[i], _materiau_uni(roche))
		_boule(grotte, "Noeud_fond_%d" % (i + 1), GROTTE_RAYON + 0.3, GROTTE_COURBE[i] + recul, _materiau_uni(sombre))
	# 🕳️ Le fond de la grotte, derrière le plan de jeu, avec quelques blocs plus clairs
	_boite(grotte, "Fond", Vector3(26.0, 12.0, 1.0), Vector3(3.0, 5.0, -6.5), sombre)
	for i in 9:
		var taille := Vector3(rng.randf_range(1.2, 3.2), rng.randf_range(0.8, 2.2), rng.randf_range(0.4, 0.9))
		var bloc := _boite(grotte, "Bloc_%d" % (i + 1), taille, Vector3(rng.randf_range(-7.0, 13.0), rng.randf_range(0.8, 9.0), -6.0 + taille.z * 0.5), sombre.lerp(claire, rng.randf_range(0.2, 0.6)))
		bloc.rotation.z = rng.randf_range(-0.2, 0.2)
	# 🕳️ Stalactites sous la voûte (pointe en bas), stalagmites au fond
	for i in 6:
		var h := rng.randf_range(1.0, 2.4)
		var x := rng.randf_range(-7.0, 12.0)
		var pointe := _cone(grotte, "Stalactite_%d" % (i + 1), rng.randf_range(0.3, 0.55), h, Vector3(x, _grotte_voute(x) - h * 0.5 + 0.15, rng.randf_range(-4.5, -1.0)), _materiau_uni(claire))
		pointe.rotation.z = PI
	for i in 4:
		var h := rng.randf_range(0.6, 1.3)
		_cone(grotte, "Stalagmite_%d" % (i + 1), rng.randf_range(0.25, 0.45), h, Vector3(rng.randf_range(-6.0, 12.0), h * 0.5 - 0.05, rng.randf_range(-5.5, -4.0)), _materiau_uni(claire))
	# 🕳️ La plaque de pierre brune et sa flaque bleue, au milieu du plateau
	var plaque := Node3D.new()
	plaque.name = "Plaque"
	grotte.add_child(plaque)
	_boite(plaque, "Socle", Vector3(6.6, 1.0, 3.8), Vector3(0.0, -0.42, 1.0), theme["plaque"])
	_boite(plaque, "Dessus", Vector3(6.4, 0.08, 3.6), Vector3(0.0, 0.12, 1.0), theme["plaque_claire"])
	_boite(plaque, "Rebord", Vector3(6.6, 0.1, 0.15), Vector3(0.0, 0.1, 2.85), theme["plaque"].darkened(0.3))
	# 🪨 Au milieu de la plaque, un tertre de pierre grise en trois paliers octogonaux (là où l'on
	# réapparaît), entouré de petits cristaux cyan qui luisent, plantés de travers
	var pierre := _materiau_uni(Color("8e8e9a"))
	var pierre_claire := _materiau_uni(Color("a6a6b2"))
	for i in 3:
		_cylindre(plaque, "Tertre_%d" % (i + 1), 2.3 - 0.65 * i, 0.3, Vector3(0.0, 0.31 + 0.3 * i, 1.0), pierre_claire if i % 2 == 1 else pierre)
	var lueur := StandardMaterial3D.new()
	lueur.albedo_color = theme["flaque"]
	lueur.roughness = 0.3
	lueur.emission_enabled = true
	lueur.emission = theme["flaque"]
	lueur.emission_energy_multiplier = 1.2
	for i in 8:
		# (en demi-cercle devant et sur les côtés du tertre : derrière, on ne les verrait pas)
		var angle := i * PI / 7.0
		var r := rng.randf_range(2.6, 2.95)
		var cristal := _boite(plaque, "Cristal_%d" % (i + 1), Vector3.ONE * rng.randf_range(0.3, 0.42), Vector3(cos(angle) * r, 0.4, 1.0 + sin(angle) * 1.4), theme["flaque"])
		cristal.material_override = lueur
		cristal.rotation = Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.0, TAU), rng.randf_range(0.3, 0.8))
	var lampe := OmniLight3D.new()
	lampe.name = "Lueur"
	lampe.light_color = theme["flaque"]
	lampe.light_energy = 1.1
	lampe.omni_range = 10.0
	lampe.shadow_enabled = false
	lampe.position = Vector3(0.0, 2.5, 2.0)
	plaque.add_child(lampe)
	return grotte


## 🕳️ Hauteur du dessous de la voûte à l'abscisse x (d'après GROTTE_COLLISION)
func _grotte_voute(x: float) -> float:
	var dessous := [[-10.5, 8.8], [-6.0, 10.0], [1.0, 10.6], [9.0, 10.2], [13.0, 9.6], [14.8, 7.5]]
	for i in dessous.size() - 1:
		if x >= dessous[i][0] and x <= dessous[i + 1][0]:
			var t: float = (x - dessous[i][0]) / (dessous[i + 1][0] - dessous[i][0])
			return lerpf(dessous[i][1], dessous[i + 1][1], t)
	return 10.0


# ❄️ --- Neige -----------------------------------------------------------------------------

## ❄️ Sapin enneigé : tronc, trois étages de feuillage en cône, chacun coiffé de neige.
func _sapin(pos: Vector3, hauteur: float, numero: int) -> Node3D:
	var sapin := Node3D.new()
	sapin.name = "Sapin_%d" % numero
	sapin.position = pos
	sapin.rotation.y = rng.randf_range(0.0, TAU)
	var brun := _materiau_uni(Color("4a3326"))
	var vert := _materiau_uni(Color("2f5d3a"))
	var neige := _materiau_uni(theme["herbe"])
	_cylindre(sapin, "Tronc", 0.16, hauteur * 0.4, Vector3(0.0, hauteur * 0.2, 0.0), brun)
	for k in 3:
		var y := hauteur * (0.32 + 0.22 * k)
		var rayon := (1.0 - 0.24 * k) * hauteur * 0.3
		_cone(sapin, "Etage_%d" % (k + 1), rayon, hauteur * 0.38, Vector3(0.0, y, 0.0), vert)
		# ❄️ Le haut de chaque étage est pris dans la neige
		_cone(sapin, "Neige_%d" % (k + 1), rayon * 0.5, hauteur * 0.17, Vector3(0.0, y + hauteur * 0.1, 0.0), neige)
	return sapin


func _cone(parent: Node, nom: String, rayon: float, hauteur: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = rayon
	cone.height = hauteur
	cone.radial_segments = 8
	cone.rings = 1
	mi.mesh = cone
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## ❄️ Flocons : petits points blancs qui tombent lentement, derrière le plan de jeu.
func _flocons() -> GPUParticles3D:
	var particules := GPUParticles3D.new()
	particules.name = "Flocons"
	particules.amount = 90
	particules.lifetime = 12.0
	particules.preprocess = 12.0
	particules.visibility_aabb = AABB(Vector3(-26.0, -16.0, -14.0), Vector3(52.0, 32.0, 20.0))
	particules.position = Vector3(0.0, 13.0, -3.5)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(20.0, 1.0, 5.0)
	proc.direction = Vector3(0.15, -1.0, 0.0)
	proc.spread = 20.0
	proc.initial_velocity_min = 0.4
	proc.initial_velocity_max = 0.9
	proc.gravity = Vector3(0.0, -0.3, 0.0)
	proc.scale_min = 0.6
	proc.scale_max = 1.2
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 0.7
	proc.turbulence_noise_scale = 2.0
	particules.process_material = proc
	var flocon := QuadMesh.new()
	flocon.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f8fbff")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flocon.material = m
	particules.draw_pass_1 = flocon
	return particules


## ❄️ Plaque de glace posée sur le plateau entre x_min et x_max : un disque plat, translucide
## et luisant, qui suit la largeur du plateau à cet endroit.
func _plaque_glace(x_min: float, x_max: float, numero: int) -> MeshInstance3D:
	var centre_x := (x_min + x_max) * 0.5
	var rx := (x_max - x_min) * 0.5
	var rz := 5.0 * sqrt(maxf(0.0, 1.0 - pow(centre_x / 12.0, 2.0))) * 0.88
	var bleu: Color = theme["glace_couleur"]
	var anneaux := [
		{"y": 0.06, "rx": rx * 0.97, "rz": rz * 0.97, "couleur": bleu, "bruit": 0.0, "lisse": false},
		{"y": 0.0, "rx": rx, "rz": rz, "couleur": bleu, "bruit": 0.0, "lisse": false},
	]
	var mesh := _corps_de_revolution(anneaux, 28, true, Vector3.ZERO, Vector3(0.0, -0.02, 0.0))
	var mi := MeshInstance3D.new()
	mi.name = "Glace_%d" % numero
	mi.mesh = mesh
	mi.material_override = _materiau_glace()
	mi.position = Vector3(centre_x, 0.0, 0.0)
	return mi


func _materiau_glace() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["glace_couleur"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.15
	m.emission_enabled = true
	m.emission = Color(0.35, 0.55, 0.85)
	m.emission_energy_multiplier = 0.18
	return m


# 🏰 --- Château noir -----------------------------------------------------------------------

func _boite(parent: Node, nom: String, taille: Vector3, pos: Vector3, couleur: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var boite := BoxMesh.new()
	boite.size = taille
	mi.mesh = boite
	mi.material_override = _materiau_uni(couleur)
	mi.position = pos
	parent.add_child(mi)
	return mi


## 🏰 Escalier en marches de pierre qui suit une rampe [[x, y]...] : la pente va du point
## le plus bas et le plus éloigné jusqu'au point le plus haut.
func _escalier(rampe: Array, numero: int) -> Node3D:
	var escalier := Node3D.new()
	escalier.name = "Escalier_%d" % numero
	if rampe.size() < 2:
		return escalier
	var haut := Vector2(rampe[0][0], rampe[0][1])
	var bas_y: float = rampe[0][1]
	for p in rampe:
		if p[1] > haut.y:
			haut = Vector2(p[0], p[1])
		bas_y = minf(bas_y, p[1])
	var depart := haut.x
	for p in rampe:
		if is_equal_approx(p[1], bas_y) and absf(p[0] - haut.x) > absf(depart - haut.x):
			depart = p[0]
	var marches := 10
	var hauteur := haut.y - bas_y
	var sens := signf(haut.x - depart)
	var largeur := absf(haut.x - depart) / marches
	for i in marches:
		# 🏰 Chaque bloc monte jusqu'au milieu de sa marche, la pente passe au milieu des girons
		var h := (i + 0.5) * hauteur / marches
		var x := depart + sens * (i + 0.5) * largeur
		var couleur: Color = theme["pierre_claire"] if i % 2 == 0 else theme["pierre"]
		_boite(escalier, "Marche_%d" % (i + 1), Vector3(largeur, h, 3.0), Vector3(x, bas_y + h * 0.5, 0.0), couleur)
	return escalier


## 🏰 La grande salle : dalles au sol, mur du fond avec ses fenêtres en arche sur la nuit,
## torches, colonnes, balustrade derrière l'étage, bannières et tours crénelées au loin.
func _chateau() -> Node3D:
	var salle := Node3D.new()
	salle.name = "Chateau"
	var pierre: Color = theme["pierre"]
	var claire: Color = theme["pierre_claire"]
	var sombre: Color = theme["pierre_sombre"]

	# 🏰 Dalles posées sur le sol, un peu décalées, pour casser l'uniformité
	for k in 14:
		var x := -10.5 + k * 1.6 + rng.randf_range(-0.2, 0.2)
		var z := rng.randf_range(-3.2, 2.6)
		_boite(salle, "Dalle_%d" % (k + 1), Vector3(1.3, 0.03, 0.9), Vector3(x, 0.015, z), claire if k % 2 == 0 else sombre)

	# 🏰 Mur du fond et sa plinthe
	_boite(salle, "Mur", Vector3(32.0, 11.5, 0.8), Vector3(0.0, 5.75, -5.9), pierre)
	_boite(salle, "Plinthe", Vector3(32.0, 0.6, 0.95), Vector3(0.0, 0.3, -5.9), claire)
	_boite(salle, "Corniche", Vector3(32.0, 0.4, 1.0), Vector3(0.0, 11.0, -5.9), claire)

	# 🏰 On est à l'intérieur : plafond de pierre au-dessus de la salle (derrière le plan de
	# jeu), poutres de bois qui le soutiennent, et un lustre à bougies suspendu au milieu
	_boite(salle, "Plafond", Vector3(32.0, 0.5, 6.0), Vector3(0.0, 11.75, -3.0), sombre)
	var bois := Color("3a2a1e")
	var numero := 1
	for x in [-11.0, -5.5, 0.0, 5.5, 11.0]:
		_boite(salle, "Poutre_%d" % numero, Vector3(0.55, 0.6, 6.0), Vector3(x, 11.2, -3.0), bois)
		numero += 1
	_boite(salle, "Poutre_longue", Vector3(32.0, 0.45, 0.5), Vector3(0.0, 11.2, -0.6), bois)
	var lustre := Node3D.new()
	lustre.name = "Lustre"
	lustre.position = Vector3(0.0, 8.6, -2.8)
	_cylindre(lustre, "Chaine", 0.05, 2.9, Vector3(0.0, 1.45, 0.0), _materiau_uni(Color("2a2a30")))
	var cercle := MeshInstance3D.new()
	cercle.name = "Cercle"
	var tore := TorusMesh.new()
	tore.inner_radius = 1.25
	tore.outer_radius = 1.45
	tore.rings = 16
	tore.ring_segments = 6
	cercle.mesh = tore
	cercle.material_override = _materiau_uni(Color("2a2a30"))
	lustre.add_child(cercle)
	var flamme := StandardMaterial3D.new()
	flamme.albedo_color = Color("ffd27a")
	flamme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flamme.emission_enabled = true
	flamme.emission = Color("ffb347")
	flamme.emission_energy_multiplier = 1.6
	for b in 8:
		var a := TAU * b / 8.0
		_cylindre(lustre, "Bougie_%d" % (b + 1), 0.07, 0.35, Vector3(cos(a) * 1.35, 0.25, sin(a) * 1.35), _materiau_uni(Color("e8e2d0")))
		var feu := MeshInstance3D.new()
		feu.name = "Feu_%d" % (b + 1)
		var goutte := SphereMesh.new()
		goutte.radius = 0.09
		goutte.height = 0.26
		goutte.radial_segments = 6
		goutte.rings = 3
		feu.mesh = goutte
		feu.material_override = flamme
		feu.position = Vector3(cos(a) * 1.35, 0.55, sin(a) * 1.35)
		lustre.add_child(feu)
	var lueur := OmniLight3D.new()
	lueur.name = "Lueur"
	lueur.position = Vector3(0.0, 0.4, 0.0)
	lueur.light_color = Color("ffc070")
	lueur.light_energy = 2.2
	lueur.omni_range = 16.0
	lueur.omni_attenuation = 1.1
	lustre.add_child(lueur)
	salle.add_child(lustre)

	# 🏰 Fenêtres en arche : cadre en pierre claire, vitrail pâle qui laisse passer la nuit
	numero = 1
	for x in [-8.5, 0.0, 8.5]:
		salle.add_child(_fenetre(Vector3(x, 5.2, -5.48), 1.8, 4.2, numero))
		numero += 1

	# 🏰 Colonnes : fût, base et chapiteau
	numero = 1
	for x in [-10.8, -3.6, 3.6, 10.8]:
		var colonne := Node3D.new()
		colonne.name = "Colonne_%d" % numero
		colonne.position = Vector3(x, 0.0, -3.4)
		_boite(colonne, "Base", Vector3(1.5, 0.4, 1.5), Vector3(0.0, 0.2, 0.0), claire)
		_cylindre(colonne, "Fut", 0.48, 9.6, Vector3(0.0, 5.2, 0.0), _materiau_uni(pierre))
		_boite(colonne, "Chapiteau", Vector3(1.5, 0.4, 1.5), Vector3(0.0, 10.2, 0.0), claire)
		salle.add_child(colonne)
		numero += 1

	# 🏰 Balustrade derrière l'étage (z négatif : jamais sur le chemin des combattants)
	var balustrade := Node3D.new()
	balustrade.name = "Balustrade"
	var k := 1
	for x in range(-5, 6):
		_cylindre(balustrade, "Poteau_%d" % k, 0.08, 0.8, Vector3(float(x) * 1.1, 4.4, -1.35), _materiau_uni(claire))
		k += 1
	_boite(balustrade, "Rampe", Vector3(12.2, 0.12, 0.16), Vector3(0.0, 4.85, -1.35), claire)
	salle.add_child(balustrade)

	# 🔥 Torches sur le mur du fond, animées par leur script
	numero = 1
	for x in [-11.5, -4.5, 4.5, 11.5]:
		var torche := Node3D.new()
		torche.name = "Torche_%d" % numero
		torche.set_script(load("res://scripts/decor/torche.gd"))
		torche.position = Vector3(x, 2.4, -5.4)
		torche.set_meta("couleur", theme["torche"])
		salle.add_child(torche)
		numero += 1

	# 🏰 Bannières rouge sombre à lisere doré, de part et d'autre de la fenêtre du milieu
	numero = 1
	for x in [-4.2, 4.2]:
		var banniere := Node3D.new()
		banniere.name = "Banniere_%d" % numero
		banniere.position = Vector3(x, 7.6, -5.44)
		_boite(banniere, "Tissu", Vector3(1.3, 3.0, 0.06), Vector3.ZERO, Color("7a1a24"))
		_boite(banniere, "Tringle", Vector3(1.7, 0.1, 0.12), Vector3(0.0, 1.55, 0.0), Color("c9a24a"))
		_boite(banniere, "Liseret", Vector3(1.3, 0.14, 0.07), Vector3(0.0, -1.2, 0.0), Color("c9a24a"))
		salle.add_child(banniere)
		numero += 1

	# 🏰 Tours crénelées au loin, de chaque côté
	numero = 1
	for x in [-18.5, 18.5]:
		var tour := Node3D.new()
		tour.name = "Tour_%d" % numero
		tour.position = Vector3(x, 0.0, -9.5)
		_cylindre(tour, "Fut", 2.3, 15.0, Vector3(0.0, 6.5, 0.0), _materiau_uni(sombre))
		_cylindre(tour, "Couronne", 2.6, 0.6, Vector3(0.0, 14.2, 0.0), _materiau_uni(pierre))
		for m in 8:
			var a := TAU * m / 8.0
			_boite(tour, "Merlon_%d" % (m + 1), Vector3(0.7, 0.8, 0.7), Vector3(cos(a) * 2.3, 14.9, sin(a) * 2.3), pierre)
		salle.add_child(tour)
		numero += 1
	return salle


## 🏰 Fenêtre en arche : cadre en pierre claire et vitre pâle qui luit (la nuit derrière).
func _fenetre(pos: Vector3, largeur: float, hauteur: float, numero: int) -> Node3D:
	var fenetre := Node3D.new()
	fenetre.name = "Fenetre_%d" % numero
	fenetre.position = pos
	var cadre := MeshInstance3D.new()
	cadre.name = "Cadre"
	cadre.mesh = _disque_arche(largeur + 0.5, hauteur + 0.25, theme["pierre_claire"])
	cadre.material_override = materiau
	cadre.position = Vector3(0.0, -hauteur * 0.5 - 0.12, -0.02)
	fenetre.add_child(cadre)
	var vitre := MeshInstance3D.new()
	vitre.name = "Vitre"
	vitre.mesh = _disque_arche(largeur, hauteur, Color.WHITE)
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["fenetre"].darkened(0.35)
	m.emission_enabled = true
	m.emission = theme["fenetre"]
	m.emission_energy_multiplier = 1.3
	vitre.material_override = m
	vitre.position = Vector3(0.0, -hauteur * 0.5, 0.02)
	fenetre.add_child(vitre)
	# 🏰 Meneaux : une croix de pierre dans la vitre
	_boite(fenetre, "Meneau", Vector3(0.12, hauteur, 0.08), Vector3(0.0, 0.0, 0.05), theme["pierre_claire"])
	_boite(fenetre, "Traverse", Vector3(largeur, 0.12, 0.08), Vector3(0.0, 0.2, 0.05), theme["pierre_claire"])
	return fenetre


## 🏰 Disque en forme d'arche (plein), dans le plan XY, base à y = 0, face vers +z
func _disque_arche(largeur: float, hauteur: float, couleur: Color) -> ArrayMesh:
	var contour := _contour_arche(largeur, hauteur, 10)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0.0, hauteur * 0.45, 0.0)
	for i in contour.size():
		var j := (i + 1) % contour.size()
		# 🏰 Sens horaire vu de face (+z) : la face regarde la caméra
		_triangle(st, centre, Vector3(contour[j].x, contour[j].y, 0.0), Vector3(contour[i].x, contour[i].y, 0.0), couleur, couleur, couleur, false)
	st.generate_normals()
	return st.commit()


## 🏜️ Cactus : un fût vert, deux bras coudés, le tout coiffé de bouts arrondis.
func _cactus(pos: Vector3, hauteur: float, numero: int) -> Node3D:
	var cactus := Node3D.new()
	cactus.name = "Cactus_%d" % numero
	cactus.position = pos
	cactus.rotation.y = rng.randf_range(-0.4, 0.4)
	var vert := _materiau_uni(Color("4f8f3a"))
	var clair := _materiau_uni(Color("6fb24a"))
	_cylindre(cactus, "Fut", 0.26, hauteur, Vector3(0.0, hauteur * 0.5, 0.0), vert)
	_boule(cactus, "Sommet", 0.26, Vector3(0.0, hauteur, 0.0), clair)
	# 🏜️ Bras : un coude horizontal puis une montée, de chaque côté à des hauteurs différentes
	var cotes := [[-1.0, 0.45], [1.0, 0.6]]
	var k := 1
	for c in cotes:
		var sens: float = c[0]
		var y: float = hauteur * c[1]
		var coude := _cylindre(cactus, "Coude_%d" % k, 0.14, 0.55, Vector3(sens * 0.42, y, 0.0), vert)
		coude.rotation.z = PI * 0.5
		var montee := hauteur * 0.3
		_cylindre(cactus, "Bras_%d" % k, 0.14, montee, Vector3(sens * 0.66, y + montee * 0.5, 0.0), vert)
		_boule(cactus, "Bout_%d" % k, 0.15, Vector3(sens * 0.66, y + montee, 0.0), clair)
		k += 1
	return cactus


func _cylindre(parent: Node, nom: String, rayon: float, hauteur: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = rayon
	cylindre.bottom_radius = rayon
	cylindre.height = hauteur
	cylindre.radial_segments = 8
	cylindre.rings = 1
	mi.mesh = cylindre
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _boule(parent: Node, nom: String, rayon: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	var sphere := SphereMesh.new()
	sphere.radius = rayon
	sphere.height = rayon * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mi.mesh = sphere
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## 🏜️ Canyons : de grandes mesas rouges étagées, loin derrière l'île, dont la base se perd
## sous l'horizon. [x, z, demi-largeur, demi-profondeur, hauteur du sommet]
func _canyons() -> Node3D:
	var canyons := Node3D.new()
	canyons.name = "Canyons"
	var mesas := [
		[-36.0, -36.0, 11.0, 7.0, 5.0],
		[-16.0, -48.0, 15.0, 9.0, 11.0],
		[8.0, -42.0, 9.0, 6.0, 4.0],
		[29.0, -38.0, 13.0, 8.0, 7.0],
		[52.0, -50.0, 17.0, 10.0, 13.0],
		[-58.0, -52.0, 16.0, 10.0, 10.0],
		[2.0, -64.0, 30.0, 12.0, 17.0],
		[-34.0, -68.0, 22.0, 12.0, 20.0],
		[38.0, -70.0, 26.0, 12.0, 18.0],
	]
	var clair: Color = theme["canyon_clair"]
	var moyen: Color = theme["canyon"]
	var sombre: Color = theme["canyon_sombre"]
	var numero := 1
	for m in mesas:
		var w: float = m[2]
		var d: float = m[3]
		var h: float = m[4]
		# 🏜️ Des strates : chaque corniche élargit un peu la mesa, la couleur alterne
		var anneaux := [
			{"y": h, "rx": w * 0.8, "rz": d * 0.8, "couleur": clair, "bruit": 0.08, "lisse": false},
			{"y": h - 1.6, "rx": w * 0.86, "rz": d * 0.86, "couleur": clair, "bruit": 0.1, "lisse": false},
			{"y": h - 1.8, "rx": w * 0.92, "rz": d * 0.92, "couleur": moyen, "bruit": 0.1, "lisse": false},
			{"y": h * 0.55, "rx": w * 0.96, "rz": d * 0.96, "couleur": moyen, "bruit": 0.1, "lisse": false},
			{"y": h * 0.5, "rx": w * 1.06, "rz": d * 1.06, "couleur": sombre, "bruit": 0.12, "lisse": false},
			{"y": h * 0.2, "rx": w * 1.1, "rz": d * 1.1, "couleur": moyen, "bruit": 0.1, "lisse": false},
			{"y": -8.0, "rx": w * 1.3, "rz": d * 1.3, "couleur": sombre, "bruit": 0.1, "lisse": false},
			{"y": -40.0, "rx": w * 1.5, "rz": d * 1.5, "couleur": sombre.darkened(0.25), "bruit": 0.05, "lisse": false},
		]
		var mesh := _corps_de_revolution(anneaux, 14, true, Vector3.ZERO, Vector3(0.0, -42.0, 0.0))
		var mi := _ajouter_mesh(canyons, "Mesa_%d" % numero, mesh, Vector3(m[0], 0.0, m[1]))
		mi.rotation.y = rng.randf_range(-0.3, 0.3)
		numero += 1
	return canyons


## 🌲 Tube effilé entre deux points, construit le long de l'axe Y puis orienté.
func _tube(nom: String, depart: Vector3, arrivee: Vector3, r0: float, r1: float, couleur: Color) -> MeshInstance3D:
	var longueur := depart.distance_to(arrivee)
	var anneaux := [
		{"y": longueur, "rx": r1, "rz": r1, "couleur": couleur, "bruit": 0.05, "lisse": false},
		{"y": longueur * 0.5, "rx": (r0 + r1) * 0.5, "rz": (r0 + r1) * 0.5, "couleur": couleur, "bruit": 0.05, "lisse": false},
		{"y": 0.0, "rx": r0, "rz": r0, "couleur": couleur, "bruit": 0.05, "lisse": false},
	]
	var mesh := _corps_de_revolution(anneaux, 8, true, Vector3.ZERO, Vector3(0.0, -r0 * 0.6, 0.0))
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = mesh
	mi.material_override = materiau
	mi.position = depart
	mi.quaternion = Quaternion(Vector3.UP, (arrivee - depart).normalized())
	return mi


## 🌲 Boule de feuillage à facettes, comme celles des arbres, à la taille voulue.
func _boule_feuillage(parent: Node, nom: String, pos: Vector3, taille: float, feuillage: Color, sombre: Color) -> MeshInstance3D:
	var anneaux := [
		{"y": 0.9, "rx": 0.8, "rz": 0.8, "couleur": feuillage, "bruit": 0.12, "lisse": false},
		{"y": 0.1, "rx": 1.3, "rz": 1.3, "couleur": feuillage, "bruit": 0.12, "lisse": false},
		{"y": -0.7, "rx": 0.9, "rz": 0.9, "couleur": sombre, "bruit": 0.12, "lisse": false},
	]
	var mesh := _corps_de_revolution(anneaux, 9, false, Vector3(0.0, 1.5, 0.0), Vector3(0.0, -1.2, 0.0))
	var boule := _ajouter_mesh(parent, nom, mesh, pos)
	boule.scale = Vector3.ONE * taille
	boule.rotation.y = rng.randf_range(0.0, TAU)
	return boule


## 🌲 Grand arbre : bien plus haut que les autres, avec à sa base une entrée creusée dans
## le tronc (porche en arche, embrasure sombre qui luit d'une lumière chaude).
func _grand_arbre(config: Dictionary) -> Node3D:
	var hauteur: float = config.get("hauteur", 9.0)
	var arbre := Node3D.new()
	arbre.name = "GrandArbre"
	arbre.position = Vector3(config.get("x", 4.0), 0.0, config.get("z", -3.2))
	var ecorce: Color = theme["tronc"]
	var anneaux := [
		{"y": hauteur, "rx": 0.75, "rz": 0.75, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": hauteur * 0.55, "rx": 0.95, "rz": 0.95, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": 2.4, "rx": 1.15, "rz": 1.15, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": 0.6, "rx": 1.5, "rz": 1.5, "couleur": ecorce.darkened(0.15), "bruit": 0.06, "lisse": false},
		{"y": -0.1, "rx": 1.95, "rz": 1.95, "couleur": ecorce.darkened(0.25), "bruit": 0.1, "lisse": false},
	]
	var tronc := _corps_de_revolution(anneaux, 14, true, Vector3.ZERO, Vector3(0.0, -0.7, 0.0))
	_ajouter_mesh(arbre, "Tronc", tronc, Vector3.ZERO)
	# 🌲 Quelques grosses branches qui partent du tronc
	var branches := [
		[Vector3(0.0, hauteur * 0.7, 0.0), Vector3(-3.2, hauteur * 0.95, 0.8), 0.4],
		[Vector3(0.0, hauteur * 0.62, 0.0), Vector3(3.4, hauteur * 0.9, -0.6), 0.4],
		[Vector3(0.0, hauteur * 0.8, 0.0), Vector3(-1.4, hauteur + 1.2, -1.6), 0.3],
	]
	var numero := 1
	for b in branches:
		arbre.add_child(_tube("Branche_%d" % numero, b[0], b[1], b[2], b[2] * 0.4, ecorce))
		numero += 1
	# 🌲 Feuillage : une couronne de grosses boules
	var boules := [
		[Vector3(0.0, hauteur + 1.8, 0.0), 2.8], [Vector3(-2.8, hauteur + 0.4, 0.7), 2.2], [Vector3(3.0, hauteur + 0.6, -0.5), 2.3],
		[Vector3(-1.2, hauteur - 0.9, -1.5), 1.9], [Vector3(1.4, hauteur - 0.7, 1.3), 1.8], [Vector3(0.2, hauteur + 3.6, -0.4), 1.9],
	]
	numero = 1
	for b in boules:
		_boule_feuillage(arbre, "Feuillage_%d" % numero, b[0], b[1], theme["feuillage"], theme["feuillage_sombre"])
		numero += 1

	# 🌲 L'entrée, tournée vers la caméra : porche en arche, embrasure, lumière chaude
	var porte := _porte(1.1, 1.9, 0.25, 2.1)
	var cadre := MeshInstance3D.new()
	cadre.name = "Cadre"
	cadre.mesh = porte[0]
	var m_cadre := _materiau_vertex()
	m_cadre.cull_mode = BaseMaterial3D.CULL_DISABLED
	cadre.material_override = m_cadre
	arbre.add_child(cadre)
	var interieur := MeshInstance3D.new()
	interieur.name = "Interieur"
	interieur.mesh = porte[1]
	var m_int := StandardMaterial3D.new()
	m_int.albedo_color = Color("4a2408")
	m_int.emission_enabled = true
	m_int.emission = theme["porte_lueur"]
	m_int.emission_energy_multiplier = 1.3
	m_int.cull_mode = BaseMaterial3D.CULL_DISABLED
	interieur.material_override = m_int
	arbre.add_child(interieur)
	var lumiere := OmniLight3D.new()
	lumiere.name = "Lumiere"
	lumiere.position = Vector3(0.0, 1.0, 1.6)
	lumiere.light_color = theme["porte_lueur"]
	lumiere.light_energy = 2.4
	lumiere.omni_range = 7.0
	lumiere.omni_attenuation = 1.2
	arbre.add_child(lumiere)
	# 🌲 Trois pierres plates devant l'entrée
	var pierre := _materiau_uni(theme["roche"])
	for k in 3:
		var dalle := MeshInstance3D.new()
		dalle.name = "Dalle_%d" % (k + 1)
		var disque := CylinderMesh.new()
		disque.top_radius = 0.32 - k * 0.04
		disque.bottom_radius = 0.36 - k * 0.04
		disque.height = 0.06
		disque.radial_segments = 7
		disque.rings = 1
		dalle.mesh = disque
		dalle.material_override = pierre
		dalle.position = Vector3(0.25 * (k % 2) - 0.1, 0.03, 2.6 + k * 0.75)
		arbre.add_child(dalle)
	return arbre


## 🌲 Contour d'une arche (rectangle surmonté d'un demi-cercle), dans le plan XY, base à y = 0.
func _contour_arche(largeur: float, hauteur: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var r := largeur * 0.5
	var y_arc := hauteur - r
	pts.append(Vector2(-r, 0.0))
	pts.append(Vector2(r, 0.0))
	pts.append(Vector2(r, y_arc))
	for i in range(1, n):
		var a := PI * float(i) / float(n)
		pts.append(Vector2(cos(a) * r, y_arc + sin(a) * r))
	pts.append(Vector2(-r, y_arc))
	return pts


## 🌲 Porche d'entrée : [maillage du cadre (face avant, parois de l'embrasure, flancs),
## maillage du mur du fond]. Le porche va de z = 0 (dans le tronc) à z = profondeur.
func _porte(largeur: float, hauteur: float, epaisseur: float, profondeur: float) -> Array:
	var n := 10
	var interieur := _contour_arche(largeur, hauteur, n)
	var exterieur := _contour_arche(largeur + 2.0 * epaisseur, hauteur + epaisseur, n)
	var nb := interieur.size()
	var clair: Color = theme["tronc"].lightened(0.12)
	var sombre: Color = theme["tronc"].darkened(0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nb:
		if i == 0:
			continue # 🌲 le bas de l'arche est le sol : pas de seuil, pas de plancher
		var j := (i + 1) % nb
		var pi_av := Vector3(exterieur[i].x, exterieur[i].y, profondeur)
		var pj_av := Vector3(exterieur[j].x, exterieur[j].y, profondeur)
		var qi_av := Vector3(interieur[i].x, interieur[i].y, profondeur)
		var qj_av := Vector3(interieur[j].x, interieur[j].y, profondeur)
		var pi_ar := Vector3(exterieur[i].x, exterieur[i].y, 0.0)
		var pj_ar := Vector3(exterieur[j].x, exterieur[j].y, 0.0)
		var qi_ar := Vector3(interieur[i].x, interieur[i].y, 0.0)
		var qj_ar := Vector3(interieur[j].x, interieur[j].y, 0.0)
		# 🌲 Face avant du cadre
		_triangle(st, pi_av, qi_av, qj_av, clair, clair, clair, false)
		_triangle(st, pi_av, qj_av, pj_av, clair, clair, clair, false)
		# 🌲 Parois de l'embrasure, jusqu'au fond
		_triangle(st, qi_av, qi_ar, qj_ar, sombre, sombre, sombre, false)
		_triangle(st, qi_av, qj_ar, qj_av, sombre, sombre, sombre, false)
		# 🌲 Flancs extérieurs du porche
		_triangle(st, pi_av, pj_av, pj_ar, clair, clair, clair, false)
		_triangle(st, pi_av, pj_ar, pi_ar, clair, clair, clair, false)
	st.generate_normals()
	var cadre := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0.0, hauteur * 0.45, 0.02)
	var blanc := Color.WHITE
	for i in nb:
		var j := (i + 1) % nb
		_triangle(st2, centre, Vector3(interieur[i].x, interieur[i].y, 0.02), Vector3(interieur[j].x, interieur[j].y, 0.02), blanc, blanc, blanc, false)
	st2.generate_normals()
	return [cadre, st2.commit()]


## ✨ Lucioles : petits points lumineux qui dérivent lentement derrière le plan de jeu.
func _lucioles() -> GPUParticles3D:
	var particules := GPUParticles3D.new()
	particules.name = "Lucioles"
	particules.amount = 36
	particules.lifetime = 10.0
	particules.preprocess = 10.0
	particules.visibility_aabb = AABB(Vector3(-18.0, -2.0, -8.0), Vector3(36.0, 14.0, 10.0))
	particules.position = Vector3(0.0, 2.6, -2.6)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(13.0, 2.4, 2.2)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 180.0
	proc.initial_velocity_min = 0.15
	proc.initial_velocity_max = 0.45
	proc.gravity = Vector3.ZERO
	proc.scale_min = 0.6
	proc.scale_max = 1.2
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 0.8
	proc.turbulence_noise_scale = 1.6
	particules.process_material = proc
	var point := QuadMesh.new()
	point.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e4ff6a")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	point.material = m
	particules.draw_pass_1 = point
	return particules


## 🏝️ Fleur bleue : une tige, cinq pétales et un cœur jaune.
func _fleur(pos: Vector3, numero: int) -> Node3D:
	var fleur := Node3D.new()
	fleur.name = "Fleur_%d" % numero
	fleur.position = pos
	fleur.rotation.y = rng.randf_range(0.0, TAU)
	var tige := MeshInstance3D.new()
	tige.name = "Tige"
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.035
	cylindre.bottom_radius = 0.05
	cylindre.height = 0.55
	cylindre.radial_segments = 6
	cylindre.rings = 1
	tige.mesh = cylindre
	tige.position.y = 0.275
	tige.material_override = _materiau_uni(Color("4f9a37"))
	fleur.add_child(tige)
	var bleu := _materiau_uni(Color("3f7fff"))
	for k in 5:
		var petale := MeshInstance3D.new()
		petale.name = "Petale_%d" % (k + 1)
		var sphere := SphereMesh.new()
		sphere.radius = 0.11
		sphere.height = 0.14
		sphere.radial_segments = 8
		sphere.rings = 4
		petale.mesh = sphere
		petale.material_override = bleu
		var angle := TAU * k / 5.0
		petale.position = Vector3(cos(angle) * 0.13, 0.57, sin(angle) * 0.13)
		fleur.add_child(petale)
	var coeur := MeshInstance3D.new()
	coeur.name = "Coeur"
	var boule := SphereMesh.new()
	boule.radius = 0.07
	boule.height = 0.1
	boule.radial_segments = 8
	boule.rings = 4
	coeur.mesh = boule
	coeur.material_override = _materiau_uni(Color("f2c14e"))
	coeur.position.y = 0.6
	fleur.add_child(coeur)
	return fleur


## 🏝️ Arbre : tronc en cylindre, feuillage en trois boules irrégulières à facettes.
func _arbre(pos: Vector3, hauteur: float, numero: int) -> Node3D:
	var arbre := Node3D.new()
	arbre.name = "Arbre_%d" % numero
	arbre.position = pos
	var tronc := MeshInstance3D.new()
	tronc.name = "Tronc"
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.22
	cylindre.bottom_radius = 0.36
	cylindre.height = hauteur
	cylindre.radial_segments = 8
	cylindre.rings = 1
	tronc.mesh = cylindre
	tronc.position = Vector3(0.0, hauteur * 0.5, 0.0)
	tronc.material_override = _materiau_uni(theme["tronc"])
	arbre.add_child(tronc)

	var feuillage: Color = theme["feuillage"]
	var sombre: Color = theme["feuillage_sombre"]
	var positions := [Vector3(0.0, hauteur + 0.9, 0.0), Vector3(-0.9, hauteur + 0.2, 0.3), Vector3(0.9, hauteur + 0.3, -0.3)]
	for k in positions.size():
		var anneaux := [
			{"y": 0.9, "rx": 0.8, "rz": 0.8, "couleur": feuillage, "bruit": 0.12, "lisse": false},
			{"y": 0.1, "rx": 1.3, "rz": 1.3, "couleur": feuillage, "bruit": 0.12, "lisse": false},
			{"y": -0.7, "rx": 0.9, "rz": 0.9, "couleur": sombre, "bruit": 0.12, "lisse": false},
		]
		var mesh := _corps_de_revolution(anneaux, 9, false, Vector3(0.0, 1.5, 0.0), Vector3(0.0, -1.2, 0.0))
		var boule := _ajouter_mesh(arbre, "Feuillage_%d" % (k + 1), mesh, positions[k])
		boule.scale = Vector3.ONE * rng.randf_range(1.0, 1.35)
		boule.rotation.y = rng.randf_range(0.0, TAU)
	return arbre


## 🏝️ Buisson : une boule aplatie à facettes posée au sol.
func _buisson(pos: Vector3, rayon: float, numero: int) -> MeshInstance3D:
	var couleur: Color = theme["buisson"]
	var anneaux := [
		{"y": 0.75, "rx": 0.6, "rz": 0.6, "couleur": couleur, "bruit": 0.15, "lisse": false},
		{"y": 0.35, "rx": 1.1, "rz": 1.0, "couleur": couleur, "bruit": 0.15, "lisse": false},
		{"y": 0.0, "rx": 0.9, "rz": 0.8, "couleur": couleur.darkened(0.3), "bruit": 0.1, "lisse": false},
	]
	var mesh := _corps_de_revolution(anneaux, 10, false, Vector3(0.0, 1.05, 0.0), Vector3(0.0, -0.1, 0.0))
	var mi := MeshInstance3D.new()
	mi.name = "Buisson_%d" % numero
	mi.mesh = mesh
	mi.material_override = materiau
	mi.position = pos
	mi.scale = Vector3.ONE * rayon
	return mi


## 🏝️ Feuilles qui tombent lentement en tourbillonnant, derrière le plan de jeu.
func _feuilles() -> GPUParticles3D:
	var particules := GPUParticles3D.new()
	particules.name = "Feuilles"
	particules.amount = 40
	particules.lifetime = 9.0
	particules.preprocess = 9.0
	particules.visibility_aabb = AABB(Vector3(-24.0, -16.0, -14.0), Vector3(48.0, 30.0, 20.0))
	particules.position = Vector3(0.0, 11.0, -3.5)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(16.0, 1.0, 4.0)
	proc.direction = Vector3(0.4, -1.0, 0.0)
	proc.spread = 35.0
	proc.initial_velocity_min = 0.5
	proc.initial_velocity_max = 1.3
	proc.gravity = Vector3(0.0, -0.45, 0.0)
	proc.angle_min = 0.0
	proc.angle_max = 360.0
	proc.angular_velocity_min = -140.0
	proc.angular_velocity_max = 140.0
	proc.scale_min = 0.7
	proc.scale_max = 1.3
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 1.2
	proc.turbulence_noise_scale = 2.5
	particules.process_material = proc
	var feuille := QuadMesh.new()
	feuille.size = Vector2(0.22, 0.15)
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["feuillage"]
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	feuille.material = m
	particules.draw_pass_1 = feuille
	return particules


# 💎 --- Île de cristal --------------------------------------------------------------------

## 💎 Maillage d'un cristal à six pans, haut de 1 et de rayon 1 (on l'étire ensuite) :
## « plante » a sa base en y = 0 et une pointe en haut, « double » a une pointe à chaque bout
## et son milieu en y = 0 (pour ceux qui lévitent). Les sommets vont du clair (pointe) au
## sombre (base) : le matériau y multiplie sa teinte.
func _maillage_cristal(double: bool) -> ArrayMesh:
	var cle := "double" if double else "plante"
	if maillages_cristal.has(cle):
		return maillages_cristal[cle]
	var clair := Color(1.0, 1.0, 1.0)
	var moyen := Color(0.8, 0.8, 0.8)
	var sombre := Color(0.42, 0.42, 0.42)
	var anneaux: Array
	var mesh: ArrayMesh
	if double:
		anneaux = [
			{"y": 0.24, "rx": 1.0, "rz": 1.0, "couleur": clair, "bruit": 0.06, "lisse": false},
			{"y": -0.2, "rx": 0.92, "rz": 0.92, "couleur": moyen, "bruit": 0.06, "lisse": false},
		]
		mesh = _corps_de_revolution(anneaux, 6, false, Vector3(0.1, 0.5, 0.05), Vector3(-0.08, -0.5, 0.0))
	else:
		anneaux = [
			{"y": 0.7, "rx": 1.0, "rz": 1.0, "couleur": clair, "bruit": 0.06, "lisse": false},
			{"y": 0.0, "rx": 0.78, "rz": 0.78, "couleur": sombre, "bruit": 0.04, "lisse": false},
		]
		mesh = _corps_de_revolution(anneaux, 6, false, Vector3(0.12, 1.0, 0.06), Vector3(0.0, -0.05, 0.0))
	maillages_cristal[cle] = mesh
	return mesh


## 💎 Matériau d'un cristal (shaders/cristal.gdshader) : teinte 0 = violet, 1 = turquoise ;
## lueur = force de la lumière propre ; flottement = amplitude du va-et-vient vertical.
func _materiau_cristal(teinte: int, lueur: float, flottement: float = 0.0) -> ShaderMaterial:
	var cle := "%d_%.2f_%.2f" % [teinte, lueur, flottement]
	if materiaux_cristal.has(cle):
		return materiaux_cristal[cle]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cristal.gdshader")
	m.set_shader_parameter("teinte", theme["cristal_turquoise"] if teinte == 1 else theme["cristal_violet"])
	m.set_shader_parameter("lueur", lueur)
	m.set_shader_parameter("flottement", flottement)
	materiaux_cristal[cle] = m
	return m


## 💎 Un cristal : hauteur et rayon en unités, base (ou milieu, si double) en pos.
func _cristal(parent: Node, nom: String, pos: Vector3, hauteur: float, rayon: float, teinte: int, lueur: float, double: bool = false, flottement: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = _maillage_cristal(double)
	mi.material_override = _materiau_cristal(teinte, lueur, flottement)
	mi.position = pos
	mi.scale = Vector3(rayon, hauteur, rayon)
	parent.add_child(mi)
	return mi


## 💎 Grappe posée sur le plateau : un grand cristal presque droit, des plus petits qui
## s'écartent autour de son pied (l'un d'eux de l'autre teinte), sur un petit socle de roche.
func _grappe_cristaux(pos: Vector3, hauteur: float, teinte: int, numero: int) -> Node3D:
	var grappe := Node3D.new()
	grappe.name = "Cristaux_%d" % numero
	grappe.position = pos
	grappe.rotation.y = rng.randf_range(0.0, TAU)
	var socle := _boule(grappe, "Socle", hauteur * 0.3, Vector3(0.0, 0.0, 0.0), _materiau_uni(theme["roche"]))
	socle.scale = Vector3(1.0, 0.35, 1.0)
	var grand := _cristal(grappe, "Grand", Vector3.ZERO, hauteur, hauteur * 0.17, teinte, 0.32)
	grand.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.0, TAU), rng.randf_range(-0.12, 0.12))
	var combien := 4 if hauteur > 2.5 else 3
	for k in combien:
		var angle := TAU * float(k) / float(combien) + rng.randf_range(-0.4, 0.4)
		var h := hauteur * rng.randf_range(0.32, 0.62)
		var penche := rng.randf_range(0.35, 0.7)
		var petit := _cristal(grappe, "Petit_%d" % (k + 1), Vector3(cos(angle), 0.0, sin(angle)) * hauteur * 0.14, h, h * 0.2, (1 - teinte) if k == 1 else teinte, 0.32)
		# 💎 Penché vers l'extérieur de la grappe
		petit.quaternion = Quaternion(Vector3.UP, Vector3(cos(angle) * sin(penche), cos(penche), sin(angle) * sin(penche)).normalized())
	# 💎 La grappe éclaire le sol autour d'elle de sa couleur (petite lumière sans ombre)
	var lumiere := OmniLight3D.new()
	lumiere.name = "Lumiere"
	lumiere.light_color = theme["cristal_turquoise"] if teinte == 1 else theme["cristal_violet"]
	lumiere.light_energy = 1.4
	lumiere.omni_range = hauteur * 1.3 + 1.5
	lumiere.omni_attenuation = 1.4
	lumiere.position = Vector3(0.0, hauteur * 0.3, 0.0)
	grappe.add_child(lumiere)
	return grappe


## 💎 Cristaux qui percent la paroi de l'île : plantés sur un des anneaux du corps, ils
## pointent vers le bas et un peu vers l'extérieur, avec un éclat à côté de chacun.
func _cristaux_flancs() -> Node3D:
	var groupe := Node3D.new()
	groupe.name = "Cristaux_Flancs"
	var paroi := [[-1.7, 11.1, 4.6], [-3.6, 9.5, 3.95], [-5.6, 7.0, 2.95]] # y, rx, rz à mi-hauteur de chaque bande
	var f: float = theme["elargissement"]
	var numero := 1
	for c in theme["cristaux_flancs"]:
		var angle: float = c[0]
		var p: Array = paroi[int(c[1])]
		var dehors := Vector3(cos(angle), 0.0, sin(angle))
		var pied := Vector3(dehors.x * p[1] * f * 0.9, p[0], dehors.z * p[2] * 0.9)
		var sens := (dehors * 0.6 + Vector3(0.0, -1.0, 0.0)).normalized()
		var h: float = c[2]
		var cristal := _cristal(groupe, "Cristal_%d" % numero, pied, h, h * 0.2, int(c[3]), 0.32)
		cristal.quaternion = Quaternion(Vector3.UP, sens)
		var cote := Vector3(-dehors.z, 0.0, dehors.x)
		var eclat := _cristal(groupe, "Eclat_%d" % numero, pied + cote * h * 0.22 + Vector3(0.0, 0.1, 0.0), h * 0.5, h * 0.12, int(c[3]), 0.32)
		eclat.quaternion = Quaternion(Vector3.UP, (sens + cote * 0.6 + Vector3(0.0, 0.25, 0.0)).normalized())
		numero += 1
	return groupe


## 💎 Cristaux qui lévitent autour de l'île (à la place des rochers) : à deux pointes,
## penchés, ils montent et descendent lentement chacun à son rythme.
func _cristaux_flottants() -> Node3D:
	var groupe := Node3D.new()
	groupe.name = "Cristaux_Flottants"
	var numero := 1
	for c in theme["cristaux_flottants"]:
		var h: float = c[3]
		var cristal := _cristal(groupe, "Cristal_%d" % numero, Vector3(c[0], c[1], c[2]), h, h * 0.2, int(c[4]), 0.32, true, 0.3)
		cristal.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.45, 0.45))
		numero += 1
	return groupe


## 💎 L'immense cristal du fond : loin derrière l'île, un cristal à deux pointes haut comme
## une tour, penché, qui lévite avec deux compagnons et une couronne d'éclats autour de lui.
func _cristal_geant(config: Dictionary) -> Node3D:
	var geant := Node3D.new()
	geant.name = "Cristal_Geant"
	geant.position = Vector3(config["x"], config["y"], config["z"])
	var h: float = config["hauteur"]
	var coeur := _cristal(geant, "Coeur", Vector3.ZERO, h, h * 0.15, 1, 0.18, true, 0.6)
	coeur.rotation = Vector3(0.05, 0.5, 0.14)
	var gauche := _cristal(geant, "Compagnon_1", Vector3(-h * 0.24, -h * 0.2, -1.0), h * 0.42, h * 0.07, 0, 0.18, true, 0.6)
	gauche.rotation = Vector3(0.0, 1.1, 0.3)
	var droite := _cristal(geant, "Compagnon_2", Vector3(h * 0.22, h * 0.08, -2.0), h * 0.3, h * 0.055, 0, 0.18, true, 0.6)
	droite.rotation = Vector3(0.1, 0.2, -0.42)
	# 💎 Couronne d'éclats sur une ellipse penchée autour du cœur
	for k in 9:
		var angle := TAU * float(k) / 9.0 + rng.randf_range(-0.15, 0.15)
		var pos := Vector3(cos(angle) * h * 0.4, sin(angle) * h * 0.1 + cos(angle) * h * 0.1, sin(angle) * h * 0.16)
		var t := rng.randf_range(0.05, 0.1) * h
		var eclat := _cristal(geant, "Eclat_%d" % (k + 1), pos, t, t * 0.26, k % 2, 0.18, true, 0.6)
		eclat.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, TAU), rng.randf_range(-0.6, 0.6))
	return geant


## 💎 Poussière de cristal : points turquoise et dorés qui montent lentement derrière le
## plan de jeu, comme des étincelles sans chaleur.
func _poussiere_cristal() -> GPUParticles3D:
	var particules := GPUParticles3D.new()
	particules.name = "Poussiere_Cristal"
	particules.amount = 44
	particules.lifetime = 11.0
	particules.preprocess = 11.0
	particules.visibility_aabb = AABB(Vector3(-20.0, -6.0, -9.0), Vector3(40.0, 22.0, 12.0))
	particules.position = Vector3(0.0, 2.5, -3.0)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(14.0, 3.0, 2.4)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 35.0
	proc.initial_velocity_min = 0.2
	proc.initial_velocity_max = 0.5
	proc.gravity = Vector3.ZERO
	proc.scale_min = 0.5
	proc.scale_max = 1.3
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 0.5
	proc.turbulence_noise_scale = 1.8
	# 💎 Chaque grain prend une teinte entre le turquoise et l'or pâle
	var degrade := Gradient.new()
	degrade.set_color(0, Color("3fe8d8"))
	degrade.set_color(1, Color("ffd76a"))
	var rampe := GradientTexture1D.new()
	rampe.gradient = degrade
	proc.color_initial_ramp = rampe
	particules.process_material = proc
	var point := QuadMesh.new()
	point.size = Vector2(0.17, 0.17)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	point.material = m
	particules.draw_pass_1 = point
	return particules


# 🏛️ --- Ruines célestes ------------------------------------------------------------------

## 🏛️ L'îlot qui contient x = 0 (le premier s'il n'y en a pas) : c'est lui le « sol » du combat
func _ilot_central() -> int:
	var ilots: Array = theme["ilots"]
	for i in ilots.size():
		if float(ilots[i][0]) <= 0.0 and float(ilots[i][1]) >= 0.0:
			return i
	return 0


## 🏛️ Coupe d'un îlot à z = 0 (unités, y vers le haut) : la dalle, puis la roche qui se
## resserre jusqu'à la pointe. Mêmes proportions que le maillage (voir _construire_ilots).
func _profil_ilot(ilot: Array) -> PackedVector2Array:
	var x0 := float(ilot[0])
	var x1 := float(ilot[1])
	var cx := (x0 + x1) * 0.5
	var rx := (x1 - x0) * 0.5
	var pts := PackedVector2Array([Vector2(x0, 0.0), Vector2(x1, 0.0), Vector2(x1, -0.35)])
	var flanc := [[0.88, -1.3], [0.6, -2.9], [0.3, -4.2]]
	for q in flanc:
		pts.append(Vector2(cx + rx * q[0], q[1]))
	pts.append(Vector2(cx, -5.3))
	for i in range(flanc.size() - 1, -1, -1):
		pts.append(Vector2(cx - rx * flanc[i][0], flanc[i][1]))
	pts.append(Vector2(x0, -0.35))
	return pts


## 🏛️ Les vides entre les îlots, [x_min, x_max] en unités, de gauche à droite : le combat y
## évite de faire tomber les objets et les bots les franchissent en sautant
func trous_2d() -> Array:
	var ilots: Array = (theme["ilots"] as Array).duplicate()
	ilots.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var trous := []
	for i in range(ilots.size() - 1):
		trous.append([float(ilots[i][1]), float(ilots[i + 1][0])])
	return trous


## 🏛️ Un matériau uni par couleur, partagé (les ruines ont des centaines de pierres)
func _materiau_ruines(couleur: Color) -> StandardMaterial3D:
	var cle := couleur.to_html()
	if not materiaux_ruines.has(cle):
		materiaux_ruines[cle] = _materiau_uni(couleur)
	return materiaux_ruines[cle]


## 🏛️ Un bloc de pierre (boîte) au matériau partagé
func _pierre(parent: Node, nom: String, taille: Vector3, pos: Vector3, couleur: Color) -> MeshInstance3D:
	var mi := _boite(parent, nom, taille, pos, couleur)
	mi.material_override = _materiau_ruines(couleur)
	return mi


## 🏛️ Les îlots : pour chacun un bloc de roche claire qui se resserre vers le bas, coiffé
## d'un sol de marbre (socle sombre, dalles claires un peu inégales, corniche devant).
## Le dessus des dalles est à y = 0, de x_min à x_max : c'est là qu'on marche.
func _construire_ilots() -> void:
	var numero := 1
	var marbre: Color = theme["marbre"]
	var ombre: Color = theme["marbre_ombre"]
	for ilot in theme["ilots"]:
		var x0 := float(ilot[0])
		var x1 := float(ilot[1])
		var largeur := x1 - x0
		var rx := largeur * 0.5
		var anneaux := [
			{"y": -0.35, "rx": rx * 0.96, "rz": 2.3, "couleur": theme["terre"], "bruit": 0.03, "lisse": false},
			{"y": -1.3, "rx": rx * 0.88, "rz": 2.1, "couleur": theme["terre"], "bruit": 0.08, "lisse": false},
			{"y": -2.9, "rx": rx * 0.6, "rz": 1.5, "couleur": theme["terre_sombre"], "bruit": 0.12, "lisse": false},
			{"y": -4.2, "rx": rx * 0.3, "rz": 0.8, "couleur": theme["roche"], "bruit": 0.18, "lisse": false},
		]
		var mesh := _corps_de_revolution(anneaux, 18, true, Vector3.ZERO, Vector3(0.0, -5.3, 0.0))
		var corps := _ajouter_mesh(self, "Ilot_%d" % numero, mesh, Vector3((x0 + x1) * 0.5, 0.0, -0.7))
		# 🏛️ Le sol de marbre déborde un peu de la roche : socle, dalles, corniche
		_pierre(corps, "Socle", Vector3(largeur, 0.27, 4.8), Vector3(0.0, -0.215, -0.1), ombre)
		_pierre(corps, "Corniche", Vector3(largeur + 0.16, 0.12, 0.2), Vector3(0.0, -0.2, 2.34), marbre)
		var colonnes := maxi(2, roundi(largeur / 1.9))
		var pas := largeur / float(colonnes)
		for c in colonnes:
			for r in 2:
				var teinte := marbre.lerp(ombre, rng.randf_range(0.0, 0.22))
				_pierre(corps, "Dalle_%d_%d" % [c + 1, r + 1], Vector3(pas - 0.05, 0.08, 2.35), Vector3(-rx + pas * (float(c) + 0.5), -0.04, -1.3 + 2.4 * float(r)), teinte)
		numero += 1


## 🏛️ Colonne cannelée (8 pans) en tambours empilés sur une base carrée : entière avec son
## chapiteau, ou brisée (le dernier tambour penche, cassé de biais).
func _colonne(parent: Node, nom: String, pos: Vector3, hauteur: float, rayon: float, brisee: bool) -> Node3D:
	var colonne := Node3D.new()
	colonne.name = nom
	colonne.position = pos
	colonne.rotation.y = rng.randf_range(0.0, 0.7)
	parent.add_child(colonne)
	var marbre: Color = theme["marbre"]
	var ombre: Color = theme["marbre_ombre"]
	_pierre(colonne, "Base", Vector3(rayon * 2.7, 0.24, rayon * 2.7), Vector3(0.0, 0.12, 0.0), ombre)
	var y := 0.24
	var tambours := maxi(1, roundi((hauteur - 0.24) / 1.05))
	var h := (hauteur - 0.24) / float(tambours)
	for t in tambours:
		var dernier := t == tambours - 1
		var r := rayon * (1.0 - 0.03 * float(t)) * (0.96 if t % 2 == 1 else 1.0)
		var m := _materiau_ruines(marbre.lerp(ombre, 0.25 if t % 2 == 1 else 0.0))
		var tambour := _cylindre(colonne, "Tambour_%d" % (t + 1), r, h - 0.03, Vector3(0.0, y + h * 0.5, 0.0), m)
		if brisee and dernier:
			# 🏛️ Cassée : le haut part de biais
			tambour.rotation = Vector3(0.16, 0.0, -0.2)
			tambour.position += Vector3(0.05, -0.04, 0.0)
		y += h
	if not brisee:
		var evase := _cylindre(colonne, "Echine", rayon * 1.3, 0.22, Vector3(0.0, y + 0.11, 0.0), _materiau_ruines(marbre))
		(evase.mesh as CylinderMesh).bottom_radius = rayon * 0.95
		_pierre(colonne, "Abaque", Vector3(rayon * 2.9, 0.2, rayon * 2.9), Vector3(0.0, y + 0.32, 0.0), marbre)
	return colonne


## 🌿 Lierre : une traînée de touffes vertes qui descend depuis un point en serpentant
## (direction = vers où elle s'écarte en descendant, pour suivre un fût ou pendre dans le vide).
func _lierre(parent: Node, nom: String, depart: Vector3, longueur: float, ecart: Vector3 = Vector3.ZERO) -> Node3D:
	var lierre := Node3D.new()
	lierre.name = nom
	lierre.position = depart
	parent.add_child(lierre)
	var clair := _materiau_ruines(theme["lierre"])
	var sombre := _materiau_ruines(theme["lierre_sombre"])
	var n := maxi(3, roundi(longueur / 0.17))
	for i in n:
		var f := float(i) / float(n - 1)
		var r := lerpf(0.25, 0.13, f) * rng.randf_range(0.85, 1.2)
		var pos := Vector3(sin(f * 5.0 + depart.x) * 0.14, -f * longueur, 0.0) + ecart * f + Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.05, 0.05))
		var touffe := _boule(lierre, "Feuille_%d" % (i + 1), r, pos, sombre if i % 3 == 1 else clair)
		touffe.scale = Vector3(1.0, 0.75, 0.7)
		if i % 2 == 0 and i < n - 1:
			# 🌿 Une feuille de côté une fois sur deux : la traînée fait plus touffue
			var cote := _boule(lierre, "Feuille_Cote_%d" % (i + 1), r * 0.7, pos + Vector3((0.2 if i % 4 == 0 else -0.2) * (1.0 - f * 0.5), 0.05, 0.03), sombre if i % 3 != 1 else clair)
			cote.scale = Vector3(1.0, 0.7, 0.7)
	return lierre


## 🏛️ Le temple en ruines : au milieu la grande colonne brisée qui porte la plateforme haute,
## à gauche une colonne entière et une colonne brisée avec un tambour tombé, à droite une
## arche (deux colonnes et leur linteau), des pans de mur, du lierre partout, et très loin
## derrière le fronton d'un grand temple sur sa propre île.
func _ruines() -> Node3D:
	var ruines := Node3D.new()
	ruines.name = "Ruines"
	var marbre: Color = theme["marbre"]
	var ombre: Color = theme["marbre_ombre"]
	# 🏛️ Milieu : la grande colonne, de la dalle jusque sous la plateforme haute (y = 5,5)
	var tour := Node3D.new()
	tour.name = "Tour"
	tour.position = Vector3(0.0, 0.0, -0.45)
	ruines.add_child(tour)
	_pierre(tour, "Marche_1", Vector3(2.9, 0.22, 2.3), Vector3(0.0, 0.11, 0.0), ombre)
	_pierre(tour, "Marche_2", Vector3(2.3, 0.22, 1.9), Vector3(0.0, 0.33, 0.0), marbre)
	var y := 0.44
	for t in 4:
		var h := 1.04
		var r := 0.82 - 0.025 * float(t)
		var fut := _cylindre(tour, "Tambour_%d" % (t + 1), r * (0.97 if t % 2 == 1 else 1.0), h - 0.04, Vector3(0.0, y + h * 0.5, 0.0), _materiau_ruines(marbre.lerp(ombre, 0.25 if t % 2 == 1 else 0.0)))
		(fut.mesh as CylinderMesh).radial_segments = 10
		y += h
	var echine := _cylindre(tour, "Echine", 1.25, 0.46, Vector3(0.0, y + 0.23, 0.0), _materiau_ruines(marbre))
	(echine.mesh as CylinderMesh).bottom_radius = 0.74
	(echine.mesh as CylinderMesh).radial_segments = 10
	# 🏛️ Sur la plateforme, au fond : ce qui reste du tambour suivant, cassé
	var reste := _cylindre(tour, "Reste", 0.6, 0.7, Vector3(-0.9, 5.82, -0.45), _materiau_ruines(ombre))
	reste.rotation = Vector3(0.0, 0.0, 0.12)
	_pierre(tour, "Gravat", Vector3(0.5, 0.3, 0.4), Vector3(1.3, 5.65, -0.6), marbre).rotation.y = 0.5
	_lierre(tour, "Lierre_1", Vector3(0.55, 5.0, 0.62), 3.4, Vector3(-0.9, 0.0, 0.1))
	_lierre(tour, "Lierre_2", Vector3(-1.5, 5.2, 0.9), 1.3)
	# 🏛️ Pans de mur bas au fond de l'îlot du milieu
	_pierre(ruines, "Mur_1", Vector3(1.7, 0.8, 0.5), Vector3(-3.3, 0.4, -2.6), ombre)
	_pierre(ruines, "Mur_2", Vector3(0.8, 0.5, 0.5), Vector3(-3.6, 1.05, -2.6), marbre)
	_pierre(ruines, "Mur_3", Vector3(1.3, 1.2, 0.5), Vector3(3.3, 0.6, -2.7), ombre)
	_pierre(ruines, "Mur_4", Vector3(0.7, 0.4, 0.5), Vector3(3.1, 1.4, -2.7), marbre)
	_lierre(ruines, "Lierre_Mur", Vector3(3.7, 1.25, -2.4), 1.1)
	# 🏛️ Gauche : colonne entière, colonne brisée, tambour tombé
	_colonne(ruines, "Colonne_1", Vector3(-12.4, 0.0, -2.4), 4.4, 0.42, false)
	_colonne(ruines, "Colonne_2", Vector3(-9.0, 0.0, -2.6), 1.9, 0.42, true)
	var tombe := _cylindre(ruines, "Tambour_Tombe", 0.4, 1.0, Vector3(-10.7, 0.4, -2.0), _materiau_ruines(marbre))
	tombe.rotation = Vector3(0.0, 0.5, PI * 0.5)
	_lierre(ruines, "Lierre_Colonne_1", Vector3(-12.2, 4.3, -1.98), 2.6, Vector3(0.3, 0.0, 0.0))
	_lierre(ruines, "Lierre_Colonne_2", Vector3(-9.1, 1.9, -2.2), 1.2)
	# 🏛️ Droite : l'arche, deux colonnes et un linteau dont un bout manque
	_colonne(ruines, "Colonne_3", Vector3(8.9, 0.0, -2.5), 3.6, 0.4, false)
	_colonne(ruines, "Colonne_4", Vector3(11.9, 0.0, -2.5), 3.6, 0.4, false)
	_pierre(ruines, "Linteau", Vector3(4.1, 0.5, 1.0), Vector3(10.4, 4.27, -2.5), marbre)
	_pierre(ruines, "Frise", Vector3(2.4, 0.4, 0.9), Vector3(9.6, 4.72, -2.5), ombre)
	_pierre(ruines, "Bloc_Tombe", Vector3(0.9, 0.5, 0.7), Vector3(12.9, 0.25, -1.4), ombre).rotation.y = 0.4
	_lierre(ruines, "Lierre_Arche_1", Vector3(11.3, 4.5, -1.95), 2.0)
	_lierre(ruines, "Lierre_Arche_2", Vector3(10.2, 4.05, -1.95), 1.1)
	# 🌿 Lierre qui pend dans le vide au bord des îlots (devant, sous le niveau du sol)
	var pendants := [[-13.0, 1.6], [-8.3, 2.2], [-4.0, 1.4], [1.8, 2.4], [4.2, 1.2], [8.2, 1.9], [12.6, 1.5]]
	var numero := 1
	for p in pendants:
		_lierre(ruines, "Lierre_Pendant_%d" % numero, Vector3(p[0], -0.12, 1.72), p[1])
		numero += 1
	# 🌿 Quelques touffes d'herbe entre les dalles du fond
	numero = 1
	for t in [[-11.3, -2.7], [-8.1, -1.9], [-1.9, -2.8], [2.2, -2.9], [9.9, -2.9], [13.0, -2.3]]:
		for b in 3:
			var brin := _cone(ruines, "Herbe_%d_%d" % [numero, b + 1], 0.07, rng.randf_range(0.3, 0.5), Vector3(t[0] + (b - 1) * 0.12, 0.2, t[1]), _materiau_ruines(theme["lierre"]))
			brin.rotation.z = (b - 1) * -0.25
		numero += 1
	ruines.add_child(_temple_lointain())
	return ruines


## 🏛️ Très loin derrière, sur sa propre île : la façade d'un grand temple, six colonnes,
## un entablement qui ne couvre plus que les quatre premières et la moitié d'un fronton.
func _temple_lointain() -> Node3D:
	var temple := Node3D.new()
	temple.name = "Temple_Lointain"
	temple.position = Vector3(-42.0, 15.0, -100.0)
	temple.rotation.y = 0.3
	var marbre: Color = theme["marbre"]
	var ombre: Color = theme["marbre_ombre"]
	var anneaux := [
		{"y": 0.0, "rx": 17.0, "rz": 8.0, "couleur": ombre, "bruit": 0.0, "lisse": false},
		{"y": -1.0, "rx": 17.5, "rz": 8.3, "couleur": theme["terre"], "bruit": 0.03, "lisse": false},
		{"y": -5.0, "rx": 13.0, "rz": 6.0, "couleur": theme["terre"], "bruit": 0.1, "lisse": false},
		{"y": -11.0, "rx": 6.0, "rz": 3.0, "couleur": theme["terre_sombre"], "bruit": 0.15, "lisse": false},
	]
	_ajouter_mesh(temple, "Ile", _corps_de_revolution(anneaux, 16, true, Vector3.ZERO, Vector3(0.0, -15.0, 0.0)), Vector3.ZERO)
	_pierre(temple, "Marche_1", Vector3(27.0, 0.7, 9.0), Vector3(0.0, 0.35, 0.0), ombre)
	_pierre(temple, "Marche_2", Vector3(25.0, 0.7, 7.6), Vector3(0.0, 1.05, 0.0), marbre)
	for c in 6:
		var x := -10.5 + 4.2 * float(c)
		var h := 10.0 if c < 4 else (6.5 if c == 4 else 3.0)
		var fut := _cylindre(temple, "Colonne_%d" % (c + 1), 0.95, h, Vector3(x, 1.4 + h * 0.5, 1.5), _materiau_ruines(marbre))
		if c < 4:
			_pierre(temple, "Chapiteau_%d" % (c + 1), Vector3(2.6, 0.5, 2.6), Vector3(x, 11.65, 1.5), marbre)
		else:
			fut.rotation.z = -0.05 # 🏛️ les colonnes cassées penchent un peu
	_pierre(temple, "Entablement", Vector3(15.6, 1.4, 3.0), Vector3(-4.2, 12.6, 1.5), ombre)
	var fronton := MeshInstance3D.new()
	fronton.name = "Fronton"
	var prisme := PrismMesh.new()
	prisme.size = Vector3(15.6, 3.2, 3.0)
	prisme.left_to_right = 0.85 # 🏛️ la pointe est du côté qui s'est effondré : il n'en reste que la moitié
	fronton.mesh = prisme
	fronton.material_override = _materiau_ruines(marbre)
	fronton.position = Vector3(-4.2, 14.9, 1.5)
	temple.add_child(fronton)
	return temple


## ☁️ Mer de nuages : un tapis de gros nuages ronds sous les îlots, jusqu'à l'horizon, posé
## sur une nappe claire qui bouche les trous. On se bat au-dessus des nuages.
func _mer_nuages() -> Node3D:
	var mer := Node3D.new()
	mer.name = "Mer_Nuages"
	var blanc := StandardMaterial3D.new()
	blanc.albedo_color = theme["nuage"]
	blanc.roughness = 1.0
	var nappe := MeshInstance3D.new()
	nappe.name = "Nappe"
	var plan := PlaneMesh.new()
	plan.size = Vector2(520.0, 320.0)
	nappe.mesh = plan
	nappe.material_override = blanc
	nappe.position = Vector3(0.0, -13.5, -110.0)
	nappe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mer.add_child(nappe)
	for i in 90:
		var loin := rng.randf() # 0 = tout près, 1 = à l'horizon
		var r := rng.randf_range(2.6, 5.5) * (1.0 + loin * 1.8)
		var pos := Vector3(rng.randf_range(-55.0, 55.0) * (1.0 + loin * 1.8), -13.2 + rng.randf_range(-0.6, 1.4), 12.0 - loin * 150.0)
		var nuage := _boule(mer, "Nuage_%d" % (i + 1), r, pos, blanc)
		(nuage.mesh as SphereMesh).radial_segments = 14
		(nuage.mesh as SphereMesh).rings = 7
		nuage.scale = Vector3(rng.randf_range(1.0, 1.5), 0.5, 1.0)
		nuage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mer


# 🌴 --- Jungle tropicale -----------------------------------------------------------------

## 🌴 Ligne du sol du relief (unités, y vers le haut), pour la collision 2D et les départs
func relief_2d() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in theme["relief"]:
		pts.append(Vector2(p[0], p[1]))
	return pts


## 🌴 Hauteur du sol à l'abscisse x : 0 hors du relief, sinon sur la ligne du relief
func _hauteur_relief(x: float) -> float:
	var relief: Array = theme["relief"]
	for i in range(relief.size() - 1):
		var a: Array = relief[i]
		var b: Array = relief[i + 1]
		if x >= float(a[0]) and x <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (x - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])))
	return 0.0


## 🌴 Demi-profondeur du plateau de l'île à l'abscisse x (l'ellipse du dessus)
func _demi_profondeur(x: float) -> float:
	var f: float = theme["elargissement"]
	return 5.0 * sqrt(maxf(0.0, 1.0 - pow(x / (12.0 * f), 2.0)))


## 🌴 La butte posée sur l'île : elle suit la ligne du relief d'un bord à l'autre de l'île
## (herbe dessus, bande d'herbe sombre puis terre sur les flancs avant et arrière) ; un
## tronçon marqué « escalier » est fait de marches de pierre, la pente passant au milieu.
func _construire_relief() -> void:
	var relief: Array = theme["relief"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var herbe: Color = theme["herbe"]
	var sombre: Color = theme["herbe_sombre"]
	var terre: Color = theme["terre"]
	var groupe := Node3D.new()
	groupe.name = "Relief"
	add_child(groupe)
	var numero_marche := 1
	for i in range(relief.size() - 1):
		var a: Array = relief[i]
		var b: Array = relief[i + 1]
		var x0 := float(a[0])
		var x1 := float(b[0])
		if a.size() > 2 and bool(a[2]):
			# 🌴 Escalier : des blocs de pierre de plus en plus bas, d'un bord à l'autre de l'île
			var marches := maxi(3, roundi(absf(float(a[1]) - float(b[1])) / 0.4))
			var largeur := (x1 - x0) / float(marches)
			for m in marches:
				var x := x0 + largeur * (float(m) + 0.5)
				var h := _hauteur_relief(x)
				var demi := minf(_demi_profondeur(x - largeur * 0.5), _demi_profondeur(x + largeur * 0.5)) * 0.95
				_pierre(groupe, "Marche_%d" % numero_marche, Vector3(largeur, h, demi * 2.0), Vector3(x, h * 0.5, 0.0), theme["marche"] if m % 2 == 0 else theme["marche_sombre"])
				numero_marche += 1
			continue
		var tranches := maxi(1, roundi((x1 - x0) / 0.6))
		for t in tranches:
			var xa := lerpf(x0, x1, float(t) / float(tranches))
			var xb := lerpf(x0, x1, float(t + 1) / float(tranches))
			var ha := _hauteur_relief(xa)
			var hb := _hauteur_relief(xb)
			var za := _demi_profondeur(xa) * 0.96
			var zb := _demi_profondeur(xb) * 0.96
			# 🌴 Dessus, en quatre bandes d'avant en arrière (chaque facette a sa nuance)
			for bande in 4:
				var f0 := -1.0 + 0.5 * float(bande)
				var f1 := f0 + 0.5
				_triangle(st, Vector3(xa, ha, za * f0), Vector3(xb, hb, zb * f0), Vector3(xb, hb, zb * f1), herbe, herbe, herbe, false)
				_triangle(st, Vector3(xa, ha, za * f0), Vector3(xb, hb, zb * f1), Vector3(xa, ha, za * f1), herbe, herbe, herbe, false)
			# 🌴 Flancs avant et arrière : herbe sombre en haut, terre dessous
			for cote in [-1.0, 1.0]:
				var ma := maxf(0.0, ha - 0.4)
				var mb := maxf(0.0, hb - 0.4)
				_triangle(st, Vector3(xa, ha, za * cote), Vector3(xb, hb, zb * cote), Vector3(xb, mb, zb * cote), sombre, sombre, sombre, false)
				_triangle(st, Vector3(xa, ha, za * cote), Vector3(xb, mb, zb * cote), Vector3(xa, ma, za * cote), sombre, sombre, sombre, false)
				var fond: Color = theme["terre_sombre"]
				_triangle(st, Vector3(xa, ma, za * cote), Vector3(xb, mb, zb * cote), Vector3(xb, -0.05, zb * cote), terre, terre, fond, false)
				_triangle(st, Vector3(xa, ma, za * cote), Vector3(xb, -0.05, zb * cote), Vector3(xa, -0.05, za * cote), terre, fond, fond, false)
	st.generate_normals()
	var butte := _ajouter_mesh(groupe, "Butte", st.commit(), Vector3.ZERO)
	# 🌴 Les deux faces se voient (dessus et flancs sont émis sans souci du sens des triangles)
	var m := _materiau_vertex()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	butte.material_override = m
	# 🌴 Le flanc avant n'est pas nu : lianes qui pendent de l'herbe, rochers pris dans la terre
	var x_debut := float(relief[0][0])
	var x_fin := float(relief[relief.size() - 1][0])
	var numero := 1
	var x := x_debut + 1.6
	while x < x_fin - 0.5:
		var h := _hauteur_relief(x)
		var z := _demi_profondeur(x) * 0.96
		if h > 0.9 and absf(h - _hauteur_relief(x + 0.3)) < 0.3:
			_lierre(groupe, "Liane_%d" % numero, Vector3(x, h - 0.1, z + 0.12), minf(h * 0.75, 1.9) * rng.randf_range(0.6, 1.0))
			if numero % 2 == 0:
				var rocher := _boule(groupe, "Rocher_%d" % numero, rng.randf_range(0.35, 0.55), Vector3(x + 0.7, h * rng.randf_range(0.25, 0.5), z), _materiau_ruines(theme["roche"]))
				rocher.scale = Vector3(1.3, 0.8, 0.5)
			numero += 1
		x += rng.randf_range(1.1, 1.7)


## 🌴 Feuille ou palme : une boule aplatie et allongée, qui part de depart dans la direction
## donnée (longueur, largeur en unités).
func _feuille(parent: Node, nom: String, depart: Vector3, direction: Vector3, longueur: float, largeur: float, couleur: Color) -> MeshInstance3D:
	var d := direction.normalized()
	var mi := _boule(parent, nom, 0.5, depart + d * longueur * 0.5, _materiau_ruines(couleur))
	mi.quaternion = Quaternion(Vector3.FORWARD, d) if absf(d.dot(Vector3.FORWARD)) < 0.999 else Quaternion.IDENTITY
	mi.scale = Vector3(largeur, 0.1, longueur)
	return mi


## 🌴 Palmier : tronc annelé qui se courbe (penche < 0 vers la gauche, > 0 vers la droite),
## couronne de palmes qui montent puis retombent, quelques noix de coco.
func _palmier(pos: Vector3, hauteur: float, penche: float, numero: int) -> Node3D:
	var palmier := Node3D.new()
	palmier.name = "Palmier_%d" % numero
	palmier.position = pos
	var segments := 6
	var precedent := Vector3.ZERO
	for i in segments:
		var t := float(i + 1) / float(segments)
		var point := Vector3(penche * hauteur * t * t, hauteur * t, 0.0)
		var rayon := lerpf(0.22, 0.13, t)
		var troncon := _cylindre(palmier, "Tronc_%d" % (i + 1), rayon, precedent.distance_to(point) + 0.04, (precedent + point) * 0.5, _materiau_ruines(Color("9b7c55") if i % 2 == 0 else Color("7f6344")))
		troncon.quaternion = Quaternion(Vector3.UP, (point - precedent).normalized())
		precedent = point
	var couronne := Node3D.new()
	couronne.name = "Couronne"
	couronne.position = precedent
	palmier.add_child(couronne)
	var palmes := 8
	for k in palmes:
		var angle := TAU * float(k) / float(palmes) + rng.randf_range(-0.2, 0.2)
		var dehors := Vector3(cos(angle), 0.0, sin(angle))
		var couleur: Color = theme["palme"] if k % 2 == 0 else theme["palme_sombre"]
		var l := hauteur * rng.randf_range(0.26, 0.32)
		var coude := dehors * l * 0.92 + Vector3(0.0, l * 0.38, 0.0)
		_feuille(couronne, "Palme_%d_a" % (k + 1), Vector3.ZERO, dehors + Vector3(0.0, 0.42, 0.0), l, 0.5, couleur)
		_feuille(couronne, "Palme_%d_b" % (k + 1), coude * 0.9, dehors + Vector3(0.0, -0.75, 0.0), l * 0.95, 0.42, couleur)
	for k in 3:
		_boule(couronne, "Noix_%d" % (k + 1), 0.17, Vector3(cos(k * 2.1) * 0.22, -0.2, sin(k * 2.1) * 0.22), _materiau_ruines(Color("5a3d24")))
	return palmier


## 🌴 Plante à grandes feuilles : une gerbe de feuilles larges qui s'écartent du pied, et
## parfois une fleur rouge au milieu.
func _plante(pos: Vector3, taille: float, numero: int) -> Node3D:
	var plante := Node3D.new()
	plante.name = "Plante_%d" % numero
	plante.position = pos
	var feuilles := 7
	for k in feuilles:
		var angle := TAU * float(k) / float(feuilles) + rng.randf_range(-0.25, 0.25)
		var monte := rng.randf_range(0.5, 1.1)
		var couleur: Color = theme["palme"] if k % 3 != 0 else theme["palme_sombre"]
		_feuille(plante, "Feuille_%d" % (k + 1), Vector3(0.0, 0.05, 0.0), Vector3(cos(angle), monte, sin(angle)), taille * rng.randf_range(0.8, 1.1), taille * 0.4, couleur)
	if numero % 2 == 1:
		_cylindre(plante, "Tige", 0.04, taille * 0.9, Vector3(0.0, taille * 0.45, 0.0), _materiau_ruines(theme["palme_sombre"]))
		var fleur := _boule(plante, "Fleur", taille * 0.16, Vector3(0.0, taille * 0.95, 0.0), _materiau_ruines(theme["fleur"]))
		fleur.scale = Vector3(1.0, 0.8, 1.0)
	return plante


## 🌴 Le grand arbre : tronc épais aux racines évasées, une grosse branche sous chaque
## plateforme (ce sont elles qui portent les planchers), une couronne de feuillage tout en
## haut, au-dessus du jeu, et des lianes qui pendent.
func _arbre_jungle(config: Dictionary) -> Node3D:
	var arbre := Node3D.new()
	arbre.name = "Arbre_Jungle"
	var pied := Vector3(config["x"], _hauteur_relief(config["x"]), config["z"])
	arbre.position = pied
	var hauteur: float = config["hauteur"]
	var ecorce: Color = theme["tronc"]
	var anneaux := [
		{"y": hauteur, "rx": 0.6, "rz": 0.6, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": hauteur * 0.6, "rx": 0.8, "rz": 0.8, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": 2.2, "rx": 0.98, "rz": 0.98, "couleur": ecorce, "bruit": 0.05, "lisse": false},
		{"y": 0.7, "rx": 1.3, "rz": 1.3, "couleur": ecorce.darkened(0.12), "bruit": 0.07, "lisse": false},
		{"y": -0.1, "rx": 2.0, "rz": 2.0, "couleur": ecorce.darkened(0.25), "bruit": 0.14, "lisse": false},
	]
	_ajouter_mesh(arbre, "Tronc", _corps_de_revolution(anneaux, 12, true, Vector3.ZERO, Vector3(0.0, -0.6, 0.0)), Vector3.ZERO)
	# 🌴 Une branche par plateforme : elle part du tronc un peu plus bas et arrive sous le plancher
	var numero := 1
	for p in plateformes:
		var bout := Vector3(float(p[0]), float(p[1]) - 0.3, -0.45) - pied
		var depart := Vector3(0.0, bout.y - 1.3 - absf(bout.x) * 0.12, 0.0)
		arbre.add_child(_tube("Branche_%d" % numero, depart, bout, 0.5, 0.26, ecorce))
		# 🌴 Le bout de la branche continue un peu au-delà, avec une touffe de feuilles
		var au_dela := bout + Vector3(signf(bout.x) * (float(p[2]) * 0.5 + 0.5), 0.5, -0.3)
		arbre.add_child(_tube("Rameau_%d" % numero, bout, au_dela, 0.24, 0.1, ecorce))
		_boule_feuillage(arbre, "Touffe_%d" % numero, au_dela + Vector3(0.0, 0.2, -0.4), 0.75, theme["feuillage"], theme["feuillage_sombre"])
		numero += 1
	# 🌴 Couronne : grosses boules de feuillage, au-dessus de la plus haute plateforme
	var boules := [
		[Vector3(0.0, hauteur + 1.6, 0.0), 3.0], [Vector3(-3.2, hauteur + 0.5, 0.5), 2.4], [Vector3(3.2, hauteur + 0.7, -0.4), 2.5],
		[Vector3(-1.6, hauteur + 3.0, -1.0), 2.0], [Vector3(1.9, hauteur + 2.8, 0.8), 2.0], [Vector3(-5.2, hauteur + 0.1, -0.6), 1.6], [Vector3(5.3, hauteur + 0.2, 0.2), 1.6],
	]
	numero = 1
	for b in boules:
		_boule_feuillage(arbre, "Feuillage_%d" % numero, b[0], b[1], theme["feuillage"], theme["feuillage_sombre"])
		numero += 1
	# 🌴 Lianes : de fins filins verts qui pendent de la couronne, derrière le jeu
	numero = 1
	for l in [[-4.3, 3.2], [-2.3, 2.0], [2.6, 2.6], [4.6, 3.6], [0.8, 1.6]]:
		var liane := _cylindre(arbre, "Liane_%d" % numero, 0.045, l[1], Vector3(l[0], hauteur - 0.6 - l[1] * 0.5, -0.5), _materiau_ruines(theme["palme_sombre"]))
		liane.rotation.z = rng.randf_range(-0.05, 0.05)
		_feuille(arbre, "Liane_Feuille_%d" % numero, liane.position + Vector3(0.0, -l[1] * 0.5, 0.0), Vector3(0.3, -1.0, 0.2), 0.5, 0.3, theme["palme"])
		numero += 1
	return arbre


## 🌊 Ruban d'eau qui suit une ligne de points (largeur donnée à chaque point), avec les UV
## du courant : x en travers, y de 0 (amont) à 1 (aval). L'axe « en travers » est z.
func _ruban_eau(nom: String, points: Array, largeurs: Array, materiau_eau: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := 0.0
	var cumul := [0.0]
	for i in range(1, points.size()):
		total += (points[i] as Vector3).distance_to(points[i - 1])
		cumul.append(total)
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var la: float = largeurs[i] * 0.5
		var lb: float = largeurs[i + 1] * 0.5
		var va: float = cumul[i] / total
		var vb: float = cumul[i + 1] / total
		var coins := [[a + Vector3(0.0, 0.0, -la), Vector2(0.0, va)], [a + Vector3(0.0, 0.0, la), Vector2(1.0, va)], [b + Vector3(0.0, 0.0, lb), Vector2(1.0, vb)], [b + Vector3(0.0, 0.0, -lb), Vector2(0.0, vb)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(coins[k][1])
			st.add_vertex(coins[k][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = st.commit()
	mi.material_override = materiau_eau
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 🌊 Le ruisseau et la cascade : une mare au fond du plateau haut, un ruisseau qui descend
## la pente en se rapprochant du milieu, traverse le bord gauche de l'île et tombe dans le
## vide en s'effaçant ; écume qui tombe avec elle. (La zone où elle pousse vers le bas est
## donnée par la clé « courant » du terrain, voir scripts/combat/combat.gd.)
func _cascade() -> Node3D:
	var cascade := Node3D.new()
	cascade.name = "Cascade"
	var shader: Shader = load("res://shaders/cascade.gdshader")
	var eau := ShaderMaterial.new()
	eau.shader = shader
	eau.set_shader_parameter("eau", theme["eau_vive"])
	eau.set_shader_parameter("vitesse", 0.9)
	eau.set_shader_parameter("longueur", 9.0)
	var chute := ShaderMaterial.new()
	chute.shader = shader
	chute.set_shader_parameter("eau", (theme["eau_vive"] as Color).lightened(0.18))
	chute.set_shader_parameter("vitesse", 3.2)
	chute.set_shader_parameter("longueur", 7.0)
	chute.set_shader_parameter("fondu", 0.45)
	chute.set_shader_parameter("opacite", 0.9)
	var f: float = theme["elargissement"]
	var bord := -12.0 * f
	# 🌊 La mare, au fond de la partie haute
	var haut := 0.0
	var x_haut := 0.0
	for p in theme["relief"]:
		if float(p[1]) > haut:
			haut = float(p[1])
			x_haut = float(p[0])
	var mare := _cylindre(cascade, "Mare", 1.25, 0.06, Vector3(x_haut + 1.6, haut + 0.02, -2.7), eau)
	mare.scale = Vector3(1.3, 1.0, 0.8)
	mare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var angle := 0.6 + float(k) * 1.15
		_boule(cascade, "Galet_%d" % (k + 1), rng.randf_range(0.2, 0.34), Vector3(x_haut + 1.6 + cos(angle) * 1.75, haut + 0.08, -2.7 + sin(angle) * 1.1), _materiau_ruines(theme["marche_sombre"])).scale = Vector3(1.0, 0.6, 1.0)
	# 🌊 Le ruisseau : de la mare au bord de l'île, posé juste au-dessus du sol
	var trace := [[x_haut + 1.2, -2.7, 1.0], [x_haut, -2.5, 1.0], [lerpf(x_haut, bord, 0.35), -2.0, 1.1], [lerpf(x_haut, bord, 0.62), -1.2, 1.2], [bord + 1.6, -0.5, 1.5], [bord + 0.5, -0.2, 1.7], [bord - 0.35, -0.2, 1.8]]
	var points := []
	var largeurs := []
	for t in trace:
		points.append(Vector3(t[0], _hauteur_relief(t[0]) + 0.05, t[1]))
		largeurs.append(t[2])
	cascade.add_child(_ruban_eau("Ruisseau", points, largeurs, eau))
	# 🌊 La chute : elle part du bord, s'arrondit et tombe droit, de plus en plus large
	var points_chute := []
	var largeurs_chute := []
	for i in 9:
		var t := float(i) / 8.0
		points_chute.append(Vector3(bord - 0.35 - 1.5 * (1.0 - pow(1.0 - t, 2.0)), 0.05 - 20.0 * t * t - 0.4 * t, -0.2))
		largeurs_chute.append(lerpf(1.9, 3.2, t))
	cascade.add_child(_ruban_eau("Chute", points_chute, largeurs_chute, chute))
	# 🌊 Un second voile un peu en avant donne de l'épaisseur à la chute
	var voile := _ruban_eau("Voile", points_chute, largeurs_chute, chute)
	voile.position = Vector3(-0.28, -0.3, 0.15)
	voile.scale = Vector3(1.0, 1.0, 0.8)
	cascade.add_child(voile)
	# 🌊 Écume : des gouttes blanches qui tombent avec la chute
	var gouttes := GPUParticles3D.new()
	gouttes.name = "Ecume"
	gouttes.amount = 60
	gouttes.lifetime = 2.2
	gouttes.preprocess = 2.2
	gouttes.visibility_aabb = AABB(Vector3(-4.0, -26.0, -3.0), Vector3(8.0, 28.0, 6.0))
	gouttes.position = Vector3(bord - 0.6, 0.1, -0.2)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.3, 0.1, 0.9)
	proc.direction = Vector3(-1.0, 0.3, 0.0)
	proc.spread = 25.0
	proc.initial_velocity_min = 0.8
	proc.initial_velocity_max = 1.8
	proc.gravity = Vector3(0.0, -7.0, 0.0)
	proc.scale_min = 0.6
	proc.scale_max = 1.4
	gouttes.process_material = proc
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.24, 0.24)
	var blanc := StandardMaterial3D.new()
	blanc.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blanc.cull_mode = BaseMaterial3D.CULL_DISABLED
	blanc.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	goutte.material = blanc
	gouttes.draw_pass_1 = goutte
	cascade.add_child(gouttes)
	return cascade


## 🏝️ Construit un maillage par anneaux empilés, comme sur un tour de potier.
## - anneaux : dictionnaires {y, rx, rz, couleur, bruit, lisse}, du haut vers le bas
## - plateau_haut : true = dessus plat (éventail de triangles), false = pointe en haut à pointe_haut
## - pointe_bas : position de la pointe du dessous
## Godot attend les triangles dans le sens horaire vus de l'extérieur.
func _corps_de_revolution(anneaux: Array, segments: int, plateau_haut: bool, pointe_haut: Vector3, pointe_bas: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emettre_corps(st, anneaux, segments, true, pointe_haut if not plateau_haut else Vector3.INF, pointe_bas)
	st.generate_normals()
	return st.commit()


## 🏝️ Un anneau de points autour de l'axe vertical, avec une irrégularité optionnelle.
func _anneau(segments: int, rx: float, rz: float, y: float, bruit: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var facteur := 1.0 + rng.randf_range(-bruit, bruit)
		var decalage_y := rng.randf_range(-bruit, bruit) * rz
		pts.append(Vector3(cos(angle) * rx * facteur, y + decalage_y, sin(angle) * rz * facteur))
	return pts


## 🏝️ Émet les triangles d'un corps par anneaux dans un SurfaceTool déjà commencé, et
## renvoie les positions des anneaux. Le dessus est un plateau plat si pointe_haut vaut
## Vector3.INF, une pointe sinon, et rien du tout si avec_dessus est false.
func _emettre_corps(st: SurfaceTool, anneaux: Array, segments: int, avec_dessus: bool, pointe_haut: Vector3, pointe_bas: Vector3) -> Array[PackedVector3Array]:
	var positions: Array[PackedVector3Array] = []
	for a in anneaux:
		positions.append(_anneau(segments, a["rx"], a["rz"], a["y"], a["bruit"]))

	# 🏝️ Dessus : plateau plat ou pointe
	if avec_dessus:
		var haut: PackedVector3Array = positions[0]
		var couleur_haut: Color = anneaux[0]["couleur"]
		var sommet := pointe_haut
		if pointe_haut == Vector3.INF:
			sommet = Vector3(0.0, anneaux[0]["y"], 0.0)
		for i in segments:
			var j := (i + 1) % segments
			_triangle(st, sommet, haut[i], haut[j], couleur_haut, couleur_haut, couleur_haut, false)

	# 🏝️ Bandes entre anneaux successifs
	for k in range(anneaux.size() - 1):
		var a_pts: PackedVector3Array = positions[k]
		var b_pts: PackedVector3Array = positions[k + 1]
		var ca: Color = anneaux[k]["couleur"]
		var cb: Color = anneaux[k + 1]["couleur"]
		var lisse: bool = anneaux[k]["lisse"]
		for i in segments:
			var j := (i + 1) % segments
			_triangle(st, a_pts[i], b_pts[i], b_pts[j], ca, cb, cb, lisse)
			_triangle(st, a_pts[i], b_pts[j], a_pts[j], ca, cb, ca, lisse)

	# 🏝️ Pointe du dessous
	var bas: PackedVector3Array = positions[positions.size() - 1]
	var couleur_bas: Color = anneaux[anneaux.size() - 1]["couleur"]
	var lisse_bas: bool = anneaux[anneaux.size() - 1]["lisse"]
	for i in segments:
		var j := (i + 1) % segments
		_triangle(st, bas[i], pointe_bas, bas[j], couleur_bas, couleur_bas, couleur_bas, lisse_bas)
	return positions


func _triangle(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color, lisse: bool) -> void:
	st.set_smooth_group(0 if lisse else -1)
	# 🌄 Chaque facette a sa nuance (± 6 %), tirée de sa position : fini l'aplat uniforme
	var nuance := _nuance((p0 + p1 + p2) / 3.0)
	st.set_color(c0 * nuance)
	st.add_vertex(p0)
	st.set_color(c1 * nuance)
	st.add_vertex(p1)
	st.set_color(c2 * nuance)
	st.add_vertex(p2)


func _nuance(p: Vector3) -> Color:
	var h := fposmod(sin(p.x * 12.9898 + p.y * 78.233 + p.z * 37.719) * 43758.5453, 1.0)
	var f := 0.94 + 0.12 * h
	return Color(f, f, f, 1.0)


func _ajouter_mesh(parent: Node, nom: String, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = mesh
	mi.material_override = materiau
	mi.position = pos
	parent.add_child(mi)
	return mi


func _materiau_vertex() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	return m


func _materiau_uni(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = 1.0
	return m
