extends Node2D
## ✨ Dessine sur le combattant les effets des objets (voir Personnage.effets) : bulle du
## bouclier de cristal, plume et souffle de la plume de vent, ancre qui traîne au bout de
## son fil, slime de la bombe, bloc de glace, sablier de la lenteur.
## Enfant du personnage, dessiné par-dessus son sprite.

const LONGUEUR_FIL := 90.0
## 🤝 Couleur des équipes en 2 contre 2 (voir aussi hud_combat.gd)
const COULEURS_EQUIPES := {1: Color("e0362e"), 2: Color("3f8cff")}
## 🤖 Couleur de chaque niveau de bot (voir aussi TEINTES dans scripts/menus/menu.gd)
const TEINTES_NIVEAUX := [Color("6cc24a"), Color("b8d13a"), Color("f2c14e"), Color("e0442e"), Color("b23ae0")]

var perso: Node2D
var temps := 0.0
var ancre_pos := Vector2.ZERO ## position de l'ancre dans le monde
var ancre_active := false


func _ready() -> void:
	perso = get_parent()
	z_index = 2


func _process(delta: float) -> void:
	temps += delta
	if perso.a_effet("ancre"):
		var regard: int = perso.regard
		var main: Vector2 = perso.global_position + Vector2(regard * 14.0, -46.0)
		if not ancre_active:
			ancre_pos = main + Vector2(-regard * 20.0, 20.0)
			ancre_active = true
		# ⚓ L'ancre traîne derrière sur le sol, ou pend sous le personnage en l'air
		var repos: Vector2
		if perso.is_on_floor():
			repos = perso.global_position + Vector2(-regard * 52.0, 0.0)
		else:
			repos = perso.global_position + Vector2(-regard * 18.0, 64.0)
		ancre_pos = ancre_pos.lerp(repos, minf(1.0, 6.0 * delta))
		if main.distance_to(ancre_pos) > LONGUEUR_FIL:
			ancre_pos = main + (ancre_pos - main).normalized() * LONGUEUR_FIL
	else:
		ancre_active = false
	queue_redraw()


func _draw() -> void:
	var regard: int = perso.regard
	if not perso.ia and not perso.mannequin:
		# 🔻 Flèche au-dessus des joueurs humains : rouge pour le joueur 1, bleue pour le 2
		_dessiner_fleche(Color("e0362e") if perso.joueur == 1 else Color("3f8cff"))
	elif perso.numero_bot > 0:
		_dessiner_badge_bot()
	if perso.ultime_tenue > 0.0 and String(perso.ultime_config.get("type", "autour")) == "devant":
		_dessiner_rayon() # 💥 (un ultime prolongé « autour », comme le trou noir, n'a pas de faisceau)
	if perso.onde_temps >= 0.0:
		_dessiner_onde()
	elif perso.ultime_pret:
		_dessiner_aura()
	if perso.etat == "garde":
		_dessiner_garde()
	if perso.etat == "special_cote" and perso.ruee_special_cote and String(perso.effet_ruee) == "feu" and perso.frame < 26:
		_dessiner_feu_ruee(regard)
	if perso.noyade:
		_dessiner_mousse()
	if perso.trou_noir > 0.0:
		_dessiner_trou_noir()
	if perso.a_effet("colle"):
		_dessiner_colle()
	if perso.a_effet("ancre") and ancre_active:
		_dessiner_ancre(regard)
	if perso.a_effet("gele"):
		_dessiner_glace()
	if perso.a_effet("bouclier"):
		_dessiner_bouclier()
	if perso.a_effet("plume"):
		_dessiner_plume()
	if perso.a_effet("lent"):
		_dessiner_sablier()


## 🔥 Ruée enflammée : traînée de flammes derrière le corps, langues de feu tout autour et
## braises qui s'envolent ; les couleurs suivent la couleur n du personnage
func _dessiner_feu_ruee(regard: int) -> void:
	var n: int = perso.variante
	var rouge := Personnage.couleur_variante(Color(1.0, 0.25, 0.05), n)
	var orange := Personnage.couleur_variante(Color(1.0, 0.45, 0.08), n)
	var jaune := Personnage.couleur_variante(Color(1.0, 0.82, 0.25), n)
	var corps := Vector2(0.0, -50.0)
	var avancee := minf(float(perso.frame) / 6.0, 1.0) # 🔥 le feu s'allume sur les premières images
	# 🔥 Traînée derrière : trois langues de plus en plus longues
	for k in 3:
		var longueur := (70.0 + 30.0 * float(k)) * avancee * (0.85 + 0.15 * sin(temps * 45.0 + float(k) * 2.0))
		var y := corps.y + (float(k) - 1.0) * 22.0
		var pointe := Vector2(-regard * longueur, y + sin(temps * 30.0 + float(k)) * 6.0)
		var base_haut := Vector2(-regard * 10.0, y - 14.0)
		var base_bas := Vector2(-regard * 10.0, y + 14.0)
		draw_colored_polygon(PackedVector2Array([base_haut, pointe, base_bas]), Color(orange if k != 1 else jaune, 0.75))
	# 🔥 Langues de feu tout autour du corps
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		var r := 48.0 + 14.0 * sin(temps * 40.0 + float(i) * 2.3)
		if i % 2 == 1:
			r *= 0.72
		pts.append(corps + Vector2(cos(a), sin(a)) * r * avancee)
	draw_colored_polygon(pts, Color(rouge, 0.35))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(jaune, 0.7), 3.0, true)
	# 🔥 Braises
	for i in 6:
		var phase := fmod(temps * 2.5 + float(i) * 0.37, 1.0)
		var p := corps + Vector2(-regard * (20.0 + 90.0 * phase) + sin(float(i) * 3.0 + temps * 9.0) * 8.0, -10.0 - 40.0 * phase + float(i % 3) * 14.0)
		draw_circle(p, (4.0 - 3.0 * phase) * avancee, Color(jaune, 1.0 - phase))


## 🕳️ Le trou noir de l'aimant d'ombre : disque noir, anneaux violets qui tournent et se resserrent,
## halo sombre autour, le tout qui s'ouvre puis se referme
func _dessiner_trou_noir() -> void:
	var duree: float = 1.1
	var t: float = clampf(perso.trou_noir / duree, 0.0, 1.0)
	var ouverture: float = sin(t * PI) # 0 → 1 → 0
	var centre := Vector2(0.0, -50.0)
	var rayon := 70.0 * (0.4 + 0.6 * ouverture)
	draw_circle(centre, rayon * 2.2, Color(0.2, 0.05, 0.3, 0.18 * ouverture))
	draw_circle(centre, rayon * 1.5, Color(0.3, 0.1, 0.5, 0.25 * ouverture))
	for k in 4:
		var r := rayon * (1.6 - 0.3 * k) + sin(temps * 6.0 + k) * 4.0
		var debut := -temps * (3.0 + k) + k * 1.3
		draw_arc(centre, r, debut, debut + 2.4, 24, Color(0.75, 0.4, 1.0, (0.35 + 0.15 * k) * ouverture), 4.0 - k * 0.6)
	draw_circle(centre, rayon, Color(0.02, 0.0, 0.05, 0.95 * ouverture))
	draw_arc(centre, rayon, 0.0, TAU, 40, Color(0.85, 0.5, 1.0, 0.9 * ouverture), 3.0)
	# ✨ Étincelles happées vers le centre
	for k in 10:
		var p: float = fmod(temps * 1.6 + k * 0.1, 1.0)
		var a: float = k * 0.63 + temps * 2.0
		var d := rayon * 2.4 * (1.0 - p)
		draw_circle(centre + Vector2(cos(a), sin(a)) * d, 2.5 * (1.0 - p) + 0.5, Color(0.9, 0.7, 1.0, 0.8 * ouverture * p))


## 🌊 Il se noie : bulles qui montent vers la surface, mousse blanche à la surface
func _dessiner_mousse() -> void:
	var surface: float = perso.zone_eau.position.y - perso.global_position.y
	for k in 8:
		var t := fmod(temps * 1.3 + k * 0.37, 1.0)
		var x := sin(k * 2.1 + temps * 2.0) * 16.0 + (k % 3 - 1) * 10.0
		var y := -36.0 - t * 90.0
		if y > surface:
			draw_circle(Vector2(x, y), 2.5 + 2.0 * (k % 3) * (1.0 - t), Color(0.9, 0.97, 1.0, 0.85 * (1.0 - t)))
	for k in 6:
		var x := -36.0 + k * 14.0 + sin(temps * 3.0 + k * 1.7) * 4.0
		draw_circle(Vector2(x, surface), 5.0 + 2.0 * (k % 2) + sin(temps * 5.0 + k) * 1.5, Color(1.0, 1.0, 1.0, 0.75))


## 💥 Onde de l'ultime, dans la couleur du personnage : anneaux qui s'élargissent tout autour
## (type « autour »), ou éventail qui s'ouvre devant lui (type « devant »), puis s'effacent
func _dessiner_onde() -> void:
	var cfg: Dictionary = perso.ultime_config
	var teinte := Color(String(cfg.get("couleur", "ffd94d")))
	var t: float = clampf(perso.onde_temps / perso.ULTIME_DUREE, 0.0, 1.0)
	var centre := Vector2(0.0, -45.0)
	var alpha := 1.0 - t
	if String(cfg.get("type", "autour")) == "devant": # (les autres types : l'anneau tout autour)
		var z: Array = cfg.get("zone", [10, -300, 320, 300])
		var rayon: float = 30.0 + t * (float(z[2]) + 40.0)
		var regard: int = perso.regard
		var debut: float = (PI if regard < 0 else 0.0) - 1.1
		var eventail := PackedVector2Array([centre])
		for i in 17:
			var a := debut + 2.2 * i / 16.0
			eventail.append(centre + Vector2(cos(a), sin(a)) * rayon)
		draw_colored_polygon(eventail, Color(teinte, 0.16 * alpha))
		draw_arc(centre, rayon, debut, debut + 2.2, 32, Color(teinte, alpha), 10.0 * alpha + 2.0)
		draw_arc(centre, rayon * 0.75, debut, debut + 2.2, 32, Color(teinte.lightened(0.35), 0.7 * alpha), 5.0 * alpha + 1.0)
	else:
		var rayon: float = 40.0 + t * (float(cfg.get("rayon", perso.ULTIME_RAYON)) + 60.0)
		draw_circle(centre, rayon, Color(teinte, 0.18 * alpha))
		draw_arc(centre, rayon, 0.0, TAU, 64, Color(teinte.lightened(0.2), alpha), 10.0 * alpha + 2.0)
		draw_arc(centre, rayon * 0.78, 0.0, TAU, 64, Color(teinte.darkened(0.15), 0.7 * alpha), 5.0 * alpha + 1.0)
	if t < 0.3:
		# 💥 Flash au départ
		draw_circle(centre, 70.0 * (1.0 - t / 0.3), Color(1.0, 1.0, 0.9, 0.8 * (1.0 - t / 0.3)))


## 💥 Ultime prolongé (type « devant ») : la zone du rayon scintille et des éclats filent
## le long du rayon tant qu'il est tenu, par-dessus l'image dessinée par l'auteur
func _dessiner_rayon() -> void:
	var cfg: Dictionary = perso.ultime_config
	var teinte := Color(String(cfg.get("couleur", "ffd94d")))
	var z: Array = cfg.get("zone", [10, -300, 320, 300])
	var regard: int = perso.regard
	var x0: float = float(z[0]) if regard > 0 else -float(z[0]) - float(z[2])
	var rect := Rect2(x0, float(z[1]), float(z[2]), float(z[3])).grow_individual(0.0, 30.0, 0.0, 10.0)
	var pulsation := 0.5 + 0.5 * sin(temps * 28.0)
	draw_rect(rect.grow(-16.0), Color(teinte, 0.08 + 0.07 * pulsation))
	for i in 7:
		var avancee := fposmod(temps * 1100.0 + i * 137.0, rect.size.x)
		var x := rect.position.x + (avancee if regard > 0 else rect.size.x - avancee)
		var y := rect.position.y + rect.size.y * fposmod(0.2 + i * 0.13 + sin(temps * 3.0 + i) * 0.05, 1.0)
		draw_line(Vector2(x, y), Vector2(x - regard * 46.0, y), Color(teinte.lightened(0.5), 0.85), 3.0)


## 💎 Ultime prêt : une aura de la couleur du personnage (sa couleur la plus présente) qui
## respire autour de lui, avec des étincelles qui montent
func _dessiner_aura() -> void:
	var teinte: Color = perso.couleur
	var hauteur_corps := 95.0
	if perso.forme != null and perso.forme.shape is RectangleShape2D:
		hauteur_corps = perso.forme.shape.size.y
	var centre := Vector2(0.0, -hauteur_corps * 0.5)
	var pulsation := sin(temps * 4.0)
	draw_circle(centre, hauteur_corps * 0.78 + pulsation * 5.0, Color(teinte, 0.08))
	draw_circle(centre, hauteur_corps * 0.6 + pulsation * 4.0, Color(teinte, 0.13))
	draw_arc(centre, hauteur_corps * 0.7 + pulsation * 5.0, 0.0, TAU, 48, Color(teinte.lightened(0.3), 0.45), 3.0)
	for i in 7:
		var phase := fposmod(temps * 0.7 + i * 0.143, 1.0)
		var x := sin(i * 2.4 + temps * 1.3) * hauteur_corps * 0.45
		var y := -phase * hauteur_corps * 1.3
		draw_circle(Vector2(x, y), 3.0 * (1.0 - phase) + 1.0, Color(teinte.lightened(0.5), 0.8 * (1.0 - phase)))


## 🛡️ Garde : bulle ronde de la couleur du personnage, qui rétrécit et pâlit à mesure que la
## garde s'use, avec un petit arc d'endurance au-dessus
func _dessiner_garde() -> void:
	var teinte: Color = perso.couleur
	var hauteur_corps := 95.0
	if perso.forme != null and perso.forme.shape is RectangleShape2D:
		hauteur_corps = perso.forme.shape.size.y
	var centre := Vector2(0.0, -hauteur_corps * 0.5)
	var e: float = clampf(perso.endurance_garde, 0.0, 1.0)
	var rayon := (hauteur_corps * 0.62 + 10.0) * (0.55 + 0.45 * e) + sin(temps * 9.0) * 1.5
	draw_circle(centre, rayon, Color(teinte.lightened(0.3), 0.2 + 0.12 * e))
	draw_arc(centre, rayon, 0.0, TAU, 48, Color(teinte.lightened(0.5), 0.85), 3.0)
	draw_arc(centre, rayon - 6.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.25), 1.5)
	draw_circle(centre + Vector2(-rayon * 0.4, -rayon * 0.4), 4.0, Color(1.0, 1.0, 1.0, 0.6))
	if e < 0.98:
		draw_arc(centre, rayon + 8.0, -PI * 0.5 - PI * 0.9 * e, -PI * 0.5 + PI * 0.9 * e, 24, Color(1.0, 0.9, 0.5, 0.9), 3.0)


## 🔻 Flèche qui pointe vers le bas au-dessus de la tête, et qui flotte doucement
func _dessiner_fleche(teinte: Color) -> void:
	var hauteur_corps := 95.0
	if perso.forme != null and perso.forme.shape is RectangleShape2D:
		hauteur_corps = perso.forme.shape.size.y
	var y := -hauteur_corps - 30.0 + sin(temps * 4.0) * 4.0
	var contour := Color(0.1, 0.02, 0.02)
	var pointe := PackedVector2Array([Vector2(0.0, y + 14.0), Vector2(-13.0, y - 2.0), Vector2(13.0, y - 2.0)])
	var tige := PackedVector2Array([Vector2(-5.0, y - 2.0), Vector2(5.0, y - 2.0), Vector2(5.0, y - 18.0), Vector2(-5.0, y - 18.0)])
	draw_colored_polygon(pointe, teinte)
	draw_colored_polygon(tige, teinte)
	draw_polyline(pointe + PackedVector2Array([pointe[0]]), contour, 2.0)
	draw_polyline(PackedVector2Array([tige[0], tige[3], tige[2], tige[1]]), contour, 2.0)


## 🤖 Pastille au-dessus d'un bot : son numéro, dans la couleur de son niveau (les mêmes
## couleurs que la jauge du menu, du vert au violet)
func _dessiner_badge_bot() -> void:
	var hauteur_corps := 95.0
	if perso.forme != null and perso.forme.shape is RectangleShape2D:
		hauteur_corps = perso.forme.shape.size.y
	var centre := Vector2(0.0, -hauteur_corps - 26.0)
	var teinte: Color = TEINTES_NIVEAUX[clampi(perso.niveau_ia, 0, TEINTES_NIVEAUX.size() - 1)]
	draw_circle(centre, 13.0, teinte)
	# 🤝 En équipes, l'anneau prend la couleur de l'équipe
	var anneau: Color = COULEURS_EQUIPES.get(perso.equipe, Color(0.1, 0.05, 0.12))
	draw_circle(centre, 13.0, anneau, false, 3.5 if perso.equipe != 0 else 2.0)
	var police := ThemeDB.fallback_font
	var texte := str(perso.numero_bot)
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(police, centre + Vector2(-largeur * 0.5, 6.0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


## 💎 Bulle de cristal à facettes autour du corps
func _dessiner_bouclier() -> void:
	var centre := Vector2(0.0, -46.0)
	var rayon := 60.0 + sin(temps * 3.0) * 2.0
	var sommets := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(-90.0 + 60.0 * i)
		sommets.append(centre + Vector2(cos(a), sin(a)) * rayon)
	draw_colored_polygon(sommets, Color(0.55, 0.9, 1.0, 0.16))
	# 💎 Contour plus épais tant qu'il peut encore annuler deux coups
	draw_polyline(sommets + PackedVector2Array([sommets[0]]), Color(0.7, 0.95, 1.0, 0.75), 4.0 if perso.bouclier_coups >= 2 else 2.0)
	for s in sommets:
		draw_line(centre, s, Color(1.0, 1.0, 1.0, 0.18), 1.0)
	draw_circle(centre + Vector2(-rayon * 0.45, -rayon * 0.45), 4.0, Color(1.0, 1.0, 1.0, 0.7))


## 🪶 Petite plume au-dessus de la tête, et souffles qui tournent
func _dessiner_plume() -> void:
	var d := Vector2(0.0, -112.0 + sin(temps * 2.5) * 3.0)
	var base := d + Vector2(-6.0, 0.0)
	var pointe := d + Vector2(6.0, -20.0)
	var direction := (pointe - base).normalized()
	var normale := Vector2(-direction.y, direction.x)
	var contour := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		contour.append(base + (pointe - base) * t + normale * sin(t * PI) * 4.5)
	for i in range(6, -1, -1):
		var t := i / 6.0
		contour.append(base + (pointe - base) * t - normale * sin(t * PI) * 3.5)
	draw_colored_polygon(contour, Color("eef7ff"))
	draw_line(base, pointe, Color("b9cfe0"), 1.5)
	var souffle := Color(1.0, 1.0, 1.0, 0.5)
	draw_arc(d + Vector2(0.0, -8.0), 22.0, temps * 3.0, temps * 3.0 + 1.2, 8, souffle, 1.5)
	draw_arc(d + Vector2(0.0, -8.0), 28.0, -temps * 2.2, -temps * 2.2 + 0.9, 8, souffle, 1.5)


## ⚓ Fil qui pend de la main jusqu'à l'ancre, et l'ancre elle-même
func _dessiner_ancre(regard: int) -> void:
	var main := Vector2(regard * 14.0, -46.0)
	var a := to_local(ancre_pos)
	var milieu := (main + a) * 0.5 + Vector2(0.0, 14.0)
	var fil := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		fil.append(main.lerp(milieu, t).lerp(milieu.lerp(a, t), t))
	draw_polyline(fil, Color("d9c8a0"), 2.0)
	var gris := Color("8a8f99")
	var sombre := Color("3a3d45")
	var d := a + Vector2(0.0, 2.0)
	draw_arc(d + Vector2(0.0, -33.0), 4.0, 0.0, TAU, 12, sombre, 3.5)
	draw_line(d + Vector2(0.0, -29.0), d + Vector2(0.0, -4.0), sombre, 6.0)
	draw_line(d + Vector2(0.0, -29.0), d + Vector2(0.0, -4.0), gris, 3.5)
	draw_line(d + Vector2(-10.0, -24.0), d + Vector2(10.0, -24.0), sombre, 5.0)
	draw_line(d + Vector2(-10.0, -24.0), d + Vector2(10.0, -24.0), gris, 3.0)
	draw_arc(d + Vector2(0.0, -14.0), 12.0, deg_to_rad(15.0), deg_to_rad(165.0), 14, sombre, 6.0)
	draw_arc(d + Vector2(0.0, -14.0), 12.0, deg_to_rad(15.0), deg_to_rad(165.0), 14, gris, 3.5)
	draw_colored_polygon(PackedVector2Array([d + Vector2(13.0, -11.0), d + Vector2(17.0, -16.0), d + Vector2(10.0, -16.0)]), gris)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-13.0, -11.0), d + Vector2(-17.0, -16.0), d + Vector2(-10.0, -16.0)]), gris)


## 🟢 Flaque de slime aux pieds et filaments collés aux jambes
func _dessiner_colle() -> void:
	var flaque := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		flaque.append(Vector2(cos(a) * (38.0 + sin(a * 4.0 + temps * 5.0) * 3.0), sin(a) * 9.0 - 1.0))
	draw_colored_polygon(flaque, Color(0.45, 0.9, 0.3, 0.92))
	draw_polyline(flaque + PackedVector2Array([flaque[0]]), Color("1f5a1a"), 2.0)
	var vert := Color("4fb83f")
	for x in [-12.0, 0.0, 11.0]:
		var haut := Vector2(x + sin(temps * 3.0 + x) * 2.0, -22.0 - absf(x) * 0.4)
		draw_line(Vector2(x, 0.0), haut, vert, 4.0)
		draw_circle(haut, 3.5, vert)
	draw_circle(Vector2(-20.0, -6.0), 4.0, vert)
	draw_circle(Vector2(24.0, -5.0), 3.0, vert)


## 🧊 Bloc de glace translucide autour du corps
func _dessiner_glace() -> void:
	var taille := Vector2(56.0, 66.0)
	var centre := Vector2(0.0, -33.0)
	if perso.forme != null and perso.forme.shape is RectangleShape2D:
		taille = perso.forme.shape.size
		centre = perso.forme.position
	var bloc := Rect2(centre - taille * 0.5, taille).grow(8.0)
	draw_rect(bloc, Color(0.75, 0.9, 1.0, 0.5))
	draw_rect(bloc, Color(0.95, 1.0, 1.0, 0.85), false, 2.0)
	draw_line(bloc.position + Vector2(6.0, bloc.size.y * 0.3), bloc.position + Vector2(bloc.size.x * 0.35, 6.0), Color(1.0, 1.0, 1.0, 0.6), 2.0)
	draw_line(bloc.position + Vector2(bloc.size.x * 0.6, bloc.size.y - 6.0), bloc.end - Vector2(6.0, bloc.size.y * 0.35), Color(1.0, 1.0, 1.0, 0.4), 2.0)
	var eclat := 2.0 + sin(temps * 8.0) * 1.0
	var p := bloc.position + Vector2(bloc.size.x * 0.75, bloc.size.y * 0.25)
	draw_line(p + Vector2(-eclat * 2.0, 0.0), p + Vector2(eclat * 2.0, 0.0), Color.WHITE, 1.2)
	draw_line(p + Vector2(0.0, -eclat * 2.0), p + Vector2(0.0, eclat * 2.0), Color.WHITE, 1.2)


## ⏳ Petit sablier au-dessus de la tête
func _dessiner_sablier() -> void:
	var d := Vector2(0.0, -108.0 + sin(temps * 2.0) * 3.0)
	var verre := Color(0.85, 0.95, 1.0, 0.5)
	var sable := Color("e8a43a")
	var haut := PackedVector2Array([d + Vector2(-7.0, -22.0), d + Vector2(7.0, -22.0), d + Vector2(0.0, -12.0)])
	var bas := PackedVector2Array([d + Vector2(0.0, -12.0), d + Vector2(7.0, -2.0), d + Vector2(-7.0, -2.0)])
	draw_colored_polygon(haut, verre)
	draw_colored_polygon(bas, verre)
	draw_colored_polygon(PackedVector2Array([d + Vector2(-5.0, -2.0), d + Vector2(5.0, -2.0), d + Vector2(0.0, -8.0)]), sable)
	draw_line(d + Vector2(0.0, -12.0), d + Vector2(0.0, -3.0), sable, 1.5)
	draw_polyline(haut + PackedVector2Array([haut[0]]), Color("c9d8e8"), 1.2)
	draw_polyline(bas + PackedVector2Array([bas[0]]), Color("c9d8e8"), 1.2)
	draw_rect(Rect2(d.x - 9.0, d.y - 25.0, 18.0, 3.0), Color("8b5a2b"))
	draw_rect(Rect2(d.x - 9.0, d.y - 2.0, 18.0, 3.0), Color("8b5a2b"))
	draw_arc(Vector2(0.0, -46.0), 50.0, temps * 1.5, temps * 1.5 + 1.0, 8, Color(0.8, 0.6, 1.0, 0.5), 2.0)
