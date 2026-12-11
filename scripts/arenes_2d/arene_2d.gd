extends Node2D
## 🖼️ Base des terrains 2D : tout est dessiné par code dans le monde du combat (1 unité du
## générateur = 48 px à l'échelle 1,5), derrière les combattants. Le combat lit les mêmes
## métadonnées que pour les arènes 3D (profil, plateformes, bord) pour poser les collisions ;
## ici on dessine ce que ces collisions représentent. Les sous-classes remplissent _dessiner().
## 🎥 Les couches lointaines peuvent suivre un peu la caméra (_plan) : effet de profondeur.
## ⚡ Le dessin passe par le RenderingServer, en « segments » (un canvas item chacun) :
## `_fixe("nom", func...)` dessine un morceau immobile une seule fois (ses traits sont gardés),
## tout le reste est redessiné à chaque image (segment mobile ouvert tout seul au premier trait).
## Chaque segment garde son plan de parallaxe et glisse avec la caméra sans être redessiné.
## 🎨 Les cercles, halos et anneaux sont des quads texturés (trois textures dessinées par code
## au premier usage) : le moteur les regroupe en un seul tracé, alors qu'un cercle « polygone »
## est un tracé à part — des centaines par image faisaient tomber les terrains 2D à 25 images/s.

const K := 48.0 ## px par unité (PIXELS_PAR_UNITE 32 × échelle 1,5)
const TAILLE_TEXTURE := 256

static var texture_disque: Texture2D = null ## ⚪ disque plein, bord adouci
static var texture_halo: Texture2D = null ## ✨ lueur qui s'éteint vers le bord
static var texture_anneau: Texture2D = null ## ⭕ cercle creux (épaisseur 14 % du rayon)

var temps := 0.0
var graine := RandomNumberGenerator.new()
var centre_camera := Vector2.ZERO ## 🎥 où regarde la caméra, en coordonnées du terrain
var fixes := {} ## 🎞️ nom -> {rid, facteur, ordre} : segments dessinés une fois
var mobiles: Array = [] ## 🎞️ [{rid, facteur, ordre}] : segments redessinés à chaque image, dans l'ordre d'usage
var indice_mobile := 0
var ordre := 0 ## 🎞️ rang du segment en cours dans l'ordre du dessin de cette image
var rid_cible := RID() ## 🎞️ le canvas item qui reçoit les traits en ce moment
var facteur_courant := 0.0


func _ready() -> void:
	z_index = -20 # 🖼️ toujours derrière le monde 2D (combattants, objets, effets)
	graine.seed = int(get_meta("graine", 7))
	_preparer_textures()
	_preparer()


## 🖼️ À remplir : calculs faits une fois (positions tirées au sort)
func _preparer() -> void:
	pass


func _process(delta: float) -> void:
	temps += delta
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	centre_camera = to_local(camera.get_screen_center_position()) if camera != null else Vector2.ZERO
	if (OS.has_feature("web") or OS.has_feature("mobile")) and Engine.get_process_frames() % 2 == 1:
		# 🌐📱 Navigateur et téléphone : les parties animées ne sont redessinées qu'une image sur deux (la parallaxe, elle, suit)
		for s in fixes.values():
			_glisser(s)
		for s in mobiles:
			_glisser(s)
		return
	indice_mobile = 0
	ordre = 0
	facteur_courant = 0.0
	rid_cible = RID()
	_dessiner()
	# 🎞️ Les segments mobiles non utilisés cette image sont vidés
	for k in range(indice_mobile, mobiles.size()):
		RenderingServer.canvas_item_clear(mobiles[k]["rid"])
	# 🎥 Parallaxe : chaque segment glisse selon son plan, sans être redessiné
	for s in fixes.values():
		_glisser(s)
	for s in mobiles:
		_glisser(s)


func _glisser(s: Dictionary) -> void:
	var f: float = s["facteur"]
	RenderingServer.canvas_item_set_transform(s["rid"], Transform2D(0.0, Vector2(centre_camera.x * f, centre_camera.y * f * 0.6)))


func _exit_tree() -> void:
	for s in fixes.values():
		RenderingServer.free_rid(s["rid"])
	for s in mobiles:
		RenderingServer.free_rid(s["rid"])
	fixes.clear()
	mobiles.clear()


func _dessiner() -> void:
	pass


# 🎞️ --- Segments -----------------------------------------------------------------------------

func _nouveau_segment() -> Dictionary:
	var rid := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(rid, get_canvas_item())
	RenderingServer.canvas_item_set_default_texture_filter(rid, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	return {"rid": rid, "facteur": facteur_courant, "ordre": -1}


# 🎨 --- Textures partagées ---------------------------------------------------------------------

## 🎨 Fabrique les trois textures au premier terrain 2D (gardées ensuite pour tous)
static func _preparer_textures() -> void:
	if texture_disque != null:
		return
	texture_disque = _texture_radiale(func(d: float) -> float: return clampf((1.0 - d) * TAILLE_TEXTURE * 0.5, 0.0, 1.0))
	texture_halo = _texture_radiale(func(d: float) -> float: return pow(clampf(1.0 - d, 0.0, 1.0), 0.8))
	texture_anneau = _texture_radiale(func(d: float) -> float: return clampf((1.0 - d) * TAILLE_TEXTURE * 0.5, 0.0, 1.0) * clampf((d - 0.86) * TAILLE_TEXTURE * 0.5, 0.0, 1.0))


## 🎨 Une texture blanche carrée dont l'alpha ne dépend que de la distance au centre (0 au centre, 1 au bord)
static func _texture_radiale(alpha: Callable) -> Texture2D:
	var image := Image.create(TAILLE_TEXTURE, TAILLE_TEXTURE, true, Image.FORMAT_RGBA8)
	var moitie := TAILLE_TEXTURE * 0.5
	for y in TAILLE_TEXTURE:
		for x in TAILLE_TEXTURE:
			var d: float = Vector2(x + 0.5 - moitie, y + 0.5 - moitie).length() / (moitie - 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha.call(d)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## 🎨 Un quad texturé centré, teinté : regroupé par le moteur avec les autres quads du même type
func _quad(texture: Texture2D, centre: Vector2, demi: float, couleur: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect(_cible(), Rect2(centre - Vector2(demi, demi), Vector2(demi, demi) * 2.0), texture.get_rid(), false, couleur)


func _activer(s: Dictionary) -> void:
	ordre += 1
	if int(s["ordre"]) != ordre:
		s["ordre"] = ordre
		RenderingServer.canvas_item_set_draw_index(s["rid"], ordre)
	rid_cible = s["rid"]


## 🎞️ Un morceau de décor immobile : la fonction donnée est appelée une seule fois (ses traits
## sont gardés), les images suivantes ne font que le replacer. Le nom doit être unique.
func _fixe(nom: String, dessin: Callable) -> void:
	if fixes.has(nom):
		_activer(fixes[nom])
	else:
		var s := _nouveau_segment()
		fixes[nom] = s
		_activer(s)
		dessin.call()
	rid_cible = RID() # 🎞️ ce qui suit est animé : nouveau segment au prochain trait


## 🎞️ Début d'un bloc animé : vidé et redessiné à chaque image (appelé tout seul au premier
## trait qui suit un _plan ou un bloc fixe)
func _mobile() -> void:
	var s: Dictionary
	if indice_mobile < mobiles.size():
		s = mobiles[indice_mobile]
	else:
		s = _nouveau_segment()
		mobiles.append(s)
	indice_mobile += 1
	s["facteur"] = facteur_courant
	RenderingServer.canvas_item_clear(s["rid"])
	_activer(s)


func _cible() -> RID:
	if not rid_cible.is_valid():
		_mobile()
	return rid_cible


# ✏️ --- Traits (remplacent draw_rect, draw_circle…) ---------------------------------------------

func _rect(rect: Rect2, couleur: Color, plein := true, largeur := -1.0) -> void:
	if plein:
		RenderingServer.canvas_item_add_rect(_cible(), rect, couleur)
	else:
		_trait(PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0.0), rect.end, rect.position + Vector2(0.0, rect.size.y), rect.position]), couleur, largeur)


## ⚪ Un disque (quad texturé) ; creux : un anneau texturé, sauf si le trait demandé est bien
## plus fin que 8 % du rayon (grand cercle au trait fin : polyligne, comme avant)
func _cercle(centre: Vector2, rayon: float, couleur: Color, plein := true, largeur := -1.0, lisse := false) -> void:
	if plein:
		_quad(texture_disque, centre, rayon, couleur)
	elif largeur > 0.0 and largeur < rayon * 0.08:
		_arc(centre, rayon, 0.0, TAU, 32, couleur, largeur, lisse)
	else:
		_quad(texture_anneau, centre, rayon, couleur)


func _ligne(a: Vector2, b: Vector2, couleur: Color, largeur := -1.0, lisse := false) -> void:
	RenderingServer.canvas_item_add_line(_cible(), a, b, couleur, largeur, lisse)


func _trait(points: PackedVector2Array, couleur: Color, largeur := -1.0, lisse := false) -> void:
	if points.size() >= 2:
		RenderingServer.canvas_item_add_polyline(_cible(), points, PackedColorArray([couleur]), largeur, lisse)


func _arc(centre: Vector2, rayon: float, debut: float, fin: float, nombre: int, couleur: Color, largeur := -1.0, lisse := false) -> void:
	if is_equal_approx(absf(fin - debut), TAU) and (largeur <= 0.0 or largeur >= rayon * 0.08):
		_quad(texture_anneau, centre, rayon, couleur) # ⭕ tour complet : l'anneau texturé (regroupé) plutôt qu'une polyligne
		return
	var pts := PackedVector2Array()
	var n := maxi(nombre, 2)
	for i in n:
		var a: float = debut + (fin - debut) * float(i) / float(n - 1)
		pts.append(centre + Vector2(cos(a), sin(a)) * rayon)
	_trait(pts, couleur, largeur, lisse)


func _polygone(points: PackedVector2Array, couleur: Color) -> void:
	if points.size() == 3 or points.size() == 4:
		# 🔺 Triangle ou quad : une « primitive », que le moteur regroupe (un polygone est un tracé à part)
		var couleurs := PackedColorArray()
		couleurs.resize(points.size())
		couleurs.fill(couleur)
		RenderingServer.canvas_item_add_primitive(_cible(), points, couleurs, PackedVector2Array(), RID())
	elif points.size() >= 3:
		RenderingServer.canvas_item_add_polygon(_cible(), points, PackedColorArray([couleur]))


## 🔄 Comme draw_set_transform : les traits suivants du segment sont déplacés, tournés, mis à l'échelle
func _transformer(position_locale: Vector2, rotation_locale := 0.0, echelle := Vector2.ONE) -> void:
	RenderingServer.canvas_item_add_set_transform(_cible(), Transform2D(rotation_locale, echelle, 0.0, position_locale))


# 🧱 --- Briques communes --------------------------------------------------------------------

## 🎥 Tout ce qui est dessiné ensuite glisse avec la caméra : 0 = collé au sol, 1 = infiniment loin
## (ouvre un nouveau segment au prochain trait)
func _plan(facteur: float) -> void:
	facteur_courant = facteur
	rid_cible = RID()


## 🎥 Retour au plan du combat
func _premier_plan() -> void:
	_plan(0.0)


## 🌈 Un dégradé vertical sur toute la largeur, entre deux hauteurs
func _degrade(y_haut: float, y_bas: float, haut: Color, bas: Color, bandes := 24) -> void:
	var pas := (y_bas - y_haut) / bandes
	for i in bandes:
		_rect(Rect2(-6000.0, y_haut + i * pas, 12000.0, pas + 1.0), haut.lerp(bas, float(i) / float(maxi(bandes - 1, 1))))


## 🌌 Un ciel en dégradé vertical sur tout ce que la caméra peut voir
func _ciel(haut: Color, bas: Color, y_haut := -3200.0, y_bas := 1400.0) -> void:
	_degrade(y_haut, y_bas, haut, bas, 36)
	_rect(Rect2(-6000.0, y_bas, 12000.0, 4000.0), bas)


## 🏝️ Le bloc de l'île d'après le profil des collisions (unités du générateur, y vers le haut)
func _points_ile() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in get_meta("profil", PackedVector2Array()):
		pts.append(Vector2(p.x * K, -p.y * K))
	return pts


## 🧱 Un polygone d'une couleur unie (évite la triangulation ratée sur un polygone vide)
func _plein(points: PackedVector2Array, couleur: Color) -> void:
	if points.size() >= 3:
		_polygone(points, couleur)


## 🧱 Le même polygone rétréci vers le bas, pour une ombre ou une lueur sous l'île
func _ile_reduite(points: PackedVector2Array, facteur_x: float, facteur_y: float, decalage_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(Vector2(p.x * facteur_x, p.y * facteur_y + decalage_y))
	return pts


## 📏 Rectangle d'une plateforme [x, y, largeur] en unités : coin haut-gauche et taille, en px
func _rect_plateforme(pf: Array, epaisseur := 16.0) -> Rect2:
	return Rect2(float(pf[0]) * K - float(pf[2]) * K * 0.5, -float(pf[1]) * K, float(pf[2]) * K, epaisseur)


func _demi_largeur() -> float:
	return float(get_meta("bord", 12.0)) * K


## ✨ Un halo doux : un seul quad à lueur dégradée (même aspect que les anciens disques empilés :
## plus de couches = centre plus dense, le bord s'éteint à 84 % du rayon)
func _halo(centre: Vector2, rayon: float, couleur: Color, couches := 4) -> void:
	_quad(texture_halo, centre, rayon * 0.84, Color(couleur, couleur.a * (0.25 + 0.09 * couches)))


## ☁️ Un nuage moelleux : quelques disques et une base plate
func _nuage(centre: Vector2, largeur: float, couleur: Color) -> void:
	_rect(Rect2(centre + Vector2(-largeur * 0.42, -largeur * 0.02), Vector2(largeur * 0.84, largeur * 0.14)), couleur)
	_cercle(centre + Vector2(-largeur * 0.26, 0.0), largeur * 0.16, couleur)
	_cercle(centre + Vector2(-largeur * 0.06, -largeur * 0.1), largeur * 0.22, couleur)
	_cercle(centre + Vector2(largeur * 0.16, -largeur * 0.04), largeur * 0.19, couleur)
	_cercle(centre + Vector2(largeur * 0.3, 0.02 * largeur), largeur * 0.13, couleur)


## 🌞 Des rayons de lumière en éventail depuis un point, qui respirent lentement
func _rayons(origine: Vector2, angle_centre: float, ouverture: float, nombre: int, longueur: float, couleur: Color) -> void:
	for i in nombre:
		var a: float = angle_centre + (float(i) - float(nombre - 1) * 0.5) * ouverture / float(nombre) + sin(temps * 0.3 + i) * 0.02
		var d := Vector2(cos(a), sin(a))
		var n := d.orthogonal() * longueur * (0.025 + 0.01 * (i % 2))
		var souffle: float = 0.6 + 0.4 * sin(temps * 0.8 + i * 1.7)
		_plein(PackedVector2Array([origine, origine + d * longueur - n, origine + d * longueur + n]), Color(couleur, couleur.a * souffle))


## 🌫️ Une nappe de brume qui dérive doucement
func _brume(y: float, hauteur: float, couleur: Color, vitesse := 12.0, phase := 0.0) -> void:
	var glisse := fmod(temps * vitesse + phase * 300.0, 600.0)
	for i in 14:
		var x := -3600.0 + i * 600.0 + glisse
		var bosse: float = 1.0 + 0.25 * sin(temps * 0.5 + i + phase)
		_cercle(Vector2(x, y), hauteur * bosse, couleur)
		_cercle(Vector2(x + 300.0, y + hauteur * 0.3), hauteur * 0.7 * bosse, couleur)
	_rect(Rect2(-6000.0, y, 12000.0, hauteur * 1.2), couleur)


## 🐦 Un oiseau en « v » qui bat des ailes
func _oiseau(p: Vector2, taille: float, couleur: Color, phase := 0.0) -> void:
	var aile: float = taille * 0.35 * sin(temps * 6.0 + phase)
	_trait(PackedVector2Array([p + Vector2(-taille, aile), p + Vector2(0.0, taille * 0.3), p + Vector2(taille, aile)]), couleur, maxf(1.5, taille * 0.2))


## 🧱 Un rectangle avec un dégradé vertical (coin haut-gauche, taille)
func _rect_degrade(rect: Rect2, haut: Color, bas: Color, bandes := 8) -> void:
	var pas := rect.size.y / bandes
	for i in bandes:
		_rect(Rect2(rect.position.x, rect.position.y + i * pas, rect.size.x, pas + 1.0), haut.lerp(bas, float(i) / float(maxi(bandes - 1, 1))))
