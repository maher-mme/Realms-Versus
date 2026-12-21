extends PanelContainer
## 📊 Panneau « Stats » du menu principal : à gauche, le combattant favori (le plus joué) mis en
## scène sur son île, devant un bandeau à sa couleur, puis le bilan (taux de victoire, victoires
## contre défaites) et la ligue ; à droite, les étoiles de la semaine et l'Arcade, puis le tableau
## des combattants joués (portrait, parties, victoires, KO, rang et avancée vers le suivant).
## Le panneau ne calcule rien : il montre le dictionnaire reçu par afficher() ; donnees() le
## fabrique à partir de Partie, et ouvrir() fait les deux d'un coup.
## De la même famille que scripts/menus/panneau_ligues.gd (mêmes couleurs, mêmes écussons).

signal ferme

const ACCENT := Color("f2c14e")
const VERT := Color("9bffd0")
const GRIS := Color(0.8, 0.8, 0.86)
const ORANGE := Color("ff9f6b")
const NUIT := Color(0.06, 0.04, 0.12)
const FOND_LIGNE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_LIGNE_FAVORI := Color(0.13, 0.1, 0.22, 0.95)
const SANS_COULEUR := Color(0.45, 0.42, 0.6) ## 🎨 tant qu'aucun combattant n'est connu
const LIGUES := preload("res://scripts/coeur/ligues.gd")
const ECUSSON := preload("res://scripts/menus/ecusson_ligue.gd")
const COMBATTANTS_MAX := 18
const HAUTEUR_LIGNE := 54.0
const ECART_LIGNES := 4
const LIGNES_VISIBLES := 6
const LARGEUR_GAUCHE := 260.0
const HAUTEUR_SCENE := 224.0
const ECART_COLONNES := 24
## 📐 Les colonnes du tableau : portrait, nom (au moins), parties, victoires, KO donnés, KO reçus, rang
const L_PORTRAIT := 52.0
const L_NOM := 140.0
const L_CHIFFRES := [52.0, 62.0, 68.0, 60.0]
const L_RANG := 208.0
const ECART_CASES := 8
const MARGE_LIGNE_GAUCHE := 8.0
const MARGE_LIGNE_DROITE := 10.0

## 📊 Ce qui est affiché (voir afficher) ; au départ, un bilan vide
var affiche := {"palier": 1, "progres": 0, "demande": 0, "points": 0, "victoires": 0, "defaites": 0, "etoiles": 0, "arcades": 0, "meilleur_temps": -1.0, "combattants": []}
var modeles := {} ## 🖼️ id → {sprite (hors de l'arbre, à dupliquer, ou null), couleur, facteur}
var largeur_barre := 14.0 ## 📱 la barre de défilement (plus large au doigt)
var scene_favori: Control
var devant_favori: Control
var sprite_favori: AnimatedSprite2D = null
var nom_favori: Label
var detail_favori: Label
var taux: Label
var legende_taux: Label
var barre_bilan: Control
var texte_victoires: Label
var texte_defaites: Label
var ecusson: Control
var nom_ligue: Label
var barre_ligue: Control
var compteurs: Control
var entete: HBoxContainer
var fin_entete: Control ## 📐 la place de la barre de défilement, quand elle est là
var defilement: ScrollContainer
var marge_liste: MarginContainer ## 📐 garde les lignes à côté de la barre de défilement, pas dessous
var liste: VBoxContainer
var aide: Label ## ⌨️ la ligne d'aide du bas (sans « faire défiler » quand la liste est vide)


func _ready() -> void:
	largeur_barre = 26.0 if Partie.tactile_actif() else 14.0
	var largeur_droite := _largeur_tableau() + largeur_barre
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := _etiquette(30, ACCENT)
	titre.text = "Stats"
	colonne.add_child(titre)
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", ECART_COLONNES)
	colonne.add_child(corps)
	# ⭐ À gauche : le favori sur son île, le bilan, la ligue
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(LARGEUR_GAUCHE, 0.0)
	gauche.add_theme_constant_override("separation", 5)
	corps.add_child(gauche)
	scene_favori = Control.new()
	scene_favori.custom_minimum_size = Vector2(LARGEUR_GAUCHE, HAUTEUR_SCENE)
	scene_favori.clip_contents = true
	scene_favori.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_favori.draw.connect(_dessiner_scene)
	gauche.add_child(scene_favori)
	devant_favori = Control.new()
	devant_favori.set_anchors_preset(Control.PRESET_FULL_RECT)
	devant_favori.mouse_filter = Control.MOUSE_FILTER_IGNORE
	devant_favori.z_index = 1 # ⭐ (l'étiquette et la médaille passent devant le combattant)
	devant_favori.draw.connect(_dessiner_devant)
	scene_favori.add_child(devant_favori)
	nom_favori = _etiquette(26, Color.WHITE)
	nom_favori.clip_text = true
	nom_favori.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gauche.add_child(nom_favori)
	detail_favori = _etiquette(15, GRIS)
	gauche.add_child(detail_favori)
	gauche.add_child(_espace(4.0))
	var bilan := HBoxContainer.new()
	bilan.add_theme_constant_override("separation", 12)
	gauche.add_child(bilan)
	taux = _etiquette(40, Color.WHITE)
	taux.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	taux.add_theme_constant_override("line_spacing", 0)
	bilan.add_child(taux)
	legende_taux = _etiquette(15, GRIS)
	legende_taux.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	legende_taux.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bilan.add_child(legende_taux)
	barre_bilan = Control.new()
	barre_bilan.custom_minimum_size = Vector2(LARGEUR_GAUCHE, 14.0)
	barre_bilan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre_bilan.draw.connect(_dessiner_bilan)
	gauche.add_child(barre_bilan)
	var legende := HBoxContainer.new()
	gauche.add_child(legende)
	texte_victoires = _etiquette(16, VERT)
	texte_victoires.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texte_victoires.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legende.add_child(texte_victoires)
	texte_defaites = _etiquette(16, ORANGE)
	texte_defaites.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	legende.add_child(texte_defaites)
	gauche.add_child(_espace(6.0))
	var ligue := HBoxContainer.new()
	ligue.add_theme_constant_override("separation", 10)
	gauche.add_child(ligue)
	ecusson = Control.new()
	ecusson.custom_minimum_size = Vector2(54.0, 58.0)
	ecusson.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecusson.draw.connect(func() -> void: ECUSSON.dessiner(ecusson, Vector2(ecusson.size.x * 0.5, ecusson.size.y * 0.5 - 2.0), 24.0, _palier()))
	ligue.add_child(ecusson)
	var bloc_ligue := VBoxContainer.new()
	bloc_ligue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bloc_ligue.alignment = BoxContainer.ALIGNMENT_CENTER
	bloc_ligue.add_theme_constant_override("separation", 3)
	ligue.add_child(bloc_ligue)
	nom_ligue = _etiquette(19, Color.WHITE)
	nom_ligue.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bloc_ligue.add_child(nom_ligue)
	barre_ligue = Control.new()
	barre_ligue.custom_minimum_size = Vector2(0.0, 24.0)
	barre_ligue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre_ligue.draw.connect(_dessiner_barre_ligue)
	bloc_ligue.add_child(barre_ligue)
	# 📊 À droite : les trois compteurs, puis le tableau des combattants
	var droite := VBoxContainer.new()
	droite.custom_minimum_size = Vector2(largeur_droite, 0.0)
	droite.add_theme_constant_override("separation", 8)
	corps.add_child(droite)
	compteurs = Control.new()
	compteurs.custom_minimum_size = Vector2(largeur_droite, 54.0)
	compteurs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compteurs.draw.connect(_dessiner_compteurs)
	droite.add_child(compteurs)
	entete = _entete()
	droite.add_child(entete)
	defilement = ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(largeur_droite, float(LIGNES_VISIBLES) * (HAUTEUR_LIGNE + float(ECART_LIGNES)) - float(ECART_LIGNES))
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	droite.add_child(defilement)
	Partie.preparer_defilement(defilement) # 📱 barre large, attrapable au doigt
	marge_liste = MarginContainer.new()
	marge_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marge_liste.mouse_filter = Control.MOUSE_FILTER_PASS
	for cote: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge_liste.add_theme_constant_override(cote, 0)
	defilement.add_child(marge_liste)
	liste = VBoxContainer.new()
	liste.add_theme_constant_override("separation", ECART_LIGNES)
	marge_liste.add_child(liste)
	aide = _etiquette(15, GRIS)
	colonne.add_child(aide)
	_rafraichir()


func _exit_tree() -> void:
	for m: Dictionary in modeles.values():
		var sprite: AnimatedSprite2D = m["sprite"]
		if sprite != null and is_instance_valid(sprite):
			sprite.free() # 🖼️ (les modèles ne sont jamais dans l'arbre)
	modeles.clear()


## 📊 Ouvre le panneau (appelé par le menu principal) avec le bilan du moment, liste en haut
func ouvrir() -> void:
	visible = true
	afficher(donnees())
	if is_node_ready():
		defilement.scroll_vertical = 0


## 📊 Montre ces données : {palier, progres, demande, points (total), victoires, defaites, etoiles,
## arcades, meilleur_temps (secondes, négatif si aucun), combattants ([{id, nom, parties,
## victoires, ko_donnes, ko_recus, rang ("" si aucun), couleur_rang, suivant (0 au dernier rang),
## nom_suivant, fraction (0 à 1)}], déjà triés, le favori en premier)}
func afficher(d: Dictionary) -> void:
	affiche = d
	if is_node_ready():
		_rafraichir()


## 📊 Le bilan lu dans Partie, prêt pour afficher() : les combattants joués, les plus joués
## d'abord (puis les plus victorieux), 18 au plus
static func donnees() -> Dictionary:
	var combattants: Array[Dictionary] = []
	for cle: Variant in Partie.stats_persos.keys():
		var id := String(cle)
		var s: Dictionary = Partie.stats_persos[cle]
		var r: Dictionary = Partie.rang_de(id)
		var suivant := int(r["suivant"])
		var nom_suivant := ""
		for palier: Array in Partie.RANGS:
			if int(palier[0]) == suivant:
				nom_suivant = String(palier[1])
		combattants.append({
			"id": id, "nom": Partie.nom_affiche(id),
			"parties": int(s.get("parties", 0)), "victoires": int(s.get("victoires", 0)),
			"ko_donnes": int(s.get("ko_donnes", 0)), "ko_recus": int(s.get("ko_recus", 0)),
			"rang": String(r["nom"]), "couleur_rang": r["couleur"], "suivant": suivant,
			"nom_suivant": nom_suivant, "fraction": Partie.rang_fraction(id),
		})
	combattants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["parties"]) != int(b["parties"]):
			return int(a["parties"]) > int(b["parties"])
		if int(a["victoires"]) != int(b["victoires"]):
			return int(a["victoires"]) > int(b["victoires"])
		return String(a["nom"]) < String(b["nom"])
	)
	if combattants.size() > COMBATTANTS_MAX:
		combattants.resize(COMBATTANTS_MAX)
	var progres: Array[int] = Partie.progres_palier()
	var meilleur := -1.0
	if not Partie.arcade_records.is_empty():
		var record: Dictionary = Partie.arcade_records[0]
		meilleur = float(record.get("temps", -1.0))
	return {
		"palier": Partie.palier(), "progres": progres[0], "demande": progres[1], "points": Partie.xp,
		"victoires": Partie.victoires, "defaites": Partie.defaites, "etoiles": Partie.etoiles,
		"arcades": Partie.arcade_finies, "meilleur_temps": meilleur, "combattants": combattants,
	}


func _etiquette(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


func _espace(hauteur: float) -> Control:
	var e := Control.new()
	e.custom_minimum_size = Vector2(0.0, hauteur)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func _palier() -> int:
	return clampi(int(affiche.get("palier", 1)), 1, LIGUES.palier_max())


func _combattants() -> Array:
	var c: Array = affiche.get("combattants", [])
	return c


## ⭐ Le favori : le premier de la liste, ou un dictionnaire vide si personne n'a joué
func _favori() -> Dictionary:
	var c := _combattants()
	if c.is_empty():
		return {}
	var premier: Dictionary = c[0]
	return premier


## 📐 La largeur d'une ligne du tableau (sans la barre de défilement)
func _largeur_tableau() -> float:
	var total := MARGE_LIGNE_GAUCHE + MARGE_LIGNE_DROITE + L_PORTRAIT + L_NOM + L_RANG + float(ECART_CASES) * 6.0
	for l: float in L_CHIFFRES:
		total += l
	return total


## 🔢 « 12 340 » : les milliers séparés, plus facile à lire
static func _nombre(n: int) -> String:
	var texte := str(absi(n))
	var sortie := ""
	while texte.length() > 3:
		sortie = " " + texte.right(3) + sortie
		texte = texte.left(texte.length() - 3)
	return ("-" if n < 0 else "") + texte + sortie


## 🔢 « 1 victoire », « 14 victoires », « 0 victoire »
static func _compte(n: int, mot: String) -> String:
	return "%s %s%s" % [_nombre(n), mot, "s" if n > 1 else ""]


## 🎨 La couleur d'un combattant, éclaircie si elle est trop sombre pour se voir sur le fond
func _couleur_de(id: String) -> Color:
	var c: Color = _modele(id)["couleur"]
	if c.get_luminance() < 0.22:
		c = c.lightened(0.35)
	return c


## 🖼️ Le sprite modèle d'un combattant et sa couleur, lus une seule fois dans sa scène
func _modele(id: String) -> Dictionary:
	if modeles.has(id):
		var connu: Dictionary = modeles[id]
		return connu
	var m := {"sprite": null, "couleur": SANS_COULEUR, "facteur": 1.0}
	if id != "" and ResourceLoader.exists(String(Partie.DOSSIER_PERSONNAGES) + id + ".tscn"):
		var instance: Node = Partie.scene_personnage(id).instantiate()
		var original := instance.get_node_or_null("Sprite") as AnimatedSprite2D
		if original != null:
			var hauteur_corps := 95.0
			var forme := instance.get_node_or_null("Forme") as CollisionShape2D
			if forme != null and forme.shape is RectangleShape2D:
				var rectangle: RectangleShape2D = forme.shape
				hauteur_corps = maxf(rectangle.size.y, 1.0)
			m["sprite"] = original.duplicate()
			m["facteur"] = original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps)
		var couleur: Variant = instance.get("couleur")
		if couleur is Color:
			m["couleur"] = couleur
		instance.free()
	modeles[id] = m
	return m


## 🖼️ Une copie animée du sprite d'un combattant (null s'il n'existe plus dans le jeu)
func _sprite_de(id: String, echelle: float, ou: Vector2) -> AnimatedSprite2D:
	var m := _modele(id)
	var modele: AnimatedSprite2D = m["sprite"]
	if modele == null:
		return null
	var copie: AnimatedSprite2D = modele.duplicate()
	copie.position = ou
	copie.scale = Vector2(echelle, echelle) * float(m["facteur"])
	if copie.sprite_frames != null and copie.sprite_frames.has_animation("repos"):
		copie.play("repos")
	return copie


func _rafraichir() -> void:
	var favori := _favori()
	var victoires := maxi(int(affiche.get("victoires", 0)), 0)
	var defaites := maxi(int(affiche.get("defaites", 0)), 0)
	var parties := victoires + defaites
	# ⭐ Le favori
	if sprite_favori != null and is_instance_valid(sprite_favori):
		scene_favori.remove_child(sprite_favori)
		sprite_favori.queue_free()
	sprite_favori = null
	if favori.is_empty():
		nom_favori.text = "Pas encore de favori"
		nom_favori.add_theme_color_override("font_color", GRIS)
		detail_favori.text = "Joue un match pour le découvrir"
	else:
		var id := String(favori.get("id", ""))
		sprite_favori = _sprite_de(id, 0.75, Vector2(LARGEUR_GAUCHE * 0.5, HAUTEUR_SCENE - 46.0))
		if sprite_favori != null:
			scene_favori.add_child(sprite_favori)
		nom_favori.text = String(favori.get("nom", ""))
		nom_favori.add_theme_color_override("font_color", Color.WHITE)
		detail_favori.text = "%s  ·  %s" % [_compte(int(favori.get("parties", 0)), "partie"), _compte(int(favori.get("victoires", 0)), "victoire")]
	# 📊 Le bilan
	if parties > 0:
		taux.text = "%d %%" % int(round(100.0 * float(victoires) / float(parties)))
		taux.add_theme_color_override("font_color", Color.WHITE)
		legende_taux.text = "de victoires\nsur %s" % _compte(parties, "partie")
	else:
		taux.text = "– %"
		taux.add_theme_color_override("font_color", GRIS)
		legende_taux.text = "de victoires\naucune partie jouée"
	texte_victoires.text = _compte(victoires, "victoire")
	texte_defaites.text = _compte(defaites, "défaite")
	# 🏆 La ligue
	var palier := _palier()
	var couleur_ligue: Color = LIGUES.couleur(palier)
	nom_ligue.text = "Ligue " + LIGUES.nom(palier)
	nom_ligue.add_theme_color_override("font_color", couleur_ligue.lightened(0.35))
	scene_favori.queue_redraw()
	devant_favori.queue_redraw()
	barre_bilan.queue_redraw()
	ecusson.queue_redraw()
	barre_ligue.queue_redraw()
	compteurs.queue_redraw()
	_rafraichir_tableau()


func _rafraichir_tableau() -> void:
	for enfant in liste.get_children():
		liste.remove_child(enfant)
		enfant.queue_free()
	var combattants := _combattants()
	entete.modulate.a = 0.0 if combattants.is_empty() else 1.0
	if combattants.is_empty():
		aide.text = Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)
	else:
		aide.text = Partie.aide("Haut / Bas : faire défiler les combattants        Échap : retour", "Glisse le doigt sur les combattants pour les faire défiler        " + Partie.AIDE_RETOUR_TACTILE)
	_caler_barre.call_deferred()
	if combattants.is_empty():
		_message("Aucun match joué pour l'instant", "Lance un combat : tes combattants, leurs victoires,\nleurs KO et leurs rangs s'afficheront ici.")
		return
	var nombre := mini(combattants.size(), COMBATTANTS_MAX)
	for k in nombre:
		var f: Dictionary = combattants[k]
		liste.add_child(_ligne(f, k == 0))


## 📐 Quand la liste défile, les lignes s'arrêtent juste avant la barre (elles passaient dessous)
## et les titres des colonnes se décalent d'autant
func _caler_barre() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var barre := defilement.get_v_scroll_bar()
	var pris := 0.0
	if barre.visible:
		pris = maxf(defilement.size.x - barre.position.x, 0.0) + 4.0
	var deja := maxf(defilement.size.x - marge_liste.size.x, 0.0)
	marge_liste.add_theme_constant_override("margin_right", int(maxf(pris - deja, 0.0)))
	fin_entete.custom_minimum_size = Vector2(MARGE_LIGNE_DROITE - float(ECART_CASES) + pris, 0.0)


## 📊 Un message à la place du tableau (aucun match joué)
func _message(texte: String, detail: String) -> void:
	var bloc := VBoxContainer.new()
	bloc.custom_minimum_size = Vector2(0.0, defilement.custom_minimum_size.y - 8.0)
	bloc.alignment = BoxContainer.ALIGNMENT_CENTER
	bloc.add_theme_constant_override("separation", 8)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liste.add_child(bloc)
	var l := _etiquette(22, Color.WHITE)
	l.text = texte
	bloc.add_child(l)
	var d := _etiquette(16, GRIS)
	d.text = detail
	bloc.add_child(d)


## 📐 Les titres des colonnes, posés exactement au-dessus des cases des lignes
func _entete() -> HBoxContainer:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", ECART_CASES)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var debut := Control.new()
	debut.custom_minimum_size = Vector2(MARGE_LIGNE_GAUCHE + L_PORTRAIT - 4.0, 0.0)
	rangee.add_child(debut)
	var nom := _etiquette(13, GRIS)
	nom.text = "Combattant"
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rangee.add_child(nom)
	var titres := ["Parties", "Victoires", "KO donnés", "KO reçus"]
	for k in titres.size():
		var t := _etiquette(13, GRIS)
		t.text = String(titres[k])
		t.custom_minimum_size = Vector2(float(L_CHIFFRES[k]), 0.0)
		rangee.add_child(t)
	var rang := _etiquette(13, GRIS)
	rang.text = "Rang avec ce combattant"
	rang.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rang.custom_minimum_size = Vector2(L_RANG, 0.0)
	rangee.add_child(rang)
	fin_entete = Control.new()
	rangee.add_child(fin_entete)
	return rangee


## 📊 Une ligne du tableau : portrait, nom, parties, victoires, KO donnés, KO reçus, rang
func _ligne(f: Dictionary, favori: bool) -> PanelContainer:
	var id := String(f.get("id", ""))
	var couleur := _couleur_de(id)
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = Vector2(0.0, HAUTEUR_LIGNE)
	cadre.mouse_filter = Control.MOUSE_FILTER_PASS # (le doigt et la molette font défiler la liste)
	var style := StyleBoxFlat.new()
	style.bg_color = FOND_LIGNE_FAVORI if favori else FOND_LIGNE
	style.set_corner_radius_all(4)
	style.border_color = couleur
	style.border_width_left = 4
	style.content_margin_left = MARGE_LIGNE_GAUCHE
	style.content_margin_right = MARGE_LIGNE_DROITE
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	cadre.add_theme_stylebox_override("panel", style)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", ECART_CASES)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(rangee)
	# 🖼️ Le portrait : le combattant devant un pan de sa couleur
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(L_PORTRAIT - 4.0, HAUTEUR_LIGNE - 4.0)
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.draw.connect(_dessiner_portrait.bind(portrait, couleur))
	rangee.add_child(portrait)
	var sprite := _sprite_de(id, 0.21, Vector2((L_PORTRAIT - 4.0) * 0.5, HAUTEUR_LIGNE - 6.0))
	if sprite != null:
		portrait.add_child(sprite)
	var nom := _etiquette(18, Color.WHITE)
	nom.text = String(f.get("nom", ""))
	if _largeur_texte(self, nom.text, 18) > L_NOM:
		nom.add_theme_font_size_override("font_size", 16) # 🏷️ (un nom très long : un peu plus petit plutôt que coupé)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.custom_minimum_size = Vector2(L_NOM, 0.0)
	nom.clip_text = true
	nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rangee.add_child(nom)
	var valeurs := [int(f.get("parties", 0)), int(f.get("victoires", 0)), int(f.get("ko_donnes", 0)), int(f.get("ko_recus", 0))]
	var couleurs := [Color.WHITE, VERT, Color.WHITE, ORANGE]
	for k in valeurs.size():
		var chiffre := _etiquette(19, couleurs[k])
		chiffre.text = _nombre(int(valeurs[k]))
		chiffre.custom_minimum_size = Vector2(float(L_CHIFFRES[k]), 0.0)
		rangee.add_child(chiffre)
	var rang := Control.new()
	rang.custom_minimum_size = Vector2(L_RANG, HAUTEUR_LIGNE - 4.0)
	rang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rang.draw.connect(_dessiner_rang.bind(rang, f))
	rangee.add_child(rang)
	return cadre


## ✏️ Écrit un texte centré en hauteur sur « y » ; alignement : -1 à partir de x, 0 centré sur x,
## 1 finissant en x. Renvoie sa largeur.
func _ecrire(c: Control, texte: String, x: float, y: float, taille: int, couleur: Color, alignement := -1) -> float:
	var police := c.get_theme_default_font()
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var gauche := x
	if alignement == 0:
		gauche = x - largeur * 0.5
	elif alignement > 0:
		gauche = x - largeur
	c.draw_string(police, Vector2(gauche, y + (police.get_ascent(taille) - police.get_descent(taille)) * 0.5), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
	return largeur


func _largeur_texte(c: Control, texte: String, taille: int) -> float:
	return c.get_theme_default_font().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x


## ⭐ Le décor du favori : un bandeau oblique à sa couleur (comme celui du vainqueur en fin de
## combat) et l'île flottante sur laquelle il se tient
func _dessiner_scene() -> void:
	var favori := _favori()
	var vide := favori.is_empty()
	var couleur := SANS_COULEUR if vide else _couleur_de(String(favori.get("id", "")))
	var l := scene_favori.size.x
	var h := scene_favori.size.y
	var sol := h - 46.0
	var milieu := l * 0.5
	scene_favori.draw_colored_polygon(PackedVector2Array([Vector2(0.0, h * 0.58), Vector2(l, h * 0.12), Vector2(l, h * 0.6), Vector2(0.0, h * 1.06)]), Color(couleur.darkened(0.3), 0.3 if vide else 0.85))
	scene_favori.draw_colored_polygon(PackedVector2Array([Vector2(0.0, h * 0.5), Vector2(l, h * 0.04), Vector2(l, h * 0.08), Vector2(0.0, h * 0.54)]), Color(couleur.lightened(0.2), 0.25 if vide else 0.8))
	# 🏝️ L'île : le dessous en roche, le dessus à la couleur du combattant
	var roche := PackedVector2Array([Vector2(-78.0, 10.0), Vector2(78.0, 10.0), Vector2(60.0, 24.0), Vector2(34.0, 30.0), Vector2(14.0, 44.0), Vector2(-12.0, 34.0), Vector2(-44.0, 28.0), Vector2(-64.0, 20.0)])
	for i in roche.size():
		roche[i] += Vector2(milieu, sol)
	scene_favori.draw_colored_polygon(roche, Color(0.19, 0.16, 0.3))
	scene_favori.draw_colored_polygon(PackedVector2Array([Vector2(milieu - 78.0, sol + 10.0), Vector2(milieu + 78.0, sol + 10.0), Vector2(milieu + 68.0, sol + 17.0), Vector2(milieu - 70.0, sol + 17.0)]), Color(0.0, 0.0, 0.0, 0.25))
	var dessus := StyleBoxFlat.new()
	dessus.bg_color = Color(0.5, 0.48, 0.64) if vide else couleur.lightened(0.3)
	dessus.set_corner_radius_all(6)
	scene_favori.draw_style_box(dessus, Rect2(milieu - 86.0, sol - 3.0, 172.0, 14.0))
	var reflet := StyleBoxFlat.new()
	reflet.bg_color = Color(1.0, 1.0, 1.0, 0.35)
	reflet.set_corner_radius_all(2)
	scene_favori.draw_style_box(reflet, Rect2(milieu - 78.0, sol - 1.0, 156.0, 3.0))
	if vide:
		# ❔ Personne encore : une place libre, marquée d'un point d'interrogation
		_ecrire(scene_favori, "?", milieu, sol - 62.0, 96, Color(1.0, 1.0, 1.0, 0.28), 0)


## ⭐ Devant le favori : l'étiquette « TON FAVORI » et la médaille de son rang
func _dessiner_devant() -> void:
	var favori := _favori()
	if favori.is_empty():
		return
	var texte := "TON FAVORI"
	var largeur := _largeur_texte(devant_favori, texte, 14) + 30.0
	devant_favori.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 6.0), Vector2(largeur, 6.0), Vector2(largeur - 10.0, 30.0), Vector2(0.0, 30.0)]), ACCENT)
	_ecrire(devant_favori, texte, 10.0, 18.0, 14, Color(0.16, 0.09, 0.02))
	var rang := String(favori.get("rang", ""))
	if rang != "":
		var couleur: Color = favori.get("couleur_rang", GRIS)
		var bord := devant_favori.size.x - 8.0
		var demi := maxf(_largeur_texte(devant_favori, rang, 15) * 0.5, 19.0)
		var centre := Vector2(bord - demi, 28.0)
		_dessiner_medaille(devant_favori, centre, 19.0, rang, couleur)
		_ecrire(devant_favori, rang, centre.x, centre.y + 34.0, 15, couleur, 0)


## 🖼️ Le fond d'un portrait : un pan oblique à la couleur du combattant
func _dessiner_portrait(c: Control, couleur: Color) -> void:
	var l := c.size.x
	var h := c.size.y
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(couleur.darkened(0.62), 0.9))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, h * 0.7), Vector2(l, h * 0.2), Vector2(l, h), Vector2(0.0, h)]), Color(couleur.darkened(0.2), 0.9))


## 🏅 La médaille d'un rang : un disque à ruban pour Bronze, Argent et Or, une pierre taillée
## pour Diamant, un anneau vide tant qu'aucun rang n'est gagné
func _dessiner_medaille(c: Control, centre: Vector2, r: float, rang: String, couleur: Color) -> void:
	if rang == "":
		c.draw_arc(centre, r * 0.72, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.3), maxf(1.5, r * 0.12), true)
		return
	var sombre := couleur.darkened(0.55)
	if rang == "Diamant":
		var pierre := PackedVector2Array([Vector2(-0.95, -0.3), Vector2(-0.5, -0.85), Vector2(0.5, -0.85), Vector2(0.95, -0.3), Vector2(0.0, 0.95)])
		var table := PackedVector2Array([Vector2(-0.95, -0.3), Vector2(-0.5, -0.85), Vector2(0.5, -0.85), Vector2(0.95, -0.3)])
		var facette := PackedVector2Array([Vector2(-0.38, -0.3), Vector2(0.38, -0.3), Vector2(0.0, 0.95)])
		for forme: PackedVector2Array in [pierre, table, facette]:
			for i in forme.size():
				forme[i] = centre + forme[i] * r
		c.draw_colored_polygon(pierre, couleur.darkened(0.25))
		c.draw_colored_polygon(table, couleur.lightened(0.45))
		c.draw_colored_polygon(facette, couleur)
		pierre.append(pierre[0])
		c.draw_polyline(pierre, sombre, maxf(1.2, r * 0.1), true)
		return
	# 🎗️ Les deux pans du ruban, puis le disque et son étoile
	for cote: float in [-1.0, 1.0]:
		var pan := PackedVector2Array([Vector2(0.1 * cote, 0.2), Vector2(0.62 * cote, 0.2), Vector2(0.72 * cote, 1.05), Vector2(0.4 * cote, 0.82), Vector2(0.14 * cote, 1.05)])
		for i in pan.size():
			pan[i] = centre + pan[i] * r
		c.draw_colored_polygon(pan, couleur.darkened(0.35))
	var milieu := centre + Vector2(0.0, -r * 0.14)
	c.draw_circle(milieu, r * 0.8, sombre)
	c.draw_circle(milieu, r * 0.68, couleur)
	c.draw_arc(milieu, r * 0.5, PI * 1.05, PI * 1.6, 8, Color(1.0, 1.0, 1.0, 0.6), maxf(1.0, r * 0.09), true)
	c.draw_colored_polygon(_etoile(milieu, r * 0.4), couleur.darkened(0.4))


## ⭐ Une étoile à cinq branches
static func _etoile(centre: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * float(i) / 10.0
		points.append(centre + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return points


## 🏅 Le rang gagné avec un combattant : médaille, nom du rang, « 14 / 25 vers Or » et la barre
func _dessiner_rang(c: Control, f: Dictionary) -> void:
	var rang := String(f.get("rang", ""))
	var couleur: Color = f.get("couleur_rang", GRIS)
	var suivant := int(f.get("suivant", 0))
	var victoires := int(f.get("victoires", 0))
	var haut := c.size.y * 0.5 - 9.0
	_dessiner_medaille(c, Vector2(17.0, c.size.y * 0.5), 15.0, rang, couleur)
	var gauche := 42.0
	var droite := c.size.x
	var suite := "%s victoires" % _nombre(victoires)
	if suivant > 0:
		suite = "%d / %d vers %s" % [victoires, suivant, String(f.get("nom_suivant", ""))]
	if rang == "":
		# 🏅 Pas encore de rang : l'anneau vide le dit, la place sert au chemin vers le premier
		_ecrire(c, suite, gauche, haut, 15, GRIS)
	else:
		var pris := _ecrire(c, rang, gauche, haut, 16, couleur)
		var taille := 13
		while taille > 10 and _largeur_texte(c, suite, taille) > droite - gauche - pris - 8.0:
			taille -= 1
		_ecrire(c, suite, droite, haut + 1.0, taille, GRIS, 1)
	# 📊 La barre : pleine au dernier rang
	var cadre := Rect2(gauche, c.size.y * 0.5 + 8.0, droite - gauche, 7.0)
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	fond.set_corner_radius_all(4)
	c.draw_style_box(fond, cadre)
	var fraction := clampf(float(f.get("fraction", 0.0)), 0.0, 1.0)
	if fraction > 0.0:
		var plein := StyleBoxFlat.new()
		plein.bg_color = couleur if rang != "" else Color(0.72, 0.72, 0.8)
		plein.set_corner_radius_all(4)
		c.draw_style_box(plein, Rect2(cadre.position, Vector2(maxf(cadre.size.x * fraction, cadre.size.y), cadre.size.y)))


## 📊 Victoires contre défaites : une seule barre, coupée en deux à la bonne proportion
func _dessiner_bilan() -> void:
	var victoires := maxi(int(affiche.get("victoires", 0)), 0)
	var defaites := maxi(int(affiche.get("defaites", 0)), 0)
	var parties := victoires + defaites
	var l := barre_bilan.size.x
	var h := barre_bilan.size.y
	var boite := StyleBoxFlat.new()
	boite.set_corner_radius_all(int(h * 0.5))
	if parties == 0:
		boite.bg_color = Color(1.0, 1.0, 1.0, 0.12)
		barre_bilan.draw_style_box(boite, Rect2(0.0, 0.0, l, h))
		return
	var trou := 3.0 if victoires > 0 and defaites > 0 else 0.0
	var coupe := clampf(l * float(victoires) / float(parties), h if victoires > 0 else 0.0, l - (h + trou if defaites > 0 else 0.0))
	if victoires > 0:
		boite.bg_color = VERT.darkened(0.12)
		barre_bilan.draw_style_box(boite, Rect2(0.0, 0.0, coupe, h))
	if defaites > 0:
		boite.bg_color = ORANGE.darkened(0.08)
		barre_bilan.draw_style_box(boite, Rect2(coupe + trou, 0.0, l - coupe - trou, h))


## 🏆 La barre de points de la division : « 241 / 320 points » (le total tout en haut du chemin)
func _dessiner_barre_ligue() -> void:
	var palier := _palier()
	var au_sommet := palier >= LIGUES.palier_max()
	var demande := maxi(int(affiche.get("demande", 0)), 1)
	var progres := clampi(int(affiche.get("progres", 0)), 0, demande)
	var couleur: Color = LIGUES.couleur(palier)
	var cadre := Rect2(Vector2(0.0, 1.0), Vector2(barre_ligue.size.x, barre_ligue.size.y - 2.0))
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(1.0, 1.0, 1.0, 0.1)
	fond.set_corner_radius_all(11)
	barre_ligue.draw_style_box(fond, cadre)
	var part := 1.0 if au_sommet else float(progres) / float(demande)
	if part > 0.0:
		var plein := StyleBoxFlat.new()
		plein.bg_color = couleur.darkened(0.25)
		plein.set_corner_radius_all(11)
		barre_ligue.draw_style_box(plein, Rect2(cadre.position, Vector2(maxf(cadre.size.x * part, cadre.size.y), cadre.size.y)))
	var texte := "%s / %s points" % [_nombre(progres), _nombre(demande)]
	if au_sommet:
		texte = "%s points" % _nombre(int(affiche.get("points", 0)))
	var police := barre_ligue.get_theme_default_font()
	var mesure := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var ou := Vector2((barre_ligue.size.x - mesure.x) * 0.5, barre_ligue.size.y * 0.5 + (police.get_ascent(14) - police.get_descent(14)) * 0.5)
	barre_ligue.draw_string_outline(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0.0, 0.0, 0.0, 0.75))
	barre_ligue.draw_string(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


## 📊 Les trois compteurs : étoiles de la semaine, Arcades terminées, meilleur temps d'Arcade,
## chacun avec son petit dessin, séparés par un simple trait
func _dessiner_compteurs() -> void:
	var etoiles := maxi(int(affiche.get("etoiles", 0)), 0)
	var arcades := maxi(int(affiche.get("arcades", 0)), 0)
	var temps := float(affiche.get("meilleur_temps", -1.0))
	var valeurs := [_nombre(etoiles), _nombre(arcades), Partie.temps_texte(temps) if temps >= 0.0 else "–"]
	var legendes := ["étoile%s de la semaine" % ("s" if etoiles > 1 else ""), "Arcades terminées" if arcades > 1 else "Arcade terminée", "meilleur temps d'Arcade"]
	var pas := compteurs.size.x / 3.0
	var h := compteurs.size.y
	for k in 3:
		var x := pas * float(k)
		if k > 0:
			compteurs.draw_line(Vector2(x, 6.0), Vector2(x, h - 6.0), Color(1.0, 1.0, 1.0, 0.16), 1.0)
		var centre := Vector2(x + 34.0, h * 0.5)
		match k:
			0:
				compteurs.draw_colored_polygon(_etoile(centre, 16.0), ACCENT)
			1:
				# 🕹️ Les étages de l'Arcade : trois marches qui montent
				for m in 3:
					compteurs.draw_rect(Rect2(centre.x - 15.0 + float(m) * 11.0, centre.y + 13.0 - float(m + 1) * 9.0, 9.0, float(m + 1) * 9.0), ACCENT)
			_:
				# ⏱️ Un chronomètre
				compteurs.draw_rect(Rect2(centre.x - 3.0, centre.y - 17.0, 6.0, 5.0), ACCENT)
				compteurs.draw_arc(centre + Vector2(0.0, 2.0), 12.0, 0.0, TAU, 28, ACCENT, 3.0, true)
				compteurs.draw_line(centre + Vector2(0.0, 2.0), centre + Vector2(5.5, -4.0), ACCENT, 2.5, true)
		_ecrire(compteurs, String(valeurs[k]), x + 62.0, h * 0.5 - 10.0, 23, Color.WHITE)
		_ecrire(compteurs, String(legendes[k]), x + 62.0, h * 0.5 + 14.0, 14, GRIS)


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
