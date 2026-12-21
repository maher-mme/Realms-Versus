extends Node2D
## 🌋 Événement propre à chaque terrain, qui revient toutes les 18 à 28 secondes après
## une alerte d'une seconde (voir TYPES) :
##  - grotte : une stalactite se fissure au plafond puis tombe, blesse qui est dessous,
##    et vole en éclats au sol ;
##  - île inondée : une vague traverse le plateau d'un bout à l'autre et pousse tout le monde ;
##  - neige : une rafale de vent pousse tout le monde d'un côté pendant deux secondes ;
##  - château noir : le lustre tremble, tombe au milieu de la salle, puis remonte.
## Créé par scripts/combat/combat.gd (dans Monde2D) ; les poussées passent par Personnage.poussee.

const TYPES := {"grotte": "stalactite", "ile_inondee": "vague", "neige": "rafale", "chateau_noir": "lustre"}
const PREMIER := 14.0
const INTERVALLE := Vector2(18.0, 28.0)
const DUREE_ALERTE := 1.0

var type := ""
var combat: Node = null ## scripts/combat/combat.gd : k (pixels par unité), bord, hud
var k := 48.0
var bord := 576.0
var attente := PREMIER
var phase := "" ## "" (rien), "alerte", "action", "retour" (le lustre remonte)
var temps := 0.0
var rng := RandomNumberGenerator.new()
# 🌋 État de l'événement en cours
var x_cible := 0.0
var y_stalactite := 0.0
var sens := 1
var touches: Array = []
var x_vague := 0.0
var lustre: Node3D = null
var lustre_depart := Vector3.ZERO
var tween_lustre: Tween = null
var rafale_traits: Array = [] ## [position, longueur, vitesse]


func _ready() -> void:
	rng.randomize()
	z_index = 5
	if combat != null:
		k = combat.k
		bord = combat.bord
	if type == "lustre":
		var arene: Node = null
		if combat != null:
			arene = combat.get_node_or_null("Arene")
		if arene != null:
			lustre = arene.find_child("Lustre", true, false)
		if lustre != null:
			lustre_depart = lustre.position


func _physics_process(delta: float) -> void:
	if phase == "":
		attente -= delta
		if attente <= 0.0:
			_declencher()
		return
	temps += delta
	match type:
		"stalactite":
			_stalactite(delta)
		"vague":
			_vague(delta)
		"rafale":
			_rafale(delta)
		"lustre":
			_lustre(delta)
	queue_redraw()


func _declencher() -> void:
	phase = "alerte"
	temps = 0.0
	touches.clear()
	match type:
		"stalactite":
			x_cible = rng.randf_range(-0.75 * bord, 0.75 * bord)
			Sons.jouer("eclat_glace", -4.0)
		"vague":
			sens = 1 if rng.randf() < 0.5 else -1
			x_vague = -sens * (bord + 260.0)
			Sons.jouer("eau", -2.0)
		"rafale":
			sens = 1 if rng.randf() < 0.5 else -1
			rafale_traits.clear()
			var centre := _centre_camera()
			for i in 36:
				rafale_traits.append([centre + Vector2(rng.randf_range(-900.0, 900.0), rng.randf_range(-520.0, 420.0)), rng.randf_range(40.0, 140.0), rng.randf_range(900.0, 1500.0)])
			Sons.jouer("plume", -2.0)
		"lustre":
			if lustre == null:
				phase = ""
				attente = rng.randf_range(INTERVALLE.x, INTERVALLE.y)
				return
			Sons.jouer("ancre", -8.0)


func _terminer() -> void:
	phase = ""
	attente = rng.randf_range(INTERVALLE.x, INTERVALLE.y)
	for p in _joueurs():
		p.poussee = Vector2.ZERO
	queue_redraw()


func _joueurs() -> Array:
	var liste: Array = []
	for p in get_tree().get_nodes_in_group("joueurs"):
		if p is Personnage and not p.est_elimine:
			liste.append(p)
	return liste


func _centre_camera() -> Vector2:
	if combat != null and combat.get("camera") != null:
		return combat.camera.get_screen_center_position()
	return Vector2.ZERO


func _eclair(couleur: Color) -> void:
	if combat != null and combat.get("hud") != null and combat.hud.has_method("eclair"):
		combat.hud.eclair(couleur)


# 🌋 --- Stalactite (grotte) -------------------------------------------------------------

func _stalactite(delta: float) -> void:
	var y_plafond := -10.0 * k
	if phase == "alerte":
		if temps >= DUREE_ALERTE:
			phase = "action"
			y_stalactite = y_plafond
		return
	y_stalactite += 1500.0 * delta
	var zone := Rect2(x_cible - 18.0, y_stalactite - 80.0, 36.0, 84.0)
	for p in _joueurs():
		if touches.has(p):
			continue
		if zone.intersects(p.rect_corps()):
			touches.append(p)
			p.subir_coup(10.0, 1 if p.global_position.x >= x_cible else -1, 70.0, 1.2, null)
	if y_stalactite >= 0.0:
		_eclats(Vector2(x_cible, -6.0), Color(0.78, 0.72, 0.86), 22)
		Sons.jouer("coup_fort", -2.0)
		_terminer()


# 🌊 --- Vague (île inondée) -------------------------------------------------------------

func _vague(delta: float) -> void:
	if phase == "alerte":
		if temps >= DUREE_ALERTE:
			phase = "action"
		return
	x_vague += sens * 820.0 * delta
	var zone := Rect2(x_vague - 90.0, -170.0, 180.0, 180.0)
	for p in _joueurs():
		if zone.intersects(p.rect_corps()):
			p.poussee = Vector2(sens * 2600.0, -300.0)
			if not touches.has(p):
				touches.append(p)
				p.subir_coup(4.0, sens, 28.0, 0.55, null)
		else:
			p.poussee = Vector2.ZERO
	if absf(x_vague) > bord + 300.0:
		_terminer()


# 🌬️ --- Rafale (neige) ----------------------------------------------------------------

func _rafale(delta: float) -> void:
	if phase == "alerte":
		if temps >= 0.8:
			phase = "action"
		return
	var force := 1500.0 if temps < 3.1 else 0.0
	for p in _joueurs():
		p.poussee = Vector2(sens * force, 0.0)
	var centre := _centre_camera()
	for t in rafale_traits:
		t[0].x += sens * t[2] * delta
		if absf(t[0].x - centre.x) > 1000.0:
			t[0].x = centre.x - sens * 980.0
			t[0].y = centre.y + rng.randf_range(-520.0, 420.0)
	if temps >= 3.3:
		_terminer()


# 🕯️ --- Lustre (château noir) ---------------------------------------------------------

func _lustre(_delta: float) -> void:
	if lustre == null:
		_terminer()
		return
	match phase:
		"alerte":
			# 🕯️ Il tremble au bout de sa chaîne
			lustre.position = lustre_depart + Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.05, 0.05)) * (temps / DUREE_ALERTE + 0.3)
			if temps >= 1.2:
				phase = "action"
				temps = 0.0
				tween_lustre = create_tween()
				tween_lustre.tween_property(lustre, "position", Vector3(lustre_depart.x, 1.2, lustre_depart.z), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween_lustre.tween_callback(_impact_lustre)
		"action":
			pass # 🕯️ la chute, menée par le tween ; _impact_lustre prend la suite
		"retour":
			if temps >= 2.0 and tween_lustre == null:
				tween_lustre = create_tween()
				tween_lustre.tween_property(lustre, "position", lustre_depart, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tween_lustre.tween_callback(func() -> void:
					tween_lustre = null
					_terminer()
				)


func _impact_lustre() -> void:
	var zone := Rect2(-1.7 * k, -2.6 * k, 3.4 * k, 2.7 * k)
	for p in _joueurs():
		if zone.intersects(p.rect_corps()):
			p.subir_coup(14.0, 1 if p.global_position.x >= 0.0 else -1, 60.0, 1.5, null)
	_eclats(Vector2(0.0, -8.0), Color(1.0, 0.82, 0.45), 30)
	Sons.jouer("coup_fort")
	_eclair(Color(1.0, 0.9, 0.7, 0.35))
	phase = "retour"
	temps = 0.0
	tween_lustre = null


# 🌋 --- Dessin et particules ----------------------------------------------------------

func _eclats(pos: Vector2, couleur: Color, nombre: int) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = nombre
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.7
	p.direction = Vector2(0.0, -1.0)
	p.spread = 70.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0.0, 900.0)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	p.color = couleur
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _draw() -> void:
	if phase == "":
		return
	match type:
		"stalactite":
			var y_plafond := -10.0 * k
			if phase == "alerte":
				# 🌋 Fissures qui s'ouvrent au plafond, et un filet de poussière qui tombe
				var a := 0.4 + 0.6 * (temps / DUREE_ALERTE)
				for i in 5:
					var angle := PI * 0.5 + (i - 2) * 0.35 + sin(temps * 9.0 + i) * 0.05
					var longueur := 18.0 + i * 7.0 + temps * 20.0
					draw_line(Vector2(x_cible, y_plafond), Vector2(x_cible, y_plafond) + Vector2(cos(angle), sin(angle)) * longueur, Color(0.1, 0.06, 0.12, a), 2.0)
				for i in 6:
					var y := y_plafond + fposmod(temps * 420.0 + i * 70.0, 10.0 * k)
					draw_circle(Vector2(x_cible + sin(i * 2.1) * 10.0, y), 2.0, Color(0.85, 0.8, 0.9, 0.5 * a))
			else:
				var pointe := Vector2(x_cible, y_stalactite)
				var corps := PackedVector2Array([pointe, pointe + Vector2(-20.0, -84.0), pointe + Vector2(0.0, -96.0), pointe + Vector2(20.0, -84.0)])
				draw_colored_polygon(corps, Color(0.6, 0.54, 0.68))
				draw_colored_polygon(PackedVector2Array([pointe, pointe + Vector2(-8.0, -70.0), pointe + Vector2(-20.0, -84.0)]), Color(0.76, 0.7, 0.84))
				draw_polyline(corps + PackedVector2Array([pointe]), Color(0.2, 0.14, 0.26), 2.0)
		"vague":
			var x := x_vague if phase == "action" else -sens * (bord + 60.0)
			var hauteur := 150.0 if phase == "action" else 30.0 + 60.0 * (temps / DUREE_ALERTE)
			var crete := PackedVector2Array()
			var base_gauche := Vector2(x - sens * 160.0, 0.0)
			crete.append(base_gauche)
			for i in 13:
				var t := float(i) / 12.0
				var px := x - sens * 160.0 + sens * 320.0 * t
				var h := hauteur * sin(t * PI) * (1.0 + 0.12 * sin(temps * 14.0 + i))
				crete.append(Vector2(px, -h))
			crete.append(Vector2(x + sens * 160.0, 0.0))
			draw_colored_polygon(crete, Color(0.2, 0.5, 0.95, 0.55))
			var ecume := PackedVector2Array()
			for i in 13:
				var t := float(i) / 12.0
				var px := x - sens * 160.0 + sens * 320.0 * t
				ecume.append(Vector2(px, -hauteur * sin(t * PI) * (1.0 + 0.12 * sin(temps * 14.0 + i))))
			draw_polyline(ecume, Color(1.0, 1.0, 1.0, 0.85), 6.0)
		"rafale":
			var a := 0.35 if phase == "action" else 0.15
			for t in rafale_traits:
				var p: Vector2 = t[0]
				draw_line(p, p + Vector2(sens * t[1], 0.0), Color(1.0, 1.0, 1.0, a), 2.0)
		"lustre":
			if phase == "action" or phase == "alerte":
				# 🕯️ L'ombre du lustre grandit au sol là où il va tomber
				var r := (0.5 + temps * 0.5) * k * (1.6 if phase == "action" else 0.9)
				draw_circle(Vector2(0.0, -2.0), r, Color(0.0, 0.0, 0.0, 0.22))
