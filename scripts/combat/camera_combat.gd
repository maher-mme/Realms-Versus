extends Camera2D
## 🎥 Caméra de combat. Cadre tous les nœuds du groupe « joueurs » en zoomant comme dans
## Smash, puis place la Camera3D pour que le décor 3D reste exactement aligné sur le
## plan de jeu 2D (z = 0). Tout ce qui est derrière ce plan défile en parallaxe.

## 🎥 Camera3D à piloter
@export var camera_3d: Camera3D
## 🎥 Combien de pixels 2D vaut une unité 3D (le plateau de l'île fait 24 unités)
@export var pixels_par_unite := 32.0
## 🎥 Espace gardé autour des joueurs, en pixels
@export var marge := Vector2(260.0, 220.0)
@export var zoom_min := 0.55
@export var zoom_max := 1.3
## 🎥 Rectangle que la caméra ne quitte jamais
@export var limites := Rect2(-1000.0, -1000.0, 2000.0, 1600.0)
@export var lissage := 5.0
## 📳 Secousse en cours : amplitude restante, en pixels d'écran (voir Personnage._secouer)
var secousse := 0.0
## 🎬 Gros plan du coup de grâce : secondes restantes (en temps réel) et les deux à cadrer
var gros_plan := 0.0
var cibles_gros_plan: Array = []
## 🏆 Fin du match : le gagnant, cadré de près pendant « FIN ! » et jusqu'à l'écran des résultats
var vainqueur: Node2D = null
const ZOOM_VAINQUEUR := 1.9


## 🎬 Cadre serré sur deux combattants pendant un moment (le coup de grâce)
func gros_plan_sur(a: Node, b: Node, duree: float) -> void:
	gros_plan = duree
	cibles_gros_plan = [a, b]


## 🏆 Avance doucement sur le gagnant. Le combat est en pause à ce moment : la caméra, elle, continue
func montrer_vainqueur(gagnant: Node2D) -> void:
	vainqueur = gagnant
	process_mode = Node.PROCESS_MODE_ALWAYS


## 📳 Secoue l'écran : un petit coup fait 4 px, un gros coup ou un KO jusqu'à 26 px
func secouer(force: float) -> void:
	secousse = maxf(secousse, clampf(4.0 + force * 0.8, 4.0, 26.0))


func _process(delta: float) -> void:
	# 🎥 Les combattants éliminés ne comptent plus : sinon la caméra reste dézoomée sur leur chute
	var joueurs := get_tree().get_nodes_in_group("joueurs").filter(func(j: Node) -> bool: return not j.get("est_elimine"))
	if joueurs.is_empty():
		return
	# 🎬 Gros plan : seulement les deux du coup de grâce, serrés, avec un zoom plus fort et une
	# caméra plus vive (le temps est ralenti : on compte en temps réel)
	var marge_actuelle := marge
	var zoom_haut := zoom_max
	var dt := delta
	if is_instance_valid(vainqueur):
		dt = delta / maxf(Engine.time_scale, 0.01)
		joueurs = [vainqueur]
	elif gros_plan > 0.0:
		dt = delta / maxf(Engine.time_scale, 0.01)
		gros_plan -= dt
		var proches: Array = cibles_gros_plan.filter(func(n: Variant) -> bool: return is_instance_valid(n))
		if not proches.is_empty():
			joueurs = proches
			marge_actuelle = Vector2(110.0, 80.0)
			zoom_haut = 2.0
	var cadre := Rect2(joueurs[0].global_position, Vector2.ZERO)
	for j in joueurs:
		cadre = cadre.expand(j.global_position)
	# 🎥 Plus de place au-dessus (sauts) qu'en dessous
	cadre = cadre.grow_individual(marge_actuelle.x, marge_actuelle.y + 120.0, marge_actuelle.x, marge_actuelle.y)

	var ecran := get_viewport_rect().size
	var z := minf(ecran.x / cadre.size.x, ecran.y / cadre.size.y)
	z = clampf(z, zoom_min, zoom_haut)

	var cible := cadre.get_center()
	var vitesse_camera := lissage if gros_plan <= 0.0 else 14.0
	if is_instance_valid(vainqueur):
		# 🏆 (ses pieds sont à global_position : il se tient dans la moitié basse, « FIN ! » au-dessus)
		z = ZOOM_VAINQUEUR
		cible = vainqueur.global_position + Vector2(0.0, -85.0)
		vitesse_camera = 4.0
	var demi := ecran / (2.0 * z)
	if limites.size.x > 2.0 * demi.x:
		cible.x = clampf(cible.x, limites.position.x + demi.x, limites.end.x - demi.x)
	else:
		cible.x = limites.get_center().x
	if limites.size.y > 2.0 * demi.y:
		cible.y = clampf(cible.y, limites.position.y + demi.y, limites.end.y - demi.y)
	else:
		cible.y = limites.get_center().y

	var t := 1.0 - exp(-vitesse_camera * dt)
	position = position.lerp(cible, t)
	zoom = zoom.lerp(Vector2(z, z), t)
	# 📳 Secousse : un décalage aléatoire qui s'éteint vite (en pixels d'écran, donc divisé par le zoom)
	if secousse > 0.0:
		secousse = move_toward(secousse, 0.0, 70.0 * delta)
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * secousse / zoom.x
	else:
		offset = Vector2.ZERO
	_synchroniser_3d(ecran)


func _synchroniser_3d(ecran: Vector2) -> void:
	if camera_3d == null:
		return
	var centre := get_screen_center_position()
	var hauteur_visible := ecran.y / (zoom.y * pixels_par_unite)
	var distance := hauteur_visible / (2.0 * tan(deg_to_rad(camera_3d.fov) * 0.5))
	camera_3d.position = Vector3(centre.x / pixels_par_unite, -centre.y / pixels_par_unite, distance)
	camera_3d.rotation = Vector3.ZERO
