extends CanvasLayer
## ⏸️ Menu pause du combat (Échap pendant une partie locale) : Reprendre, Attaques du
## combattant (les coups du personnage du joueur avec leurs dégâts) et Quitter, avec une
## confirmation. À l'entraînement, en plus : le comportement du mannequin (immobile, en
## garde, riposte) et une remise à zéro (dégâts, places, objets). Haut / Bas, Entrée, ou clic ; Échap revient en arrière, et reprend le
## combat depuis le menu. Le jeu est figé tant que le menu est ouvert.

signal quitter

const ACCENT := Color("f2c14e")
const OPTIONS := ["Reprendre", "Attaques du combattant", "Quitter"]
const ACTIONS := ["reprendre", "attaques", "quitter"]
var actions: Array = [] ## ⏸️ action de chaque bouton (avec « mannequin » et « zero » à l'entraînement)
## ⏸️ Nom affiché des coups (voir Personnage.COUPS), dans l'ordre de la liste
const NOMS_COUPS := {
	"attaque": "Attaque",
	"attaque_haut": "Attaque vers le haut",
	"attaque_bas": "Attaque vers le bas",
	"attaque_cote": "Attaque de côté",
	"special_neutre": "Spécial",
	"special_cote": "Spécial de côté",
	"special_haut": "Spécial vers le haut",
	"special_bas": "Spécial vers le bas",
}
const DESCRIPTIONS := {
	"attaque": "Coup rapide devant soi ; trois d'affilée qui touchent, et le troisième envoie loin",
	"attaque_haut": "Frappe au-dessus de la tête et envoie en l'air",
	"attaque_bas": "Balayage au ras du sol",
	"attaque_cote": "Coup appuyé de côté, en poussant une direction",
	"special_neutre": "Frappe tout autour du corps",
	"special_bas": "Frappe autour des pieds ; en l'air, plonge vers le sol",
}

var combattant: Personnage = null
var ouvert := false
var page := "menu" ## menu, attaques, confirmation
var selection := 0
var choix_quitter := 1 ## 0 = Oui, 1 = Non
var panneau_menu: PanelContainer
var panneau_attaques: PanelContainer
var panneau_confirmation: PanelContainer
var boutons: Array = []
var boutons_confirmation: Array = []
var liste_attaques: GridContainer
var titre_attaques: Label
var attaques_remplies := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var voile := ColorRect.new()
	voile.name = "Voile"
	voile.color = Color(0.0, 0.0, 0.0, 0.55)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(voile)

	panneau_menu = _panneau("Pause")
	var textes: Array = OPTIONS.duplicate()
	actions = ACTIONS.duplicate()
	if Partie.en_entrainement():
		# 🎯 Réglages d'entraînement, juste avant Quitter
		textes.insert(2, _texte_mannequin())
		actions.insert(2, "mannequin")
		textes.insert(3, "Remettre à zéro")
		actions.insert(3, "zero")
	for i in textes.size():
		boutons.append(_bouton(textes[i], panneau_menu.get_child(0), 30, 380.0, func() -> void:
			selection = i
			_valider_menu()
		))

	panneau_attaques = _panneau("Attaques")
	titre_attaques = panneau_attaques.get_child(0).get_child(0)
	# ⏸️ Deux coups par ligne, chacun avec son animation en boucle
	liste_attaques = GridContainer.new()
	liste_attaques.columns = 2
	liste_attaques.add_theme_constant_override("h_separation", 26)
	liste_attaques.add_theme_constant_override("v_separation", 8)
	panneau_attaques.get_child(0).add_child(liste_attaques)
	panneau_attaques.get_child(0).add_child(_aide(Partie.aide("Échap : retour", Partie.AIDE_RETOUR_TACTILE)))

	panneau_confirmation = _panneau("Quitter le combat ?")
	var ligne := HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_theme_constant_override("separation", 30)
	panneau_confirmation.get_child(0).add_child(ligne)
	for i in 2:
		boutons_confirmation.append(_bouton(["Oui", "Non"][i], ligne, 26, 150.0, func() -> void:
			choix_quitter = i
			_valider_confirmation()
		))
	_montrer("menu")
	# 📐 Un panneau plus haut que la fenêtre (la liste des attaques) est réduit pour tenir dedans
	get_viewport().size_changed.connect(_ajuster_panneaux)
	for panneau: PanelContainer in [panneau_menu, panneau_attaques, panneau_confirmation]:
		panneau.resized.connect(_ajuster_panneaux)


func _ajuster_panneaux() -> void:
	var vue := get_viewport().get_visible_rect().size
	for panneau: PanelContainer in [panneau_menu, panneau_attaques, panneau_confirmation]:
		var facteur := minf(1.0, minf((vue.x - 24.0) / maxf(panneau.size.x, 1.0), (vue.y - 24.0) / maxf(panneau.size.y, 1.0)))
		panneau.pivot_offset = panneau.size * 0.5
		panneau.scale = Vector2(facteur, facteur)


func ouvrir() -> void:
	ouvert = true
	visible = true
	if not Partie.reseau.en_match:
		get_tree().paused = true # 🌐 (en ligne, le match continue derrière le menu)
	selection = 0
	_montrer("menu")


func fermer() -> void:
	ouvert = false
	visible = false
	# ⏸️ Si le match s'est terminé pendant la pause, le jeu reste figé sous l'écran de résultats
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud == null or hud.get("fini") != true:
		get_tree().paused = false


# ⏸️ --- Construction ---------------------------------------------------------------

func _panneau(titre: String) -> PanelContainer:
	var panneau := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.08, 0.92)
	style.border_color = Color(ACCENT, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 34.0
	style.content_margin_right = 34.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	panneau.add_theme_stylebox_override("panel", style)
	panneau.set_anchors_preset(Control.PRESET_CENTER)
	panneau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panneau.grow_vertical = Control.GROW_DIRECTION_BOTH
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 14)
	panneau.add_child(colonne)
	var etiquette := Label.new()
	etiquette.text = titre
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.add_theme_font_size_override("font_size", 34)
	etiquette.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(etiquette)
	add_child(panneau)
	return panneau


func _bouton(texte: String, parent: Node, taille: int, largeur: float, action: Callable) -> PanelContainer:
	var bouton := PanelContainer.new()
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.custom_minimum_size = Vector2(largeur, 0.0)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.add_theme_font_size_override("font_size", taille)
	bouton.add_child(etiquette)
	bouton.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
	)
	parent.add_child(bouton)
	return bouton


func _aide(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.add_theme_font_size_override("font_size", 16)
	etiquette.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	return etiquette


func _styliser(liste: Array, actif: int) -> void:
	for k in liste.size():
		var choisi := k == actif
		var style := StyleBoxFlat.new()
		style.bg_color = ACCENT if choisi else Color(0.05, 0.04, 0.1, 0.72)
		style.border_color = Color.WHITE if choisi else Color(1.0, 1.0, 1.0, 0.25)
		style.set_border_width_all(3 if choisi else 2)
		style.set_corner_radius_all(16)
		style.set_content_margin_all(12.0)
		liste[k].add_theme_stylebox_override("panel", style)
		var etiquette: Label = liste[k].get_child(0)
		etiquette.add_theme_color_override("font_color", Color(0.1, 0.08, 0.14) if choisi else Color.WHITE)


func _montrer(nom: String) -> void:
	page = nom
	panneau_menu.visible = nom == "menu"
	panneau_attaques.visible = nom == "attaques"
	panneau_confirmation.visible = nom == "confirmation"
	match nom:
		"menu":
			_styliser(boutons, selection)
		"attaques":
			if not attaques_remplies:
				_remplir_attaques()
		"confirmation":
			choix_quitter = 1
			_styliser(boutons_confirmation, choix_quitter)


## ⏸️ Une ligne par coup que le personnage possède : nom, dégâts, ce qu'il fait
func _remplir_attaques() -> void:
	if combattant == null or combattant.sprite.sprite_frames == null:
		return
	attaques_remplies = true
	var qui: String = combattant.nom_affiche()
	titre_attaques.text = ("Attaques d'" if "AEIOUÉÈ".contains(qui.left(1)) else "Attaques de ") + qui
	for cle in NOMS_COUPS:
		var etat: String = cle
		if not combattant.sprite.sprite_frames.has_animation(etat):
			continue
		var direction: String = etat.trim_prefix("special_")
		var degats := 0.0
		var texte := ""
		if etat.begins_with("special_") and combattant.projectiles.has(direction):
			var p: Dictionary = combattant.projectiles[direction]
			degats = float(p.get("degats", 5))
			var v: Array = p.get("vitesse", [800, 0])
			if direction == "bas":
				texte = "Lâche un projectile sous soi"
			elif float(p.get("gravite", 0)) > 0.0 and float(v[1]) < 0.0:
				texte = "Lance un projectile en cloche"
			elif direction == "haut":
				texte = "Lance un projectile vers le haut"
			else:
				texte = "Lance un projectile droit devant"
		else:
			var coup: Dictionary = combattant._coup(etat)
			degats = float(coup.get("degats", 0.0))
			if etat == "special_cote":
				texte = "Ruée en avant qui percute l'adversaire" if combattant.ruee_special_cote else "Coup puissant devant soi"
				# 💨 La ruée avec un effet dessiné (voir effets_personnage.gd) le dit
				var effets_ruee := {"feu": ", entouré de flammes", "ombre": ", suivi de spectres d'ombre", "magie": ", dans un sillage de runes magiques", "sable": ", dans un tourbillon de sable", "ronces": ", dans un fouet de ronces"}
				if combattant.ruee_special_cote:
					texte += String(effets_ruee.get(String(combattant.effet_ruee), ""))
			elif etat == "special_haut":
				texte = "Monte en flèche de %d m (une fois par saut) et frappe au-dessus" % int(combattant.hauteur_special_haut)
			else:
				texte = DESCRIPTIONS.get(etat, "")
		liste_attaques.add_child(_ligne_attaque(etat, NOMS_COUPS[etat], degats, texte))
	# 💥 L'ultime du personnage : son animation si elle est dessinée, sinon le spécial
	var animation_ultime := "ultime" if combattant.sprite.sprite_frames.has_animation("ultime") else "special_neutre"
	if combattant.sprite.sprite_frames.has_animation(animation_ultime):
		var cfg: Dictionary = combattant.ultime_config
		var effets := {"autour": "frappe puissante tout autour de toi", "devant": "frappe puissante devant toi", "projectiles": "lance une attaque dévastatrice devant toi", "bulle": "une grosse bulle part devant toi : elle capture le premier adversaire touché, l'emporte vers le haut puis éclate", "racines": "des racines jaillissent sous chaque adversaire, le retiennent, puis le projettent en l'air", "orbite": "des pièces spectrales tournent autour de toi et frappent tout ce qui approche, pendant que tu continues à te battre", "essaim": "lâche une nuée qui poursuit les adversaires et les pique un par un pendant que tu continues à te battre"}
		var texte := "Quand tu as fini de remplir un cristal d'ultime avec ta jauge : "
		if cfg.has("description"):
			texte += String(cfg["description"]) # 📝 (le texte du personnage passe avant tout)
		elif float(cfg.get("duree", 0.0)) > 0.0:
			texte += "un rayon qui frappe sans arrêt devant toi pendant %s s, puis éjection très forte" % String.num(float(cfg["duree"]), 1).trim_suffix(".0").replace(".", ",")
		else:
			texte += String(effets.get(String(cfg.get("type", "autour")), effets["autour"])) + ", éjection très forte"
		liste_attaques.add_child(_ligne_attaque(animation_ultime, "Ultime", float(cfg.get("degats", combattant.ULTIME_DEGATS)), texte))
	# 🛡️ La garde : son animation si elle est dessinée, sinon le repos
	var animation_garde := "repos"
	for nom in ["garde", "atterrissage"]: # 🛡️ la pose dessinée, sinon l'accroupi de l'atterrissage
		if combattant.sprite.sprite_frames.has_animation(nom):
			animation_garde = nom
			break
	liste_attaques.add_child(_ligne_attaque(animation_garde, "Garde", -1.0, "Au sol, tant que tu la tiens : les coups ne font qu'un quart de leurs dégâts et ne t'éjectent pas. Elle s'use ; brisée, tu restes étourdi."))


## ⏸️ Une case : l'animation du coup à gauche, le nom, les dégâts et la description à droite
func _ligne_attaque(etat: String, nom: String, degats: float, texte: String) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	ligne.add_child(_apercu(etat))
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(330.0, 0.0)
	colonne.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	colonne.add_theme_constant_override("separation", 2)
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 10)
	var etiquette_nom := Label.new()
	etiquette_nom.text = nom
	etiquette_nom.add_theme_font_size_override("font_size", 20)
	entete.add_child(etiquette_nom)
	var etiquette_degats := Label.new()
	etiquette_degats.text = "%d %%" % int(degats) if degats >= 0.0 else "dégâts ÷ 4"
	etiquette_degats.add_theme_font_size_override("font_size", 20)
	etiquette_degats.add_theme_color_override("font_color", ACCENT)
	entete.add_child(etiquette_degats)
	colonne.add_child(entete)
	var etiquette_texte := Label.new()
	etiquette_texte.text = texte
	etiquette_texte.custom_minimum_size = Vector2(330.0, 0.0)
	etiquette_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette_texte.add_theme_font_size_override("font_size", 16)
	etiquette_texte.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	colonne.add_child(etiquette_texte)
	ligne.add_child(colonne)
	return ligne


## ⏸️ Petit cadre où le personnage rejoue le coup en boucle (copie de son sprite, réduite
## pour que son corps fasse une cinquantaine de pixels, les pieds en bas du cadre)
func _apercu(etat: String) -> Control:
	var cadre := Control.new()
	cadre.custom_minimum_size = Vector2(132.0, 100.0)
	cadre.clip_contents = true
	var fond := Panel.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.07)
	style.set_corner_radius_all(10)
	fond.add_theme_stylebox_override("panel", style)
	cadre.add_child(fond)
	var modele: AnimatedSprite2D = combattant.sprite
	var sprite := Personnage.copie_sprite(combattant)
	var hauteur_corps := 95.0
	if combattant.forme != null and combattant.forme.shape is RectangleShape2D:
		hauteur_corps = combattant.forme.shape.size.y
	sprite.scale = modele.scale * (52.0 / maxf(hauteur_corps, 1.0))
	sprite.position = Vector2(66.0, 96.0)
	cadre.add_child(sprite)
	sprite.play(etat)
	sprite.animation_finished.connect(func() -> void:
		sprite.set_frame_and_progress(0, 0.0)
		sprite.play(etat)
	)
	return cadre


# ⏸️ --- Navigation -----------------------------------------------------------------

func _texte_mannequin() -> String:
	return "Mannequin : " + Partie.MANNEQUINS[clampi(Partie.mode_mannequin, 0, Partie.MANNEQUINS.size() - 1)]


## 🎯 Remise à zéro de l'entraînement : chacun à sa place de départ, sans dégâts ni effets,
## et plus aucun objet ni projectile sur le terrain
func _remettre_a_zero() -> void:
	for p in get_tree().get_nodes_in_group("joueurs"):
		if not (p is Personnage):
			continue
		p.degats = 0.0
		p.velocity = Vector2.ZERO
		p.position = Vector2(p.point_reapparition.x, -40.0)
		p.etourdi = 0.0
		p.endurance_garde = 1.0
		p.annuler_ultime() # 💥 (sinon un ultime pas encore tombé, ou sa nuée en attente, frappait après)
		for nom in p.effets.keys():
			p._retirer_effet(nom)
		if p.objet_tenu != null:
			p.objet_tenu.queue_free()
			p.objet_tenu = null
		p.etat = "ejecte"
		p.changer_etat("repos")
	var monde: Node = get_parent().get_node_or_null("Monde2D")
	if monde != null:
		for enfant in monde.get_children():
			if enfant.is_in_group("objets") or (enfant is Area2D and enfant.get("proprietaire") != null):
				enfant.queue_free()


func _valider_menu() -> void:
	Sons.jouer("valider")
	match String(actions[selection]):
		"reprendre":
			fermer()
		"attaques":
			_montrer("attaques")
		"mannequin":
			Partie.mode_mannequin = (Partie.mode_mannequin + 1) % Partie.MANNEQUINS.size()
			var etiquette: Label = boutons[selection].get_child(0)
			etiquette.text = _texte_mannequin()
		"zero":
			_remettre_a_zero()
			fermer()
		"quitter":
			_montrer("confirmation")


func _valider_confirmation() -> void:
	if choix_quitter == 0:
		fermer()
		# ⏸️ Le changement de scène attend la fin du traitement de l'entrée en cours
		_emettre_quitter.call_deferred()
	else:
		_montrer("menu")


func _emettre_quitter() -> void:
	quitter.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not ouvert:
		return
	if not is_inside_tree(): # 🚪 (panneau retiré pendant ce même événement)
		return
	match page:
		"menu":
			if Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				fermer()
			elif Partie.action_pressee(event, "ui_down"):
				selection = wrapi(selection + 1, 0, actions.size())
				_styliser(boutons, selection)
				Sons.jouer("curseur")
			elif Partie.action_pressee(event, "ui_up"):
				selection = wrapi(selection - 1, 0, actions.size())
				_styliser(boutons, selection)
				Sons.jouer("curseur")
			elif Partie.action_pressee(event, "ui_accept"):
				_valider_menu()
			else:
				return
		"attaques":
			if Partie.action_pressee(event, "ui_cancel") or Partie.action_pressee(event, "ui_accept"):
				Sons.jouer("retour")
				_montrer("menu")
			else:
				return
		"confirmation":
			if Partie.action_pressee(event, "ui_cancel"):
				Sons.jouer("retour")
				_montrer("menu")
			elif Partie.action_pressee(event, "ui_left") or Partie.action_pressee(event, "ui_right"):
				choix_quitter = 1 - choix_quitter
				_styliser(boutons_confirmation, choix_quitter)
				Sons.jouer("curseur")
			elif Partie.action_pressee(event, "ui_accept"):
				_valider_confirmation()
			else:
				return
	Partie.evenement_traite()
