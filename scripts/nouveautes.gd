extends PanelContainer
## 📰 Les nouveautés du jeu, façon pancarte d'actualités : une carte en haut à gauche du menu
## principal (illustration dessinée par code, titre, une ligne) qui tourne entre les nouveautés
## de la version en cours, et ce panneau qui les détaille toutes quand on l'ouvre.
## Un ruban « NOUVEAU » reste sur la carte tant que le joueur n'a pas ouvert le panneau depuis
## la dernière mise à jour (Partie.version_vue).

signal ferme

const ACCENT := Color("f2c14e")
const ENCRE := Color(0.1, 0.06, 0.16)
const ECUSSON := preload("res://scripts/ecusson_ligue.gd")
const DUREE_CARTE := 6.0 ## 📰 secondes avant que la carte passe à la nouveauté suivante
## 📰 Par version, de la plus récente à la plus ancienne : titre, une ligne, et la clé du dessin
## (voir dessiner_illustration). Les nouveautés de la version en cours tournent sur la carte.
const MAX_PANNEAU := 10 ## 📰 nouveautés affichées dans le panneau : les dix plus récentes

const LISTE := [
	{"version": "1.38", "titre": "Avis de foudre générale", "texte": "Nitro rejoint les combattants : grande épée rouge, tornade, charge dans l'éclair, et un ultime qui foudroie tous les adversaires d'un coup.", "dessin": "foudre"},
	{"version": "1.37", "titre": "De la Brindille à la Couronne", "texte": "Les ligues remplacent les niveaux : huit écussons à gagner, et un classement chaque semaine avec des pièces pour le podium.", "dessin": "ligues"},
	{"version": "1.36", "titre": "Nuage de confiance", "texte": "Ta progression en ligne ne peut plus être écrasée par une partie vide : le jeu garde toujours la plus avancée.", "dessin": "nuage"},
	{"version": "1.36", "titre": "Tout à sa place", "texte": "Une douzaine de défauts d'affichage corrigés : panneaux qui débordaient, grille des combattants, noms avec leurs accents.", "dessin": "cadrage"},
	{"version": "1.35", "titre": "Quatre sabres, zéro pitié", "texte": "Gaiko est redessiné : un sabre dans chaque main, un entre les crocs, un au bout de la queue, et un vrai visage de dragon.", "dessin": "sabres"},
	{"version": "1.35", "titre": "Enfin réunis !", "texte": "Partie au hasard : deux joueurs qui se cherchent se trouvent, même si un ancien joueur parti sans prévenir traîne dans la file.", "dessin": "rencontre"},
	{"version": "1.35", "titre": "Progression protégée", "texte": "Une sauvegarde illisible au démarrage n'est plus remplacée par une partie vide, et une copie de secours est gardée.", "dessin": "coffre"},
	{"version": "1.34", "titre": "Combat sur processeur", "texte": "Nouveau terrain 2D : le Cœur de silicium, une puce géante qui flotte devant un soleil de silicium, avec trois plateformes.", "dessin": "puce"},
	{"version": "1.33", "titre": "Gaiko entre en scène", "texte": "Un épéiste à la queue de dragon rejoint les combattants : lames vertes, rayon d'énergie, tourbillon, et une tempête de lames en ultime.", "dessin": "lame"},
	{"version": "1.32", "titre": "Moteur tout neuf", "texte": "Le jeu tourne maintenant sur Godot 4.8 : même jeu, moteur plus récent, prêt pour la suite.", "dessin": "moteur"},
	{"version": "1.31", "titre": "Terrains 2D plus fluides", "texte": "Volcan, abysses, aurore… les dix arènes dessinées tournent deux fois plus vite, surtout sur navigateur et téléphone.", "dessin": "arene"},
	{"version": "1.31", "titre": "Adieu les fantômes", "texte": "En ligne, un projectile détruit chez l'hôte disparaît aussi chez l'invité, au lieu de hanter l'écran.", "dessin": "fantome"},
	{"version": "1.31", "titre": "Mise à jour express", "texte": "Sur PC, seul le fichier du jeu se télécharge quand l'exe n'a pas changé : deux fois plus léger.", "dessin": "telechargement"},
	{"version": "1.30", "titre": "Quoi de neuf", "texte": "Cette carte te montre les nouveautés de chaque version. Ouvre-la pour tout lire.", "dessin": "journal"},
	{"version": "1.30", "titre": "Fiches de combat", "texte": "Pendant le chargement d'un combat, les combattants du match et leurs coups s'affichent.", "dessin": "fiche"},
	{"version": "1.30", "titre": "Bots plus malins", "texte": "Les bots lancent leur ultime à la bonne distance, selon son type.", "dessin": "bot"},
	{"version": "1.29", "titre": "Menu allégé", "texte": "Quatre gros boutons : « Jouer » ouvre Local, Arcade et En ligne.", "dessin": "menu"},
	{"version": "1.29", "titre": "Nouvelle musique du menu", "texte": "Un nouveau thème signé roalteck t'accueille.", "dessin": "musique"},
	{"version": "1.28", "titre": "Nouvelle icône", "texte": "Le cristal de l'ultime, seul, sur ton bureau et ton téléphone.", "dessin": "cristal"},
	{"version": "1.27", "titre": "Météores géants", "texte": "L'ultime du Démon du feu fait tomber des boules de feu bien plus grosses.", "dessin": "meteore"},
	{"version": "1.26", "titre": "Un seul sélecteur", "texte": "Arcade, salon en ligne et combat d'attente passent par la grille des combattants et ses couleurs.", "dessin": "grille"},
]

var defilement: ScrollContainer


# 📰 --- Le panneau complet --------------------------------------------------------------

func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Quoi de neuf"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	defilement = ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(720.0, 430.0)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 10)
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(contenu)
	var version_courante := ""
	for info in LISTE.slice(0, MAX_PANNEAU): # 📰 (les dix dernières seulement, pas une liste à rallonge)
		if String(info["version"]) != version_courante:
			version_courante = String(info["version"])
			var entete := Label.new()
			entete.text = "Version " + version_courante + ("   ·   ta version" if version_courante == Partie.reseau.VERSION_JEU else "")
			entete.add_theme_font_size_override("font_size", 20)
			entete.add_theme_color_override("font_color", ACCENT)
			contenu.add_child(entete)
		contenu.add_child(_rangee(info))
	var retour := Label.new()
	retour.text = Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)
	retour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retour.add_theme_font_size_override("font_size", 16)
	retour.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	colonne.add_child(retour)


## 📰 Une nouveauté : son dessin à gauche, son titre et sa ligne à droite
func _rangee(info: Dictionary) -> HBoxContainer:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 14)
	var dessin := Control.new()
	dessin.custom_minimum_size = Vector2(150.0, 84.0)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.draw.connect(func() -> void: dessiner_illustration(dessin, String(info["dessin"]), Rect2(Vector2.ZERO, dessin.size)))
	rangee.add_child(dessin)
	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_theme_constant_override("separation", 2)
	var titre := Label.new()
	titre.text = String(info["titre"])
	titre.add_theme_font_size_override("font_size", 22)
	textes.add_child(titre)
	var texte := Label.new()
	texte.text = String(info["texte"])
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.add_theme_font_size_override("font_size", 16)
	texte.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9))
	textes.add_child(texte)
	rangee.add_child(textes)
	return rangee


func ouvrir() -> void:
	visible = true
	defilement.scroll_vertical = 0
	Partie.marquer_nouveautes_vues()


# 📰 --- La carte du menu principal -------------------------------------------------------

## 📰 Les nouveautés que la carte fait tourner : celles de la version en cours, sinon les plus
## récentes
static func elements_carte() -> Array:
	var courantes: Array = LISTE.filter(func(i: Dictionary) -> bool: return String(i["version"]) == Partie.reseau.VERSION_JEU)
	if courantes.is_empty():
		courantes = LISTE.filter(func(i: Dictionary) -> bool: return String(i["version"]) == String(LISTE[0]["version"]))
	return courantes


## 📰 La carte : illustration en haut, titre, une ligne, des points pour les autres nouveautés,
## et un ruban « NOUVEAU » tant que le panneau n'a pas été ouvert depuis la mise à jour.
## Elle garde les métadonnées « etiquette » et « icone » attendues par le menu principal (qui
## la colore comme ses boutons quand elle est choisie).
static func construire_carte() -> PanelContainer:
	var carte := PanelContainer.new()
	carte.name = "Nouveautes"
	carte.custom_minimum_size = Vector2(270.0, 0.0)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	carte.add_child(colonne)
	var dessin := Control.new()
	dessin.name = "Dessin"
	dessin.custom_minimum_size = Vector2(246.0, 104.0)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.set_meta("genre", "journal")
	dessin.set_meta("actif", false)
	dessin.draw.connect(func() -> void: dessiner_illustration(dessin, String(dessin.get_meta("genre")), Rect2(Vector2.ZERO, dessin.size)))
	colonne.add_child(dessin)
	var titre := Label.new()
	titre.name = "Titre"
	titre.add_theme_font_size_override("font_size", 20)
	colonne.add_child(titre)
	var texte := Label.new()
	texte.name = "Texte"
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.custom_minimum_size = Vector2(246.0, 0.0)
	texte.add_theme_font_size_override("font_size", 14)
	texte.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9))
	colonne.add_child(texte)
	var points := HBoxContainer.new()
	points.name = "Points"
	points.alignment = BoxContainer.ALIGNMENT_CENTER
	points.add_theme_constant_override("separation", 6)
	colonne.add_child(points)
	var elements := elements_carte()
	for k in elements.size():
		var point := ColorRect.new()
		point.custom_minimum_size = Vector2(8.0, 8.0)
		points.add_child(point)
	# 📰 Le ruban « NOUVEAU », en haut à droite du dessin
	var ruban := Label.new()
	ruban.name = "Ruban"
	ruban.text = "NOUVEAU"
	ruban.add_theme_font_size_override("font_size", 12)
	ruban.add_theme_color_override("font_color", Color.WHITE)
	var style_ruban := StyleBoxFlat.new()
	style_ruban.bg_color = Color("e5484d")
	style_ruban.set_corner_radius_all(8)
	style_ruban.content_margin_left = 8.0
	style_ruban.content_margin_right = 8.0
	style_ruban.content_margin_top = 2.0
	style_ruban.content_margin_bottom = 2.0
	ruban.add_theme_stylebox_override("normal", style_ruban)
	ruban.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ruban.offset_left = -84.0
	ruban.offset_right = -6.0
	ruban.offset_top = 6.0
	ruban.offset_bottom = 26.0
	ruban.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ruban.visible = Partie.version_vue != Partie.reseau.VERSION_JEU
	dessin.add_child(ruban) # 📰 (dans le dessin, un Control libre : le PanelContainer imposerait sa mise en page)
	carte.set_meta("etiquette", titre)
	carte.set_meta("icone", dessin)
	carte.set_meta("texte", texte)
	carte.set_meta("points", points)
	carte.set_meta("ruban", ruban)
	carte.set_meta("elements", elements)
	carte.set_meta("indice", -1)
	carte.set_meta("chrono", 0.0)
	tourner_carte(carte, 0)
	return carte


## 📰 Montre la nouveauté n sur la carte
static func tourner_carte(carte: PanelContainer, n: int) -> void:
	var elements: Array = carte.get_meta("elements")
	if elements.is_empty():
		return
	n = wrapi(n, 0, elements.size())
	if n == int(carte.get_meta("indice")):
		return
	carte.set_meta("indice", n)
	var info: Dictionary = elements[n]
	var titre: Label = carte.get_meta("etiquette")
	titre.text = String(info["titre"])
	var texte: Label = carte.get_meta("texte")
	texte.text = String(info["texte"])
	var dessin: Control = carte.get_meta("icone")
	dessin.set_meta("genre", String(info["dessin"]))
	dessin.queue_redraw()
	var points: HBoxContainer = carte.get_meta("points")
	for k in points.get_child_count():
		(points.get_child(k) as ColorRect).color = ACCENT if k == n else Color(1.0, 1.0, 1.0, 0.3)


## 📰 À appeler chaque image par le menu : la carte passe à la suivante toutes les DUREE_CARTE s
static func animer_carte(carte: PanelContainer, delta: float) -> void:
	var chrono: float = float(carte.get_meta("chrono")) + delta
	if chrono >= DUREE_CARTE:
		chrono = 0.0
		tourner_carte(carte, int(carte.get_meta("indice")) + 1)
	carte.set_meta("chrono", chrono)


# 🎨 --- Les illustrations, dessinées par code --------------------------------------------

## 🎨 Dessine l'illustration « genre » dans le rectangle : un fond nuit arrondi, puis la scène
static func dessiner_illustration(c: CanvasItem, genre: String, r: Rect2) -> void:
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.09, 0.07, 0.18)
	fond.set_corner_radius_all(10)
	fond.draw(c.get_canvas_item(), r)
	# 🎨 Quelques étoiles pour la profondeur
	for k in 9:
		var p := r.position + Vector2(fposmod(k * 61.7, r.size.x), fposmod(k * 37.3, r.size.y * 0.7))
		c.draw_circle(p, 1.2, Color(1.0, 1.0, 1.0, 0.35))
	var centre := r.get_center()
	var u: float = minf(r.size.x, r.size.y) * 0.5 # 🎨 unité : la moitié du petit côté
	match genre:
		"foudre":
			# ⚡ L'épée rouge levée vers un gros nuage, et trois éclairs qui tombent en même temps sur trois îlots
			for k in 3: # 🏝️ les îlots, et la lueur de l'impact
				var pied := centre + Vector2([-1.25, 0.62, 1.3][k], [0.42, 0.62, 0.3][k]) * u
				c.draw_circle(pied, u * 0.3, Color(1.0, 0.88, 0.3, 0.16))
				c.draw_circle(pied, u * 0.17, Color(1.0, 0.92, 0.5, 0.3))
				c.draw_colored_polygon(PackedVector2Array([pied + Vector2(-0.3, 0.04) * u, pied + Vector2(0.3, 0.04) * u, pied + Vector2(0.1, 0.24) * u, pied + Vector2(-0.08, 0.28) * u]), Color("6b4a33"))
				c.draw_rect(Rect2(pied + Vector2(-0.3, 0.0) * u, Vector2(0.6, 0.09) * u), Color("5fb33f"))
				var haut := Vector2(pied.x + [0.16, -0.1, -0.14][k] * u, centre.y - u * 0.42)
				var zigzag := PackedVector2Array() # ⚡ large en haut, en pointe sur l'îlot
				var retour_z := PackedVector2Array()
				for j in 7:
					var t := j / 6.0
					var axe := haut.lerp(pied, t) + Vector2((0.13 if j % 2 == 0 else -0.13) * u * (1.0 - t), 0.0)
					var demi := u * 0.075 * (1.0 - t) + 0.4
					zigzag.append(axe + Vector2(demi, 0.0))
					retour_z.append(axe - Vector2(demi, 0.0))
				retour_z.reverse()
				zigzag.append_array(retour_z)
				var bord := zigzag.duplicate()
				bord.append(zigzag[0])
				c.draw_polyline(bord, Color("e08a12"), maxf(2.0, u * 0.06), true)
				c.draw_colored_polygon(zigzag, Color("ffe14a"))
			for b: Array in [[-1.45, -0.72, 0.24], [-1.0, -0.82, 0.32], [-0.45, -0.74, 0.28], [0.1, -0.84, 0.34], [0.65, -0.76, 0.3], [1.15, -0.82, 0.3], [1.5, -0.72, 0.22]]: # ☁️
				c.draw_circle(centre + Vector2(b[0], b[1] + 0.3) * u, b[2] * u, Color("2c2848"))
			for b: Array in [[-1.0, -0.9, 0.24], [-0.45, -0.84, 0.2], [0.1, -0.92, 0.26], [0.65, -0.86, 0.22], [1.15, -0.9, 0.22]]:
				c.draw_circle(centre + Vector2(b[0], b[1] + 0.22) * u, b[2] * u * 0.9, Color("4a4570"))
			# 🗡️ l'épée, plantée au premier plan, pointe vers le nuage
			var base_e := centre + Vector2(-0.48, 0.88) * u
			var axe_e := Vector2(0.14, -1.0).normalized()
			var cote_e := axe_e.orthogonal()
			var g := base_e + axe_e * u * 0.3
			c.draw_line(base_e, g, Color("2a2030"), u * 0.1, true)
			c.draw_circle(base_e, u * 0.075, ACCENT)
			var lame_e := PackedVector2Array([g + cote_e * u * 0.11, g + cote_e * u * 0.11 + axe_e * u * 0.8, g + axe_e * u * 1.0, g - cote_e * u * 0.11 + axe_e * u * 0.8, g - cote_e * u * 0.11])
			c.draw_colored_polygon(lame_e, Color("c8202c"))
			c.draw_colored_polygon(PackedVector2Array([g, g + axe_e * u * 1.0, lame_e[3], lame_e[4]]), Color("ee4a4a"))
			c.draw_polyline(lame_e, ENCRE, maxf(1.0, u * 0.03), true)
			c.draw_line(g - cote_e * u * 0.25, g + cote_e * u * 0.25, ACCENT, u * 0.1, true)
		"ligues":
			# 🏆 Trois îlots qui montent : la pousse tout en bas, la flamme au milieu, la couronne rayonnante au sommet
			var sommet := centre + Vector2(u * 0.82, u * 0.02)
			for k in 12: # ✨ les rayons derrière la couronne
				var a := TAU * k / 12.0
				var rayon := PackedVector2Array([sommet, sommet + Vector2.from_angle(a - 0.1) * u * 0.8, sommet + Vector2.from_angle(a + 0.1) * u * 0.8])
				c.draw_colored_polygon(rayon, Color(1.0, 0.83, 0.35, 0.16))
			var places: Array[Vector2] = [centre + Vector2(-u * 1.1, u * 0.4), centre + Vector2(-u * 0.2, u * 0.26), sommet]
			var rayons: Array[float] = [0.28, 0.35, 0.46]
			var paliers: Array[int] = [1, 14, 24]
			for k in 3:
				var p: Vector2 = places[k]
				var l: float = u * (rayons[k] + 0.1)
				var y: float = p.y + u * (rayons[k] + 0.1)
				c.draw_colored_polygon(PackedVector2Array([Vector2(p.x - l, y), Vector2(p.x + l, y), Vector2(p.x + l * 0.35, y + u * 0.17), Vector2(p.x - l * 0.2, y + u * 0.21)]), Color("6b4a33"))
				c.draw_rect(Rect2(p.x - l, y - u * 0.07, l * 2.0, u * 0.13), Color("5fb33f"))
				if k < 2: # 👣 les points dorés qu'on ramasse d'un îlot à l'autre
					for j in 3:
						var t := 0.36 + j * 0.14
						c.draw_circle(p.lerp(places[k + 1], t) + Vector2(0.0, -u * (0.42 + 0.1 * sin(PI * (j + 1) / 4.0))), u * 0.05, ACCENT)
				ECUSSON.dessiner(c, p, u * rayons[k], paliers[k])
		"lame":
			# 🗡️ Une queue de dragon verte qui ondule et deux croissants de lame qui tranchent
			var points := PackedVector2Array()
			for k in 13:
				var t := k / 12.0
				points.append(centre + Vector2(-u * 1.3 + t * u * 1.4, u * 0.55 + sin(t * TAU * 0.9) * u * 0.28 - t * u * 0.6))
			c.draw_polyline(points, Color("2e9e46"), u * 0.22, true)
			c.draw_polyline(points, Color("5be07a"), u * 0.1, true)
			for k in range(0, 13, 3):
				c.draw_circle(points[k] + Vector2(0.0, -u * 0.12), u * 0.06, Color("1f6b31"))
			for s: float in [-1.0, 1.0]:
				var a0: float = -PI * 0.55 + s * 0.4
				var croissant := PackedVector2Array()
				for k in 17:
					var a: float = a0 + k / 16.0 * PI * 0.9
					croissant.append(centre + Vector2(u * 0.55 * s + u * 0.1, -u * 0.25) + Vector2.from_angle(a) * u * (0.62 + 0.08 * s))
				c.draw_polyline(croissant, Color(0.3, 1.0, 0.5, 0.35), u * 0.26, true)
				c.draw_polyline(croissant, Color(0.85, 1.0, 0.9), u * 0.07, true)
			c.draw_circle(centre + Vector2(u * 0.1, -u * 0.25), u * 0.12, Color(1.0, 1.0, 1.0, 0.9))
		"sabres":
			# ⚔️ Quatre sabres croisés et, devant, l'œil fendu du dragon entouré d'écailles
			for paire: Array in [[Vector2(1.62, 0.5), Vector2(-1.5, -0.62)], [Vector2(0.98, 0.84), Vector2(-0.72, -0.9)]]:
				for s: float in [-1.0, 1.0]:
					var pommeau := centre + Vector2(paire[0].x * s, paire[0].y) * u
					var pointe_lame := centre + Vector2(paire[1].x * s, paire[1].y) * u
					var dir := (pointe_lame - pommeau).normalized()
					var cote := dir.orthogonal() * s
					var garde := pommeau + dir * u * 0.42
					var longueur := garde.distance_to(pointe_lame)
					var lame := PackedVector2Array() # 🗡️ courbée, effilée vers la pointe
					var dos := PackedVector2Array()
					for k in 13:
						var t := k / 12.0
						var axe := garde + dir * longueur * t + cote * u * 0.16 * sin(t * PI)
						var demi := u * 0.05 * (1.0 - pow(t, 5.0)) + 0.3
						lame.append(axe + cote * demi)
						dos.append(axe - cote * demi)
					var contour := lame.duplicate()
					var envers := dos.duplicate()
					envers.reverse()
					contour.append_array(envers)
					c.draw_colored_polygon(contour, Color("dfe8ee"))
					c.draw_polyline(dos, Color("7d8b99"), maxf(1.0, u * 0.025), true)
					c.draw_line(pommeau, garde, Color("6a4fb0"), u * 0.11, true)
					c.draw_line(garde - cote * u * 0.13, garde + cote * u * 0.13, ACCENT, u * 0.07, true)
			var oeil := centre + Vector2(0.0, u * 0.02)
			for k in 9: # 🐉 les écailles autour de l'œil
				var a := PI + PI * k / 8.0
				c.draw_circle(oeil + Vector2(cos(a) * u * 0.56, sin(a) * u * 0.27), u * 0.12, Color("2e9e46") if k % 2 == 0 else Color("1f6b31"))
			var amande := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24.0
				amande.append(oeil + Vector2(cos(a) * u * 0.6, sin(a) * u * 0.34 * (1.0 - 0.35 * absf(cos(a)))))
			c.draw_colored_polygon(amande, Color("1f6b31"))
			var iris := PackedVector2Array()
			for p in amande:
				iris.append(oeil + (p - oeil) * 0.78)
			c.draw_colored_polygon(iris, Color("5be07a"))
			c.draw_colored_polygon(PackedVector2Array([oeil + Vector2(0.0, -u * 0.25), oeil + Vector2(u * 0.07, 0.0), oeil + Vector2(0.0, u * 0.25), oeil + Vector2(-u * 0.07, 0.0)]), ENCRE)
			c.draw_circle(oeil + Vector2(-u * 0.16, -u * 0.1), u * 0.05, Color.WHITE)
		"rencontre":
			# 🤝 Deux cubes combattants, chacun sur son île, reliés par un arc d'étincelles
			for s: float in [-1.0, 1.0]:
				var ile := centre + Vector2(s * u * 1.15, u * 0.42)
				c.draw_colored_polygon(PackedVector2Array([ile + Vector2(-u * 0.55, 0.0), ile + Vector2(u * 0.55, 0.0), ile + Vector2(u * 0.12, u * 0.42), ile + Vector2(-u * 0.16, u * 0.36)]), Color("6b4a3a"))
				c.draw_rect(Rect2(ile + Vector2(-u * 0.55, -u * 0.06), Vector2(u * 1.1, u * 0.12)), Color("5fae4a"))
				var cube := Rect2(ile + Vector2(-u * 0.27, -u * 0.6), Vector2(u * 0.54, u * 0.54))
				c.draw_rect(cube, Color("5b8cff") if s < 0.0 else Color("ff6a3d"))
				c.draw_rect(cube, ENCRE, false, 2.0)
				for o: float in [0.0, 0.2]: # 👀 ils se regardent
					c.draw_rect(Rect2(cube.get_center() + Vector2(-s * u * (0.02 + o) - u * 0.04, -u * 0.12), Vector2(u * 0.08, u * 0.16)), Color.WHITE)
			for k in 13:
				var t := k / 12.0
				var perle := centre + Vector2(lerpf(-u * 1.1, u * 1.1, t), -u * 0.3 - sin(t * PI) * u * 0.42)
				c.draw_circle(perle, u * (0.03 + 0.035 * sin(t * PI)), ACCENT)
			var etoile := PackedVector2Array()
			for k in 8:
				etoile.append(centre + Vector2(0.0, -u * 0.72) + Vector2.from_angle(TAU * k / 8.0) * u * (0.26 if k % 2 == 0 else 0.09))
			c.draw_colored_polygon(etoile, Color(1.0, 0.96, 0.8))
		"coffre":
			# 🧰 Un coffre ouvert qui garde la progression (une coupe), et sa copie de secours derrière
			for copie: Array in [[Vector2(0.62, -0.16), 0.8, 0.45], [Vector2(-0.12, 0.0), 1.0, 1.0]]:
				var o: Vector2 = centre + copie[0] * u
				var e: float = u * copie[1]
				var voile := Color(1.0, 1.0, 1.0, copie[2])
				c.draw_rect(Rect2(o + Vector2(-e * 0.72, -e * 0.42), Vector2(e * 1.44, e * 0.5)), Color("5e3a26") * voile)
				c.draw_rect(Rect2(o + Vector2(-e * 0.72, -e * 0.46), Vector2(e * 1.44, e * 0.1)), ACCENT * voile)
				c.draw_circle(o + Vector2(0.0, -e * 0.3), e * 0.24, Color("ffe9a8") * voile)
				c.draw_rect(Rect2(o + Vector2(-e * 0.05, -e * 0.15), Vector2(e * 0.1, e * 0.25)), Color("ffe9a8") * voile)
				c.draw_rect(Rect2(o + Vector2(-e * 0.8, e * 0.06), Vector2(e * 1.6, e * 0.68)), Color("8a5634") * voile)
				for x: float in [-0.8, 0.68]:
					c.draw_rect(Rect2(o + Vector2(e * x, e * 0.06), Vector2(e * 0.12, e * 0.68)), ACCENT * voile)
				c.draw_rect(Rect2(o + Vector2(-e * 0.8, e * 0.06), Vector2(e * 1.6, e * 0.09)), ACCENT * voile)
				c.draw_rect(Rect2(o + Vector2(-e * 0.15, e * 0.1), Vector2(e * 0.3, e * 0.3)), ACCENT * voile)
				c.draw_circle(o + Vector2(0.0, e * 0.22), e * 0.06, ENCRE * voile)
		"nuage":
			# ☁️ Un nuage serein qui porte l'escalier doré de la progression (drapeau au sommet), et une sauvegarde vide qui rebondit sur son bouclier
			var n: Vector2 = centre + Vector2(-u * 0.55, u * 0.1)
			for k in 4: # 🪜 les marches : toujours plus haut
				var haut: float = -u * (0.25 + k * 0.18)
				var marche := Rect2(n.x + u * (-0.6 + k * 0.32), n.y + haut, u * 0.26, u * 0.3 - haut)
				c.draw_rect(marche.grow(maxf(1.0, u * 0.035)), ENCRE)
				c.draw_rect(marche, ACCENT)
				c.draw_rect(Rect2(marche.position, Vector2(marche.size.x, u * 0.07)), Color("ffe9a8"))
			var mat: Vector2 = n + Vector2(u * 0.49, -u * 0.79)
			c.draw_line(mat, mat + Vector2(0.0, -u * 0.26), Color("ffe9a8"), maxf(1.5, u * 0.04))
			c.draw_colored_polygon(PackedVector2Array([mat + Vector2(0.0, -u * 0.26), mat + Vector2(u * 0.26, -u * 0.17), mat + Vector2(0.0, -u * 0.08)]), Color("ff6a3d"))
			var bosses: Array[Vector3] = [Vector3(-0.7, 0.37, 0.38), Vector3(-0.25, 0.28, 0.42), Vector3(0.3, 0.3, 0.4), Vector3(0.7, 0.43, 0.32)]
			for passe in 2: # ☁️ d'abord le contour d'encre, puis le blanc par-dessus
				var marge: float = u * 0.05 if passe == 0 else 0.0
				var teinte: Color = ENCRE if passe == 0 else Color("eef0ff")
				for b: Vector3 in bosses:
					c.draw_circle(n + Vector2(b.x, b.y) * u, b.z * u + marge, teinte)
				c.draw_rect(Rect2(n + Vector2(-u * 0.7, u * 0.3), Vector2(u * 1.4, u * 0.45 + marge)), teinte)
			c.draw_rect(Rect2(n + Vector2(-u * 0.7, u * 0.62), Vector2(u * 1.4, u * 0.13)), Color("c9cdf2"))
			for x: float in [-0.24, 0.12]: # 😌 un visage tranquille
				c.draw_rect(Rect2(n + Vector2(u * x, u * 0.2), Vector2(u * 0.08, u * 0.17)), ENCRE)
			c.draw_arc(n + Vector2(-u * 0.02, u * 0.42), u * 0.1, 0.35, PI - 0.35, 8, ENCRE, maxf(1.5, u * 0.04), true)
			# 🛡️ Le bouclier doré, l'éclat du choc, et la sauvegarde vide qui repart
			c.draw_arc(n + Vector2(u * 0.7, u * 0.43), u * 0.5, -1.15, 0.85, 14, ACCENT, maxf(2.0, u * 0.08), true)
			var choc: Vector2 = n + Vector2(u * 1.3, u * 0.22)
			var eclat := PackedVector2Array()
			for k in 8:
				eclat.append(choc + Vector2.from_angle(TAU * k / 8.0) * u * (0.17 if k % 2 == 0 else 0.06))
			c.draw_colored_polygon(eclat, Color(1.0, 0.96, 0.8))
			var vide: Vector2 = centre + Vector2(u * 1.36, u * 0.52)
			for k in 2:
				c.draw_circle(choc.lerp(vide, 0.3 + k * 0.22), u * (0.045 - k * 0.01), Color(0.8, 0.78, 0.95, 0.8))
			var coins := PackedVector2Array()
			for k in 4:
				coins.append(vide + Vector2.from_angle(0.35 + PI * 0.25 + TAU * k / 4.0) * u * 0.27)
			for k in 4:
				c.draw_dashed_line(coins[k], coins[(k + 1) % 4], Color(0.8, 0.78, 0.95), maxf(1.5, u * 0.04), u * 0.09)
		"cadrage":
			# 📐 Un écran aux coins dorés où les combattants sont bien rangés : le dernier, qui dépassait, saute dans sa case (et le premier a retrouvé son accent)
			var o: Vector2 = centre + Vector2(-u * 0.12, 0.0)
			var ecran := Rect2(o + Vector2(-u * 1.45, -u * 0.82), Vector2(u * 2.4, u * 1.64))
			c.draw_rect(ecran, Color(0.17, 0.13, 0.32))
			c.draw_rect(ecran, Color(0.5, 0.45, 0.65), false, 1.0)
			var epais: float = maxf(2.0, u * 0.07)
			for sx: float in [-1.0, 1.0]: # 📐 les quatre repères de cadrage
				for sy: float in [-1.0, 1.0]:
					var coin: Vector2 = ecran.get_center() + Vector2(sx * ecran.size.x, sy * ecran.size.y) * 0.5
					c.draw_line(coin + Vector2(-sx * epais * 0.5, 0.0), coin + Vector2(-sx * u * 0.3, 0.0), ACCENT, epais)
					c.draw_line(coin + Vector2(0.0, -sy * epais * 0.5), coin + Vector2(0.0, -sy * u * 0.3), ACCENT, epais)
			var teintes: Array[Color] = [Color("5b8cff"), Color("5be07a"), Color("ff6a3d"), Color("ff6a3d"), Color("5b8cff"), Color("5be07a")]
			var derniere := Rect2()
			for j in 2:
				for i in 3:
					var case_ := Rect2(o + Vector2(u * (-1.2 + i * 0.7), u * (-0.48 + j * 0.64)), Vector2(u * 0.5, u * 0.5))
					c.draw_rect(case_, teintes[j * 3 + i])
					c.draw_rect(case_, ENCRE, false, maxf(1.5, u * 0.04))
					for x: float in [-0.14, 0.06]:
						c.draw_rect(Rect2(case_.get_center() + Vector2(u * x, -u * 0.12), Vector2(u * 0.08, u * 0.16)), Color.WHITE)
					derniere = case_
			c.draw_rect(derniere.grow(u * 0.05), ACCENT, false, maxf(2.0, u * 0.06))
			c.draw_line(o + Vector2(-u * 1.0, -u * 0.55), o + Vector2(-u * 0.84, -u * 0.72), ACCENT, epais) # ´ l'accent retrouvé
			# 👻 L'ancienne place, hors de l'écran et de travers, et le saut jusqu'à la case
			var avant: Vector2 = o + Vector2(u * 1.46, u * 0.48)
			var fantome := PackedVector2Array()
			for k in 4:
				fantome.append(avant + Vector2.from_angle(0.4 + PI * 0.25 + TAU * k / 4.0) * u * 0.33)
			for k in 4:
				c.draw_dashed_line(fantome[k], fantome[(k + 1) % 4], Color(0.8, 0.78, 0.95, 0.8), maxf(1.5, u * 0.04), u * 0.09)
			for k in 4:
				var t: float = 0.22 + k * 0.17
				var saut: Vector2 = avant.lerp(derniere.get_center(), t) + Vector2(0.0, -sin(t * PI) * u * 0.5)
				c.draw_circle(saut, u * (0.04 + k * 0.012), ACCENT)
		"puce":
			# 💾 Le soleil de silicium quadrillé, et devant lui la puce flottante et ses trois plateformes
			var soleil := centre + Vector2(0.0, -u * 0.1)
			c.draw_circle(soleil, u * 0.84, Color("f3dfa6"))
			c.draw_circle(soleil, u * 0.78, Color("e6bf6c"))
			for k in range(-3, 4):
				var d := k * u * 0.2
				var demi_corde := sqrt(maxf(0.0, u * u * 0.5 - d * d))
				c.draw_line(soleil + Vector2(d, -demi_corde), soleil + Vector2(d, demi_corde), Color("f3dfa6"), 1.0)
				c.draw_line(soleil + Vector2(-demi_corde, d), soleil + Vector2(demi_corde, d), Color("f3dfa6"), 1.0)
			for pf: Vector2 in [Vector2(-0.95, -0.2), Vector2(0.95, -0.2), Vector2(0.0, -0.58)]:
				c.draw_rect(Rect2(centre + pf * u + Vector2(-u * 0.3, 0.0), Vector2(u * 0.6, u * 0.11)), Color("123b33"))
				c.draw_rect(Rect2(centre + pf * u + Vector2(-u * 0.3, -u * 0.04), Vector2(u * 0.6, u * 0.05)), ACCENT)
			for k in 3:
				var demi_etage := u * (1.4 - k * 0.45)
				var haut := centre.y + u * (0.3 + k * 0.19)
				for b in 5:
					for s: float in [-1.0, 1.0]:
						c.draw_rect(Rect2(centre.x + s * (demi_etage - u * (0.06 + b * 0.09)) - 1.0, haut + u * 0.19, 2.0, u * 0.1), ACCENT)
			for k in range(2, -1, -1):
				var demi_etage := u * (1.4 - k * 0.45)
				c.draw_rect(Rect2(centre.x - demi_etage, centre.y + u * (0.3 + k * 0.19), demi_etage * 2.0, u * 0.2), Color("123b33").darkened(k * 0.2))
			c.draw_rect(Rect2(centre + Vector2(-u * 1.4, u * 0.27), Vector2(u * 2.8, u * 0.06)), Color("c9833f"))
			c.draw_rect(Rect2(centre + Vector2(-u * 0.3, u * 0.37), Vector2(u * 0.6, u * 0.1)), ACCENT)
		"moteur":
			# ⚙️ Un engrenage doré qui tourne avec une étiquette « 4.8 » et une fusée qui décolle
			var ray := u * 0.62
			for k in 10:
				var a := TAU * k / 10.0
				var dent := Rect2(centre + Vector2.from_angle(a) * ray - Vector2(u * 0.11, u * 0.11), Vector2(u * 0.22, u * 0.22))
				c.draw_rect(dent, ACCENT)
			c.draw_circle(centre, ray, ACCENT)
			c.draw_circle(centre, ray * 0.55, Color(0.09, 0.07, 0.18))
			c.draw_circle(centre, ray * 0.55, ENCRE, false, 2.0)
			var police := ThemeDB.fallback_font
			c.draw_string(police, centre + Vector2(-u * 0.3, u * 0.14), "4.8", HORIZONTAL_ALIGNMENT_CENTER, u * 0.6, int(u * 0.36), Color(1.0, 0.96, 0.8))
			# 🚀 La fusée qui file vers le haut à droite
			var base := centre + Vector2(u * 1.15, u * 0.45)
			var pointe := base + Vector2(u * 0.55, -u * 0.95)
			c.draw_line(base, pointe, Color(0.85, 0.9, 1.0), 6.0)
			c.draw_circle(pointe, u * 0.13, Color("ff6a3d"))
			for k in 3:
				c.draw_circle(base - Vector2(u * 0.12, -u * 0.18) * (k + 1), u * (0.09 - k * 0.02), Color(1.0, 0.7, 0.3, 0.8 - k * 0.2))
		"journal":
			# 📰 Une feuille avec un gros titre et des lignes
			var feuille := Rect2(centre + Vector2(-u * 1.3, -u * 0.8), Vector2(u * 2.6, u * 1.6))
			c.draw_rect(feuille, Color(0.95, 0.93, 0.88))
			c.draw_rect(Rect2(feuille.position + Vector2(u * 0.15, u * 0.15), Vector2(u * 1.2, u * 0.28)), ENCRE)
			for k in 4:
				c.draw_rect(Rect2(feuille.position + Vector2(u * 0.15, u * 0.6 + k * u * 0.22), Vector2(u * 2.3 - (k % 2) * u * 0.5, u * 0.09)), Color(0.45, 0.42, 0.5))
			c.draw_rect(Rect2(feuille.position + Vector2(u * 1.55, u * 0.15), Vector2(u * 0.9, u * 0.3)), ACCENT)
		"fiche":
			# 🪪 Une carte de combattant : portrait rond et trois lignes
			var carte := Rect2(centre + Vector2(-u * 0.9, -u * 0.85), Vector2(u * 1.8, u * 1.7))
			c.draw_rect(carte, Color(0.14, 0.1, 0.24))
			c.draw_rect(carte, ACCENT, false, 2.0)
			c.draw_circle(carte.position + Vector2(u * 0.9, u * 0.5), u * 0.32, Color("5b8cff"))
			c.draw_rect(Rect2(carte.position + Vector2(u * 0.68, u * 0.78), Vector2(u * 0.44, u * 0.3)), Color("5b8cff"))
			for k in 3:
				c.draw_rect(Rect2(carte.position + Vector2(u * 0.25, u * 1.18 + k * u * 0.16), Vector2(u * 1.3 - k * u * 0.25, u * 0.08)), Color(0.8, 0.8, 0.86))
		"bot":
			# 🤖 Une tête de robot avec des yeux qui brillent et une antenne
			var tete := Rect2(centre + Vector2(-u * 0.8, -u * 0.55), Vector2(u * 1.6, u * 1.3))
			c.draw_rect(tete, Color(0.55, 0.58, 0.68))
			c.draw_rect(tete, ENCRE, false, 2.0)
			c.draw_line(centre + Vector2(0.0, -u * 0.55), centre + Vector2(0.0, -u * 0.9), ENCRE, 3.0)
			c.draw_circle(centre + Vector2(0.0, -u * 0.95), u * 0.1, ACCENT)
			for s in [-1.0, 1.0]:
				c.draw_circle(centre + Vector2(s * u * 0.35, -u * 0.1), u * 0.2, ENCRE)
				c.draw_circle(centre + Vector2(s * u * 0.35, -u * 0.1), u * 0.12, Color("5bffb0"))
			c.draw_rect(Rect2(centre + Vector2(-u * 0.45, u * 0.3), Vector2(u * 0.9, u * 0.16)), ENCRE)
		"menu":
			# 🏠 Quatre plaques empilées, la première dorée
			for k in 4:
				var plaque := Rect2(centre + Vector2(-u * 1.1, -u * 0.95 + k * u * 0.5), Vector2(u * 2.2, u * 0.38))
				var style := StyleBoxFlat.new()
				style.bg_color = ACCENT if k == 0 else Color(0.06, 0.04, 0.12, 0.9)
				style.border_color = Color.WHITE if k == 0 else ACCENT
				style.set_border_width_all(1)
				style.border_width_left = 4
				style.set_corner_radius_all(6)
				style.draw(c.get_canvas_item(), plaque)
		"musique":
			# 🎵 Deux notes reliées
			var bas := centre + Vector2(0.0, u * 0.5)
			for s in [-1.0, 1.0]:
				c.draw_circle(bas + Vector2(s * u * 0.55, s * u * 0.1), u * 0.22, ACCENT)
				c.draw_line(bas + Vector2(s * u * 0.75, s * u * 0.1), bas + Vector2(s * u * 0.75, -u * 1.0 + s * u * 0.1), ACCENT, 4.0)
			c.draw_line(centre + Vector2(-u * 0.2, -u * 0.6), centre + Vector2(u * 0.2, -u * 0.4), ACCENT, 7.0)
		"cristal":
			# 💎 La gemme à six faces, aux couleurs qui tournent
			var sommets := [Vector2(0.0, -1.0), Vector2(0.6, -0.4), Vector2(0.5, 0.6), Vector2(0.0, 1.0), Vector2(-0.5, 0.6), Vector2(-0.6, -0.4)]
			var contour := PackedVector2Array()
			for s_ in sommets:
				contour.append(centre + s_ * u * 0.85)
			c.draw_circle(centre, u * 0.9, Color(1.0, 1.0, 1.0, 0.12))
			for i in 6:
				c.draw_colored_polygon(PackedVector2Array([centre, contour[i], contour[(i + 1) % 6]]), Color.from_hsv(i / 6.0, 0.7, 1.0))
			c.draw_polyline(contour + PackedVector2Array([contour[0]]), ENCRE, 2.0, true)
		"meteore":
			# ☄️ Une boule de feu qui tombe, avec sa traînée
			for k in 5:
				var p := centre + Vector2(u * 0.9, -u * 0.9) * (0.3 + k * 0.17)
				c.draw_circle(p, u * 0.14 + k * u * 0.03, Color(1.0, 0.55, 0.15, 0.35 - k * 0.05))
			c.draw_circle(centre + Vector2(-u * 0.1, u * 0.2), u * 0.5, Color("ff7a1a"))
			c.draw_circle(centre + Vector2(-u * 0.15, u * 0.15), u * 0.3, Color("ffd34d"))
		"arene":
			# 🌋 Un volcan au-dessus d'un lac de lave, des braises, et un éclair doré : « plus fluide »
			var sol := centre.y + u * 0.55
			c.draw_rect(Rect2(r.position.x, sol, r.size.x, r.end.y - sol), Color("7a1d0c"))
			c.draw_rect(Rect2(r.position.x, sol, r.size.x, u * 0.12), Color("ff8a2a"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(centre.x - u * 1.9, sol), Vector2(centre.x - u * 0.9, centre.y - u * 0.45), Vector2(centre.x - u * 0.1, sol)]), Color(0.22, 0.12, 0.2))
			c.draw_colored_polygon(PackedVector2Array([Vector2(centre.x - u * 0.3, sol), Vector2(centre.x + u * 0.6, centre.y - u * 0.85), Vector2(centre.x + u * 1.7, sol)]), Color(0.3, 0.15, 0.22))
			c.draw_colored_polygon(PackedVector2Array([Vector2(centre.x + u * 0.42, centre.y - u * 0.62), Vector2(centre.x + u * 0.6, centre.y - u * 0.85), Vector2(centre.x + u * 0.78, centre.y - u * 0.62)]), Color("ff8a2a"))
			for k in 7:
				var braise := Vector2(centre.x - u * 1.5 + k * u * 0.5, sol - u * 0.3 - fposmod(k * 23.0, u * 0.9))
				c.draw_circle(braise, u * 0.05, Color(1.0, 0.7, 0.3, 0.9))
			var eclair := PackedVector2Array([centre + Vector2(-u * 1.35, -u * 0.95), centre + Vector2(-u * 1.55, -u * 0.35), centre + Vector2(-u * 1.3, -u * 0.4), centre + Vector2(-u * 1.5, u * 0.15)])
			c.draw_polyline(eclair, ACCENT, 4.0, true)
		"fantome":
			# 👻 Une boule de feu bien réelle, une flèche, puis son fantôme qui s'efface en « pouf »
			c.draw_circle(centre + Vector2(-u * 1.1, 0.0), u * 0.42, Color("ff7a1a"))
			c.draw_circle(centre + Vector2(-u * 1.15, -u * 0.05), u * 0.24, Color("ffd34d"))
			c.draw_line(centre + Vector2(-u * 0.5, 0.0), centre + Vector2(u * 0.15, 0.0), Color(0.8, 0.8, 0.9), 3.0)
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(u * 0.3, 0.0), centre + Vector2(u * 0.05, -u * 0.18), centre + Vector2(u * 0.05, u * 0.18)]), Color(0.8, 0.8, 0.9))
			var tete := centre + Vector2(u * 1.0, -u * 0.1)
			var drap := PackedVector2Array([tete + Vector2(-u * 0.4, 0.0), tete + Vector2(-u * 0.4, u * 0.55), tete + Vector2(-u * 0.25, u * 0.4), tete + Vector2(-u * 0.1, u * 0.55), tete + Vector2(u * 0.1, u * 0.4), tete + Vector2(u * 0.25, u * 0.55), tete + Vector2(u * 0.4, u * 0.4), tete + Vector2(u * 0.4, 0.0)])
			c.draw_circle(tete, u * 0.4, Color(1.0, 1.0, 1.0, 0.38))
			c.draw_colored_polygon(drap, Color(1.0, 1.0, 1.0, 0.38))
			for s in [-1.0, 1.0]:
				c.draw_circle(tete + Vector2(s * u * 0.15, -u * 0.05), u * 0.06, Color(0.1, 0.08, 0.2, 0.6))
			for k in 6:
				var a := k * TAU / 6.0
				c.draw_line(tete + Vector2(cos(a), sin(a)) * u * 0.62, tete + Vector2(cos(a), sin(a)) * u * 0.85, Color(1.0, 1.0, 1.0, 0.6), 2.0)
		"telechargement":
			# ⬇️ Une flèche qui plonge dans un bac, une barre déjà bien remplie, et une plume : léger
			c.draw_rect(Rect2(centre + Vector2(-u * 0.55, -u * 0.95), Vector2(u * 0.3, u * 0.8)), ACCENT)
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-u * 0.9, -u * 0.2), centre + Vector2(0.0, -u * 0.2), centre + Vector2(-u * 0.4, u * 0.3)]), ACCENT)
			c.draw_polyline(PackedVector2Array([centre + Vector2(-u * 1.2, u * 0.15), centre + Vector2(-u * 1.2, u * 0.5), centre + Vector2(u * 0.4, u * 0.5), centre + Vector2(u * 0.4, u * 0.15)]), Color(0.8, 0.8, 0.9), 3.0)
			var barre := Rect2(centre + Vector2(-u * 1.3, u * 0.72), Vector2(u * 2.6, u * 0.2))
			c.draw_rect(barre, Color(0.2, 0.16, 0.32))
			c.draw_rect(Rect2(barre.position, Vector2(barre.size.x * 0.7, barre.size.y)), Color("5bffb0"))
			var plume := centre + Vector2(u * 1.1, -u * 0.45)
			c.draw_colored_polygon(PackedVector2Array([plume + Vector2(0.0, -u * 0.5), plume + Vector2(u * 0.3, -u * 0.1), plume + Vector2(0.0, u * 0.45), plume + Vector2(-u * 0.3, -u * 0.1)]), Color(0.9, 0.9, 1.0, 0.9))
			c.draw_line(plume + Vector2(0.0, -u * 0.45), plume + Vector2(0.0, u * 0.6), Color(0.5, 0.5, 0.7), 2.0)
		"grille":
			# 🧩 Une grille de cases et un jeton doré sur l'une d'elles
			for i in 3:
				for j in 3:
					var case_ := Rect2(centre + Vector2(-u * 1.1 + i * u * 0.75, -u * 0.95 + j * u * 0.65), Vector2(u * 0.65, u * 0.55))
					c.draw_rect(case_, Color(0.2, 0.16, 0.32))
					c.draw_rect(case_, Color(0.5, 0.45, 0.65), false, 1.0)
			c.draw_circle(centre + Vector2(-u * 0.025, -u * 0.025), u * 0.26, ACCENT)
			c.draw_circle(centre + Vector2(-u * 0.025, -u * 0.025), u * 0.26, ENCRE, false, 2.0)
