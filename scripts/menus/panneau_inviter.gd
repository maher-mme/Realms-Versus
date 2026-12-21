extends PanelContainer
## 🤝 Panneau « Inviter un ami » du menu principal : deux îles reliées par un pont (le lien !), la
## règle en une phrase, le lien du joueur à copier (ou, sans pseudo, le bouton qui mène à « Jouer en
## ligne » pour le choisir), le compte des amis invités, et « Qui t'a invité ? » pour l'ami qui joue
## sur PC ou téléphone. Le panneau ne décide de rien : les règles sont dans scripts/coeur/partie.gd
## (section « Inviter un ami (parrainage) »).

signal ferme
signal demande_pseudo ## 🏷️ le joueur veut choisir son pseudo : le menu ouvre « Jouer en ligne »

const ACCENT := Color("f2c14e")
const VERT := Color("9bffd0")
const GRIS := Color(0.8, 0.8, 0.86)
const ORANGE := Color("ff9f6b")
const ROUGE := Color("ff8a80")
const ENCRE := Color(0.12, 0.06, 0.16)
const FOND_CARTE := Color(0.07, 0.05, 0.13, 0.86)
const FOND_CARTE_ACTIVE := Color(0.13, 0.1, 0.22, 0.95)
const SCRIPT_BOUTIQUE := preload("res://scripts/menus/boutique.gd")
const LARGEUR := 720.0
const HAUTEUR_DESSIN := 172.0
const LONGUEUR_PSEUDO := 12
const ILE_GAUCHE := 150.0 ## 🏝️ le milieu de chaque île dans le dessin
const ILE_DROITE := LARGEUR - 150.0
const SOL := 132.0 ## 🏝️ la hauteur de l'herbe, là où les combattants posent les pieds

var temps := 0.0
var selection := 0
var cartes: Array[PanelContainer] = [] ## 🧱 les cartes entre lesquelles on navigue (lien, puis parrain)
var actions: Array[Callable] = []
var dessin: Control
var regle: Label
var carte_lien: PanelContainer
var carte_parrain: PanelContainer
var texte_amis: Label
var pastilles: Control
var champ: LineEdit = null
var retour_parrain: Label = null
var message_parrain := "" ## 🤝 la réponse à « Valider » (erreur ou merci), gardée d'un affichage à l'autre
var couleur_message := ROUGE
var etiquette_copie: Label = null
var partage_web := false ## 📱 navigateur de téléphone : la feuille de partage remplace le presse-papiers


func _ready() -> void:
	if OS.has_feature("web"):
		partage_web = bool(JavaScriptBridge.eval("(/Android|iPhone|iPad|iPod/i.test(navigator.userAgent) && !!navigator.share)", true))
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)
	var titre := _etiquette(30, ACCENT)
	titre.text = "Inviter un ami"
	colonne.add_child(titre)
	# 🏝️ Le dessin : deux îles, un pont, deux combattants et les pièces à gagner
	dessin = Control.new()
	dessin.custom_minimum_size = Vector2(LARGEUR, HAUTEUR_DESSIN)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.draw.connect(_dessiner)
	colonne.add_child(dessin)
	_poser_combattants()
	regle = _etiquette(19, Color.WHITE)
	regle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	regle.custom_minimum_size = Vector2(LARGEUR, 0.0)
	regle.text = "Au premier match en ligne ensemble, ton ami et toi gagnez %d pièces chacun." % Partie.PIECES_PARRAINAGE
	colonne.add_child(regle)
	carte_lien = _carte()
	colonne.add_child(carte_lien)
	# 🤝 Les amis déjà invités : dix emplacements, une pièce par ami récompensé
	var rangee_amis := HBoxContainer.new()
	rangee_amis.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee_amis.add_theme_constant_override("separation", 14)
	colonne.add_child(rangee_amis)
	texte_amis = _etiquette(18, Color.WHITE)
	rangee_amis.add_child(texte_amis)
	pastilles = Control.new()
	pastilles.custom_minimum_size = Vector2(float(Partie.MAX_FILLEULS) * 24.0, 26.0)
	pastilles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastilles.draw.connect(_dessiner_pastilles)
	rangee_amis.add_child(pastilles)
	carte_parrain = _carte()
	colonne.add_child(carte_parrain)
	var aide := _etiquette(15, GRIS)
	aide.text = Partie.aide("Haut / Bas : choisir        Entrée : valider        Échap : retour", "Touche un bouton pour l'utiliser        " + Partie.AIDE_RETOUR_TACTILE)
	colonne.add_child(aide)
	_rafraichir()


func _process(delta: float) -> void:
	if not visible:
		return
	temps += delta
	dessin.queue_redraw() # 🪙 (les pièces flottent doucement)


## 🤝 Ouvre le panneau (appelé par le menu principal) avec l'état du moment
func ouvrir() -> void:
	visible = true
	selection = 0
	message_parrain = ""
	_rafraichir()


func _etiquette(taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


func _style(actif: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = FOND_CARTE_ACTIVE if actif else FOND_CARTE
	s.border_color = Color.WHITE if actif else Color(ACCENT, 0.8)
	s.set_border_width_all(3 if actif else 2)
	s.set_corner_radius_all(14)
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	s.shadow_color = Color(ACCENT, 0.4) if actif else Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 12 if actif else 6
	return s


func _carte() -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = Vector2(LARGEUR, 0.0)
	cadre.add_theme_stylebox_override("panel", _style(false))
	return cadre


## 🧱 Petite plaque dorée cliquable (bouton) ; son texte est rangé dans la méta « etiquette »
func _plaque(texte: String, action: Callable) -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := _etiquette(18, ENCRE)
	l.text = texte
	l.custom_minimum_size = Vector2(176.0, 0.0)
	cadre.add_child(l)
	cadre.set_meta("etiquette", l)
	_peindre_plaque(cadre, false)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
	)
	cadre.mouse_entered.connect(func() -> void: _peindre_plaque(cadre, true))
	cadre.mouse_exited.connect(func() -> void: _peindre_plaque(cadre, false))
	return cadre


func _peindre_plaque(cadre: PanelContainer, survol: bool) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = ACCENT.lightened(0.25) if survol else ACCENT
	s.set_corner_radius_all(12)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 9.0
	s.content_margin_bottom = 9.0
	s.border_color = ACCENT.darkened(0.35)
	s.border_width_bottom = 3
	cadre.add_theme_stylebox_override("panel", s)


## 🧱 Vide une carte avant de la reconstruire
func _vider(carte: PanelContainer) -> void:
	for enfant in carte.get_children():
		carte.remove_child(enfant)
		enfant.queue_free()


## 🧱 Inscrit une carte dans la navigation : le survol la choisit, Entrée lance son action
func _inscrire(carte: PanelContainer, action: Callable) -> void:
	cartes.append(carte)
	actions.append(action)
	if not carte.has_meta("inscrite"):
		carte.set_meta("inscrite", true)
		carte.mouse_entered.connect(func() -> void: _selectionner(cartes.find(carte)))


## 🤝 Reconstruit tout ce qui dépend du joueur : son lien, ses amis invités, son parrain
func _rafraichir() -> void:
	cartes.clear()
	actions.clear()
	champ = null
	retour_parrain = null
	etiquette_copie = null
	_construire_lien()
	var nombre := mini(Partie.filleuls.size(), Partie.MAX_FILLEULS)
	texte_amis.text = "Amis invités : %d / %d" % [nombre, Partie.MAX_FILLEULS]
	pastilles.queue_redraw()
	_construire_parrain()
	selection = clampi(selection, 0, maxi(cartes.size() - 1, 0))
	_peindre_cartes()


func _peindre_cartes() -> void:
	for k in cartes.size():
		cartes[k].add_theme_stylebox_override("panel", _style(k == selection))


## 🔗 La carte du lien : le lien et « Copier le lien », ou l'invitation à choisir son pseudo
func _construire_lien() -> void:
	_vider(carte_lien)
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 6)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte_lien.add_child(bloc)
	var entete := _etiquette(17, ACCENT)
	entete.text = "Ton lien"
	entete.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bloc.add_child(entete)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 12)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc.add_child(rangee)
	var lien: String = Partie.lien_invitation()
	if lien == "":
		# 🏷️ Pas encore de pseudo : le lien porte le pseudo, il faut donc le choisir d'abord
		var manque := _etiquette(18, ORANGE)
		manque.text = "Ton lien porte ton pseudo : choisis-le d'abord, dans « Jouer en ligne »."
		manque.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		manque.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		manque.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rangee.add_child(manque)
		rangee.add_child(_plaque("Choisir mon pseudo", _aller_au_pseudo))
		_inscrire(carte_lien, _aller_au_pseudo)
		return
	# 🔗 Le lien, dans un creux sombre comme une barre d'adresse
	var creux := PanelContainer.new()
	creux.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creux.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	fond.border_color = Color(VERT, 0.35)
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(10)
	fond.content_margin_left = 12.0
	fond.content_margin_right = 12.0
	fond.content_margin_top = 8.0
	fond.content_margin_bottom = 8.0
	creux.add_theme_stylebox_override("panel", fond)
	rangee.add_child(creux)
	var adresse := _etiquette(17, VERT)
	adresse.text = lien.trim_prefix("https://")
	adresse.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	adresse.clip_text = true
	adresse.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	creux.add_child(adresse)
	# 🔗 Un long pseudo : le lien s'écrit plus petit pour qu'on le lise jusqu'au bout
	var police := adresse.get_theme_default_font()
	for taille: int in [17, 16, 15, 14, 13]:
		adresse.add_theme_font_size_override("font_size", taille)
		if police.get_string_size(adresse.text, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x <= LARGEUR - 286.0:
			break
	var plaque := _plaque("Partager le lien" if partage_web else "Copier le lien", _copier)
	etiquette_copie = plaque.get_meta("etiquette")
	rangee.add_child(plaque)
	var conseil := _etiquette(14, GRIS)
	conseil.text = "Sur PC ou téléphone, ton ami écrit plutôt ton pseudo dans « Qui t'a invité ? »."
	conseil.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	conseil.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bloc.add_child(conseil)
	_inscrire(carte_lien, _copier)


## 🤝 La carte du parrain : le champ « Qui t'a invité ? », ou « Invité par X » une fois noté
func _construire_parrain() -> void:
	_vider(carte_parrain)
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 6)
	bloc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carte_parrain.add_child(bloc)
	if Partie.parrain != "":
		# 🤝 Déjà noté : plus rien à choisir, la carte sort de la navigation
		carte_parrain.add_theme_stylebox_override("panel", _style(false))
		var rangee_nom := HBoxContainer.new()
		rangee_nom.alignment = BoxContainer.ALIGNMENT_CENTER
		rangee_nom.add_theme_constant_override("separation", 8)
		bloc.add_child(rangee_nom)
		var avant := _etiquette(20, Color.WHITE)
		avant.text = "Invité par"
		rangee_nom.add_child(avant)
		var nom := _etiquette(20, VERT)
		nom.text = Partie.parrain
		rangee_nom.add_child(nom)
		if Partie.parrain_recompense:
			var recu: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("+%d pièces déjà reçues" % Partie.PIECES_PARRAINAGE, 16, ACCENT)
			var icone: Control = recu.get_meta("icone")
			icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bloc.add_child(recu)
		else:
			var suite := _etiquette(16, VERT if message_parrain != "" else GRIS)
			suite.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			suite.text = ("Merci ! " if message_parrain != "" else "") + "Jouez un match en ligne ensemble pour gagner %d pièces chacun." % Partie.PIECES_PARRAINAGE
			bloc.add_child(suite)
		return
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 12)
	rangee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc.add_child(rangee)
	var question := _etiquette(20, Color.WHITE)
	question.text = "Qui t'a invité ?"
	rangee.add_child(question)
	champ = LineEdit.new()
	Partie.preparer_champ(champ)
	champ.placeholder_text = "son pseudo"
	champ.max_length = LONGUEUR_PSEUDO
	champ.custom_minimum_size = Vector2(250.0, 0.0)
	champ.add_theme_font_size_override("font_size", 20)
	champ.text_submitted.connect(func(_t: String) -> void: _valider_parrain())
	champ.focus_entered.connect(func() -> void: _selectionner(cartes.find(carte_parrain)))
	rangee.add_child(champ)
	rangee.add_child(_plaque("Valider", _valider_parrain))
	retour_parrain = _etiquette(16, couleur_message)
	retour_parrain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	retour_parrain.text = message_parrain
	retour_parrain.visible = message_parrain != ""
	bloc.add_child(retour_parrain)
	_inscrire(carte_parrain, func() -> void:
		if champ != null:
			champ.grab_focus()
	)


## 📋 Copie le lien. Dans le navigateur d'un téléphone, la feuille de partage s'ouvre à la place
## (messages, réseaux…) ; sinon c'est le presse-papiers.
func _copier() -> void:
	var lien: String = Partie.lien_invitation()
	if lien == "":
		return
	var retour := "Lien copié !"
	if OS.has_feature("web"):
		var code := "(function(u,t){try{if(/Android|iPhone|iPad|iPod/i.test(navigator.userAgent)&&navigator.share){navigator.share({title:'Realms Versus',text:t,url:u}).catch(function(){});return 'partage';}if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(u).catch(function(){});return 'copie';}}catch(e){}return '';})(%s,%s)" % [JSON.stringify(lien), JSON.stringify("Viens m'affronter sur Realms Versus !")]
		var fait := str(JavaScriptBridge.eval(code, true))
		if fait == "partage":
			retour = "À toi d'envoyer !"
		elif fait != "copie":
			DisplayServer.clipboard_set(lien) # 📋 (vieux navigateur : le presse-papiers de Godot)
	else:
		DisplayServer.clipboard_set(lien)
	Sons.jouer("valider")
	if etiquette_copie == null:
		return
	var etiquette := etiquette_copie
	var avant := "Partager le lien" if partage_web else "Copier le lien"
	etiquette.text = retour
	var attente := etiquette.create_tween() # ⏳ (lié à l'étiquette : il s'arrête si la carte est refaite)
	attente.tween_interval(2.0)
	attente.tween_callback(func() -> void: etiquette.text = avant)


func _aller_au_pseudo() -> void:
	demande_pseudo.emit()


## 🤝 « Valider » : Partie note le parrain, ou dit pourquoi ce n'est pas possible
func _valider_parrain() -> void:
	if champ == null:
		return
	var probleme: String = Partie.definir_parrain(champ.text)
	if probleme != "":
		message_parrain = probleme
		couleur_message = ROUGE
		Sons.jouer("retour")
		if retour_parrain != null:
			retour_parrain.text = probleme
			retour_parrain.add_theme_color_override("font_color", ROUGE)
			retour_parrain.visible = true
		return
	champ.release_focus()
	message_parrain = "Merci !"
	couleur_message = VERT
	Sons.jouer("valider")
	_rafraichir.call_deferred() # (le champ ne peut pas être effacé pendant son propre signal)


func _selectionner(index: int) -> void:
	if cartes.is_empty() or index < 0:
		return
	var nouvelle := wrapi(index, 0, cartes.size())
	if nouvelle != selection:
		Sons.jouer("curseur")
	selection = nouvelle
	_peindre_cartes()


# 🎨 --- Dessins -----------------------------------------------------------------------------

## 🏝️ Deux combattants du jeu, face à face : le tien à gauche, un ami à droite
func _poser_combattants() -> void:
	var ids: Array[String] = Partie.personnages_disponibles()
	if ids.is_empty():
		return
	var moi: String = Partie.joueur1 if ids.has(Partie.joueur1) else ids[0]
	var ami := ""
	if ids.has(Partie.NOUVEAU_PERSONNAGE) and Partie.NOUVEAU_PERSONNAGE != moi:
		ami = Partie.NOUVEAU_PERSONNAGE
	else:
		for id in ids:
			if id != moi:
				ami = id
				break
	_poser_combattant(moi, ILE_GAUCHE, false)
	if ami != "":
		_poser_combattant(ami, ILE_DROITE, true)


func _poser_combattant(id: String, x: float, miroir: bool) -> void:
	var instance := Partie.scene_personnage(id).instantiate()
	var original: AnimatedSprite2D = instance.get_node_or_null("Sprite")
	if original == null:
		instance.free()
		return
	var sprite: AnimatedSprite2D = original.duplicate()
	var hauteur_corps := 95.0
	var forme: CollisionShape2D = instance.get_node_or_null("Forme")
	if forme != null and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	var facteur: float = original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps) * 0.52
	instance.free()
	sprite.position = Vector2(x, SOL - 2.0)
	sprite.scale = Vector2(-facteur if miroir else facteur, facteur) # 🪞 (retourné autour de ses pieds)
	sprite.play("repos")
	dessin.add_child(sprite)


func _dessiner() -> void:
	var milieu := LARGEUR * 0.5
	# ✨ Une lueur chaude derrière les pièces
	for k in 6:
		dessin.draw_circle(Vector2(milieu, 70.0), 100.0 - float(k) * 13.0, Color(ACCENT, 0.028))
	# 🌉 Le pont de cordes entre les deux îles : c'est lui, le lien
	var depart := Vector2(ILE_GAUCHE + 50.0, SOL + 4.0)
	var arrivee := Vector2(ILE_DROITE - 50.0, SOL + 4.0)
	var planches := 16
	var tablier := PackedVector2Array()
	var rampe := PackedVector2Array()
	for k in planches + 1:
		var f := float(k) / float(planches)
		var creux := 4.0 * f * (1.0 - f)
		var p := depart.lerp(arrivee, f) + Vector2(0.0, 16.0 * creux)
		tablier.append(p)
		rampe.append(p + Vector2(0.0, -17.0 + 5.0 * creux))
	for k in planches + 1:
		dessin.draw_line(tablier[k], rampe[k], Color("d9b77c", 0.7), 1.5, true)
	dessin.draw_polyline(rampe, Color("e8d2a0"), 2.0, true)
	for k in planches:
		var a := tablier[k].lerp(tablier[k + 1], 0.12)
		var b := tablier[k].lerp(tablier[k + 1], 0.88)
		dessin.draw_line(a + Vector2(0.0, 1.5), b + Vector2(0.0, 1.5), Color("6e4526"), 6.0, true)
		dessin.draw_line(a, b, Color("c98f4e"), 4.0, true)
	for bout: Vector2 in [depart, arrivee]:
		dessin.draw_line(bout + Vector2(0.0, 3.0), bout + Vector2(0.0, -22.0), Color("6e4526"), 5.0, true)
		dessin.draw_circle(bout + Vector2(0.0, -23.0), 3.5, ACCENT)
	# 🏝️ Les deux îles : herbe dessus, terre en pointe dessous
	for x: float in [ILE_GAUCHE, ILE_DROITE]:
		var terre := PackedVector2Array([Vector2(x - 62.0, SOL + 3.0), Vector2(x + 62.0, SOL + 3.0), Vector2(x + 46.0, SOL + 19.0), Vector2(x + 14.0, SOL + 36.0), Vector2(x - 18.0, SOL + 33.0), Vector2(x - 48.0, SOL + 17.0)])
		dessin.draw_colored_polygon(terre, Color("8a5a35"))
		var herbe := PackedVector2Array()
		for k in 24:
			var angle := TAU * float(k) / 24.0
			herbe.append(Vector2(x + cos(angle) * 64.0, SOL + 3.0 + sin(angle) * 11.0))
		dessin.draw_colored_polygon(herbe, Color("4f9a37"))
	# 🪙 Une pièce pour chacun, qui flotte au-dessus du pont
	var police := dessin.get_theme_default_font()
	var gain := "+%d" % Partie.PIECES_PARRAINAGE
	for sens: float in [-1.0, 1.0]:
		var centre := Vector2(milieu + sens * 52.0, 58.0 + sin(temps * 2.0 + sens) * 4.0)
		dessin.draw_circle(centre + Vector2(0.0, 3.0), 21.0, Color(0.0, 0.0, 0.0, 0.25))
		SCRIPT_BOUTIQUE.dessiner_piece(dessin, centre, 20.0)
		var mesure := police.get_string_size(gain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		var ou := Vector2(centre.x - mesure.x * 0.5, centre.y + 44.0)
		dessin.draw_string_outline(police, ou, gain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, ENCRE)
		dessin.draw_string(police, ou, gain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ACCENT)
	# ✨ Quelques éclats qui scintillent
	var eclats: Array[Vector3] = [Vector3(milieu, 20.0, 6.0), Vector3(milieu - 104.0, 44.0, 4.0), Vector3(milieu + 108.0, 36.0, 5.0)]
	for k in eclats.size():
		var e := eclats[k]
		var r := e.z * (0.75 + 0.25 * sin(temps * 3.0 + float(k) * 1.7))
		var c := Vector2(e.x, e.y)
		dessin.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r * 0.28, -r * 0.28), c + Vector2(r, 0.0), c + Vector2(r * 0.28, r * 0.28), c + Vector2(0.0, r), c + Vector2(-r * 0.28, r * 0.28), c + Vector2(-r, 0.0), c + Vector2(-r * 0.28, -r * 0.28)]), Color("fff3c4"))


## 🤝 Dix emplacements : une pièce par ami invité déjà récompensé, un rond vide pour les autres
func _dessiner_pastilles() -> void:
	var nombre := mini(Partie.filleuls.size(), Partie.MAX_FILLEULS)
	for k in Partie.MAX_FILLEULS:
		var centre := Vector2(12.0 + float(k) * 24.0, pastilles.size.y * 0.5 + 1.0)
		if k < nombre:
			SCRIPT_BOUTIQUE.dessiner_piece(pastilles, centre, 9.5)
		else:
			pastilles.draw_circle(centre, 8.5, Color(1.0, 1.0, 1.0, 0.07))
			pastilles.draw_arc(centre, 8.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.3), 1.5, true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	var ecrit := champ != null and champ.has_focus()
	if Partie.action_pressee(event, "ui_cancel"):
		if ecrit:
			champ.release_focus()
		else:
			Sons.jouer("retour")
			ferme.emit()
	elif ecrit:
		return # ⌨️ le champ garde le clavier (Entrée passe par son text_submitted)
	elif Partie.action_pressee(event, "ui_down"):
		_selectionner(wrapi(selection + 1, 0, maxi(cartes.size(), 1)))
	elif Partie.action_pressee(event, "ui_up"):
		_selectionner(wrapi(selection - 1, 0, maxi(cartes.size(), 1)))
	elif Partie.action_pressee(event, "ui_accept"):
		if selection < actions.size():
			actions[selection].call()
	else:
		return
	Partie.evenement_traite()
