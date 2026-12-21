extends PanelContainer
## 🏆 Panneau « Ligues » du menu principal : à gauche, le grand écusson de la ligue du joueur et
## ses points ; à droite, le classement de la semaine (20 lignes qui défilent, podium payé en
## pièces, la ligne du joueur mise en valeur ou rappelée en bas) ; dessous, le chemin des huit
## ligues. Le panneau ne calcule et ne télécharge rien : il montre le dictionnaire reçu par
## afficher(), qu'on peut rappeler n'importe quand. ouvrir() émet « demande_donnees ».
## Les règles sont dans scripts/coeur/ligues.gd, le dessin des écussons dans scripts/menus/ecusson_ligue.gd.

signal ferme
signal demande_donnees

const ACCENT := Color("f2c14e")
const VERT := Color("9bffd0")
const GRIS := Color(0.8, 0.8, 0.86)
const ORANGE := Color("ff9f6b")
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_CARTE_ACTIVE := Color(0.13, 0.1, 0.22, 0.95)
const MEDAILLES := [Color("f2c14e"), Color("cfd6e4"), Color("d8915a")] ## 🥇 les trois premiers
const LIGUES := preload("res://scripts/coeur/ligues.gd")
const ECUSSON := preload("res://scripts/menus/ecusson_ligue.gd")
const SCRIPT_BOUTIQUE := preload("res://scripts/menus/boutique.gd")
const LIGNES_MAX := 20
const HAUTEUR_LIGNE := 42.0
const ECART_LIGNES := 4
const LARGEUR_GAUCHE := 280.0
const LARGEUR_DROITE := 530.0
const HAUTEUR_LISTE := 310.0
const RAYON_GRAND := 80.0
const ECART_COLONNES := 24

## 🏆 Ce qui est affiché (voir afficher) ; au départ, rien n'est encore arrivé
var donnees := {"palier": 1, "points": 0, "progres": 0, "demande": 0, "points_semaine": 0, "etat": "chargement", "lignes": [], "ma_place": 0, "pseudo": "", "reste": 0.0}
var recu_a := 0 ## ⏳ l'instant (ms) où « reste » a été reçu, pour le décompte
var a_centrer := false ## 🏆 à l'ouverture, la liste va d'elle-même à la ligne du joueur
var grand: Control
var nom_ligue: Label
var barre: Control
var suite: Label
var semaine: Label
var fin: Label
var defilement: ScrollContainer
var liste: VBoxContainer
var pied: VBoxContainer
var chemin: Control
var ma_ligne: Control = null


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := Label.new()
	titre.text = "Ligues"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", ECART_COLONNES)
	colonne.add_child(corps)
	# 🏆 À gauche : la ligue du joueur
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(LARGEUR_GAUCHE, 0.0)
	gauche.alignment = BoxContainer.ALIGNMENT_CENTER
	gauche.add_theme_constant_override("separation", 6)
	corps.add_child(gauche)
	grand = Control.new()
	grand.custom_minimum_size = Vector2(LARGEUR_GAUCHE, RAYON_GRAND * 2.3)
	grand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grand.draw.connect(_dessiner_grand)
	gauche.add_child(grand)
	nom_ligue = _etiquette(26, Color.WHITE)
	gauche.add_child(nom_ligue)
	barre = Control.new()
	barre.custom_minimum_size = Vector2(LARGEUR_GAUCHE, 28.0)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.draw.connect(_dessiner_barre)
	gauche.add_child(barre)
	suite = _etiquette(16, GRIS)
	suite.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauche.add_child(suite)
	semaine = _etiquette(15, VERT)
	gauche.add_child(semaine)
	# 🏆 À droite : le classement de la semaine
	var droite := VBoxContainer.new()
	droite.custom_minimum_size = Vector2(LARGEUR_DROITE, 0.0)
	droite.add_theme_constant_override("separation", 6)
	corps.add_child(droite)
	var entete := HBoxContainer.new()
	droite.add_child(entete)
	var titre_classement := _etiquette(20, ACCENT)
	titre_classement.text = "Classement de la semaine"
	titre_classement.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre_classement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre_classement)
	fin = _etiquette(15, GRIS)
	fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	entete.add_child(fin)
	defilement = ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(LARGEUR_DROITE, HAUTEUR_LISTE)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	droite.add_child(defilement)
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	liste = VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("separation", ECART_LIGNES)
	defilement.add_child(liste)
	pied = VBoxContainer.new()
	pied.custom_minimum_size = Vector2(0.0, HAUTEUR_LIGNE)
	pied.alignment = BoxContainer.ALIGNMENT_CENTER
	droite.add_child(pied)
	# 🗺️ Dessous : le chemin des huit ligues
	chemin = Control.new()
	chemin.custom_minimum_size = Vector2(LARGEUR_GAUCHE + float(ECART_COLONNES) + LARGEUR_DROITE, 80.0)
	chemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chemin.draw.connect(_dessiner_chemin)
	colonne.add_child(chemin)
	var aide := _etiquette(15, GRIS)
	aide.text = Partie.aide("Haut / Bas : faire défiler le classement        Échap : retour", "Glisse le doigt sur le classement pour le faire défiler        " + Partie.AIDE_RETOUR_TACTILE)
	colonne.add_child(aide)
	# ⏳ Le temps restant se met à jour tout seul, une fois par demi-minute (un seul texte)
	var horloge := Timer.new()
	horloge.wait_time = 30.0
	horloge.autostart = true
	horloge.timeout.connect(_rafraichir_fin)
	add_child(horloge)
	_rafraichir()


## 🏆 Ouvre le panneau (appelé par le menu principal) et demande des données fraîches
func ouvrir() -> void:
	visible = true
	a_centrer = true
	_rafraichir()
	demande_donnees.emit()


## 🏆 Montre ces données : {palier, points, progres, demande, points_semaine, etat ("chargement",
## "pret" ou "hors_ligne"), lignes ([{pseudo, points, palier, moi}], déjà triées), ma_place
## (0 si inconnue), pseudo ("" si aucun), reste (secondes avant la fin de la semaine)}
func afficher(d: Dictionary) -> void:
	donnees = d
	recu_a = Time.get_ticks_msec()
	if is_node_ready():
		_rafraichir()


func _etiquette(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


func _palier() -> int:
	return clampi(int(donnees.get("palier", 1)), 1, LIGUES.palier_max())


## 🔢 « 12 340 » : les milliers séparés, plus facile à lire
static func _nombre(n: int) -> String:
	var texte := str(absi(n))
	var sortie := ""
	while texte.length() > 3:
		sortie = " " + texte.right(3) + sortie
		texte = texte.left(texte.length() - 3)
	return ("-" if n < 0 else "") + texte + sortie


static func _points(n: int) -> String:
	return "%s point%s" % [_nombre(n), "s" if n > 1 else ""]


func _rafraichir() -> void:
	var palier := _palier()
	var couleur: Color = LIGUES.couleur(palier)
	nom_ligue.text = "Ligue " + LIGUES.nom(palier)
	nom_ligue.add_theme_color_override("font_color", couleur.lightened(0.35))
	var total := int(donnees.get("points", 0))
	var au_sommet := palier >= LIGUES.palier_max()
	barre.visible = not au_sommet
	if au_sommet:
		# 👑 Dernier palier : plus rien à viser, seulement le total
		suite.text = "Tout en haut du chemin !\n%s au total" % _points(total)
		suite.add_theme_color_override("font_color", ACCENT)
	else:
		var manque := maxi(int(donnees.get("demande", 0)) - int(donnees.get("progres", 0)), 0)
		suite.text = "Encore %s pour %s" % [_points(manque), LIGUES.nom(palier + 1)]
		suite.add_theme_color_override("font_color", GRIS)
	semaine.text = "Cette semaine : %s" % _points(int(donnees.get("points_semaine", 0)))
	grand.queue_redraw()
	barre.queue_redraw()
	chemin.queue_redraw()
	_rafraichir_fin()
	_rafraichir_classement()


## ⏳ « Se termine dans 3 j 4 h », seulement quand le classement est là
func _rafraichir_fin() -> void:
	if String(donnees.get("etat", "")) != "pret":
		fin.text = ""
		return
	var s := float(donnees.get("reste", 0.0)) - float(Time.get_ticks_msec() - recu_a) / 1000.0
	if s <= 0.0:
		fin.text = "Nouvelle semaine dans un instant"
		return
	var jours := int(floor(s / 86400.0))
	var heures := int(floor(fmod(s, 86400.0) / 3600.0))
	var minutes := maxi(int(floor(fmod(s, 3600.0) / 60.0)), 1)
	if jours > 0:
		fin.text = "Se termine dans %d j %d h" % [jours, heures]
	elif heures > 0:
		fin.text = "Se termine dans %d h %d min" % [heures, minutes]
	else:
		fin.text = "Se termine dans %d min" % minutes


func _rafraichir_classement() -> void:
	for enfant in liste.get_children():
		liste.remove_child(enfant)
		enfant.queue_free()
	for enfant in pied.get_children():
		pied.remove_child(enfant)
		enfant.queue_free()
	ma_ligne = null
	var etat := String(donnees.get("etat", "chargement"))
	var lignes: Array = donnees.get("lignes", [])
	var pseudo := String(donnees.get("pseudo", ""))
	var ma_place := int(donnees.get("ma_place", 0))
	var nombre := mini(lignes.size(), LIGNES_MAX)
	var dedans := false ## 🏆 le joueur est dans les lignes affichées
	if etat == "hors_ligne":
		_message("Pas de connexion à Internet", "Le classement reviendra dès que tu seras en ligne.\nTes points de ligue, eux, sont bien gardés.")
	elif etat != "pret":
		_message("Chargement du classement…", "")
	elif nombre == 0:
		_message("Personne n'a encore joué cette semaine :\nprends la première place !", "")
	else:
		var podium := nombre >= int(LIGUES.JOUEURS_MIN_PODIUM)
		for k in nombre:
			var l: Dictionary = lignes[k]
			var moi := bool(l.get("moi", false))
			var gain := int(LIGUES.PIECES_PODIUM[k]) if podium and k < LIGUES.PIECES_PODIUM.size() else 0
			var rangee := _ligne(k + 1, int(l.get("palier", 1)), String(l.get("pseudo", "")), int(l.get("points", 0)), moi, gain)
			liste.add_child(rangee)
			if moi:
				dedans = true
				ma_ligne = rangee
	# 🏆 Le pied : la ligne du joueur s'il est plus bas que les lignes affichées, sinon un conseil
	if pseudo == "":
		_conseil("Choisis ton pseudo dans « Jouer en ligne » pour apparaître ici.", ORANGE)
	elif etat != "pret":
		pass
	elif not dedans and ma_place > 0:
		pied.add_child(_ligne(ma_place, _palier(), pseudo, int(donnees.get("points_semaine", 0)), true, 0))
	elif not dedans:
		_conseil("Joue un match pour entrer dans le classement de la semaine.", VERT)
	elif nombre < int(LIGUES.JOUEURS_MIN_PODIUM):
		_conseil("À partir de %d joueurs classés, les premiers gagnent des pièces." % int(LIGUES.JOUEURS_MIN_PODIUM), GRIS)
	else:
		_conseil("À la fin de la semaine, les trois premiers gagnent leurs pièces.", GRIS)
	if a_centrer and etat == "pret":
		a_centrer = false
		_montrer_ma_ligne.call_deferred()


## 🏆 Un message à la place des lignes (chargement, hors ligne, classement vide)
func _message(texte: String, detail: String) -> void:
	var bloc := VBoxContainer.new()
	bloc.custom_minimum_size = Vector2(0.0, HAUTEUR_LISTE - 8.0)
	bloc.alignment = BoxContainer.ALIGNMENT_CENTER
	bloc.add_theme_constant_override("separation", 8)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liste.add_child(bloc)
	var l := _etiquette(20, Color.WHITE)
	l.text = texte
	bloc.add_child(l)
	if detail != "":
		var d := _etiquette(16, GRIS)
		d.text = detail
		bloc.add_child(d)


func _conseil(texte: String, couleur: Color) -> void:
	var l := _etiquette(15, couleur)
	l.text = texte
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pied.add_child(l)


## 🏆 Une ligne du classement : place, écusson, pseudo, gain du podium, points
func _ligne(place: int, palier: int, pseudo: String, points: int, moi: bool, gain: int) -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = Vector2(0.0, HAUTEUR_LIGNE)
	cadre.mouse_filter = Control.MOUSE_FILTER_PASS # (le doigt et la molette font défiler la liste)
	var style := StyleBoxFlat.new()
	style.bg_color = FOND_CARTE_ACTIVE if moi else FOND_CARTE
	style.set_corner_radius_all(10)
	style.content_margin_left = 8.0
	style.content_margin_right = 14.0
	if moi:
		style.border_color = VERT
		style.set_border_width_all(2)
	elif place <= 3 and gain > 0:
		style.border_color = Color(MEDAILLES[place - 1], 0.55)
		style.border_width_left = 4
	cadre.add_theme_stylebox_override("panel", style)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 8)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(rangee)
	var pastille := Control.new()
	pastille.custom_minimum_size = Vector2(52.0, HAUTEUR_LIGNE - 4.0)
	pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastille.draw.connect(_dessiner_place.bind(pastille, place))
	rangee.add_child(pastille)
	var ecusson := Control.new()
	ecusson.custom_minimum_size = Vector2(40.0, HAUTEUR_LIGNE - 4.0)
	ecusson.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecusson.draw.connect(func() -> void: ECUSSON.dessiner(ecusson, Vector2(ecusson.size.x * 0.5, ecusson.size.y * 0.5 - 1.5), 16.5, palier))
	rangee.add_child(ecusson)
	var nom := _etiquette(18, VERT if moi else Color.WHITE)
	nom.text = pseudo
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.clip_text = true
	nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rangee.add_child(nom)
	if gain > 0:
		var pieces: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("+%d" % gain, 16, ACCENT)
		pieces.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icone: Control = pieces.get_meta("icone")
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rangee.add_child(pieces)
	var score := _etiquette(17, VERT if moi else GRIS)
	score.text = _points(points)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score.custom_minimum_size = Vector2(118.0, 0.0)
	rangee.add_child(score)
	return cadre


## 🥇 La place : une médaille pour les trois premiers, un simple numéro ensuite
func _dessiner_place(c: Control, place: int) -> void:
	var milieu := c.size * 0.5
	var police := c.get_theme_default_font()
	var texte := _nombre(place)
	var taille := 17 if texte.length() <= 3 else 14
	var couleur := GRIS
	if place <= 3:
		var medaille: Color = MEDAILLES[place - 1]
		c.draw_circle(milieu, 14.0, medaille.darkened(0.45))
		c.draw_circle(milieu, 12.0, medaille)
		c.draw_arc(milieu, 9.0, PI * 1.05, PI * 1.6, 8, Color(1.0, 1.0, 1.0, 0.6), 1.5, true)
		couleur = Color(0.16, 0.09, 0.02)
	var mesure := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	var ou := Vector2(milieu.x - mesure.x * 0.5, milieu.y + (police.get_ascent(taille) - police.get_descent(taille)) * 0.5)
	c.draw_string(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


## 🏆 Le grand écusson, sur un halo à la couleur de la ligue
func _dessiner_grand() -> void:
	var milieu := Vector2(grand.size.x * 0.5, grand.size.y * 0.5 - RAYON_GRAND * 0.04)
	var couleur: Color = LIGUES.couleur(_palier())
	grand.draw_circle(milieu, RAYON_GRAND * 1.4, Color(couleur, 0.05))
	grand.draw_circle(milieu, RAYON_GRAND * 1.16, Color(couleur, 0.08))
	ECUSSON.dessiner(grand, milieu, RAYON_GRAND, _palier())


## 📊 La barre de points du palier : « 120 / 200 points »
func _dessiner_barre() -> void:
	var demande := maxi(int(donnees.get("demande", 0)), 1)
	var progres := clampi(int(donnees.get("progres", 0)), 0, demande)
	var couleur: Color = LIGUES.couleur(_palier())
	var cadre := Rect2(Vector2(10.0, 2.0), Vector2(barre.size.x - 20.0, barre.size.y - 4.0))
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(1.0, 1.0, 1.0, 0.1)
	fond.set_corner_radius_all(12)
	barre.draw_style_box(fond, cadre)
	if progres > 0:
		var plein := StyleBoxFlat.new()
		plein.bg_color = couleur.darkened(0.25)
		plein.set_corner_radius_all(12)
		barre.draw_style_box(plein, Rect2(cadre.position, Vector2(maxf(cadre.size.x * float(progres) / float(demande), cadre.size.y), cadre.size.y)))
	var police := barre.get_theme_default_font()
	var texte := "%s / %s" % [_nombre(progres), _points(demande)]
	var mesure := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var ou := Vector2((barre.size.x - mesure.x) * 0.5, barre.size.y * 0.5 + (police.get_ascent(15) - police.get_descent(15)) * 0.5)
	barre.draw_string_outline(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.0, 0.0, 0.0, 0.75))
	barre.draw_string(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## 🗺️ Le chemin : huit écussons reliés ; les ligues passées allumées, l'actuelle entourée d'or,
## celles à venir éteintes
func _dessiner_chemin() -> void:
	var actuelle: int = LIGUES.indice(_palier())
	var nombre: int = LIGUES.LIGUES.size()
	var pas := chemin.size.x / float(nombre)
	var y := 30.0
	var r := 19.0
	var police := chemin.get_theme_default_font()
	for k in nombre - 1:
		var depart := Vector2((float(k) + 0.5) * pas + 34.0, y)
		var arrivee := Vector2((float(k) + 1.5) * pas - 34.0, y)
		if k < actuelle:
			chemin.draw_line(depart, arrivee, Color(ACCENT, 0.85), 3.0, true)
		else:
			chemin.draw_dashed_line(depart, arrivee, Color(1.0, 1.0, 1.0, 0.22), 2.0, 6.0)
	for k in nombre:
		var milieu := Vector2((float(k) + 0.5) * pas, y)
		var texte := String(LIGUES.LIGUES[k][0])
		var couleur := Color(0.62, 0.6, 0.72)
		if k < actuelle:
			ECUSSON.dessiner(chemin, milieu, r, k * int(LIGUES.DIVISIONS) + int(LIGUES.DIVISIONS))
			couleur = GRIS
		elif k == actuelle:
			chemin.draw_circle(milieu + Vector2(0.0, 1.0), r * 1.5, Color(ACCENT, 0.14))
			chemin.draw_arc(milieu + Vector2(0.0, 1.0), r * 1.5, 0.0, TAU, 40, ACCENT, 2.0, true)
			ECUSSON.dessiner(chemin, milieu, r, _palier())
			couleur = ACCENT
		else:
			ECUSSON.dessiner(chemin, milieu, r, k * int(LIGUES.DIVISIONS) + 1, true)
		var mesure := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		chemin.draw_string(police, Vector2(milieu.x - mesure.x * 0.5, y + r * 1.5 + 18.0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, couleur)


## 🏆 Fait défiler la liste juste ce qu'il faut pour voir la ligne du joueur
func _montrer_ma_ligne() -> void:
	if ma_ligne == null or not is_instance_valid(ma_ligne) or not ma_ligne.is_inside_tree():
		return
	var haut: float = ma_ligne.position.y
	var bas: float = haut + ma_ligne.size.y
	if bas > float(defilement.scroll_vertical) + defilement.size.y:
		defilement.scroll_vertical = int(bas - defilement.size.y + float(ECART_LIGNES))
	elif haut < float(defilement.scroll_vertical):
		defilement.scroll_vertical = int(haut - float(ECART_LIGNES))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	var saut := int(HAUTEUR_LIGNE + float(ECART_LIGNES)) * 2
	if Partie.action_pressee(event, "ui_cancel"):
		Sons.jouer("retour")
		ferme.emit()
	elif Partie.action_pressee(event, "ui_up"):
		defilement.scroll_vertical -= saut
	elif Partie.action_pressee(event, "ui_down"):
		defilement.scroll_vertical += saut
	else:
		return
	Partie.evenement_traite()
