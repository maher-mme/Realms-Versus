extends Area2D
## 🏹 Projectile lancé par un spécial ou un ultime : flèche, orbe, potion, boule de feu...
## Il vole selon sa vitesse (et sa gravité pour une trajectoire en cloche), blesse le
## premier adversaire touché, et disparaît au contact du décor ou au bout de sa durée.
##
## 🏹 Tant que le personnage n'a pas dessiné l'animation projectile_<direction>, le
## projectile est dessiné par code d'après « dessin » : "boule_de_feu", "orbe_ultime", ou
## "orbe" (par défaut) dans la couleur du personnage. Dès que le dessin existe, il prend
## le relais. « taille » agrandit le dessin par code et sa zone de contact ; « traverse »
## le fait continuer sa route après avoir touché quelqu'un (chacun n'est touché qu'une fois).

var animation := "projectile_neutre"
var dessin := "orbe" ## dessin par code utilisé quand l'animation n'existe pas
var couleur := Color.WHITE ## couleur du personnage, pour l'orbe
var vitesse := Vector2.ZERO
var gravite := 0.0
var degats := 5.0
var angle := 25.0
var force := 0.8
var duree := 1.5
var taille := 1.0
var traverse := false
## 🦋 Guidage : au-dessus de 0, le projectile vire vers l'adversaire le plus proche (en radians
## par seconde) sans changer d'allure ; c'est la nuée de l'ultime de Sélène
var guidage := 0.0
## 🦋 false : il ne s'écrase pas sur le sol ni les plateformes (il ne touche que les combattants)
var touche_decor := true
## 🛡️ Orbite : au-dessus de 0, le projectile tourne autour de son propriétaire à ce rayon
## (pixels), à orbite_vitesse radians par seconde ; c'est la barrière de l'ultime de Vaillance
var orbite_rayon := 0.0
var orbite_vitesse := 0.0
var orbite_phase := 0.0
## 🛡️ Secondes avant de pouvoir retoucher le même adversaire (0 : une seule fois)
var delai_retouche := 0.0
## 🖼️ Image fixe de l'animation à montrer, au lieu de la jouer (-1 : l'animation normale)
var image_fixe := -1
## 🌿 Projectile fixe à éclosion (les racines de Cernal) : planté sous une cible, il ne bouge
## pas, et au bout de « eclosion » secondes il passe à l'image 1 et frappe sa cible si elle est
## encore là
var fixe := false
var cible: Node = null
var suit := false ## ⚡ il reste sur sa cible jusqu'à l'éclosion (la foudre de Nitro : impossible de l'éviter)
var eclosion := 1.0
var a_eclos := false
var sprite_anime: AnimatedSprite2D = null
## 🫧 Porteur (la bulle de Nérée) : il flotte lentement, capture le premier adversaire qu'il
## touche, l'emporte vers le haut à « montee » pixels par seconde, puis éclate et le projette
var porteur := false
var montee := 240.0
var capture_duree := 2.4 ## secondes entre la capture et l'éclatement
var eclate := false
var taille_dessin := Vector2(40.0, 20.0) ## 🫧 taille du dessin, pour centrer un captif dans la bulle
var derniers_coups := {} ## 🛡️ adversaire → âge du projectile à son dernier coup
var age := 0.0
var cadres: SpriteFrames
var materiau: Material = null ## 🎨 la teinte (couleur n) du lanceur, pour un projectile en sprite
var decalage_teinte := 0.0 ## 🎨 décalage de teinte de la couleur n du lanceur, pour un projectile dessiné par code
var decalage := Vector2.ZERO
var echelle := Vector2.ONE
var proprietaire: Node = null

var temps := 0.0
var par_code := false ## true quand le projectile est dessiné par code
var miroir := false ## 🌐 invité : copie affichée, écrite par les états reçus (ni physique ni contact)
var centre := Vector2.ZERO ## milieu du dessin par code (l'origine est aux « pieds »)
var touches: Array = [] ## 🏹 corps déjà touchés (pour un projectile qui traverse)


func _ready() -> void:
	# 🏹 Touche les combattants (couche 3) et, sauf mention contraire, s'écrase sur le sol (couche 1)
	collision_mask = 5 if touche_decor else 4
	par_code = cadres == null or not cadres.has_animation(animation)
	var dimension := Vector2(40.0, 20.0)
	if par_code:
		match dessin:
			"boule_de_feu":
				dimension = Vector2(44.0, 44.0)
			"orbe_ultime":
				dimension = Vector2(76.0, 76.0)
			_:
				dimension = Vector2(34.0, 34.0)
		dimension *= taille
		centre = Vector2(0.0, -dimension.y * 0.5)
		_creer_trainee()
	else:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = cadres
		sprite.centered = false
		sprite.offset = decalage
		sprite.scale = echelle
		sprite.material = materiau # 🎨 même couleur que le personnage qui l'a lancé
		add_child(sprite)
		sprite_anime = sprite
		# 🏹 L'animation est choisie une fois le sprite dans l'arbre : avant, play() ne la
		# retenait pas, et le retournement vers la gauche gardait le décalage de droite
		# (le dessin partait 700 px derrière le personnage)
		sprite.animation = animation
		sprite.play(animation)
		if image_fixe >= 0:
			# 🖼️ Une seule image de l'animation (une pièce d'armure parmi les trois dessinées)
			sprite.pause()
			sprite.frame = image_fixe % cadres.get_frame_count(animation)
		Personnage.retourner_sprite(sprite, vitesse.x < 0.0)
		# 🏹 Zone de contact : la taille du dessin du projectile, posé sur l'origine par ses pieds
		var texture := cadres.get_frame_texture(animation, 0)
		if texture is AtlasTexture:
			dimension = texture.region.size * echelle
	taille_dessin = dimension
	var forme := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = dimension * 0.8
	forme.shape = rect
	forme.position = Vector2(0.0, -dimension.y * 0.5)
	add_child(forme)
	if not fixe:
		body_entered.connect(_sur_corps)
	if porteur:
		collision_mask = 4 # 🫧 ne touche que les combattants


func _physics_process(delta: float) -> void:
	if miroir:
		temps += delta
		if par_code:
			queue_redraw()
		return
	age += delta
	if porteur:
		_porter(delta)
		return
	if fixe:
		# 🌿 Planté : rien ne bouge ; à l'éclosion, l'image s'ouvre et la cible est projetée
		if suit and not a_eclos and is_instance_valid(cible) and not cible.get("est_elimine"):
			global_position = cible.global_position
		if not a_eclos and age >= eclosion:
			a_eclos = true
			if sprite_anime != null and cadres != null and cadres.get_frame_count(animation) > 1:
				sprite_anime.frame = 1
			if is_instance_valid(cible) and not cible.get("est_elimine") and cible.global_position.distance_to(global_position) < 110.0:
				cible.subir_coup(degats, 1 if cible.global_position.x >= global_position.x - 1.0 else -1, angle, force, proprietaire)
		duree -= delta
		if duree <= 0.0:
			queue_free()
		return
	if orbite_rayon > 0.0:
		# 🛡️ En orbite : il suit son propriétaire, et frappe ceux qu'il croise (avec un délai
		# avant de retoucher le même)
		if not is_instance_valid(proprietaire) or proprietaire.get("est_elimine"):
			queue_free()
			return
		orbite_phase += orbite_vitesse * delta
		global_position = proprietaire.global_position + Vector2(0.0, -30.0) + Vector2(cos(orbite_phase), sin(orbite_phase) * 0.6) * orbite_rayon
		for corps in get_overlapping_bodies():
			_sur_corps(corps)
	else:
		if guidage > 0.0:
			_guider(delta)
		vitesse.y += gravite * delta
		position += vitesse * delta
	duree -= delta
	if par_code:
		temps += delta
		queue_redraw()
	if duree <= 0.0:
		queue_free()


## 🫧 La bulle : elle flotte (guidée vers l'adversaire le plus proche), puis, une fois quelqu'un
## capturé, elle monte en l'emportant, immobile et sans défense, et éclate en le projetant
func _porter(delta: float) -> void:
	if eclate:
		duree -= delta
		if duree <= 0.0:
			queue_free()
		return
	if is_instance_valid(cible) and not cible.get("est_elimine"):
		position.y -= montee * delta
		cible.global_position = global_position + Vector2(0.0, -taille_dessin.y * 0.5 + 32.0) # 🫧 au milieu de la bulle
		cible.velocity = Vector2.ZERO
		cible.etourdi = maxf(cible.etourdi, 0.3)
		cible.etat = "ejecte"
		capture_duree -= delta
		if capture_duree <= 0.0:
			_eclater()
		return
	if guidage > 0.0:
		_guider(delta)
	position += vitesse * delta
	duree -= delta
	if duree <= 0.0:
		_eclater()


func _eclater() -> void:
	eclate = true
	duree = 0.25
	if sprite_anime != null and cadres != null and cadres.get_frame_count(animation) > 1:
		sprite_anime.frame = 1
	if is_instance_valid(cible) and not cible.get("est_elimine"):
		cible.etourdi = 0.0
		cible.invulnerable = 0.0
		cible.subir_coup(degats, 1 if cible.global_position.x >= global_position.x - 1.0 else -1, angle, force, proprietaire)
	cible = null


## 🦋 Tourne la vitesse vers l'adversaire le plus proche, d'au plus « guidage » radians par seconde
func _guider(delta: float) -> void:
	var plus_proche: Node2D = null
	var distance := INF
	for n in get_tree().get_nodes_in_group("joueurs"):
		if n == proprietaire or n in touches or n.get("est_elimine"):
			continue
		if proprietaire != null and proprietaire.has_method("est_allie") and proprietaire.est_allie(n):
			continue
		var d: float = global_position.distance_to(n.global_position)
		if d < distance:
			distance = d
			plus_proche = n
	if plus_proche == null or vitesse.length() < 1.0:
		return
	var voulu: Vector2 = plus_proche.global_position + Vector2(0.0, -45.0) - (global_position + Vector2(0.0, -12.0))
	vitesse = Vector2.from_angle(rotate_toward(vitesse.angle(), voulu.angle(), guidage * delta)) * vitesse.length()


func _sur_corps(corps: Node) -> void:
	if miroir or corps == proprietaire or corps.get("est_elimine") == true: # (le sol n'a pas ce champ : null)
		return # 👻 (un éliminé invisible n'arrête rien ; un miroir ne frappe pas)
	if porteur:
		# 🫧 Capture du premier adversaire touché (pas un coéquipier)
		if eclate or cible != null or not corps.has_method("subir_coup") or corps.get("est_elimine"):
			return
		if proprietaire != null and proprietaire.has_method("est_allie") and proprietaire.est_allie(corps):
			return
		if corps.get("invulnerable") != null and corps.invulnerable > 0.0:
			return
		cible = corps
		if corps.get("objet_tenu") != null:
			corps.objet_tenu.lacher()
			corps.objet_tenu = null
		Sons.jouer_ou("bulle", "eau")
		return
	if delai_retouche > 0.0:
		if derniers_coups.has(corps) and age - float(derniers_coups[corps]) < delai_retouche:
			return # 🛡️ trop tôt pour retoucher le même
	elif corps in touches:
		return
	if proprietaire != null and proprietaire.has_method("est_allie") and proprietaire.est_allie(corps):
		return # 🤝 traverse les coéquipiers
	if corps.get("invulnerable") != null and float(corps.invulnerable) > 0.0:
		return # ⚔️ comme les coups : un invulnérable n'absorbe pas le projectile destiné à celui derrière
	if corps.has_method("subir_coup"):
		var sens := 1 if vitesse.x >= 0.0 else -1
		if orbite_rayon > 0.0 and is_instance_valid(proprietaire):
			sens = 1 if corps.global_position.x >= proprietaire.global_position.x else -1 # 🛡️ repousse vers l'extérieur
		corps.subir_coup(degats, sens, angle, force, proprietaire)
		touches.append(corps)
		derniers_coups[corps] = age
		if traverse or delai_retouche > 0.0:
			return # 🏹 continue sa route
	queue_free()


# 🌐 --- Jeu en ligne ---------------------------------------------------------------------

func devenir_miroir() -> void:
	miroir = true
	monitoring = false
	monitorable = false


func etat_reseau() -> Array:
	return [global_position, rotation, age, a_eclos, eclate, visible]


func appliquer_etat_reseau(t: Array) -> void:
	if t.size() < 6:
		return
	global_position = t[0]
	rotation = t[1]
	age = t[2]
	if bool(t[3]) and not a_eclos and sprite_anime != null and cadres != null and cadres.get_frame_count(animation) > 1:
		sprite_anime.frame = 1 # 🌿 la racine s'ouvre
	a_eclos = t[3]
	if bool(t[4]) and not eclate and porteur and sprite_anime != null and cadres != null and cadres.get_frame_count(animation) > 1:
		sprite_anime.frame = 1 # 🫧 la bulle éclate
	eclate = t[4]
	visible = t[5]


## 🏹 Petites particules laissées derrière le projectile dessiné par code
func _creer_trainee() -> void:
	var trainee := CPUParticles2D.new()
	trainee.name = "Trainee"
	trainee.position = centre
	trainee.amount = int(18 * taille)
	trainee.lifetime = 0.35
	trainee.direction = -vitesse.normalized() if vitesse.length() > 1.0 else Vector2.UP
	trainee.spread = 25.0
	trainee.initial_velocity_min = 60.0
	trainee.initial_velocity_max = 140.0
	trainee.gravity = Vector2(0.0, -120.0 if dessin == "boule_de_feu" else 0.0)
	trainee.scale_amount_min = 3.0 * taille
	trainee.scale_amount_max = 6.0 * taille
	match dessin:
		"boule_de_feu":
			trainee.color = Color(1.0, 0.55, 0.1, 0.9)
		"orbe_ultime":
			trainee.color = Color(0.75, 0.5, 1.0, 0.85)
		_:
			trainee.color = Color(couleur.lightened(0.4), 0.8)
	add_child(trainee)


func _draw() -> void:
	if not par_code:
		return
	match dessin:
		"boule_de_feu":
			_dessiner_boule_de_feu()
		"orbe_ultime":
			_dessiner_orbe_ultime()
		_:
			_dessiner_orbe()


## 🎨 Une couleur du dessin, décalée comme le lanceur l'est dans sa couleur n
func _t(c: Color) -> Color:
	if is_zero_approx(decalage_teinte):
		return c
	return Color.from_hsv(fposmod(c.h + decalage_teinte, 1.0), c.s, c.v, c.a)


## 🔥 Boule de feu : cœur blanc-jaune, flammes orange qui s'étirent vers l'arrière, halo rouge
func _dessiner_boule_de_feu() -> void:
	var arriere := -vitesse.normalized() if vitesse.length() > 1.0 else Vector2.ZERO
	draw_circle(centre, (27.0 + sin(temps * 30.0) * 2.0) * taille, _t(Color(1.0, 0.25, 0.05, 0.22)))
	var flammes := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		var direction := Vector2(cos(a), sin(a))
		var rayon := 15.0 + 2.5 * sin(temps * 40.0 + i * 2.1)
		# 🔥 Les flammes du côté arrière s'allongent et vacillent
		var etirement := maxf(0.0, direction.dot(arriere))
		rayon += 18.0 * etirement * (0.7 + 0.3 * sin(temps * 55.0 + i * 1.7))
		flammes.append(centre + direction * rayon * taille)
	draw_colored_polygon(flammes, _t(Color(1.0, 0.42, 0.08)))
	draw_circle(centre, 10.5 * taille, _t(Color(1.0, 0.8, 0.2)))
	draw_circle(centre, 5.5 * taille, _t(Color(1.0, 0.98, 0.8)))


## 🔮 Orbe magique géant de l'ultime : cœur violet, pointes qui tournent, halo
func _dessiner_orbe_ultime() -> void:
	var violet := _t(Color("b57cff"))
	draw_circle(centre, (46.0 + sin(temps * 12.0) * 4.0) * taille, Color(violet, 0.2))
	var pointes := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0 + temps * 6.0
		var rayon := (34.0 if i % 2 == 0 else 24.0) * taille
		pointes.append(centre + Vector2(cos(a), sin(a)) * rayon)
	draw_colored_polygon(pointes, Color(violet, 0.85))
	draw_circle(centre, 18.0 * taille, _t(Color("d8bfff")))
	draw_circle(centre, 8.0 * taille, Color(1.0, 1.0, 1.0, 0.95))


## 🔮 Orbe lumineux dans la couleur du personnage, avec un halo et un reflet
func _dessiner_orbe() -> void:
	var teinte := couleur.lightened(0.3)
	draw_circle(centre, (22.0 + sin(temps * 20.0) * 2.0) * taille, Color(teinte.r, teinte.g, teinte.b, 0.22))
	draw_circle(centre, 13.0 * taille, teinte)
	draw_circle(centre, 13.0 * taille, Color(0.1, 0.08, 0.15, 0.8), false, 2.0)
	draw_circle(centre + Vector2(-4.0, -4.0) * taille, 3.5 * taille, Color(1.0, 1.0, 1.0, 0.85))
