extends PanelContainer
## 🌐 Panneau « Jouer en ligne » du menu principal.
## Accueil : deux grandes cartes, « Privé » et « Public », et deux petits boutons en dessous.
## - Privé : « Créer une partie » (l'hôte reçoit un code de 5 signes) ou « Rejoindre avec un code ».
## - Public : le jeu relie deux joueurs qui cherchent, où qu'ils soient.
## Le rendez-vous passe par la base Firebase gratuite, le match directement d'un PC à l'autre
## (voir en_ligne/reseau.gd). En attendant un joueur, l'hôte peut se battre contre un bot.
## « Autres façons » : même Wi-Fi ou Radmin VPN, avec un code de 7 signes.
## Puis le salon : chacun choisit son combattant, l'hôte le terrain et le mode, Entrée = prêt.
## Première ouverture : le pseudo (une seule fois), puis le diaporama « Comment ça marche ».
## Haut / Bas : choisir une ligne, Gauche / Droite : changer, Entrée : valider, Échap : revenir.

signal ferme

const ACCENT := Color("f2c14e")
const GRIS := Color(0.8, 0.8, 0.86)
const ROUGE := Color("ff6b5e")
const VERT := Color(0.5, 1.0, 0.6)
const BLEU := Color("5ec8ff")
const FOND := Color(0.07, 0.05, 0.13, 0.86)
const FOND_ACTIF := Color(0.13, 0.1, 0.22, 0.95)
const MODES := ["Normal", "Temps"]
const LONGUEUR_PSEUDO := 12
## 📖 Diaporama « Comment ça marche » : titre, texte, dessin (voir _dessiner_aide)
const AIDE := [
	["Privé : créer", "Dans « Privé », « Créer une partie » te donne un code de 5 signes.\nDis-le à ton ami : à voix haute, par message, comme tu veux.", "code"],
	["Privé : rejoindre", "Ton ami ouvre « Privé », tape ton code dans « Rejoindre avec un code »\net appuie sur Entrée. Vous êtes reliés directement, sans rien installer.", "clavier"],
	["Public", "Personne sous la main ? « Public » te relie au premier\njoueur qui cherche aussi, où qu'il soit dans le monde.", "hasard"],
	["En attendant", "Tant que personne n'arrive, bats-toi contre un bot : dès qu'un joueur\nse connecte, tu reviens au salon. Chacun choisit son combattant,\nl'hôte le terrain, et Entrée quand tu es prêt !", "bot"],
]

var page := "accueil" ## accueil, prive, pseudo, aide, code (hôte privé), recherche (public, invité), attente et connexion (Wi-Fi), autres, salon
var page_retour := "accueil" ## 🔙 où revenir quand une attente s'arrête : « prive » après un code, sinon l'accueil
var selection := 0
var message: Label
var titre: Label
var pages := {} ## nom -> VBoxContainer
var lignes := {} ## nom de page -> cadres sélectionnables (le salon a les siens dans lignes_salon)
var champ_code: LineEdit
var champ_adresse: LineEdit
var champ_pseudo: LineEdit
var etiquette_code: Label
var etat_code: Label
var etat_recherche: Label
var cadre_bot_recherche: PanelContainer
var etiquette_attente: Label
var etiquette_connexion: Label
# 📖 Diaporama
var ecran_aide := 0
var dessin_aide: Control
var titre_aide: Label
var texte_aide: Label
var points_aide: Label
# 🛋️ Salon
var mes_persos: Array[String] = []
var couleurs_base := {} ## id -> couleur du combattant (pour les pastilles)
var colonnes := {} ## "moi" / "ami" -> {portrait, nom, pret}
var lignes_salon: Array = [] ## [{cle, cadre, valeur}] : perso, terrain, mode (hôte), pret
var modeles := {}
var noms := {}
var terrains: Array[String] = []
var animation_message: Tween = null
# 🤖 Fenêtre « un bot à la place ? » : partie publique sans personne depuis Reseau.ATTENTE_AVANT_BOT
static var bot_propose := false ## 🤖 déjà proposé pendant cette recherche (vit d'un menu à l'autre)
var attente_recherche := 0.0 ## ⏳ s passées sur la page de recherche publique, panneau affiché
var fenetre_bot: Control
var dessin_bot: Control
var boutons_bot: Array[PanelContainer] = []
var choix_bot := 0 ## 0 : jouer contre un bot, 1 : continuer à chercher
var animation_bot: Tween = null


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	add_child(colonne)
	titre = Label.new()
	titre.text = "Jouer en ligne"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(titre)
	message = Label.new()
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(620.0, 28.0)
	message.add_theme_font_size_override("font_size", 18)
	colonne.add_child(message)
	for nom in ["accueil", "prive", "pseudo", "aide", "code", "recherche", "attente", "connexion", "autres", "salon"]:
		var p := VBoxContainer.new()
		p.name = nom
		p.add_theme_constant_override("separation", 10)
		p.visible = false
		colonne.add_child(p)
		pages[nom] = p
		lignes[nom] = []
	_construire_accueil()
	_construire_prive()
	_construire_pseudo()
	_construire_aide()
	_construire_code()
	_construire_recherche()
	_construire_attente()
	_construire_connexion()
	_construire_autres()
	_construire_salon()
	_construire_fenetre_bot()
	var reseau: Node = Partie.reseau
	reseau.connecte.connect(_sur_connecte)
	reseau.deconnecte.connect(_sur_deconnecte)
	reseau.salon_change.connect(_rafraichir_salon)
	reseau.code_pret.connect(_sur_code_pret)
	reseau.salon_etat.connect(_sur_salon_etat)
	_montrer_page("accueil")


## 🌐 Ouvre le panneau à la bonne page : le salon si on est déjà reliés, l'écran du code au retour
## du combat d'attente, le pseudo puis le diaporama la toute première fois, sinon l'accueil
func ouvrir(texte := "") -> void:
	visible = true
	mes_persos = Partie.personnages_debloques()
	terrains = Partie.terrains_disponibles()
	var reseau: Node = Partie.reseau
	if reseau.actif and not reseau.multiplayer.get_peers().is_empty():
		_montrer_page("salon")
		if String(reseau.salon[reseau.mon_camp()]["perso"]) == "":
			_entrer_salon() # 🤖 le joueur est arrivé pendant le combat d'attente : je choisis maintenant
	elif reseau.par_code and (reseau.est_hote or reseau.hasard):
		page_retour = "accueil" if reseau.hasard else "prive"
		_montrer_page("recherche" if reseau.hasard else "code") # 🤖 retour du combat d'attente
	elif Partie.pseudo == "" or not Partie.pseudo_reserve:
		_montrer_page("pseudo") # 🏷️ une seule fois (ou à confirmer s'il n'a jamais été réservé)
	elif not Partie.aide_en_ligne_vue:
		_ouvrir_aide() # 📖 une seule fois
	else:
		_montrer_page("accueil")
	if texte != "":
		_dire(texte, ROUGE)


func _exit_tree() -> void:
	for m in modeles.values():
		m.free()


# 🏠 --- Accueil : deux grandes cartes (Privé, Public), puis l'aide et les autres façons en petit ---

func _construire_accueil() -> void:
	var p: VBoxContainer = pages["accueil"]
	var cartes := HBoxContainer.new()
	cartes.add_theme_constant_override("separation", 14)
	p.add_child(cartes)
	cartes.add_child(_carte_mode("Privé", "Avec un ami, grâce à un code", ACCENT, "prive", _ouvrir_prive))
	cartes.add_child(_carte_mode("Public", "Contre n'importe qui", BLEU, "public", _chercher_au_hasard))
	# 🔘 En dessous, en petit : le mode d'emploi et les autres façons de se relier
	var petits := HBoxContainer.new()
	petits.alignment = BoxContainer.ALIGNMENT_CENTER
	petits.add_theme_constant_override("separation", 10)
	p.add_child(petits)
	petits.add_child(_petit_bouton("accueil", "Comment ça marche ?", _ouvrir_aide))
	petits.add_child(_petit_bouton("accueil", "Autres façons (même Wi-Fi, Radmin VPN)", func() -> void: _montrer_page("autres")))
	p.add_child(_etiquette_petite(Partie.aide("Entrée : choisir        Échap : retour", "Touche une carte pour choisir        " + Partie.AIDE_RETOUR_TACTILE)))


## 🃏 Une grande carte de l'accueil : un dessin, un grand titre, une ligne d'explication
func _carte_mode(nom: String, explication: String, couleur: Color, genre: String, action: Callable) -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	cadre.add_child(colonne)
	var dessin := Control.new()
	dessin.custom_minimum_size = Vector2(280.0, 112.0)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.draw.connect(func() -> void: _dessiner_carte(dessin, genre))
	colonne.add_child(dessin)
	var grand := Label.new()
	grand.text = nom
	grand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grand.add_theme_font_size_override("font_size", 34)
	grand.add_theme_color_override("font_color", couleur)
	colonne.add_child(grand)
	var petit := Label.new()
	petit.text = explication
	petit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	petit.add_theme_font_size_override("font_size", 16)
	petit.add_theme_color_override("font_color", Color(0.93, 0.93, 0.96))
	colonne.add_child(petit)
	# ✨ Choisie : bord blanc et halo de sa couleur ; l'autre s'efface un peu
	cadre.set_meta("apparence", func(actif: bool) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(couleur.darkened(0.8), 0.95) if actif else FOND
		s.border_color = Color.WHITE if actif else Color(couleur, 0.8)
		s.set_border_width_all(4 if actif else 2)
		s.set_corner_radius_all(18)
		s.set_content_margin_all(14.0)
		s.shadow_color = Color(couleur, 0.5) if actif else Color(0.0, 0.0, 0.0, 0.35)
		s.shadow_size = 16 if actif else 6
		cadre.add_theme_stylebox_override("panel", s)
		colonne.modulate = Color.WHITE if actif else Color(0.78, 0.78, 0.84)
	)
	_enregistrer_ligne("accueil", cadre, action)
	return cadre


## 🔘 Un petit bouton discret, sélectionnable comme une ligne (clavier, manette, souris, doigt)
func _petit_bouton(nom_page: String, texte: String, action: Callable) -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 15)
	cadre.add_child(l)
	cadre.set_meta("apparence", func(actif: bool) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = FOND_ACTIF if actif else Color(FOND, 0.6)
		s.border_color = Color.WHITE if actif else Color(GRIS, 0.45)
		s.set_border_width_all(2 if actif else 1)
		s.set_corner_radius_all(10)
		s.content_margin_left = 14.0
		s.content_margin_right = 14.0
		s.content_margin_top = 5.0
		s.content_margin_bottom = 5.0
		cadre.add_theme_stylebox_override("panel", s)
		l.add_theme_color_override("font_color", ACCENT if actif else GRIS)
	)
	_enregistrer_ligne(nom_page, cadre, action)
	return cadre


## 🃏 Le dessin d'une carte, tout par code : deux amis et un cadenas, ou le monde et un inconnu
func _dessiner_carte(c: Control, genre: String) -> void:
	var w := c.size.x
	var h := c.size.y
	var sol := h - 8.0
	var milieu := Vector2(w * 0.5, h * 0.5)
	_petit_bonhomme(c, Vector2(w * 0.5 - 96.0, sol), BLEU)
	if genre == "prive":
		_petit_bonhomme(c, Vector2(w * 0.5 + 96.0, sol), VERT)
		for k in 9: # (le fil qui relie les deux amis, à travers le cadenas)
			c.draw_circle(Vector2(w * 0.5 - 60.0 + k * 15.0, h * 0.58), 2.5, Color(ACCENT, 0.7))
		_cadenas(c, milieu + Vector2(0.0, 6.0))
	else:
		_inconnu(c, Vector2(w * 0.5 + 96.0, sol))
		_globe(c, milieu)


func _petit_bonhomme(c: CanvasItem, pied: Vector2, couleur: Color) -> void:
	c.draw_set_transform(pied, 0.0, Vector2(0.75, 0.75))
	_bonhomme(c, Vector2.ZERO, couleur)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 🃏 L'adversaire qu'on ne connaît pas encore : une silhouette sombre et un « ? »
func _inconnu(c: CanvasItem, pied: Vector2) -> void:
	var t := 48.0
	var sombre := Color(0.24, 0.21, 0.36)
	_rect_arrondi(c, Rect2(pied + Vector2(-t * 0.5, -t), Vector2(t, t)), sombre, Color(BLEU, 0.7), 8)
	for dx in [-10.5, 10.5]:
		c.draw_rect(Rect2(pied + Vector2(dx - 5.0, -1.5), Vector2(10.0, 4.5)), sombre.darkened(0.3))
	c.draw_string(ThemeDB.fallback_font, pied + Vector2(-t * 0.5, -t * 0.5 + 12.0), "?", HORIZONTAL_ALIGNMENT_CENTER, t, 34, ACCENT)


func _cadenas(c: CanvasItem, centre: Vector2) -> void:
	c.draw_arc(centre + Vector2(0.0, -10.0), 15.0, PI, TAU, 16, ACCENT.lightened(0.25), 7.0)
	c.draw_line(centre + Vector2(-15.0, -11.0), centre + Vector2(-15.0, -2.0), ACCENT.lightened(0.25), 7.0)
	c.draw_line(centre + Vector2(15.0, -11.0), centre + Vector2(15.0, -2.0), ACCENT.lightened(0.25), 7.0)
	_rect_arrondi(c, Rect2(centre + Vector2(-27.0, -6.0), Vector2(54.0, 42.0)), ACCENT, ACCENT.darkened(0.35), 9)
	var trou := Color(0.2, 0.13, 0.05)
	c.draw_circle(centre + Vector2(0.0, 11.0), 6.0, trou)
	c.draw_rect(Rect2(centre + Vector2(-2.5, 12.0), Vector2(5.0, 14.0)), trou)


func _globe(c: CanvasItem, centre: Vector2) -> void:
	var r := 40.0
	var encre := Color(BLEU, 0.9)
	c.draw_circle(centre, r, Color(0.1, 0.24, 0.42))
	c.draw_line(centre + Vector2(-r, 0.0), centre + Vector2(r, 0.0), encre, 2.0)
	for dy in [-20.0, 20.0]: # (deux parallèles)
		var demi := sqrt(r * r - dy * dy)
		c.draw_line(centre + Vector2(-demi, dy), centre + Vector2(demi, dy), encre, 2.0)
	c.draw_line(centre + Vector2(0.0, -r), centre + Vector2(0.0, r), encre, 2.0)
	c.draw_set_transform(centre, 0.0, Vector2(0.5, 1.0)) # (un méridien : un cercle écrasé)
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, encre, 3.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	c.draw_arc(centre, r, 0.0, TAU, 48, BLEU, 3.0)


## ⌨️ L'accueil est une grille de deux colonnes : cartes en haut, petits boutons en bas
func _deplacer_accueil(colonne: int, rangee: int) -> void:
	var nouvelle_colonne := wrapi((selection & 1) + colonne, 0, 2)
	var nouvelle_rangee := wrapi((selection >> 1) + rangee, 0, 2)
	_selectionner(nouvelle_rangee * 2 + nouvelle_colonne)


# 🔒 --- Privé : créer une partie (je reçois un code) ou rejoindre avec le code d'un ami ---------

func _construire_prive() -> void:
	var p: VBoxContainer = pages["prive"]
	p.add_child(_etiquette_aide("Une partie privée se joue entre deux amis, où qu'ils soient, sans rien installer : l'un crée la partie et reçoit un code de 5 signes, l'autre le tape ici."))
	var creer := _cadre_ligne()
	creer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	creer.add_child(_titre_et_detail("Créer une partie", "Je reçois un code à donner à mon ami"))
	_enregistrer_ligne("prive", creer, _heberger_prive)
	p.add_child(creer)
	# 🏷️ Rejoindre : le code de l'ami + bouton
	var rejoindre := _cadre_ligne()
	var colonne := _titre_et_detail("Rejoindre avec un code", "")
	colonne.add_theme_constant_override("separation", 8)
	rejoindre.add_child(colonne)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 10)
	colonne.add_child(rangee)
	champ_code = LineEdit.new()
	Partie.preparer_champ(champ_code)
	champ_code.placeholder_text = "son code (ex. KR7PX)"
	champ_code.max_length = 5
	champ_code.custom_minimum_size = Vector2(250.0, 0.0)
	champ_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	champ_code.add_theme_font_size_override("font_size", 24)
	champ_code.text_changed.connect(_majuscules)
	champ_code.text_submitted.connect(func(_t: String) -> void: _rejoindre_code())
	champ_code.focus_entered.connect(func() -> void: _selectionner(1))
	rangee.add_child(champ_code)
	rangee.add_child(_plaque("Se connecter", _rejoindre_code))
	_enregistrer_ligne("prive", rejoindre, func() -> void: champ_code.grab_focus())
	p.add_child(rejoindre)
	p.add_child(_etiquette_petite(Partie.aide("Entrée : choisir        Échap : retour", "Touche une ligne pour choisir        " + Partie.AIDE_RETOUR_TACTILE)))


## 🧱 Le contenu d'une ligne en deux étages : un titre, et un détail en petit dessous (s'il y en a un)
func _titre_et_detail(texte: String, detail: String) -> VBoxContainer:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 0)
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(600.0, 0.0)
	l.add_theme_font_size_override("font_size", 24)
	colonne.add_child(l)
	if detail != "":
		var d := Label.new()
		d.text = detail
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_size_override("font_size", 15)
		d.add_theme_color_override("font_color", GRIS)
		colonne.add_child(d)
	return colonne


func _ouvrir_prive() -> void:
	Sons.jouer("valider")
	_montrer_page("prive")


## 🏷️ Le code se tape en majuscules, quoi qu'on fasse
func _majuscules(t: String) -> void:
	var propre := t.to_upper()
	if propre != t:
		var c := champ_code.caret_column
		champ_code.text = propre
		champ_code.caret_column = c


func _heberger_prive() -> void:
	var erreur: String = Partie.reseau.heberger_par_code(false)
	if erreur != "":
		_dire(erreur, ROUGE)
		return
	page_retour = "prive"
	Sons.jouer("valider")
	_montrer_page("code")


func _rejoindre_code() -> void:
	var code := champ_code.text.strip_edges().to_upper()
	var erreur: String = Partie.reseau.rejoindre_par_code(code)
	if erreur != "":
		_dire(erreur, ROUGE)
		return
	champ_code.release_focus()
	page_retour = "prive" # 🔙 (code inconnu, annulation : on revient devant le champ, le code encore écrit)
	Sons.jouer("valider")
	_montrer_page("recherche")


func _chercher_au_hasard() -> void:
	var erreur: String = Partie.reseau.rejoindre_au_hasard()
	if erreur != "":
		_dire(erreur, ROUGE)
		return
	page_retour = "accueil"
	bot_propose = false # 🤖 (nouvelle recherche : le bot pourra être proposé une fois)
	Sons.jouer("valider")
	_montrer_page("recherche")


## 🤖 Hôte : un combat local contre un bot, le salon continue d'attendre derrière
## 🤖 D'abord le vrai sélecteur de combattant ; le combat d'attente démarre à la validation (menu.gd)
func _combattre_un_bot() -> void:
	var reseau: Node = Partie.reseau
	if not reseau.attente_bot_possible():
		return
	Sons.jouer("valider")
	Partie.ouvrir_selecteur("attente")


# 🏷️ --- Pseudo (une fois) ------------------------------------------------------------------

func _construire_pseudo() -> void:
	var p: VBoxContainer = pages["pseudo"]
	p.add_child(_etiquette_aide("Première fois en ligne ! Choisis ton pseudo : il s'affiche au-dessus de ton combattant pendant les matchs en ligne. Chaque pseudo est unique : s'il est déjà pris, il faudra en choisir un autre."))
	var cadre := _cadre_ligne()
	cadre.add_theme_stylebox_override("panel", _style(true))
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 10)
	cadre.add_child(rangee)
	var l := Label.new()
	l.text = "Pseudo :"
	l.add_theme_font_size_override("font_size", 24)
	rangee.add_child(l)
	champ_pseudo = LineEdit.new()
	Partie.preparer_champ(champ_pseudo)
	champ_pseudo.placeholder_text = "ton pseudo"
	champ_pseudo.max_length = LONGUEUR_PSEUDO
	champ_pseudo.custom_minimum_size = Vector2(260.0, 0.0)
	champ_pseudo.add_theme_font_size_override("font_size", 24)
	champ_pseudo.text_submitted.connect(func(_t: String) -> void: _valider_pseudo())
	rangee.add_child(champ_pseudo)
	rangee.add_child(_plaque("Valider", _valider_pseudo))
	p.add_child(cadre)
	p.add_child(_etiquette_petite(Partie.aide("%d signes au plus        Entrée : valider", "%d signes au plus        OK : valider") % LONGUEUR_PSEUDO))


## 🏷️ Chaque pseudo est unique entre tous les joueurs : il est réservé dans la base avant d'être gardé
func _valider_pseudo() -> void:
	var pseudo := champ_pseudo.text.strip_edges().substr(0, LONGUEUR_PSEUDO)
	if pseudo.length() < 2:
		_dire("Un pseudo fait au moins 2 signes", ROUGE)
		return
	champ_pseudo.release_focus()
	_dire("Vérification du pseudo…", GRIS)
	Partie.reseau.reserver_pseudo(pseudo, func(ok: bool, probleme: String) -> void:
		if not is_inside_tree() or page != "pseudo":
			return # (le panneau a été fermé pendant la vérification)
		if not ok:
			_dire(probleme, ROUGE)
			champ_pseudo.grab_focus()
			return
		Partie.pseudo = pseudo
		Partie.regler("pseudo_reserve", true)
		Sons.jouer("valider")
		if not Partie.aide_en_ligne_vue:
			_ouvrir_aide()
		else:
			_montrer_page("accueil")
	)


# 📖 --- Diaporama « Comment ça marche » ---------------------------------------------------------

func _construire_aide() -> void:
	var p: VBoxContainer = pages["aide"]
	titre_aide = Label.new()
	titre_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre_aide.add_theme_font_size_override("font_size", 26)
	titre_aide.add_theme_color_override("font_color", ACCENT)
	p.add_child(titre_aide)
	dessin_aide = Control.new()
	dessin_aide.custom_minimum_size = Vector2(640.0, 210.0)
	dessin_aide.draw.connect(func() -> void: _dessiner_aide(dessin_aide))
	p.add_child(dessin_aide)
	texte_aide = Label.new()
	texte_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte_aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte_aide.custom_minimum_size = Vector2(640.0, 78.0)
	texte_aide.add_theme_font_size_override("font_size", 18)
	p.add_child(texte_aide)
	points_aide = Label.new()
	points_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points_aide.add_theme_font_size_override("font_size", 22)
	points_aide.add_theme_color_override("font_color", ACCENT)
	p.add_child(points_aide)
	var boutons := HBoxContainer.new()
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	boutons.add_theme_constant_override("separation", 14)
	boutons.add_child(_plaque("◀  Précédent", func() -> void: _aide_vers(-1)))
	boutons.add_child(_plaque("Suivant  ▶", _aide_suivant))
	p.add_child(boutons)
	p.add_child(_etiquette_petite(Partie.aide("Gauche / Droite : écrans        Entrée : suivant        Échap : fermer", "Précédent / Suivant : écrans        Bouton ← : fermer")))


func _ouvrir_aide() -> void:
	ecran_aide = 0
	_montrer_page("aide")


func _rafraichir_aide() -> void:
	titre_aide.text = String(AIDE[ecran_aide][0])
	var texte := String(AIDE[ecran_aide][1])
	if Partie.tactile_actif(): # 📱 au doigt : la touche Entrée du clavier du téléphone, et la ligne « Je suis prêt »
		texte = texte.replace("et appuie sur Entrée", "et touche Entrée sur ton clavier").replace("et Entrée quand tu es prêt", "et « Je suis prêt » quand tu es prêt")
	texte_aide.text = texte
	var points := ""
	for k in AIDE.size():
		points += "•  " if k == ecran_aide else "·  " # (symboles que la police du jeu sait dessiner)
	points_aide.text = points.strip_edges()
	dessin_aide.queue_redraw()


func _aide_vers(sens: int) -> void:
	var nouveau := clampi(ecran_aide + sens, 0, AIDE.size() - 1)
	if nouveau != ecran_aide:
		ecran_aide = nouveau
		Sons.jouer("curseur")
		_rafraichir_aide()


func _aide_suivant() -> void:
	if ecran_aide >= AIDE.size() - 1:
		_fermer_aide()
	else:
		_aide_vers(1)


func _fermer_aide() -> void:
	if not Partie.aide_en_ligne_vue:
		Partie.regler("aide_en_ligne_vue", true) # 📖 plus jamais tout seul
	Sons.jouer("valider")
	_montrer_page("accueil")


## 📖 Le dessin de l'écran courant, tout par code
func _dessiner_aide(c: Control) -> void:
	var police := ThemeDB.fallback_font
	var w := c.size.x
	var h := c.size.y
	match String(AIDE[ecran_aide][2]):
		"code":
			_carte_code(c, Vector2(w * 0.27, h * 0.52), police)
			_fleche(c, Vector2(w * 0.49, h * 0.52), Vector2(w * 0.6, h * 0.52))
			_bonhomme(c, Vector2(w * 0.73, h * 0.86), BLEU)
			_bulle(c, Vector2(w * 0.86, h * 0.3), "KR7PX", police)
		"clavier":
			_champ(c, Vector2(w * 0.5, h * 0.2), "KR7PX", police)
			_clavier(c, Vector2(w * 0.5, h * 0.66), police)
		"hasard":
			c.draw_arc(Vector2(w * 0.5, h * 1.05), w * 0.3, PI + 0.3, TAU - 0.3, 40, Color(ACCENT, 0.45), 3.0)
			_bonhomme(c, Vector2(w * 0.22, h * 0.86), BLEU)
			_bonhomme(c, Vector2(w * 0.78, h * 0.86), ROUGE)
			c.draw_string(police, Vector2(w * 0.5 - 50.0, h * 0.42), "?", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 64, ACCENT)
			_de(c, Vector2(w * 0.5, h * 0.74))
		"bot":
			_bonhomme(c, Vector2(w * 0.28, h * 0.86), BLEU)
			_etoile_pow(c, Vector2(w * 0.43, h * 0.42), police)
			_robot(c, Vector2(w * 0.58, h * 0.86))
			_sablier(c, Vector2(w * 0.85, h * 0.5))


func _rect_arrondi(c: CanvasItem, rect: Rect2, fond: Color, bord: Color, rayon: int) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(3)
	s.set_corner_radius_all(rayon)
	c.draw_style_box(s, rect)


## 📖 Un petit combattant-cube de face : corps arrondi, deux yeux, un sourire, deux pieds
func _bonhomme(c: CanvasItem, pied: Vector2, couleur: Color) -> void:
	var t := 64.0
	_rect_arrondi(c, Rect2(pied + Vector2(-t * 0.5, -t), Vector2(t, t)), couleur, couleur.darkened(0.35), 10)
	for dx in [-12.0, 12.0]:
		c.draw_circle(pied + Vector2(dx, -t * 0.62), 6.0, Color.WHITE)
		c.draw_circle(pied + Vector2(dx + 1.5, -t * 0.62), 3.0, Color(0.1, 0.1, 0.15))
	c.draw_arc(pied + Vector2(0.0, -t * 0.4), 9.0, 0.3, PI - 0.3, 10, Color(0.1, 0.1, 0.15), 2.5)
	for dx in [-14.0, 14.0]:
		c.draw_rect(Rect2(pied + Vector2(dx - 7.0, -2.0), Vector2(14.0, 6.0)), couleur.darkened(0.45))


## 📖 Un robot gris : antenne rouge, yeux carrés, bouche-grille
func _robot(c: CanvasItem, pied: Vector2) -> void:
	var t := 64.0
	var gris := Color(0.6, 0.62, 0.7)
	c.draw_line(pied + Vector2(0.0, -t), pied + Vector2(0.0, -t - 16.0), gris, 3.0)
	c.draw_circle(pied + Vector2(0.0, -t - 18.0), 5.0, ROUGE)
	_rect_arrondi(c, Rect2(pied + Vector2(-t * 0.5, -t), Vector2(t, t)), gris, gris.darkened(0.4), 6)
	for dx in [-13.0, 13.0]:
		c.draw_rect(Rect2(pied + Vector2(dx - 7.0, -t * 0.68), Vector2(14.0, 10.0)), Color(0.3, 0.9, 1.0))
	c.draw_rect(Rect2(pied + Vector2(-14.0, -t * 0.35), Vector2(28.0, 5.0)), Color(0.2, 0.2, 0.25))
	for dx in [-14.0, 14.0]:
		c.draw_rect(Rect2(pied + Vector2(dx - 7.0, -2.0), Vector2(14.0, 6.0)), gris.darkened(0.5))


## 📖 La carte du code, avec une couronne (l'hôte)
func _carte_code(c: CanvasItem, centre: Vector2, police: Font) -> void:
	var rect := Rect2(centre - Vector2(110.0, 56.0), Vector2(220.0, 112.0))
	_rect_arrondi(c, rect, Color(0.12, 0.09, 0.2), ACCENT, 14)
	var y := rect.position.y
	var x := centre.x
	c.draw_polygon(PackedVector2Array([Vector2(x - 26.0, y + 2.0), Vector2(x - 30.0, y - 22.0), Vector2(x - 13.0, y - 9.0), Vector2(x, y - 28.0), Vector2(x + 13.0, y - 9.0), Vector2(x + 30.0, y - 22.0), Vector2(x + 26.0, y + 2.0)]), PackedColorArray([ACCENT]))
	c.draw_string(police, Vector2(rect.position.x, centre.y - 20.0), "ton code", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, GRIS)
	c.draw_string(police, Vector2(rect.position.x, centre.y + 32.0), "K R 7 P X", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 40, Color.WHITE)


## 📖 Une bulle de parole
func _bulle(c: CanvasItem, centre: Vector2, texte: String, police: Font) -> void:
	var rect := Rect2(centre - Vector2(60.0, 22.0), Vector2(120.0, 44.0))
	_rect_arrondi(c, rect, Color.WHITE, Color.WHITE, 12)
	c.draw_polygon(PackedVector2Array([centre + Vector2(-20.0, 20.0), centre + Vector2(-34.0, 44.0), centre + Vector2(0.0, 20.0)]), PackedColorArray([Color.WHITE]))
	c.draw_string(police, Vector2(rect.position.x, centre.y + 9.0), texte, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, Color(0.1, 0.08, 0.18))


func _fleche(c: CanvasItem, de: Vector2, a: Vector2) -> void:
	c.draw_line(de, a, ACCENT, 4.0)
	var dir := (a - de).normalized()
	var n := Vector2(-dir.y, dir.x)
	c.draw_polygon(PackedVector2Array([a + dir * 10.0, a - dir * 8.0 + n * 9.0, a - dir * 8.0 - n * 9.0]), PackedColorArray([ACCENT]))


## 📖 La ligne « Rejoindre avec un code : [KR7PX] Se connecter », comme dans « Privé »
func _champ(c: CanvasItem, centre: Vector2, texte: String, police: Font) -> void:
	c.draw_string(police, Vector2(centre.x - 310.0, centre.y + 8.0), "Avec un code :", HORIZONTAL_ALIGNMENT_RIGHT, 185.0, 20, Color.WHITE)
	var rect := Rect2(centre + Vector2(-110.0, -24.0), Vector2(220.0, 48.0))
	_rect_arrondi(c, rect, Color(0.1, 0.08, 0.17), Color.WHITE, 8)
	c.draw_string(police, Vector2(rect.position.x + 14.0, centre.y + 10.0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	c.draw_rect(Rect2(centre + Vector2(80.0, -16.0), Vector2(3.0, 32.0)), ACCENT) # le curseur
	c.draw_string(police, Vector2(centre.x + 130.0, centre.y + 8.0), "Se connecter", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ACCENT)


## 📖 Un clavier, avec la touche Entrée en évidence
func _clavier(c: CanvasItem, centre: Vector2, police: Font) -> void:
	var rect := Rect2(centre - Vector2(190.0, 56.0), Vector2(380.0, 112.0))
	_rect_arrondi(c, rect, Color(0.16, 0.14, 0.24), Color(0.4, 0.38, 0.5), 10)
	var touche := Color(0.28, 0.26, 0.38)
	for rangee in 3:
		var nombre := 12 - rangee
		var y := rect.position.y + 10.0 + rangee * 26.0
		var x0 := rect.position.x + 12.0 + rangee * 10.0
		for k in nombre:
			var r := Rect2(Vector2(x0 + k * 29.0, y), Vector2(24.0, 20.0))
			if rangee == 1 and k == nombre - 1:
				_rect_arrondi(c, Rect2(r.position, Vector2(52.0, 46.0)), ACCENT, ACCENT, 4) # ↵ Entrée
				c.draw_string(police, r.position + Vector2(0.0, 32.0), "↵", HORIZONTAL_ALIGNMENT_CENTER, 52.0, 26, Color(0.15, 0.1, 0.05))
			elif not (rangee == 2 and k == nombre - 1):
				c.draw_rect(r, touche)
	c.draw_rect(Rect2(rect.position + Vector2(90.0, 88.0), Vector2(180.0, 16.0)), touche) # la barre d'espace


func _de(c: CanvasItem, centre: Vector2) -> void:
	_rect_arrondi(c, Rect2(centre - Vector2(22.0, 22.0), Vector2(44.0, 44.0)), Color.WHITE, Color(0.75, 0.75, 0.8), 8)
	for p in [Vector2(-11.0, -11.0), Vector2(11.0, -11.0), Vector2(0.0, 0.0), Vector2(-11.0, 11.0), Vector2(11.0, 11.0)]:
		c.draw_circle(centre + p, 4.0, Color(0.1, 0.08, 0.18))


func _sablier(c: CanvasItem, centre: Vector2) -> void:
	var verre := Color(1.0, 1.0, 1.0, 0.18)
	c.draw_polygon(PackedVector2Array([centre + Vector2(-24.0, -40.0), centre + Vector2(24.0, -40.0), centre]), PackedColorArray([verre]))
	c.draw_polygon(PackedVector2Array([centre, centre + Vector2(24.0, 40.0), centre + Vector2(-24.0, 40.0)]), PackedColorArray([verre]))
	c.draw_polygon(PackedVector2Array([centre + Vector2(-12.0, -20.0), centre + Vector2(12.0, -20.0), centre]), PackedColorArray([ACCENT]))
	c.draw_polygon(PackedVector2Array([centre + Vector2(0.0, 26.0), centre + Vector2(16.0, 40.0), centre + Vector2(-16.0, 40.0)]), PackedColorArray([ACCENT]))
	c.draw_line(centre + Vector2(-28.0, -42.0), centre + Vector2(28.0, -42.0), ACCENT, 4.0)
	c.draw_line(centre + Vector2(-28.0, 42.0), centre + Vector2(28.0, 42.0), ACCENT, 4.0)


func _etoile_pow(c: CanvasItem, centre: Vector2, police: Font) -> void:
	var points := PackedVector2Array()
	for k in 16:
		var r := 34.0 if k % 2 == 0 else 20.0
		points.append(centre + Vector2.RIGHT.rotated(k * TAU / 16.0) * r)
	c.draw_polygon(points, PackedColorArray([ACCENT]))
	c.draw_string(police, Vector2(centre.x - 40.0, centre.y + 7.0), "POW", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 18, Color(0.15, 0.1, 0.05))


# 🏷️ --- Pages du code (hôte privé) et de recherche (hasard, invité) ---------------------------------

func _construire_code() -> void:
	var p: VBoxContainer = pages["code"]
	p.add_child(_etiquette_aide("Dis ce code à ton ami : il le tape dans « Privé », puis « Rejoindre avec un code ». Laisse cette fenêtre ouverte, ou bats-toi contre un bot en attendant."))
	etiquette_code = Label.new()
	etiquette_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette_code.add_theme_font_size_override("font_size", 64)
	etiquette_code.add_theme_color_override("font_color", Color.WHITE)
	etiquette_code.add_theme_color_override("font_outline_color", Color(ACCENT, 0.9))
	etiquette_code.add_theme_constant_override("outline_size", 6)
	p.add_child(etiquette_code)
	etat_code = _etiquette_etat()
	p.add_child(etat_code)
	_ligne_texte("code", Partie.aide("Combattre un bot en attendant  (Entrée)", "Combattre un bot en attendant"), _combattre_un_bot, 20)
	p.add_child(_etiquette_petite(Partie.aide("Échap : annuler (le code ne marchera plus)", "Bouton ← : annuler (le code ne marchera plus)")))


func _construire_recherche() -> void:
	var p: VBoxContainer = pages["recherche"]
	etat_recherche = Label.new()
	etat_recherche.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etat_recherche.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etat_recherche.custom_minimum_size = Vector2(620.0, 60.0)
	etat_recherche.add_theme_font_size_override("font_size", 22)
	p.add_child(etat_recherche)
	cadre_bot_recherche = _ligne_texte("recherche", Partie.aide("Combattre un bot en attendant  (Entrée)", "Combattre un bot en attendant"), _combattre_un_bot, 20)
	p.add_child(_etiquette_petite(Partie.aide("Échap : annuler", "Bouton ← : annuler")))


## 🤖 Le bouton du bot : pour celui qui héberge, et pour qui cherche une partie publique (la
## recherche continue pendant le combat : Reseau vit sous Partie, et ramène au salon à la liaison)
func _rafraichir_recherche() -> void:
	var reseau: Node = Partie.reseau
	cadre_bot_recherche.visible = reseau.attente_bot_possible()


func _sur_code_pret(code: String) -> void:
	etiquette_code.text = " ".join(code.split(""))
	if page == "code":
		Sons.jouer("valider")
	_rafraichir_recherche() # 🎲 (au hasard sans personne : je viens de devenir l'hôte, le bot est proposé)


func _sur_salon_etat(m: String) -> void:
	etat_code.text = m
	etat_recherche.text = m
	_rafraichir_recherche()


# 🤖 --- Fenêtre « un bot à la place ? » (partie publique, personne depuis 5 minutes) ----------

## ⏳ Le temps ne compte que sur la page de recherche publique, panneau affiché (pendant un combat
## d'attente le panneau n'est plus dans l'arbre : rien ne tourne)
func _process(delta: float) -> void:
	if fenetre_bot.visible:
		dessin_bot.queue_redraw() # 🤖 (le robot fait signe)
		return
	if bot_propose or page != "recherche" or not is_visible_in_tree() or not Partie.reseau.hasard:
		return
	attente_recherche += delta
	if attente_recherche >= float(Partie.reseau.ATTENTE_AVANT_BOT):
		_montrer_fenetre_bot()


## 🤖 Par-dessus tout l'écran : un voile sombre qui arrête les clics, et la carte au milieu
func _construire_fenetre_bot() -> void:
	fenetre_bot = Control.new()
	fenetre_bot.name = "FenetreBot"
	fenetre_bot.top_level = true
	fenetre_bot.z_index = 50
	fenetre_bot.visible = false
	add_child(fenetre_bot)
	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.02, 0.07, 0.74)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	fenetre_bot.add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre_bot.add_child(centre)
	var carte := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.07, 0.17, 0.98)
	s.border_color = BLEU # 🌐 (le bleu de la carte « Public »)
	s.set_border_width_all(3)
	s.set_corner_radius_all(18)
	s.set_content_margin_all(22.0)
	s.shadow_color = Color(BLEU, 0.35)
	s.shadow_size = 18
	carte.add_theme_stylebox_override("panel", s)
	centre.add_child(carte)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	carte.add_child(colonne)
	dessin_bot = Control.new()
	dessin_bot.custom_minimum_size = Vector2(520.0, 132.0)
	dessin_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin_bot.draw.connect(func() -> void: _dessiner_fenetre_bot(dessin_bot))
	colonne.add_child(dessin_bot)
	var grand := Label.new()
	grand.text = "Personne à l'horizon…"
	grand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grand.add_theme_font_size_override("font_size", 30)
	grand.add_theme_color_override("font_color", ACCENT)
	colonne.add_child(grand)
	var texte := _etiquette_aide("Aucun joueur n'est arrivé depuis 5 minutes.\nUn bot est prêt à prendre sa place tout de suite. Ça te dit ?")
	texte.custom_minimum_size = Vector2(520.0, 0.0)
	texte.add_theme_font_size_override("font_size", 18)
	colonne.add_child(texte)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 14)
	colonne.add_child(rangee)
	rangee.add_child(_bouton_fenetre_bot("Jouer contre un bot", _accepter_bot))
	rangee.add_child(_bouton_fenetre_bot("Continuer à chercher", _refuser_bot))
	colonne.add_child(_etiquette_petite(Partie.aide("Entrée : choisir        Échap : continuer à chercher", "Touche un bouton pour choisir")))


## 🤖 Un des deux boutons de la fenêtre : survol ou flèches pour le choisir, clic ou doigt pour valider
func _bouton_fenetre_bot(texte: String, action: Callable) -> PanelContainer:
	var index := boutons_bot.size()
	var cadre := _cadre_ligne()
	cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	cadre.add_child(l)
	cadre.set_meta("action", action)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			choix_bot = index
			_rafraichir_fenetre_bot()
			action.call()
	)
	cadre.mouse_entered.connect(func() -> void: _choisir_bouton_bot(index))
	boutons_bot.append(cadre)
	return cadre


func _rafraichir_fenetre_bot() -> void:
	for k in boutons_bot.size():
		var actif := k == choix_bot
		boutons_bot[k].add_theme_stylebox_override("panel", _style(actif))
		boutons_bot[k].get_child(0).add_theme_color_override("font_color", ACCENT if actif else GRIS)


func _choisir_bouton_bot(index: int) -> void:
	if index == choix_bot:
		return
	choix_bot = index
	Sons.jouer("curseur")
	_rafraichir_fenetre_bot()


func _valider_bouton_bot() -> void:
	boutons_bot[choix_bot].get_meta("action").call()


## 🤖 Une seule fois par recherche ; « Jouer contre un bot » est choisi d'office
func _montrer_fenetre_bot() -> void:
	bot_propose = true
	choix_bot = 0
	_rafraichir_fenetre_bot()
	fenetre_bot.position = Vector2.ZERO
	fenetre_bot.size = get_viewport_rect().size
	fenetre_bot.visible = true
	Sons.jouer("valider")
	if animation_bot != null:
		animation_bot.kill()
	fenetre_bot.modulate.a = 0.0
	animation_bot = fenetre_bot.create_tween()
	animation_bot.tween_property(fenetre_bot, "modulate:a", 1.0, 0.18)


func _cacher_fenetre_bot() -> void:
	if fenetre_bot == null or not fenetre_bot.visible:
		return
	if animation_bot != null:
		animation_bot.kill()
	fenetre_bot.visible = false


## 🤖 Oui : je choisis mon combattant, puis la recherche s'arrête et le combat contre le bot démarre
## (menu.gd et Reseau.jouer_bot_a_la_place)
func _accepter_bot() -> void:
	_cacher_fenetre_bot()
	Sons.jouer("valider")
	Partie.ouvrir_selecteur("bot_public")


## 🤖 Non : la fenêtre se ferme, la recherche continue, et on ne la repropose plus
func _refuser_bot() -> void:
	Sons.jouer("retour")
	_cacher_fenetre_bot()


## 🤖 Le dessin : le robot fait signe et propose un match, mon combattant l'attend en face
func _dessiner_fenetre_bot(c: Control) -> void:
	var w := c.size.x
	var sol := c.size.y - 8.0
	var temps := Time.get_ticks_msec() / 1000.0
	var police := ThemeDB.fallback_font
	c.draw_line(Vector2(w * 0.5 - 190.0, sol + 5.0), Vector2(w * 0.5 + 190.0, sol + 5.0), Color(BLEU, 0.35), 2.0)
	var pied := Vector2(w * 0.5 - 118.0, sol - absf(sin(temps * 3.0)) * 4.0)
	# 👋 Le bras levé qui salue, derrière le corps ; l'autre le long du corps
	var gris := Color(0.6, 0.62, 0.7)
	var epaule := pied + Vector2(-30.0, -40.0)
	var main := epaule + Vector2(-20.0, -26.0).rotated(sin(temps * 7.0) * 0.35)
	c.draw_line(epaule, main, gris.darkened(0.4), 7.0)
	c.draw_circle(main, 7.0, gris)
	c.draw_line(pied + Vector2(30.0, -40.0), pied + Vector2(42.0, -18.0), gris.darkened(0.4), 7.0)
	c.draw_circle(pied + Vector2(42.0, -18.0), 7.0, gris)
	_robot(c, pied)
	_bulle(c, Vector2(w * 0.5 - 8.0, 30.0), "On joue ?", police)
	_bonhomme(c, Vector2(w * 0.5 + 128.0, sol), BLEU)


# ⏳ --- Attente et connexion (même Wi-Fi, Radmin) --------------------------------------------

func _construire_attente() -> void:
	var p: VBoxContainer = pages["attente"]
	etiquette_attente = Label.new()
	etiquette_attente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette_attente.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette_attente.custom_minimum_size = Vector2(620.0, 0.0)
	etiquette_attente.add_theme_font_size_override("font_size", 22)
	p.add_child(etiquette_attente)
	p.add_child(_etiquette_petite(Partie.aide("Échap : annuler", "Bouton ← : annuler")))


func _construire_connexion() -> void:
	var p: VBoxContainer = pages["connexion"]
	etiquette_connexion = Label.new()
	etiquette_connexion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette_connexion.add_theme_font_size_override("font_size", 22)
	p.add_child(etiquette_connexion)
	p.add_child(_etiquette_petite(Partie.aide("Échap : annuler", "Bouton ← : annuler")))


func _construire_autres() -> void:
	var p: VBoxContainer = pages["autres"]
	p.add_child(_etiquette_aide("Sans passer par Internet pour le rendez-vous : sur le même Wi-Fi, ou avec Radmin VPN installé chez les deux. Héberger donne un code de 7 signes à dicter, l'ami le tape dans Rejoindre."))
	_ligne_texte("autres", "Héberger (même Wi-Fi ou Radmin VPN)", _heberger_wifi, 22)
	var rejoindre := _cadre_ligne()
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 10)
	rejoindre.add_child(rangee)
	var texte_r := Label.new()
	texte_r.text = "Rejoindre :"
	texte_r.add_theme_font_size_override("font_size", 22)
	rangee.add_child(texte_r)
	champ_adresse = LineEdit.new()
	Partie.preparer_champ(champ_adresse)
	champ_adresse.placeholder_text = "code de l'hôte (ex. 7KP-2Q9X) ou son adresse"
	champ_adresse.text = Partie.adresse_en_ligne
	champ_adresse.custom_minimum_size = Vector2(330.0, 0.0)
	champ_adresse.add_theme_font_size_override("font_size", 20)
	champ_adresse.text_submitted.connect(func(_t: String) -> void: _rejoindre_wifi())
	champ_adresse.focus_entered.connect(func() -> void: _selectionner(1))
	rangee.add_child(champ_adresse)
	rangee.add_child(_plaque("Se connecter", _rejoindre_wifi))
	_enregistrer_ligne("autres", rejoindre, func() -> void: champ_adresse.grab_focus())
	p.add_child(rejoindre)
	p.add_child(_etiquette_petite(Partie.aide("Entrée : choisir        Échap : retour", "Touche une ligne pour choisir        " + Partie.AIDE_RETOUR_TACTILE)))


func _heberger_wifi() -> void:
	var erreur: String = Partie.reseau.heberger()
	if erreur != "":
		_dire(erreur, ROUGE)
		return
	page_retour = "accueil"
	Sons.jouer("valider")
	_montrer_page("attente")


func _rejoindre_wifi() -> void:
	var adresse := champ_adresse.text.strip_edges()
	var erreur: String = Partie.reseau.rejoindre(adresse)
	if erreur != "":
		_dire(erreur, ROUGE)
		return
	page_retour = "accueil"
	Partie.regler("adresse_en_ligne", adresse) # 💾 pour la prochaine fois
	champ_adresse.release_focus()
	Sons.jouer("valider")
	etiquette_connexion.text = "Connexion à %s…" % adresse
	_montrer_page("connexion")


# 🧱 --- Briques des pages ------------------------------------------------------------------

func _cadre_ligne() -> PanelContainer:
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", _style(false))
	return cadre


func _style(actif: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = FOND_ACTIF if actif else FOND
	s.border_color = Color.WHITE if actif else Color(ACCENT, 0.8)
	s.set_border_width_all(4 if actif else 2)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(10.0)
	s.shadow_color = Color(ACCENT, 0.45) if actif else Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 14 if actif else 6
	return s


## 🧱 Une ligne sélectionnable (clavier et souris) qui déclenche une action
func _ligne_texte(nom_page: String, texte: String, action: Callable, taille: int) -> PanelContainer:
	var cadre := _cadre_ligne()
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(600.0, 0.0)
	l.add_theme_font_size_override("font_size", taille)
	cadre.add_child(l)
	_enregistrer_ligne(nom_page, cadre, action)
	pages[nom_page].add_child(cadre)
	return cadre


func _enregistrer_ligne(nom_page: String, cadre: PanelContainer, action: Callable) -> void:
	var index: int = lignes[nom_page].size()
	cadre.set_meta("action", action)
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			selection = index
			_rafraichir_cadres()
			action.call()
	)
	cadre.mouse_entered.connect(func() -> void: _selectionner(index))
	lignes[nom_page].append(cadre)


## 🧱 Petite plaque cliquable (bouton)
func _plaque(texte: String, action: Callable) -> PanelContainer:
	var cadre := _cadre_ligne()
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(150.0, 0.0)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", ACCENT)
	cadre.add_child(l)
	cadre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cadre.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
	)
	cadre.mouse_entered.connect(func() -> void: cadre.add_theme_stylebox_override("panel", _style(true)))
	cadre.mouse_exited.connect(func() -> void: cadre.add_theme_stylebox_override("panel", _style(false)))
	return cadre


## 🧱 Mode d'emploi en haut d'une page, en deux ou trois lignes
func _etiquette_aide(texte: String) -> Label:
	var l := Label.new()
	l.text = texte
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.93, 0.93, 0.96))
	return l


func _etiquette_etat() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620.0, 26.0)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", ACCENT)
	return l


func _etiquette_petite(texte: String) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", GRIS)
	return l


func _lignes_de_la_page() -> Array:
	if page == "salon":
		var cadres: Array = []
		for ligne in lignes_salon:
			cadres.append(ligne["cadre"])
		return cadres
	return lignes.get(page, [])


func _selectionner(index: int) -> void:
	var n := _lignes_de_la_page().size()
	if n == 0:
		return
	var nouvelle := wrapi(index, 0, n)
	if nouvelle != selection:
		Sons.jouer("curseur")
	selection = nouvelle
	_rafraichir_cadres()


## 🧱 Haut / Bas en sautant les lignes cachées (terrain et mode chez l'invité, le bot chez l'invité)
func _selectionner_visible(sens: int) -> void:
	var cadres := _lignes_de_la_page()
	if cadres.is_empty():
		return
	for _k in cadres.size():
		selection = wrapi(selection + sens, 0, cadres.size())
		if cadres[selection].visible:
			break
	if cadres[selection].visible:
		Sons.jouer("curseur")
	_rafraichir_cadres()


func _rafraichir_cadres() -> void:
	var cadres := _lignes_de_la_page()
	for k in cadres.size():
		var cadre: Control = cadres[k]
		if cadre.has_meta("apparence"): # 🃏 cartes et petits boutons de l'accueil : leur propre allure
			cadre.get_meta("apparence").call(k == selection)
		else:
			cadre.add_theme_stylebox_override("panel", _style(k == selection))


## 🧱 Entrée sur la ligne choisie
func _valider() -> void:
	var cadres := _lignes_de_la_page()
	if selection >= cadres.size() or not cadres[selection].visible:
		return
	var cadre: Control = cadres[selection]
	if cadre.has_meta("action"):
		cadre.get_meta("action").call()


## 🧱 Le champ de texte de la page (il garde le clavier tant qu'il a le focus)
func _champ_de_la_page() -> LineEdit:
	match page:
		"prive":
			return champ_code
		"autres":
			return champ_adresse
		"pseudo":
			return champ_pseudo
	return null


# 🛋️ --- Salon ---------------------------------------------------------------------------

func _construire_salon() -> void:
	var p: VBoxContainer = pages["salon"]
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 40)
	p.add_child(rangee)
	for camp in ["moi", "ami"]:
		var bloc := VBoxContainer.new()
		bloc.alignment = BoxContainer.ALIGNMENT_CENTER
		bloc.add_theme_constant_override("separation", 4)
		var entete := Label.new()
		entete.text = "Toi" if camp == "moi" else "Ton adversaire"
		entete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entete.add_theme_font_size_override("font_size", 22)
		entete.add_theme_color_override("font_color", ACCENT)
		bloc.add_child(entete)
		var portrait := Control.new()
		portrait.custom_minimum_size = Vector2(160.0, 120.0)
		bloc.add_child(portrait)
		var nom := Label.new()
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.add_theme_font_size_override("font_size", 20)
		bloc.add_child(nom)
		var pret := Label.new()
		pret.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pret.add_theme_font_size_override("font_size", 17)
		bloc.add_child(pret)
		rangee.add_child(bloc)
		colonnes[camp] = {"portrait": portrait, "nom": nom, "pret": pret}
	# 🛋️ Les lignes réglables (le combattant pour tous : il ouvre le vrai sélecteur ; le terrain et
	# le mode pour l'hôte ; puis Prêt)
	for cle in ["perso", "terrain", "mode", "pret"]:
		var cadre := _cadre_ligne()
		var etiquette := Label.new()
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.custom_minimum_size = Vector2(520.0, 0.0)
		etiquette.add_theme_font_size_override("font_size", 20)
		cadre.add_child(etiquette)
		cadre.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				var k := _indice_ligne(cle)
				if k >= 0:
					_selectionner(k)
					if cle == "pret":
						_basculer_pret()
					else:
						_changer(1)
		)
		p.add_child(cadre)
		lignes_salon.append({"cle": cle, "cadre": cadre, "valeur": etiquette})
	p.add_child(_etiquette_petite(Partie.aide("Gauche / Droite : changer        Entrée : prêt        Échap : quitter", "Touche un combattant, une couleur ou « Je suis prêt »        Bouton ← : quitter")))


func _indice_ligne(cle: String) -> int:
	for k in lignes_salon.size():
		if lignes_salon[k]["cle"] == cle:
			return k
	return -1


## 🛋️ Rafraîchit tout le salon d'après Partie.reseau.salon
func _rafraichir_salon() -> void:
	if page != "salon":
		return
	var reseau: Node = Partie.reseau
	var salon: Dictionary = reseau.salon
	var moi: Dictionary = salon[reseau.mon_camp()]
	var ami: Dictionary = salon[reseau.autre_camp()]
	var ma_couleur := int(moi.get("couleur", 0))
	_montrer_combattant("moi", String(moi["perso"]), ma_couleur)
	_montrer_combattant("ami", String(ami["perso"]), int(ami.get("couleur", 0)))
	colonnes["moi"]["pret"].text = "Prêt !" if moi["pret"] else "Pas encore prêt"
	colonnes["moi"]["pret"].add_theme_color_override("font_color", VERT if moi["pret"] else GRIS)
	colonnes["ami"]["pret"].text = "Prêt !" if ami["pret"] else ("Choisit…" if ami["perso"] == "" else "Pas encore prêt")
	if bool(ami.get("bot", false)):
		colonnes["ami"]["pret"].text += "  (robot de test)" # 🤖
	colonnes["ami"]["pret"].add_theme_color_override("font_color", VERT if ami["pret"] else GRIS)
	for ligne in lignes_salon:
		var cle: String = ligne["cle"]
		var visible_ligne := true
		match cle:
			"perso":
				ligne["valeur"].text = Partie.aide("Ton combattant :  %s     ◀ ▶  changer", "Ton combattant :  %s     (touche pour changer)") % _nom_de(String(moi["perso"]))
			"terrain":
				visible_ligne = reseau.est_hote
				ligne["valeur"].text = "Terrain :  ◀  %s  ▶" % Partie.nom_terrain(String(salon["terrain"]))
			"mode":
				visible_ligne = reseau.est_hote
				ligne["valeur"].text = "Mode :  ◀  %s  ▶" % MODES[clampi(int(salon["mode"]), 0, 1)]
			"pret":
				ligne["valeur"].text = Partie.aide("Prêt !  (Entrée pour changer d'avis)", "Prêt !  (touche pour changer d'avis)") if moi["pret"] else Partie.aide("Je suis prêt  (Entrée)", "Je suis prêt")
		ligne["cadre"].visible = visible_ligne
	if not reseau.est_hote:
		var info := "Terrain : %s  ·  Mode : %s  (choisis par l'hôte)" % [Partie.nom_terrain(String(salon["terrain"])), MODES[clampi(int(salon["mode"]), 0, 1)]]
		if message.text == "" or message.text.begins_with("Terrain :"):
			message.text = info
			message.add_theme_color_override("font_color", GRIS)
	_rafraichir_cadres()


func _montrer_combattant(camp: String, id: String, couleur := 0) -> void:
	var portrait: Control = colonnes[camp]["portrait"]
	var nom: Label = colonnes[camp]["nom"]
	if String(portrait.get_meta("id", "")) == "%s:%d" % [id, couleur]:
		return
	portrait.set_meta("id", "%s:%d" % [id, couleur])
	for enfant in portrait.get_children():
		enfant.queue_free()
	if id == "":
		nom.text = "…"
		return
	var sprite := _sprite_de(id)
	sprite.position = Vector2(80.0, 112.0)
	sprite.scale = Vector2(0.5, 0.5) * float(sprite.get_meta("facteur_echelle", 1.0))
	sprite.material = Personnage.materiau_variante(couleur) # 🎨 dans la couleur choisie
	portrait.add_child(sprite)
	nom.text = _nom_de(id)


func _sprite_de(id: String) -> AnimatedSprite2D:
	if not modeles.has(id):
		var instance := Partie.scene_personnage(id).instantiate()
		var original: AnimatedSprite2D = instance.get_node("Sprite")
		var sprite: AnimatedSprite2D = original.duplicate()
		var hauteur_corps := 95.0
		var forme: CollisionShape2D = instance.get_node_or_null("Forme")
		if forme != null and forme.shape is RectangleShape2D:
			hauteur_corps = forme.shape.size.y
		sprite.set_meta("facteur_echelle", original.scale.x / 0.5 * minf(1.0, 95.0 / hauteur_corps))
		couleurs_base[id] = instance.get("couleur") if instance.get("couleur") != null else ACCENT
		if instance.has_method("nom_affiche"):
			var nom_scene := String(instance.nom_affiche())
			noms[id] = nom_scene if (nom_scene.contains(" ") or nom_scene.to_utf8_buffer().size() != nom_scene.length()) else Partie.nom_affiche(id)
		instance.free()
		modeles[id] = sprite
	var copie: AnimatedSprite2D = modeles[id].duplicate()
	copie.play("repos")
	return copie


func _nom_de(id: String) -> String:
	if id == "":
		return "…"
	if not noms.has(id):
		_sprite_de(id).free()
	return String(noms.get(id, Partie.nom_affiche(id)))


## 🛋️ Gauche / Droite sur la ligne choisie
func _changer(sens: int) -> void:
	if selection >= lignes_salon.size():
		return
	var reseau: Node = Partie.reseau
	var cle: String = lignes_salon[selection]["cle"]
	match cle:
		"perso":
			_ouvrir_selecteur() # 🎯 le vrai sélecteur (grille, jeton, couleurs) ; le salon se rouvre au retour
		"terrain":
			var liste: Array[String] = terrains
			if reseau.un_joueur_web():
				liste = terrains.filter(func(t: String) -> bool: return Partie.est_terrain_2d(t)) # 🌐 2D seulement
			if liste.is_empty() or not reseau.est_hote:
				return
			var i := wrapi(liste.find(String(reseau.salon["terrain"])) + sens, 0, liste.size())
			Sons.jouer("curseur")
			reseau.choisir("terrain", liste[i])
		"mode":
			if reseau.est_hote:
				Sons.jouer("curseur")
				reseau.choisir("mode", (int(reseau.salon["mode"]) + 1) % 2)
		"pret":
			_basculer_pret()


func _basculer_pret() -> void:
	var reseau: Node = Partie.reseau
	var moi: Dictionary = reseau.salon[reseau.mon_camp()]
	if moi["perso"] == "":
		return
	Sons.jouer("valider")
	reseau.choisir("pret", not moi["pret"])


# 🌐 --- Signaux du réseau ---------------------------------------------------------------

func _sur_connecte() -> void:
	Sons.jouer("valider")
	page_retour = "accueil" # 🔙 (en quittant le salon, on repart de l'accueil)
	_dire("Connecté !", VERT)
	_montrer_page("salon")
	_entrer_salon()


## 🛋️ Mon combattant de départ : le dernier joué s'il est débloqué, sinon le premier
func _entrer_salon() -> void:
	mes_persos = Partie.personnages_debloques()
	Partie.reseau.choisir("couleur", Partie.couleur_joueur1) # 🎨 ma couleur habituelle
	if not mes_persos.is_empty():
		Partie.reseau.choisir("perso", Partie.joueur1 if mes_persos.has(Partie.joueur1) else mes_persos[0])


## 🎯 Le vrai sélecteur de combattant (l'écran des combattants du menu local) ; le menu principal
## rouvre le salon au retour, avec le choix envoyé à l'ami
func _ouvrir_selecteur() -> void:
	Sons.jouer("valider")
	Partie.ouvrir_selecteur("en_ligne")


func _sur_deconnecte(raison: String) -> void:
	if not visible:
		return
	Partie.reseau.message = "" # (déjà montré ici : le menu principal n'a pas à le répéter)
	_montrer_page(page_retour)
	if raison != "":
		_dire(raison, ROUGE)


func _montrer_page(nom: String) -> void:
	page = nom
	attente_recherche = 0.0 # ⏳ (nouvelle recherche ou page quittée : on recompte depuis zéro)
	_cacher_fenetre_bot() # 🤖 (un joueur arrive, la liaison tombe… : la proposition n'a plus lieu d'être)
	for cle in pages:
		pages[cle].visible = cle == nom
	selection = 0
	titre.text = "Partie privée" if nom == "prive" else "Jouer en ligne"
	match nom:
		"attente":
			# 🔑 Un code par adresse de cette machine (Wi-Fi, et Radmin / ZeroTier s'ils sont installés)
			var adresses: Array[String] = Partie.reseau.mes_adresses()
			var lignes_codes: Array[String] = []
			for a in adresses:
				var genre := "réseau privé (Radmin, ZeroTier…)" if (a.begins_with("26.") or a.begins_with("25.") or a.begins_with("10.")) else "Wi-Fi / câble de la maison"
				lignes_codes.append("%s  (%s : %s)" % [Partie.reseau.code_depuis_adresse(a), genre, a])
			etiquette_attente.text = "En attente d'un ami…\n\nTon code à lui dicter :\n%s\n\nIl le tape dans « Rejoindre » (Autres façons). À distance, c'est le code du réseau privé qu'il faut." % ["\n".join(lignes_codes) if not lignes_codes.is_empty() else "adresse introuvable"]
		"salon":
			message.text = ""
			_rafraichir_salon()
		"code":
			var code: String = Partie.reseau.code_salon
			etiquette_code.text = " ".join(code.split("")) if code != "" else "· · · · ·"
		"recherche":
			_rafraichir_recherche()
		"aide":
			_rafraichir_aide()
		"pseudo":
			champ_pseudo.text = Partie.pseudo
			champ_pseudo.grab_focus.call_deferred()
	if nom != "accueil" and nom != "prive" and nom != "salon":
		message.text = ""
	_rafraichir_cadres()


## 🌐 Message sous le titre, qui s'efface tout seul
func _dire(texte: String, couleur: Color) -> void:
	message.text = texte
	message.add_theme_color_override("font_color", couleur)
	if animation_message != null:
		animation_message.kill()
	animation_message = message.create_tween()
	animation_message.tween_interval(4.0 if texte.length() < 60 else 9.0)
	animation_message.tween_callback(func() -> void:
		if message.text == texte:
			message.text = ""
	)


func _fermer() -> void:
	Sons.jouer("retour")
	if Partie.reseau.actif:
		Partie.reseau.quitter("")
	visible = false
	ferme.emit()


## ⌨️ Échap selon la page : fermer, revenir, ou couper la liaison et revenir à l'accueil
func _echap() -> void:
	if fenetre_bot.visible:
		_refuser_bot() # 🤖 d'abord la fenêtre : la recherche continue
		return
	match page:
		"accueil":
			_fermer()
		"autres", "prive":
			Sons.jouer("retour")
			_montrer_page("accueil")
		"aide":
			_fermer_aide()
		"pseudo":
			_fermer() # (sans pseudo réservé, on le redemandera)
		_:
			# ⏳ / 🏷️ / 🛋️ Annuler l'attente, la recherche ou quitter le salon : on coupe et on revient
			Partie.reseau.quitter("")
			Sons.jouer("retour")
			_montrer_page(page_retour)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var champ := _champ_de_la_page()
	if fenetre_bot.visible:
		# 🤖 La fenêtre du bot garde les touches : deux boutons côte à côte
		if Partie.action_pressee(event, "ui_cancel"):
			_refuser_bot()
		elif Partie.action_pressee(event, "ui_left") or Partie.action_pressee(event, "ui_up"):
			_choisir_bouton_bot(0)
		elif Partie.action_pressee(event, "ui_right") or Partie.action_pressee(event, "ui_down"):
			_choisir_bouton_bot(1)
		elif Partie.action_pressee(event, "ui_accept"):
			_valider_bouton_bot()
		else:
			return
	elif Partie.action_pressee(event, "ui_cancel"):
		if champ != null and champ.has_focus():
			champ.release_focus()
		else:
			_echap()
	elif champ != null and champ.has_focus():
		return # ⌨️ le champ garde le clavier (Entrée passe par son text_submitted)
	elif page == "salon":
		if Partie.action_pressee(event, "ui_down"):
			_selectionner_visible(1)
		elif Partie.action_pressee(event, "ui_up"):
			_selectionner_visible(-1)
		elif Partie.action_pressee(event, "ui_left"):
			_changer(-1)
		elif Partie.action_pressee(event, "ui_right"):
			_changer(1)
		elif Partie.action_pressee(event, "ui_accept"):
			_basculer_pret()
		else:
			return
	elif page == "aide":
		if Partie.action_pressee(event, "ui_left"):
			_aide_vers(-1)
		elif Partie.action_pressee(event, "ui_right"):
			_aide_vers(1)
		elif Partie.action_pressee(event, "ui_accept"):
			_aide_suivant()
		else:
			return
	elif page == "accueil":
		if Partie.action_pressee(event, "ui_down"):
			_deplacer_accueil(0, 1)
		elif Partie.action_pressee(event, "ui_up"):
			_deplacer_accueil(0, -1)
		elif Partie.action_pressee(event, "ui_left"):
			_deplacer_accueil(-1, 0)
		elif Partie.action_pressee(event, "ui_right"):
			_deplacer_accueil(1, 0)
		elif Partie.action_pressee(event, "ui_accept"):
			_valider()
		else:
			return
	else:
		if Partie.action_pressee(event, "ui_down"):
			_selectionner_visible(1)
		elif Partie.action_pressee(event, "ui_up"):
			_selectionner_visible(-1)
		elif Partie.action_pressee(event, "ui_accept"):
			_valider()
		else:
			return
	Partie.evenement_traite() # (le combat d'attente vient peut-être de changer de scène)
