class_name DetailsIle
extends RefCounted
## 🌿 Petits détails d'une île volante : herbes, fleurs, cailloux, rochers, souches, champignons,
## fougères, panneaux, clôtures, lanternes, os, glaçons, lianes... demandés par la clé
## « details » du thème (voir outils/creation/generer_arene.gd). Un thème sans cette clé
## n'appelle jamais ce script : son terrain ne change pas.
##
## 🌿 Coût : tout ce qui est opaque est fusionné dans UN seul maillage (« Decor », couleurs
## aux sommets, matériau partagé de l'île) et tout ce qui luit dans un second (« Lueurs »).
## S'y ajoutent au plus quelques OmniLight sans ombre et un petit nuage de particules.
##
## 🌿 Lisibilité du combat : rien de haut devant le plan de jeu (z = 0). Les objets vont au
## fond du plateau (z < -1,2) ; seuls des brins, fleurs et cailloux très bas vont devant.
## Ce script a son propre tirage au sort : il ne décale pas celui de l'île.

const SHADER_LUEUR := preload("res://shaders/lueur_details.gdshader")

var theme: Dictionary
var config: Dictionary
var rng := RandomNumberGenerator.new()
var st: SurfaceTool ## 🌿 tout l'opaque
var st_lueur: SurfaceTool ## 🕯️ tout ce qui luit
var lueur_vide := true
var racine: Node3D
var lumieres := 0


## 🌿 Construit le nœud « Details » et l'accroche à l'île
func construire(ile: Node3D, theme_ile: Dictionary, materiau: Material) -> Node3D:
	theme = theme_ile
	config = theme["details"]
	rng.seed = int(config.get("graine", 7))
	racine = Node3D.new()
	racine.name = "Details"
	ile.add_child(racine)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_lueur = SurfaceTool.new()
	st_lueur.begin(Mesh.PRIMITIVE_TRIANGLES)

	_semis()
	for r in config.get("rochers", []):
		_rocher(Vector3(r[0], 0.0, r[1]), r[2], config.get("rocher_couleur", theme["roche"]), config.get("rocher_coiffe"))
	for b in config.get("buissons", []):
		_buisson(Vector3(b[0], 0.0, b[1]), b[2])
	for f in config.get("fougeres", []):
		_fougere(Vector3(f[0], 0.0, f[1]), f[2])
	for a in config.get("arbres", []):
		_arbre(Vector3(a[0], 0.0, a[1]), a[2])
	for s in config.get("souches", []):
		_souche(Vector3(s[0], 0.0, s[1]), s[2], s[3])
	for t in config.get("troncs", []):
		_tronc_couche(Vector3(t[0], 0.0, t[1]), t[2], t[3], t[4])
	for c in config.get("champignons", []):
		_champignons(Vector3(c[0], 0.0, c[1]), c[2])
	for p in config.get("panneaux", []):
		_panneau(Vector3(p[0], 0.0, p[1]), p[2])
	for c in config.get("clotures", []):
		_cloture(c[0], c[1], c[2])
	for l in config.get("lanternes", []):
		_lanterne(Vector3(l[0], 0.0, l[1]), l[2], l.size() < 4 or bool(l[3]))
	for o in config.get("os", []):
		_os(Vector3(o[0], 0.0, o[1]), o[2], o[3])
	for a in config.get("arbres_morts", []):
		_arbre_mort(Vector3(a[0], 0.0, a[1]), a[2])
	for p in config.get("pots", []):
		_pot(Vector3(p[0], 0.0, p[1]), p[2])
	for b in config.get("bonhommes", []):
		_bonhomme(Vector3(b[0], 0.0, b[1]), b[2])
	for r in config.get("roseaux", []):
		_roseaux(Vector3(r[0], 0.0, r[1]), int(r[2]))
	for n in config.get("nenuphars", []):
		_nenuphar(Vector3(n[0], -0.285, n[1]), n[2], bool(n[3]))
	if config.has("lianes"):
		_lianes(config["lianes"])
	if config.has("glacons"):
		_glacons(int(config["glacons"]))

	st.generate_normals()
	var decor := MeshInstance3D.new()
	decor.name = "Decor"
	decor.mesh = st.commit()
	decor.material_override = materiau
	racine.add_child(decor)
	if not lueur_vide:
		st_lueur.generate_normals()
		var lueurs := MeshInstance3D.new()
		lueurs.name = "Lueurs"
		lueurs.mesh = st_lueur.commit()
		var m := ShaderMaterial.new()
		m.shader = SHADER_LUEUR
		m.set_shader_parameter("energie", float(config.get("lueur_energie", 2.2)))
		m.set_shader_parameter("battement", float(config.get("lueur_battement", 0.0)))
		lueurs.material_override = m
		lueurs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(lueurs)
	if config.has("particules"):
		racine.add_child(_particules(config["particules"]))
	return racine


# 🌿 --- Semis : herbes, fleurs, cailloux ---------------------------------------------------

## 🌿 Un point au hasard sur le plateau, hors du lac et de la glace. Plus souvent au fond
## que devant ; « devant » dit si le point est en avant du plan de jeu (détail à garder bas).
func _point_plateau(marge: float = 0.93) -> Vector3:
	var lac: Dictionary = theme["lac"]
	for essai in 40:
		var angle := rng.randf_range(0.0, TAU)
		var rayon := sqrt(rng.randf_range(0.04, 1.0)) * marge
		var p := Vector3(cos(angle) * 12.0 * rayon, 0.0, sin(angle) * 5.0 * rayon)
		if p.z > -1.0 and p.z < 1.6:
			continue # 🌿 la bande où l'on se bat reste nette
		if p.z >= 1.6 and rng.randf() < 0.45:
			continue
		if not lac.is_empty() and pow(p.x / (float(lac["rayon_x"]) + 0.5), 2.0) + pow(p.z / (float(lac["rayon_z"]) + 0.4), 2.0) < 1.0:
			continue
		var sur_glace := false
		for g in theme["glace"]:
			if p.x > float(g[0]) - 0.4 and p.x < float(g[1]) + 0.4:
				sur_glace = true
		if sur_glace:
			continue
		return p
	return Vector3(11.0, 0.0, -1.5)


func _semis() -> void:
	if config.has("herbes"):
		var h: Dictionary = config["herbes"]
		var couleurs: Array = h.get("couleurs", [theme["herbe"], theme["herbe_sombre"]])
		var hauteurs: Array = h.get("hauteur", [0.2, 0.42])
		for i in int(h.get("nombre", 40)):
			var p := _point_plateau()
			var haut := rng.randf_range(hauteurs[0], hauteurs[1]) * (0.7 if p.z > 0.0 else 1.0)
			_touffe(p, haut, couleurs)
	if config.has("fleurs"):
		var f: Dictionary = config["fleurs"]
		var couleurs: Array = f["couleurs"]
		for i in int(f.get("nombre", 16)):
			var p := _point_plateau()
			_fleur(p, rng.randf_range(0.16, 0.3), couleurs[rng.randi() % couleurs.size()], f.get("coeur", Color("f2c14e")), f.get("tige", theme["herbe_sombre"]), bool(f.get("lueur", false)))
	if config.has("cailloux"):
		var c: Dictionary = config["cailloux"]
		var couleur: Color = c.get("couleur", theme["roche"])
		for i in int(c.get("nombre", 12)):
			var p := _point_plateau()
			var r := rng.randf_range(0.07, 0.17)
			_blob(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(1.0, 0.6, 0.8)), p + Vector3(0.0, r * 0.25, 0.0)), r, couleur.lerp(theme["terre_sombre"], rng.randf_range(0.0, 0.35)), couleur.darkened(0.3), 5, 0.2)


## 🌿 Touffe : quelques brins pointus en éventail
func _touffe(pos: Vector3, hauteur: float, couleurs: Array) -> void:
	for b in rng.randi_range(3, 5):
		var c: Color = couleurs[rng.randi() % couleurs.size()]
		var h := hauteur * rng.randf_range(0.6, 1.0)
		var base := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.4, 0.4)))
		_tour(Transform3D(base, pos + Vector3(rng.randf_range(-0.12, 0.12), -0.02, rng.randf_range(-0.08, 0.08))), [[0.0, rng.randf_range(0.035, 0.06), c.darkened(0.15)]], 3, h, null, 0.0, 0.0, false, c.lightened(0.12))


## 🌼 Fleur basse : tige fine, corolle à cinq pans, cœur
func _fleur(pos: Vector3, hauteur: float, petales: Color, coeur: Color, tige: Color, lueur: bool) -> void:
	var penche := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)))
	var xf := Transform3D(penche, pos)
	_tour(xf, [[hauteur, 0.014, tige], [0.0, 0.02, tige]], 3)
	_tour(xf, [[hauteur + 0.04, 0.11, petales], [hauteur, 0.035, petales.darkened(0.2)]], 5, hauteur + 0.025, null, 0.0, 0.0, lueur, coeur)


# 🪨 --- Rochers, buissons, fougères, arbres ----------------------------------------------

## 🪨 Rocher à moitié enterré, avec quelques éclats autour ; « coiffe » = neige ou mousse dessus
func _rocher(pos: Vector3, rayon: float, couleur: Color, coiffe: Variant = null) -> void:
	var base := Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))).scaled(Vector3(1.0, rng.randf_range(0.7, 0.95), 0.85))
	var haut: Color = couleur if coiffe == null else (coiffe as Color)
	_blob(Transform3D(base, pos + Vector3(0.0, rayon * 0.3, 0.0)), rayon, couleur.lightened(0.06), couleur.darkened(0.28), 7, 0.16, haut)
	for k in rng.randi_range(1, 2):
		var r := rayon * rng.randf_range(0.28, 0.45)
		var cote := -1.0 if rng.randf() < 0.5 else 1.0
		_blob(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(1.0, 0.7, 0.9)), pos + Vector3(cote * rayon * rng.randf_range(1.0, 1.3), r * 0.3, rng.randf_range(0.1, 0.5) * rayon)), r, couleur, couleur.darkened(0.3), 5, 0.2, haut)


## 🌿 Buisson à deux ou trois bosses, avec des baies ou des fleurs si le thème en donne
func _buisson(pos: Vector3, rayon: float) -> void:
	var couleur: Color = config.get("buisson_couleur", theme["herbe_sombre"])
	var bosses := [[0.0, 0.0, 1.0], [-0.75, 0.15, 0.68], [0.7, 0.1, 0.6]]
	for k in bosses.size():
		var b: Array = bosses[k]
		var r: float = rayon * b[2]
		var centre := pos + Vector3(b[0] * rayon, r * 0.42, b[1] * rayon)
		_blob(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(1.0, 0.8, 0.9)), centre), r, couleur.lightened(0.08), couleur.darkened(0.3), 7, 0.14)
		if config.has("buisson_baies"):
			for n in 3:
				var a := rng.randf_range(0.3, PI - 0.3) # 🌿 côté caméra
				var e := rng.randf_range(0.2, 0.9)
				_blob(Transform3D(Basis.IDENTITY, centre + Vector3(cos(a) * r * 0.85 * cos(e), r * 0.75 * sin(e), sin(a) * r * 0.8 * cos(e))), 0.055 * maxf(rayon, 0.8), config["buisson_baies"], (config["buisson_baies"] as Color).darkened(0.25), 4, 0.0)


## 🌿 Feuille plate à deux faces (losange plié), de « depart » vers « depart + direction * longueur »
func _feuille(depart: Vector3, direction: Vector3, longueur: float, largeur: float, couleur: Color, retombe: float = 0.25) -> void:
	var d := direction.normalized()
	var cote := d.cross(Vector3.UP)
	if cote.length() < 0.01:
		cote = Vector3.RIGHT
	cote = cote.normalized() * largeur * 0.5
	var milieu := depart + d * longueur * 0.55 + Vector3(0.0, longueur * 0.12, 0.0)
	var bout := depart + d * longueur - Vector3(0.0, longueur * retombe, 0.0)
	var sombre := couleur.darkened(0.22)
	_tri2(depart, milieu - cote, milieu + cote, sombre, couleur, couleur)
	_tri2(milieu - cote, bout, milieu + cote, couleur, couleur.lightened(0.1), couleur)


## 🌿 Fougère : une couronne de feuilles arquées
func _fougere(pos: Vector3, taille: float) -> void:
	var couleur: Color = config.get("fougere_couleur", theme["herbe_sombre"])
	var n := rng.randi_range(6, 8)
	var depart := rng.randf_range(0.0, TAU)
	for k in n:
		var a := depart + TAU * float(k) / float(n) + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), rng.randf_range(0.55, 0.95), sin(a))
		_feuille(pos + Vector3(0.0, 0.02, 0.0), dir, taille * rng.randf_range(0.8, 1.1), taille * 0.3, couleur.lerp(couleur.lightened(0.15), rng.randf()), 0.3)


## 🌳 Arbre rond : tronc effilé et trois boules de feuillage à facettes
func _arbre(pos: Vector3, hauteur: float) -> void:
	var tronc: Color = config.get("tronc", Color("7a5636"))
	var feuillage: Color = config.get("feuillage", Color("4aa04f"))
	var sombre: Color = config.get("feuillage_sombre", feuillage.darkened(0.3))
	var sommet := pos + Vector3(rng.randf_range(-0.15, 0.15), hauteur, 0.0)
	_tube(pos + Vector3(0.0, -0.05, 0.0), sommet, 0.3, 0.17, tronc, 7, tronc.darkened(0.25))
	_tube(pos + Vector3(-0.2, -0.05, 0.1), pos + Vector3(-0.55, -0.02, 0.25), 0.14, 0.05, tronc.darkened(0.2), 4)
	_tube(pos + Vector3(0.2, -0.05, 0.0), pos + Vector3(0.6, -0.02, 0.2), 0.13, 0.05, tronc.darkened(0.2), 4)
	for b in [[0.0, 0.75, 0.0, 1.25], [-0.85, 0.15, 0.25, 0.95], [0.85, 0.2, -0.2, 1.0], [0.1, 0.05, 0.6, 0.8]]:
		var r: float = float(b[3]) * hauteur * 0.36 * rng.randf_range(0.92, 1.08)
		_blob(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)), sommet + Vector3(float(b[0]), float(b[1]), float(b[2])) * hauteur * 0.36), r, feuillage, sombre, 8, 0.13, feuillage.lightened(0.1))


# 🪵 --- Bois : souches, troncs couchés, panneaux, clôtures ----------------------------

## 🪵 Souche : fût court évasé au pied, coupe claire avec un cerne, parfois coiffée (neige, mousse)
func _souche(pos: Vector3, rayon: float, hauteur: float) -> void:
	var ecorce: Color = config.get("ecorce", Color("6b4a32"))
	var bois: Color = config.get("bois", Color("d9b98a"))
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)), pos)
	_tour(xf, [[hauteur, rayon * 0.92, ecorce], [hauteur * 0.3, rayon, ecorce], [-0.05, rayon * 1.35, ecorce.darkened(0.25)]], 8, null, null, 0.06)
	if config.has("coiffe"):
		_tour(xf, [[hauteur + rayon * 0.3, rayon * 0.6, config["coiffe"]], [hauteur - 0.02, rayon * 1.02, config["coiffe"]]], 8, hauteur + rayon * 0.42)
	else:
		_tour(xf, [[hauteur, rayon * 0.92, bois]], 8, hauteur)
		_tour(xf, [[hauteur + 0.004, rayon * 0.5, bois.darkened(0.14)]], 8, hauteur + 0.004)
		_tour(xf, [[hauteur + 0.008, rayon * 0.3, bois]], 8, hauteur + 0.008)
	for k in 3:
		var a := rng.randf_range(0.0, TAU)
		_tube(pos + Vector3(cos(a) * rayon * 0.7, hauteur * 0.25, sin(a) * rayon * 0.7), pos + Vector3(cos(a) * rayon * 1.9, -0.04, sin(a) * rayon * 1.9), rayon * 0.3, rayon * 0.1, ecorce.darkened(0.15), 4)


## 🪵 Tronc couché : un rondin posé au sol, coupes claires aux deux bouts
func _tronc_couche(pos: Vector3, rotation: float, longueur: float, rayon: float) -> void:
	var ecorce: Color = config.get("ecorce", Color("6b4a32"))
	var bois: Color = config.get("bois", Color("d9b98a"))
	var dir := Vector3(cos(rotation), 0.0, sin(rotation))
	var a := pos - dir * longueur * 0.5 + Vector3(0.0, rayon * 0.85, 0.0)
	var b := pos + dir * longueur * 0.5 + Vector3(0.0, rayon * 0.85, 0.0)
	_tube(a, b, rayon, rayon * 0.9, ecorce, 8, ecorce.darkened(0.2), bois)
	_tube(a, a - dir * 0.01, rayon * 0.96, rayon * 0.96, bois, 8, bois, bois)
	# 🪵 Un moignon de branche
	var m := a.lerp(b, 0.62)
	_tube(m, m + Vector3(dir.z * 0.1, rayon * 1.9, -dir.x * 0.1), rayon * 0.3, rayon * 0.2, ecorce, 5, ecorce, bois)
	if config.has("coiffe"):
		for k in 3:
			var p := a.lerp(b, 0.2 + 0.3 * k)
			_blob(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 0.45, 0.9)).rotated(Vector3.UP, -rotation), p + Vector3(0.0, rayon * 0.85, 0.0)), rayon * 0.75, config["coiffe"], config["coiffe"], 6, 0.1)


## 🪧 Panneau de bois : un poteau et deux planches en flèche
func _panneau(pos: Vector3, rotation: float) -> void:
	var bois: Color = config.get("planche", Color("a9794a"))
	var sombre: Color = bois.darkened(0.3)
	_tube(pos + Vector3(0.0, -0.05, 0.0), pos + Vector3(0.03, 1.35, 0.0), 0.07, 0.055, sombre, 5)
	var planches := [[1.02, rotation, 0.95, 1.0], [0.66, rotation + 0.18, 0.8, -1.0]]
	for p in planches:
		var base := Basis.from_euler(Vector3(0.0, 0.0, rng.randf_range(-0.07, 0.07))).rotated(Vector3.UP, -float(p[1]))
		var centre := pos + Vector3(0.0, float(p[0]), 0.075)
		var l: float = p[2]
		_boite(Transform3D(base, centre), Vector3(l, 0.24, 0.05), bois.lerp(sombre, rng.randf_range(0.0, 0.25)))
		# 🪧 La pointe de la flèche
		var sens: float = p[3]
		var bout := centre + base * Vector3(sens * l * 0.5, 0.0, 0.0)
		_tri2(bout + base * Vector3(0.0, 0.12, 0.0), bout + base * Vector3(sens * 0.16, 0.0, 0.0), bout + base * Vector3(0.0, -0.12, 0.0), bois, bois, bois)
	if config.has("coiffe"):
		_blob(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.6, 1.0)), pos + Vector3(0.03, 1.37, 0.0)), 0.1, config["coiffe"], config["coiffe"], 5, 0.0)


## 🪵 Clôture basse : piquets un peu de travers reliés par deux lisses
func _cloture(x0: float, x1: float, z: float) -> void:
	var bois: Color = config.get("planche", Color("a9794a"))
	var sombre: Color = bois.darkened(0.3)
	var n := maxi(2, roundi(absf(x1 - x0) / 1.05) + 1)
	var hauts: Array[Vector3] = []
	for k in n:
		var x := lerpf(x0, x1, float(k) / float(n - 1))
		var zz := z + rng.randf_range(-0.04, 0.04)
		var h := rng.randf_range(0.62, 0.74)
		var pied := Vector3(x, -0.05, zz)
		var tete := pied + Vector3(rng.randf_range(-0.05, 0.05), h, rng.randf_range(-0.03, 0.03))
		_tube(pied, tete, 0.065, 0.055, sombre, 5)
		hauts.append(tete)
		if config.has("coiffe"):
			_blob(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.6, 1.0)), tete + Vector3(0.0, 0.03, 0.0)), 0.09, config["coiffe"], config["coiffe"], 5, 0.0)
	for k in n - 1:
		if rng.randf() < 0.12:
			continue # 🪵 une lisse manque parfois
		for niveau in [0.82, 0.45]:
			var a: Vector3 = hauts[k] * Vector3(1.0, niveau, 1.0) + Vector3(0.0, rng.randf_range(-0.03, 0.03), 0.06)
			var b: Vector3 = hauts[k + 1] * Vector3(1.0, niveau, 1.0) + Vector3(0.0, rng.randf_range(-0.03, 0.03), 0.06)
			_tube(a - (b - a) * 0.08, b + (b - a) * 0.08, 0.04, 0.04, bois, 4)


# 🍄 --- Champignons, lanternes ------------------------------------------------------------

## 🍄 Petit groupe de champignons ; leur chapeau luit si le thème le demande
func _champignons(pos: Vector3, hauteur: float) -> void:
	var pied: Color = config.get("champignon_pied", Color("efe6d2"))
	var chapeau: Color = config.get("champignon_chapeau", Color("c9573f"))
	var lueur: bool = config.get("champignon_lueur", false)
	var places := [[0.0, 0.0, 1.0], [0.22, 0.1, 0.62], [-0.17, 0.14, 0.48]]
	for p in places:
		var h: float = hauteur * float(p[2])
		var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))), pos + Vector3(float(p[0]), 0.0, float(p[1])) * (hauteur / 0.35))
		_tour(xf, [[h * 0.75, h * 0.13, pied], [0.0, h * 0.2, pied.darkened(0.15)]], 5)
		_tour(xf, [[h * 0.98, h * 0.3, chapeau.lightened(0.12)], [h * 0.68, h * 0.6, chapeau]], 7, h * 1.08, h * 0.74, 0.0, 0.0, lueur, chapeau.lightened(0.2))


## 🏮 Lanterne : socle, fût, cage qui luit, toit à quatre pans ; pose une petite lumière sans
## ombre si le thème donne « lanterne_lumiere » (et que la lanterne ne dit pas non : [x, z, h, false])
func _lanterne(pos: Vector3, hauteur: float, eclaire: bool = true) -> void:
	var corps: Color = config.get("lanterne_corps", Color("8a8580"))
	var toit: Color = config.get("lanterne_toit", corps.darkened(0.15))
	var lueur: Color = config.get("lanterne_lueur", Color("ffc46b"))
	var l := hauteur * 0.3 # 🏮 côté de la cage
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(-0.2, 0.2), 0.0)), pos)
	_boite(xf.translated_local(Vector3(0.0, 0.05, 0.0)), Vector3(l * 1.5, 0.14, l * 1.5), corps.darkened(0.1))
	_boite(xf.translated_local(Vector3(0.0, hauteur * 0.3, 0.0)), Vector3(l * 0.5, hauteur * 0.5, l * 0.5), corps)
	_boite(xf.translated_local(Vector3(0.0, hauteur * 0.57, 0.0)), Vector3(l * 1.35, 0.07, l * 1.35), corps.lightened(0.05))
	var y_cage := hauteur * 0.6 + l * 0.42
	_boite(xf.translated_local(Vector3(0.0, y_cage, 0.0)), Vector3(l * 0.82, l * 0.8, l * 0.82), lueur, true)
	for coin in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_boite(xf.translated_local(Vector3(coin.x * l * 0.45, y_cage, coin.y * l * 0.45)), Vector3(l * 0.14, l * 0.84, l * 0.14), corps.darkened(0.2))
	var y_toit := hauteur * 0.6 + l * 0.84
	_tour(xf, [[y_toit + l * 0.16, l * 0.95, toit], [y_toit, l * 1.15, toit.darkened(0.12)]], 4, y_toit + l * 0.75, y_toit, 0.0, PI * 0.25, false, config.get("lanterne_coiffe", toit))
	_blob(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, y_toit + l * 0.8, 0.0)), l * 0.16, toit, toit, 5, 0.0)
	var lumiere: Dictionary = config.get("lanterne_lumiere", {})
	if eclaire and not lumiere.is_empty():
		lumieres += 1
		var omni := OmniLight3D.new()
		omni.name = "Lumiere_%d" % lumieres
		omni.position = pos + Vector3(0.0, y_cage, 0.35)
		omni.light_color = lueur
		omni.light_energy = float(lumiere.get("energie", 1.4))
		omni.omni_range = float(lumiere.get("portee", 6.0))
		omni.omni_attenuation = 1.4
		omni.shadow_enabled = false
		racine.add_child(omni)


# 🦴 --- Désert : os, arbres morts, pots -------------------------------------------------

## 🦴 Squelette blanchi : un crâne à cornes et une cage de côtes à demi ensablée
func _os(pos: Vector3, rotation: float, taille: float) -> void:
	var os: Color = config.get("os_couleur", Color("ece3cc"))
	var sombre: Color = os.darkened(0.25)
	var base := Basis.from_euler(Vector3(0.0, -rotation, 0.0))
	# 🦴 Côtes : des arceaux de plus en plus petits le long de l'échine
	for k in 4:
		var r := taille * (0.42 - 0.06 * k)
		var x := taille * (0.25 + 0.3 * k)
		var precedent := Vector3.ZERO
		for e in 6:
			var a := lerpf(-0.25, PI + 0.25, float(e) / 5.0)
			var p := pos + base * Vector3(x + sin(a) * 0.05, sin(a) * r * 1.1 - 0.03, cos(a) * r)
			if e > 0:
				_tube(precedent, p, taille * 0.035, taille * 0.035, os.lerp(sombre, 0.5 if e == 1 or e == 5 else 0.0), 4)
			precedent = p
	_tube(pos + base * Vector3(taille * 0.1, taille * 0.4, 0.0), pos + base * Vector3(taille * 1.3, taille * 0.24, 0.0), taille * 0.05, taille * 0.035, os, 4)
	# 🦴 Crâne : museau allongé, deux orbites sombres, deux cornes courbes
	var tete := pos + base * Vector3(-taille * 0.35, taille * 0.2, 0.15 * taille)
	_blob(Transform3D(base.scaled(Vector3(1.0, 0.75, 0.8)), tete), taille * 0.26, os, sombre, 6, 0.08)
	_blob(Transform3D(base.scaled(Vector3(1.5, 0.6, 0.6)), tete + base * Vector3(-taille * 0.3, -taille * 0.06, 0.0)), taille * 0.15, os, sombre, 5, 0.05)
	for cote in [-1.0, 1.0]:
		_blob(Transform3D(base, tete + base * Vector3(-taille * 0.12, taille * 0.04, cote * taille * 0.16)), taille * 0.06, Color("3a2e26"), Color("3a2e26"), 4, 0.0)
		var c0 := tete + base * Vector3(taille * 0.08, taille * 0.12, cote * taille * 0.15)
		var c1 := c0 + base * Vector3(taille * 0.1, taille * 0.16, cote * taille * 0.3)
		var c2 := c1 + base * Vector3(-taille * 0.06, taille * 0.26, cote * taille * 0.08)
		_tube(c0, c1, taille * 0.06, taille * 0.045, os, 4)
		_tube(c1, c2, taille * 0.045, taille * 0.012, os.lightened(0.05), 4)


## 🏜️ Arbre mort : tronc tordu et quelques branches nues
func _arbre_mort(pos: Vector3, hauteur: float) -> void:
	var bois: Color = config.get("bois_mort", Color("8a6a4c"))
	var p1 := pos + Vector3(0.15, hauteur * 0.45, 0.0)
	var p2 := p1 + Vector3(-0.2, hauteur * 0.35, 0.05)
	var p3 := p2 + Vector3(0.12, hauteur * 0.25, 0.0)
	_tube(pos + Vector3(0.0, -0.05, 0.0), p1, 0.2, 0.14, bois.darkened(0.15), 6)
	_tube(p1, p2, 0.14, 0.09, bois, 6)
	_tube(p2, p3, 0.09, 0.02, bois, 5)
	var branches := [[p1, Vector3(0.75, 0.55, 0.1), 0.08], [p2, Vector3(-0.7, 0.4, 0.15), 0.06], [p1.lerp(p2, 0.5), Vector3(-0.5, 0.5, -0.2), 0.05]]
	for b in branches:
		var d: Vector3 = (b[1] as Vector3) * hauteur * 0.36
		var coude: Vector3 = (b[0] as Vector3) + d * 0.6
		_tube(b[0], coude, b[2], float(b[2]) * 0.6, bois, 4)
		_tube(coude, coude + Vector3(d.x * 0.25, absf(d.x) * 0.6, d.z * 0.3), float(b[2]) * 0.6, 0.012, bois.lightened(0.05), 4)
		_tube(coude, coude + Vector3(d.x * 0.5, -0.02, d.z * 0.4), float(b[2]) * 0.45, 0.01, bois.lightened(0.05), 4)


## 🏺 Jarre de terre cuite, avec une bande plus claire
func _pot(pos: Vector3, rayon: float) -> void:
	var terre: Color = config.get("pot_couleur", Color("b5653a"))
	var h := rayon * 2.3
	var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.0, TAU), rng.randf_range(-0.05, 0.05))), pos)
	_tour(xf, [[h, rayon * 0.62, terre.lightened(0.1)], [h * 0.9, rayon * 0.5, terre], [h * 0.62, rayon, terre.lightened(0.2)], [h * 0.5, rayon * 1.02, terre], [h * 0.14, rayon * 0.78, terre.darkened(0.15)], [-0.03, rayon * 0.55, terre.darkened(0.3)]], 8, null, null)
	_tour(xf, [[h * 0.94, rayon * 0.5, Color("2b1c14")]], 8, h * 0.94)


# ❄️ --- Neige : bonhomme, glaçons -------------------------------------------------------

## ⛄ Bonhomme de neige tourné vers la caméra : trois boules, nez, yeux, écharpe, chapeau, bras
func _bonhomme(pos: Vector3, taille: float) -> void:
	var neige: Color = theme["herbe"]
	var ombre: Color = theme["herbe_sombre"]
	var y := 0.0
	var centres: Array[Vector3] = []
	for k in 3:
		var r: float = taille * float([0.42, 0.31, 0.22][k])
		y += r * (0.8 if k == 0 else 0.95)
		centres.append(pos + Vector3(0.0, y, 0.0))
		_blob(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)), centres[k]), r, neige, ombre, 8, 0.04, neige)
		y += r * 0.62
	var tete := centres[2]
	var r_tete := taille * 0.22
	_tube(tete + Vector3(0.0, 0.0, r_tete * 0.8), tete + Vector3(0.02, -0.01, r_tete * 2.1), r_tete * 0.2, 0.01, Color("d9813a"), 5)
	for cote in [-1.0, 1.0]:
		_blob(Transform3D(Basis.IDENTITY, tete + Vector3(cote * r_tete * 0.38, r_tete * 0.3, r_tete * 0.82)), r_tete * 0.13, Color("23242c"), Color("23242c"), 4, 0.0)
		var epaule := centres[1] + Vector3(cote * taille * 0.26, taille * 0.05, 0.0)
		var main := epaule + Vector3(cote * taille * 0.42, taille * 0.22, 0.05)
		_tube(epaule, main, 0.03, 0.02, Color("5a4030"), 4)
		_tube(main, main + Vector3(cote * 0.1, 0.12, 0.0), 0.018, 0.008, Color("5a4030"), 3)
	for k in 2:
		_blob(Transform3D(Basis.IDENTITY, centres[1] + Vector3(0.0, taille * (0.1 - 0.16 * k), taille * 0.3)), r_tete * 0.11, Color("23242c"), Color("23242c"), 4, 0.0)
	var echarpe: Color = config.get("echarpe", Color("b5423a"))
	var cou := tete + Vector3(0.0, -r_tete * 0.78, 0.0)
	_tour(Transform3D(Basis.IDENTITY, cou), [[0.07, r_tete * 0.95, echarpe], [-0.05, r_tete * 1.05, echarpe.darkened(0.15)]], 8, 0.07, -0.05)
	_boite(Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.15)), cou + Vector3(r_tete * 0.6, -0.16, r_tete * 0.85)), Vector3(0.1, 0.3, 0.04), echarpe.darkened(0.1))
	var chapeau := Color("2c2d36")
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -0.12)), tete + Vector3(0.02, r_tete * 0.72, 0.0))
	_tour(xf, [[0.03, r_tete * 1.05, chapeau], [0.0, r_tete * 1.05, chapeau]], 8, 0.03, 0.0)
	_tour(xf, [[r_tete * 1.1, r_tete * 0.62, chapeau], [0.03, r_tete * 0.66, chapeau.lightened(0.08)]], 8, r_tete * 1.1)


## ❄️ Glaçons qui pendent sous le rebord du plateau, face à la caméra, par petits groupes
func _glacons(nombre: int) -> void:
	var glace: Color = config.get("glacon_couleur", Color("bfdcf5"))
	for i in nombre:
		var angle := rng.randf_range(0.28, PI - 0.28)
		for k in rng.randi_range(2, 4):
			var a := angle + k * 0.016 + rng.randf_range(-0.004, 0.004)
			var p := Vector3(cos(a) * 12.45, -0.52, sin(a) * 5.38)
			var l := rng.randf_range(0.3, 0.95)
			var xf := Transform3D(Basis.from_euler(Vector3(PI + rng.randf_range(-0.05, 0.05), 0.0, rng.randf_range(-0.05, 0.05))), p)
			_tour(xf, [[0.0, rng.randf_range(0.05, 0.09), glace]], 4, l, null, 0.0, 0.0, false, glace.lightened(0.4))


# 🌿 --- Lianes du rebord, roseaux, nénuphars ---------------------------------------------

## 🌿 Lianes qui pendent du rebord, face à la caméra : un brin, des feuilles, parfois une fleur
func _lianes(l: Dictionary) -> void:
	var couleur: Color = l.get("couleur", theme["herbe_sombre"])
	var lac: Dictionary = theme["lac"]
	for i in int(l.get("nombre", 8)):
		var a := rng.randf_range(0.25, PI - 0.25)
		var haut := Vector3(cos(a) * 12.5, -0.5, sin(a) * 5.4)
		if not lac.is_empty() and absf(haut.x) < float(lac["rayon_x"]) + 1.2:
			continue # 🌿 la paroi est découpée devant le lac
		var longueur := rng.randf_range(0.7, 2.1)
		var bas := haut + Vector3(rng.randf_range(-0.12, 0.12), -longueur, 0.02)
		_tube(haut + Vector3(0.0, 0.05, 0.0), bas, 0.03, 0.012, couleur.darkened(0.2), 3)
		var n := int(longueur / 0.22)
		for k in n:
			var p := haut.lerp(bas, (float(k) + 0.5) / float(n))
			var cote := -1.0 if k % 2 == 0 else 1.0
			_feuille(p, Vector3(cote, -0.5, 0.35), rng.randf_range(0.16, 0.24), 0.13, couleur.lerp(couleur.lightened(0.2), rng.randf()), 0.2)
		if l.has("fleur") and rng.randf() < 0.6:
			_blob(Transform3D(Basis.IDENTITY, bas + Vector3(0.0, -0.03, 0.03)), 0.07, l["fleur"], (l["fleur"] as Color).darkened(0.2), 5, 0.0)


## 🌾 Roseaux : tiges penchées, épis bruns, deux feuilles en lame
func _roseaux(pos: Vector3, nombre: int) -> void:
	var tige: Color = config.get("roseau", Color("4f7a3a"))
	var epi: Color = config.get("roseau_epi", Color("5a3d28"))
	for k in nombre:
		var pied := pos + Vector3(rng.randf_range(-0.3, 0.3), -0.05, rng.randf_range(-0.18, 0.18))
		var h := rng.randf_range(0.9, 1.5)
		var tete := pied + Vector3(rng.randf_range(-0.18, 0.18), h, rng.randf_range(-0.08, 0.08))
		_tube(pied, tete, 0.028, 0.018, tige, 3)
		if k % 3 != 2:
			_tube(pied.lerp(tete, 0.74), pied.lerp(tete, 0.95), 0.055, 0.05, epi, 5, epi.darkened(0.15), epi)
		else:
			_feuille(pied, Vector3(rng.randf_range(-0.4, 0.4), 1.0, 0.1), h * 0.8, 0.09, tige.lightened(0.1), 0.15)


## 🪷 Nénuphar posé sur l'eau du lac (au fond du bassin, derrière le plan de jeu), parfois fleuri
func _nenuphar(pos: Vector3, rayon: float, fleuri: bool) -> void:
	var vert: Color = config.get("nenuphar", Color("3f8f4a"))
	var rot := rng.randf_range(0.0, TAU)
	# 🪷 Un disque entaillé : sept parts sur huit
	for i in 7:
		var a0 := rot + TAU * float(i) / 8.0
		var a1 := rot + TAU * float(i + 1) / 8.0
		_tri2(pos, pos + Vector3(cos(a0), 0.0, sin(a0)) * rayon, pos + Vector3(cos(a1), 0.0, sin(a1)) * rayon, vert.darkened(0.15), vert, vert.lightened(0.06))
	if fleuri:
		var petale: Color = config.get("nenuphar_fleur", Color("f4d9ec"))
		var xf := Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.01, 0.0))
		var lueur: bool = config.get("nenuphar_lueur", false)
		_tour(xf, [[0.12, rayon * 0.5, petale], [0.0, rayon * 0.2, petale.darkened(0.15)]], 6, 0.03, null, 0.0, 0.0, lueur, Color("f6d26a"))
		_tour(xf, [[0.17, rayon * 0.26, petale.lightened(0.2)], [0.0, rayon * 0.12, petale]], 5, 0.05, null, 0.0, 0.5, lueur, Color("f6d26a"))


# ✨ --- Particules légères ------------------------------------------------------------------

## ✨ Quelques grains qui dérivent derrière le plan de jeu (pollen, sable, spores)
func _particules(p: Dictionary) -> GPUParticles3D:
	var particules := GPUParticles3D.new()
	particules.name = "Grains"
	particules.amount = int(p.get("nombre", 20))
	particules.lifetime = float(p.get("duree", 11.0))
	particules.preprocess = particules.lifetime
	particules.visibility_aabb = AABB(Vector3(-24.0, -8.0, -12.0), Vector3(48.0, 22.0, 16.0))
	particules.position = Vector3(0.0, float(p.get("hauteur", 3.0)), -3.2)
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(15.0, float(p.get("epaisseur", 2.6)), 2.2)
	proc.direction = p.get("direction", Vector3(1.0, 0.15, 0.0))
	proc.spread = float(p.get("ecart", 40.0))
	var vitesse: float = p.get("vitesse", 0.4)
	proc.initial_velocity_min = vitesse * 0.5
	proc.initial_velocity_max = vitesse
	proc.gravity = Vector3.ZERO
	proc.scale_min = 0.6
	proc.scale_max = 1.3
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 0.6
	proc.turbulence_noise_scale = 1.8
	# ✨ Chaque grain apparaît et s'efface en douceur
	var fondu := Gradient.new()
	fondu.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fondu.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var rampe := GradientTexture1D.new()
	rampe.gradient = fondu
	rampe.width = 32
	proc.color_ramp = rampe
	particules.process_material = proc
	var grain := QuadMesh.new()
	var taille: float = p.get("taille", 0.09)
	grain.size = Vector2(taille, taille)
	var m := StandardMaterial3D.new()
	m.albedo_color = p.get("couleur", Color(1.0, 1.0, 0.9, 0.7))
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if bool(p.get("additif", false)):
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grain.material = m
	particules.draw_pass_1 = grain
	return particules


# 🔧 --- Briques de construction (tout part dans le maillage fusionné) -------------------

## 🔧 Corps par anneaux [y, rayon, couleur] du haut vers le bas, placé par « xf ». « haut » et
## « bas » : hauteur de la pointe (ou du disque) qui ferme le corps, null pour le laisser ouvert.
func _tour(xf: Transform3D, anneaux: Array, segments: int, haut: Variant = null, bas: Variant = null, bruit: float = 0.0, phase: float = 0.0, lueur: bool = false, couleur_haut: Variant = null) -> void:
	var cible := st_lueur if lueur else st
	if lueur:
		lueur_vide = false
	var positions: Array[PackedVector3Array] = []
	for a in anneaux:
		var pts := PackedVector3Array()
		for i in segments:
			var angle := TAU * float(i) / float(segments) + phase
			var f := 1.0 + (rng.randf_range(-bruit, bruit) if bruit > 0.0 else 0.0)
			var dy := rng.randf_range(-bruit, bruit) * float(a[1]) * 0.6 if bruit > 0.0 else 0.0
			pts.append(xf * Vector3(cos(angle) * float(a[1]) * f, float(a[0]) + dy, sin(angle) * float(a[1]) * f))
		positions.append(pts)
	if haut != null:
		var c: Color = anneaux[0][2]
		var cs: Color = c if couleur_haut == null else (couleur_haut as Color)
		var sommet := xf * Vector3(0.0, float(haut), 0.0)
		for i in segments:
			var j := (i + 1) % segments
			_tri(cible, sommet, positions[0][i], positions[0][j], cs, c, c, lueur)
	for k in range(anneaux.size() - 1):
		var ca: Color = anneaux[k][2]
		var cb: Color = anneaux[k + 1][2]
		for i in segments:
			var j := (i + 1) % segments
			_tri(cible, positions[k][i], positions[k + 1][i], positions[k + 1][j], ca, cb, cb, lueur)
			_tri(cible, positions[k][i], positions[k + 1][j], positions[k][j], ca, cb, ca, lueur)
	if bas != null:
		var dernier := positions.size() - 1
		var c: Color = anneaux[dernier][2]
		var pointe := xf * Vector3(0.0, float(bas), 0.0)
		for i in segments:
			var j := (i + 1) % segments
			_tri(cible, positions[dernier][i], pointe, positions[dernier][j], c, c, c, lueur)


## 🔧 Boule irrégulière à facettes de rayon donné, centrée sur l'origine de « xf »
func _blob(xf: Transform3D, rayon: float, clair: Color, sombre: Color, segments: int = 6, bruit: float = 0.15, dessus: Variant = null) -> void:
	var c_haut: Color = clair if dessus == null else (dessus as Color)
	_tour(xf, [[rayon * 0.62, rayon * 0.66, c_haut], [0.0, rayon, clair], [-rayon * 0.6, rayon * 0.68, sombre]], segments, rayon, -rayon * 0.92, bruit, rng.randf_range(0.0, TAU), false, c_haut)


## 🔧 Tube effilé de p0 (rayon r0) à p1 (rayon r1) ; fermé au bout
func _tube(p0: Vector3, p1: Vector3, r0: float, r1: float, couleur: Color, segments: int = 5, couleur_pied: Variant = null, couleur_bout: Variant = null) -> void:
	var d := p1 - p0
	var longueur := d.length()
	if longueur < 0.0001:
		return
	d /= longueur
	var base := Basis.IDENTITY
	if d.dot(Vector3.UP) < -0.999:
		base = Basis.from_euler(Vector3(PI, 0.0, 0.0))
	elif d.dot(Vector3.UP) < 0.999:
		base = Basis(Quaternion(Vector3.UP, d))
	var pied: Color = couleur if couleur_pied == null else (couleur_pied as Color)
	_tour(Transform3D(base, p0), [[longueur, r1, couleur], [0.0, r0, pied]], segments, longueur, null, 0.0, 0.0, false, couleur_bout)


## 🔧 Boîte de taille donnée, centrée sur l'origine de « xf » ; « lueur » : elle luit
func _boite(xf: Transform3D, taille: Vector3, couleur: Color, lueur: bool = false) -> void:
	var etire := Transform3D(xf.basis * Basis.from_scale(Vector3(taille.x, 1.0, taille.z)), xf.origin)
	var r := sqrt(2.0) * 0.5
	_tour(etire, [[taille.y * 0.5, r, couleur], [-taille.y * 0.5, r, couleur.darkened(0.12) if not lueur else couleur]], 4, taille.y * 0.5, -taille.y * 0.5, 0.0, PI * 0.25, lueur)


## 🔧 Un triangle à facette ; l'opaque reçoit la même nuance par facette que l'île
func _tri(cible: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color, lueur: bool = false) -> void:
	var nuance := Color.WHITE
	if not lueur:
		var m := (p0 + p1 + p2) / 3.0
		var f := 0.94 + 0.12 * fposmod(sin(m.x * 12.9898 + m.y * 78.233 + m.z * 37.719) * 43758.5453, 1.0)
		nuance = Color(f, f, f, 1.0)
	cible.set_smooth_group(-1)
	cible.set_color(c0 * nuance)
	cible.add_vertex(p0)
	cible.set_color(c1 * nuance)
	cible.add_vertex(p1)
	cible.set_color(c2 * nuance)
	cible.add_vertex(p2)


## 🔧 Triangle visible des deux côtés (feuilles, pointes de flèche)
func _tri2(p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	_tri(st, p0, p1, p2, c0, c1, c2)
	_tri(st, p0, p2, p1, c0, c2, c1)
