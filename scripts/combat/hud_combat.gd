extends CanvasLayer
## 📊 Affichage du combat : pourcentage de dégâts et vies de chaque combattant en bas.
## À la fin du match : le jeu se fige, un grand « FIN ! » claque à l'écran, puis un écran
## de résultats met le vainqueur en avant (bandeau à sa couleur, son sprite, son nom),
## avant de proposer de rejouer ou de revenir au menu.

signal rejouer
signal retour_menu
## 🏁 Émis quand « Partez ! » s'affiche : les combattants peuvent bouger
signal depart
signal bot_a_remplacer(bot: Personnage) ## ❤️ Survie : un bot est tombé (combat.gd en fait arriver un autre)

const ACCENT := Color("f2c14e")

var persos: Array = []
var cartes: Array = [] ## {perso, pourcent (Label), icones (Array de Panel)}
var barre: HBoxContainer
var fini := false
var pret := false
var facteur := 1.0 ## taille des pancartes (1 à deux combattants, plus petit ensuite)
## ⏱️ Mode temps : chrono en haut, score (KO donnés moins reçus) sur les pancartes
var chrono: Label = null
var temps_restant := 0.0
var chrono_actif := false
var prolongation := false ## ⚡ mort subite en cours (mode temps, égalité à la fin du chrono)
var gain_pieces := 0 ## 🪙 pièces gagnées par le joueur 1 à ce match (boutique)
var defis_reussis: Array[String] = [] ## 🗓️ défis du jour réussis à ce match (textes)
var defis_perso_reussis: Array[Dictionary] = [] ## 🎖️ défis du combattant réussis à ce match (voir Partie.verifier_defis_perso)
var gain_xp := 0 ## 🏆 points de ligue gagnés à ce match
var nouveau_palier := 0 ## 🏆 division ou ligue atteinte à ce match (0 sinon)
var pieces_ligue := 0 ## 🪙 pièces données par une nouvelle ligue
var nouveau_rang := {} ## 🏅 rang gagné avec ce combattant à ce match ({} sinon)
var pieces_parrainage := 0 ## 🤝 pièces du premier match en ligne avec un ami invité (ou son parrain)
var texte_rang := "" ## 🏅 progression de rang du joueur 1 après ce match ("" si non compté)
var defi_semaine := {} ## 📅 {reussi, texte, niveau} si le défi de la semaine vient d'être réussi
var arcade_bilan := {} ## 🕹️ voir Partie.arcade_resultat ({} hors Arcade)
var survie_bilan := {} ## ❤️ voir Partie.survie_resultat ({} hors Survie)
var survie_rappel: Label = null ## ❤️ « Survie · 1:05 · 4 bots éliminés », en haut
const SCRIPT_BOUTIQUE := preload("res://scripts/menus/boutique.gd") # 🪙 pour la pièce dessinée
const ECUSSON := preload("res://scripts/menus/ecusson_ligue.gd")
## 🤝 Couleur des équipes en 2 contre 2 (voir aussi effets_personnage.gd)
const COULEURS_EQUIPES := {1: Color("e0362e"), 2: Color("3f8cff")}


func _ready() -> void:
	# 📊 Le HUD continue de tourner quand le jeu est figé à la fin du match
	process_mode = Node.PROCESS_MODE_ALWAYS
	barre = HBoxContainer.new()
	barre.name = "Pancartes"
	barre.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barre.position.y -= 22.0
	barre.add_theme_constant_override("separation", 60)
	add_child(barre)


func lier(liste: Array) -> void:
	persos = liste
	# 📊 À trois ou quatre combattants, les pancartes rétrécissent pour tenir côte à côte
	facteur = {2: 1.0, 3: 0.82}.get(persos.size(), 0.68)
	barre.add_theme_constant_override("separation", int({2: 60, 3: 24}.get(persos.size(), 14)))
	for p in persos:
		barre.add_child(_pancarte(p))
		p.elimine.connect(_sur_elimination)
	if Partie.en_mode_temps():
		temps_restant = float(Partie.duree_secondes())
		chrono = Label.new()
		chrono.name = "Chrono"
		chrono.add_theme_font_size_override("font_size", 40)
		chrono.add_theme_color_override("font_color", Color.WHITE)
		_ombrer(chrono, 2)
		chrono.set_anchors_preset(Control.PRESET_CENTER_TOP)
		chrono.grow_horizontal = Control.GROW_DIRECTION_BOTH
		chrono.position.y = 14.0
		chrono.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(chrono)
		_afficher_chrono()
	elif Partie.en_entrainement() or Partie.arcade_actif or Partie.survie_actif:
		# 🎯 Le rappel du mode, en haut (🕹️ Arcade : l'étape en cours ; ❤️ Survie : le chrono et les bots éliminés)
		var rappel := Label.new()
		rappel.name = "Entrainement"
		rappel.text = ("Arcade  ·  " + Partie.arcade_nom_etape()) if Partie.arcade_actif else "Entraînement"
		if Partie.survie_actif:
			survie_rappel = rappel
			rappel.add_theme_font_size_override("font_size", 32)
			_survie_afficher_rappel()
		rappel.add_theme_font_size_override("font_size", 28)
		rappel.add_theme_color_override("font_color", ACCENT)
		_ombrer(rappel, 2)
		rappel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		rappel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		rappel.position.y = 14.0
		rappel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(rappel)


## 📊 Pancarte d'un combattant : portrait, nom, vies en petits carrés, pourcentage en gros.
func _pancarte(p: Personnage) -> PanelContainer:
	var carte := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.1, 0.78)
	# 🤝 En équipes, le cadre prend la couleur de l'équipe plutôt que celle du personnage
	style.border_color = COULEURS_EQUIPES.get(p.equipe, p.couleur) if p.equipe != 0 else p.couleur
	style.set_border_width_all(4 if p.equipe != 0 else 3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(10.0 * facteur)
	carte.add_theme_stylebox_override("panel", style)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", int(14.0 * facteur))
	carte.add_child(ligne)

	# 📊 Portrait : le sprite au repos, posé sur le bas de sa case
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(76.0, 76.0) * facteur
	ligne.add_child(portrait)
	var sprite := Personnage.copie_sprite(p)
	# 📊 Un personnage plus grand que les cubes (Obstinate) est ramené à la taille de la case
	var hauteur_corps := 95.0
	if p.forme != null and p.forme.shape is RectangleShape2D:
		hauteur_corps = p.forme.shape.size.y
	sprite.scale = p.sprite.scale * 0.95 * facteur * minf(1.0, 95.0 / hauteur_corps)
	sprite.position = Vector2(38.0, 74.0) * facteur
	sprite.play("repos")
	portrait.add_child(sprite)

	# 📊 Nom, mention du bot (avec son niveau), et vies
	var colonne := VBoxContainer.new()
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_theme_constant_override("separation", 3)
	ligne.add_child(colonne)
	var nom := Label.new()
	nom.text = p.nom_affiche()
	nom.add_theme_font_size_override("font_size", int(21.0 * facteur))
	_ombrer(nom, 1)
	colonne.add_child(nom)
	# 📊 Mention sous le nom : mannequin, bot et son niveau, joueur 2 à la manette, équipe
	var texte := ""
	if p.mannequin:
		texte = "Mannequin"
	elif p.ia and Partie.reseau.pseudo_bot != "" and persos.find(p) == 1:
		texte = Partie.reseau.pseudo_bot # 🤖 le bot qui remplace le joueur attendu porte un pseudo
		p.poser_pseudo(texte)
	elif p.ia:
		texte = "Bot %d · %s" % [p.numero_bot, Partie.nom_du_niveau(p.niveau_ia)] if p.numero_bot > 0 else "bot " + Partie.nom_du_niveau(p.niveau_ia).to_lower()
	elif Partie.en_ligne and persos.find(p) in [0, 1]:
		texte = Partie.reseau.pseudo_de(persos.find(p)) # 🏷️ en ligne : le pseudo du joueur (avant « Joueur 2 »)
	elif p.joueur == 2:
		texte = "Joueur 2 · manette"
	if p.equipe != 0 and not Partie.survie_actif: # ❤️ (en Survie, les bots sont ensemble sans le dire)
		texte += (" · " if texte != "" else "") + "Équipe %d" % p.equipe
	if texte != "":
		var bot := Label.new()
		bot.text = texte
		bot.add_theme_font_size_override("font_size", int(13.0 * facteur))
		bot.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		colonne.add_child(bot)
	var vies := HBoxContainer.new()
	vies.add_theme_constant_override("separation", 5)
	colonne.add_child(vies)
	var icones := []
	var score: Label = null
	if Partie.en_mode_temps():
		# ⏱️ Pas de vies : le score, KO donnés moins KO reçus
		score = Label.new()
		score.text = "0 KO"
		score.add_theme_font_size_override("font_size", int(18.0 * facteur))
		score.add_theme_color_override("font_color", ACCENT)
		vies.add_child(score)
	elif not Partie.en_entrainement(): # 🎯 (à l'entraînement : ni vies ni score)
		for i in p.vies:
			var icone := Panel.new()
			icone.custom_minimum_size = Vector2(17.0, 17.0) * facteur
			vies.add_child(icone)
			icones.append(icone)
	# 💥 Jauge d'ultime : un fond sombre et un remplissage doré
	var largeur_jauge := 104.0 * facteur
	var cadre_jauge := Control.new()
	cadre_jauge.custom_minimum_size = Vector2(largeur_jauge, 7.0 * facteur)
	colonne.add_child(cadre_jauge)
	var fond_jauge := Panel.new()
	fond_jauge.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style_fond := StyleBoxFlat.new()
	style_fond.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	style_fond.set_corner_radius_all(3)
	fond_jauge.add_theme_stylebox_override("panel", style_fond)
	cadre_jauge.add_child(fond_jauge)
	var plein_jauge := Panel.new()
	var style_plein := StyleBoxFlat.new()
	style_plein.bg_color = ACCENT
	style_plein.set_corner_radius_all(3)
	plein_jauge.add_theme_stylebox_override("panel", style_plein)
	plein_jauge.size = Vector2(0.0, 7.0 * facteur)
	cadre_jauge.add_child(plein_jauge)

	# 📊 Pourcentage
	var pourcent := Label.new()
	pourcent.text = "0 %"
	pourcent.custom_minimum_size = Vector2(118.0 * facteur, 0.0)
	pourcent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pourcent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pourcent.add_theme_font_size_override("font_size", int(46.0 * facteur))
	_ombrer(pourcent, 2)
	ligne.add_child(pourcent)

	cartes.append({"perso": p, "pourcent": pourcent, "icones": icones, "carte": carte, "jauge": plein_jauge, "jauge_largeur": largeur_jauge, "score": score})
	return carte


## 🏁 « Prêt ? » puis « Partez ! » en grand au milieu de l'écran, avant que ça bouge
func compte_a_rebours() -> void:
	Sons.jouer("pret")
	var etiquette := Label.new()
	etiquette.text = "Prêt ?"
	etiquette.add_theme_font_size_override("font_size", 96)
	etiquette.add_theme_color_override("font_color", ACCENT)
	etiquette.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.12))
	etiquette.add_theme_constant_override("outline_size", 16)
	etiquette.set_anchors_preset(Control.PRESET_CENTER)
	etiquette.grow_horizontal = Control.GROW_DIRECTION_BOTH
	etiquette.grow_vertical = Control.GROW_DIRECTION_BOTH
	etiquette.position.y -= 60.0
	add_child(etiquette)
	etiquette.pivot_offset = etiquette.size * 0.5
	etiquette.scale = Vector2(0.4, 0.4)
	var apparition := create_tween()
	apparition.tween_property(etiquette, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.1, false).timeout # ⏸️ (attend la fin d'une pause)
	if not is_inside_tree():
		return # (on a quitté pendant le compte à rebours)
	etiquette.text = "Partez !"
	etiquette.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45))
	etiquette.pivot_offset = etiquette.size * 0.5
	etiquette.scale = Vector2(1.5, 1.5)
	var depart_tween := create_tween()
	depart_tween.tween_property(etiquette, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sons.jouer("partez")
	chrono_actif = true # ⏱️ le chrono du mode temps démarre ici
	depart.emit()
	await get_tree().create_timer(0.6, false).timeout
	if not is_inside_tree():
		return
	var fin := create_tween()
	fin.tween_property(etiquette, "modulate:a", 0.0, 0.3)
	fin.tween_callback(etiquette.queue_free)


## 💥 Éclair coloré sur tout l'écran (ultime), qui s'efface aussitôt
func eclair(couleur: Color) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("eclair", [couleur])
	var voile := ColorRect.new()
	voile.color = couleur
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	var tween := create_tween()
	tween.tween_property(voile, "color:a", 0.0, 0.35)
	tween.tween_callback(voile.queue_free)


func _process(delta: float) -> void:
	if fini or get_tree().paused:
		return # ⏸️ (le chrono du mode temps ne tourne pas pendant la pause)
	if chrono_actif and chrono != null:
		temps_restant = maxf(0.0, temps_restant - delta)
		_afficher_chrono()
		if temps_restant <= 0.0 and not Partie.reseau.invite_en_match(): # 🌐 (en ligne, l'hôte décide)
			_fin_du_temps()
			return
	if survie_rappel != null:
		_survie_afficher_rappel()
	_rafraichir_cartes()


## 📊 Dégâts, vies, score et jauge de chaque pancarte
func _rafraichir_cartes() -> void:
	for carte in cartes:
		var p: Personnage = carte["perso"]
		var pourcent: Label = carte["pourcent"]
		if carte["score"] != null:
			carte["score"].text = "%d KO" % _score(p)
		# 📊 La pancarte d'un combattant éliminé s'assombrit
		carte["carte"].modulate.a = 0.45 if p.est_elimine else 1.0
		pourcent.text = "%d %%" % int(p.degats)
		# 💥 Jauge d'ultime, qui clignote quand elle est pleine
		var jauge: Panel = carte["jauge"]
		var ratio: float = clampf(p.ultime / p.ULTIME_MAX, 0.0, 1.0)
		jauge.size.x = carte["jauge_largeur"] * ratio
		jauge.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012) if p.ultime_pret else 1.0
		var rouge := clampf(p.degats / 150.0, 0.0, 1.0)
		pourcent.add_theme_color_override("font_color", Color(1.0, 1.0 - rouge * 0.85, 1.0 - rouge * 0.9))
		var icones: Array = carte["icones"]
		for i in icones.size():
			var s := StyleBoxFlat.new()
			s.bg_color = p.couleur if i < p.vies else Color(1.0, 1.0, 1.0, 0.12)
			s.set_corner_radius_all(4)
			icones[i].add_theme_stylebox_override("panel", s)


func _unhandled_input(event: InputEvent) -> void:
	if not pret:
		return
	if event.is_action_pressed("ui_accept"):
		rejouer.emit()
	elif event.is_action_pressed("ui_cancel"):
		retour_menu.emit()


# 📊 --- Fin du match -----------------------------------------------------------------

func _sur_elimination(perdant: Personnage) -> void:
	if fini or Partie.en_entrainement():
		return
	if Partie.survie_actif:
		_survie_elimination(perdant) # ❤️ un bot de moins (un autre arrive), ou ta chute : la fin
		return
	var gagnants := persos.filter(func(p: Personnage) -> bool: return p != perdant and not p.est_elimine)
	if Partie.en_equipes():
		# 🤝 Le match continue tant que les deux équipes ont encore quelqu'un
		var equipes_vivantes := {}
		for p in gagnants:
			equipes_vivantes[p.equipe] = true
		if equipes_vivantes.size() > 1:
			return
	elif gagnants.size() > 1:
		return # 📊 Il reste encore plusieurs combattants : le match continue
	var vainqueur: Personnage = null
	if not gagnants.is_empty():
		vainqueur = gagnants[0]
	_terminer(vainqueur, perdant)


## ⏱️ Score d'un combattant en mode temps : ses KO donnés moins ses KO reçus
func _score(p: Personnage) -> int:
	return p.ko_donnes - p.ko_recus


func _afficher_chrono() -> void:
	var secondes := int(ceil(temps_restant))
	@warning_ignore("integer_division")
	chrono.text = "%d:%02d" % [secondes / 60, secondes % 60]
	chrono.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if secondes <= 10 else Color.WHITE)


## ⏱️ Score qui départage à la fin du temps : KO donnés moins reçus d'abord, dégâts infligés
## ensuite (celui de toute l'équipe en 2 contre 2)
func _score_total(p: Personnage) -> float:
	if Partie.en_equipes():
		var total := 0.0
		for q in persos:
			if q.equipe == p.equipe:
				total += float(_score(q)) * 1000.0 + q.degats_infliges
		return total
	return float(_score(p)) * 1000.0 + p.degats_infliges


## ⏱️ Fin du temps : le meilleur score gagne (par équipe en 2 contre 2). À égalité parfaite :
## mort subite si elle est activée dans les paramètres, sinon match nul
func _fin_du_temps() -> void:
	chrono_actif = false
	var gagnant: Personnage = null
	var meilleur := -999999.0
	var egalite := false
	for p in persos:
		var score := _score_total(p)
		if score > meilleur:
			meilleur = score
			gagnant = p
			egalite = false
		elif is_equal_approx(score, meilleur) and (not Partie.en_equipes() or p.equipe != gagnant.equipe):
			egalite = true
	if egalite and Partie.mort_subite and not prolongation:
		_mort_subite(meilleur)
		return
	if egalite:
		gagnant = null # match nul
	_terminer(gagnant, null)


## ⚡ Mort subite (règle maison) : seuls les ex æquo restent, avec une vie chacun et sans
## chrono ; le premier KO décide du vainqueur
func _mort_subite(meilleur: float) -> void:
	prolongation = true
	for p in persos:
		if is_equal_approx(_score_total(p), meilleur):
			p.vies = 1
		else:
			p.est_elimine = true
			p.visible = false
			p.collision_layer = 0 # 👻 plus de corps fantôme qui arrête les projectiles
	if chrono != null:
		chrono.text = "Mort subite"
		chrono.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_annoncer("Mort subite !", Color(1.0, 0.45, 0.4))
	Sons.jouer("pret")


## 📢 Annonce en grand au milieu de l'écran, qui s'efface toute seule
func _annoncer(texte: String, couleur: Color) -> void:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", 90)
	etiquette.add_theme_color_override("font_color", couleur)
	etiquette.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.12))
	etiquette.add_theme_constant_override("outline_size", 16)
	etiquette.set_anchors_preset(Control.PRESET_CENTER)
	etiquette.grow_horizontal = Control.GROW_DIRECTION_BOTH
	etiquette.grow_vertical = Control.GROW_DIRECTION_BOTH
	etiquette.position.y -= 60.0
	add_child(etiquette)
	etiquette.pivot_offset = etiquette.size * 0.5
	etiquette.scale = Vector2(1.6, 1.6)
	var tween := create_tween()
	tween.tween_property(etiquette, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(etiquette, "modulate:a", 0.0, 0.4).set_delay(1.1)
	tween.tween_callback(etiquette.queue_free)


func _terminer(gagnant: Personnage, perdant: Personnage) -> void:
	fini = true
	_rafraichir_cartes() # 📊 la dernière vie perdue s'éteint avant le « FIN ! »
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("fin", [persos.find(gagnant), persos.find(perdant)]) # 🌐 l'invité termine aussi
	# 📊 Les stats comptent une victoire quand c'est ton combattant (ou son équipe) qui gagne
	var premier: Personnage = persos[Partie.indice_local()]
	var victoire: bool = gagnant != null and (gagnant == premier or (Partie.en_equipes() and gagnant.equipe == premier.equipe))
	var compte: bool = not Partie.reseau.en_attente_bot # 🤖 le combat d'attente ne compte pas (ni stats, ni pièces)
	if compte:
		Partie.enregistrer_resultat(victoire)
	if compte and not premier.ia:
		var rang_avant := String(Partie.rang_de(premier.id_personnage)["nom"])
		Partie.enregistrer_stats_perso(premier.id_personnage, victoire, premier.ko_donnes, premier.ko_recus, premier.degats_infliges)
		var rang_apres: Dictionary = Partie.rang_de(premier.id_personnage)
		if String(rang_apres["nom"]) != rang_avant:
			nouveau_rang = rang_apres # 🏅 un rang de plus avec ce combattant
		texte_rang = "%s : %s" % [premier.nom_affiche(), Partie.rang_texte(premier.id_personnage)]
		# 🪙 Pièces pour la boutique : seulement un vrai match (pas le tutoriel, et jamais à l'entraînement)
		var scene_actuelle := get_tree().current_scene
		var tutoriel: bool = scene_actuelle != null and scene_actuelle.scene_file_path.ends_with("tutoriel.tscn")
		if not tutoriel and not Partie.en_entrainement():
			var palier_avant: int = Partie.palier()
			if Partie.arcade_actif:
				# 🕹️ Arcade : les pièces et les points de l'étape (voir Partie.arcade_resultat)
				arcade_bilan = Partie.arcade_resultat(victoire)
				gain_pieces = int(arcade_bilan["pieces"])
				gain_xp = int(arcade_bilan["xp"])
				nouveau_palier = int(arcade_bilan["niveau"])
			else:
				gain_pieces = Partie.calculer_gain(victoire)
				Partie.gagner_pieces(gain_pieces)
				gain_xp = Partie.calculer_xp(victoire)
				nouveau_palier = Partie.gagner_xp(gain_xp) # 🏅 (0 si on reste dans la même division)
			# 🗓️ Les défis du jour (5 pièces chacun), vérifiés sur ce match
			defis_reussis = Partie.verifier_defis(premier.id_personnage, victoire, premier.ko_donnes, premier.ko_recus, premier.degats_infliges)
			gain_pieces += defis_reussis.size() * Partie.PIECES_DEFI
			# 🎖️ Les défis de ce combattant (bronze, argent, or), vérifiés sur ce match
			defis_perso_reussis = Partie.verifier_defis_perso(premier.id_personnage, victoire, premier.ko_donnes, premier.ko_recus, premier.degats_infliges)
			for d in defis_perso_reussis:
				gain_pieces += int(d["pieces"])
			# 📅 Le défi de la semaine (80 pièces, 300 points et une étoile quand il est réussi)
			defi_semaine = Partie.verifier_defi_semaine(premier.id_personnage, victoire, premier.ko_donnes, premier.ko_recus, bool(arcade_bilan.get("fini", false)))
			if bool(defi_semaine.get("reussi", false)):
				gain_pieces += Partie.PIECES_DEFI_SEMAINE
				gain_xp += Partie.XP_DEFI_SEMAINE
				if int(defi_semaine["niveau"]) > 0:
					nouveau_palier = int(defi_semaine["niveau"])
			# 🪙 Une nouvelle ligue rapporte des pièces (déjà données par Partie.gagner_xp)
			pieces_ligue = Partie.Ligues.pieces_promotion(palier_avant, Partie.palier())
			gain_pieces += pieces_ligue
			# 🤝 Premier match en ligne avec l'ami qu'on a invité (ou qui nous a invités)
			if Partie.en_ligne:
				var autre := 1 - Partie.indice_local()
				pieces_parrainage = Partie.recompense_parrainage(Partie.reseau.pseudo_de(autre), Partie.reseau.parrain_de(autre))
				gain_pieces += pieces_parrainage
	get_tree().paused = true
	# 🏆 La caméra s'avance sur le gagnant (sauf match nul, ou secousses coupées dans les paramètres)
	var camera := get_viewport().get_camera_2d()
	var zoom_gagnant: bool = gagnant != null and Partie.effets_coups and camera != null and camera.has_method("montrer_vainqueur")
	if zoom_gagnant:
		camera.montrer_vainqueur(gagnant)
	_splash_fin(zoom_gagnant)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return # (la scène a changé pendant l'attente : déconnexion, par exemple)
	barre.visible = false
	_ecran_resultats(gagnant, perdant)
	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree():
		return
	pret = true


## 📊 « FIN ! » qui surgit en grand avec un éclair blanc, comme le « GAME » de Smash.
## 🏆 « plus_haut » : le texte laisse la place au gagnant, cadré juste en dessous
func _splash_fin(plus_haut := false) -> void:
	Sons.jouer("fin")
	var voile_blanc := ColorRect.new()
	voile_blanc.color = Color(1.0, 1.0, 1.0, 0.85)
	voile_blanc.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile_blanc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile_blanc)

	var texte := Label.new()
	texte.text = "FIN !"
	texte.add_theme_font_size_override("font_size", 150)
	texte.add_theme_color_override("font_color", Color.WHITE)
	texte.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15))
	texte.add_theme_constant_override("outline_size", 18)
	texte.set_anchors_preset(Control.PRESET_CENTER)
	texte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texte.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(texte)
	# 📊 Pivot au centre pour que l'échelle parte du milieu
	await get_tree().process_frame
	if plus_haut:
		texte.position.y -= get_viewport().get_visible_rect().size.y * 0.29
	texte.pivot_offset = texte.size * 0.5
	texte.scale = Vector2(5.0, 5.0)
	texte.rotation = -0.15

	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(texte, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(texte, "rotation", -0.06, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(voile_blanc, "color:a", 0.0, 0.5)
	tween.chain().tween_property(texte, "modulate:a", 0.0, 0.3).set_delay(0.9)
	tween.chain().tween_callback(texte.queue_free)
	tween.chain().tween_callback(voile_blanc.queue_free)


## 📊 Écran de résultats : voile sombre, bandeau oblique à la couleur du vainqueur,
## son sprite au repos, son nom en grand, puis l'invite pour continuer.
func _ecran_resultats(gagnant: Personnage, perdant: Personnage) -> void:
	var ecran := get_viewport().get_visible_rect().size
	# 🔊 Fanfare si le joueur (ou son équipe) gagne, sinon petite descente
	var premier: Personnage = persos[Partie.indice_local()]
	var joueur_gagne: bool = gagnant != null and (gagnant == premier or (Partie.en_equipes() and gagnant.equipe == premier.equipe))
	if not survie_bilan.is_empty():
		joueur_gagne = bool(survie_bilan["meilleur"]) # ❤️ Survie : la fanfare pour un nouveau record
	Sons.jouer("victoire" if joueur_gagne else "defaite")

	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.02, 0.08, 0.0)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)

	var couleur: Color = gagnant.couleur if gagnant != null else ACCENT
	if gagnant != null and gagnant.equipe != 0:
		couleur = COULEURS_EQUIPES.get(gagnant.equipe, couleur)
	# 📊 Lignes en plus sous le nom (pièces, défis, points, ligue, rang, semaine, Arcade) : le
	# bandeau s'épaissit pour qu'elles restent dessus au lieu de déborder sur le décor
	var lignes_en_plus := int(gain_pieces > 0) + defis_reussis.size() + defis_perso_reussis.size() + int(gain_xp > 0) + int(nouveau_palier > 0) + int(not nouveau_rang.is_empty()) + int(texte_rang != "") + int(bool(defi_semaine.get("reussi", false))) + int(pieces_parrainage > 0)
	if not arcade_bilan.is_empty():
		lignes_en_plus += 1 if (bool(arcade_bilan["fini"]) or bool(arcade_bilan["perdu"])) else 2
	if not survie_bilan.is_empty():
		lignes_en_plus += 1
	var hauteur_bandeau := 240.0 + float(lignes_en_plus) * 32.0 # 📐 marge : le bandeau penche, ses bords droits remontent
	hauteur_bandeau += float(maxi(persos.size() - 2, 0)) * 70.0 # 📐 (le bandeau grandit des deux côtés et penche : il en faut large) une ligne de tableau de plus par combattant au-delà de deux (Survie, matchs à 3 ou 4)
	var bandeau := ColorRect.new()
	bandeau.color = Color(couleur, 0.9)
	bandeau.size = Vector2(ecran.x * 1.6, hauteur_bandeau)
	bandeau.pivot_offset = bandeau.size * 0.5
	bandeau.rotation = -0.07
	bandeau.position = Vector2(-ecran.x * 1.6, ecran.y * 0.5 - hauteur_bandeau * 0.5)
	bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bandeau)
	var liseret := ColorRect.new()
	liseret.color = Color(1.0, 1.0, 1.0, 0.85)
	liseret.size = Vector2(bandeau.size.x, 8.0)
	liseret.position = Vector2(0.0, bandeau.size.y - 8.0)
	liseret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bandeau.add_child(liseret)

	# 📊 Le vainqueur, au repos, en grand, à gauche
	var vainqueur := Node2D.new()
	vainqueur.position = Vector2(ecran.x * 0.3, ecran.y * 0.5 + 150.0)
	vainqueur.scale = Vector2.ZERO
	add_child(vainqueur)
	if gagnant != null:
		var sprite := Personnage.copie_sprite(gagnant)
		# 📊 Un corps plus grand que les cubes (Obstinate) est ramené à la même hauteur
		var hauteur_corps := 95.0
		if gagnant.forme != null and gagnant.forme.shape is RectangleShape2D:
			hauteur_corps = gagnant.forme.shape.size.y
		sprite.scale = gagnant.sprite.scale * 2.2 * minf(1.0, 95.0 / hauteur_corps)
		# 🏆 La pose de victoire si le personnage l'a dessinée, sinon le repos
		# 🏆 La pose de victoire seulement si elle a assez de dessins (les planches n'en ont que 2 ou 3 :
		# ça saccade, alors on garde le repos)
		var victoire_ok: bool = sprite.sprite_frames.has_animation("victoire") and sprite.sprite_frames.get_frame_count("victoire") >= 6
		sprite.play("victoire" if victoire_ok else "repos")
		vainqueur.add_child(sprite)
		var ombre := Polygon2D.new()
		ombre.color = Color(0.0, 0.0, 0.0, 0.35)
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(Vector2(cos(a) * 95.0, sin(a) * 22.0))
		ombre.polygon = pts
		ombre.position = Vector2(0.0, 6.0)
		ombre.z_index = -1
		vainqueur.add_child(ombre)

	# 📊 Textes à droite
	var colonne := VBoxContainer.new()
	colonne.position = Vector2(ecran.x * 0.45, ecran.y * 0.5 - hauteur_bandeau * 0.5 - 12.0)
	colonne.add_theme_constant_override("separation", 0)
	colonne.modulate.a = 0.0
	add_child(colonne)
	var titre := Label.new()
	titre.text = "VAINQUEUR" if gagnant != null else "MATCH NUL"
	titre.add_theme_font_size_override("font_size", 30)
	titre.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	_ombrer(titre, 2)
	colonne.add_child(titre)
	var nom := Label.new()
	nom.text = gagnant.nom_affiche() if gagnant != null else "Personne"
	nom.add_theme_font_size_override("font_size", 78)
	nom.add_theme_color_override("font_color", Color.WHITE)
	nom.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.12))
	nom.add_theme_constant_override("outline_size", 12)
	colonne.add_child(nom)
	var details := Label.new()
	if gagnant != null and gagnant.equipe != 0:
		# 🤝 Victoire d'équipe : le nom de l'équipe et ses membres
		var membres: Array = []
		for p in persos:
			if p.equipe == gagnant.equipe:
				membres.append(p.nom_affiche())
		titre.text = "ÉQUIPE GAGNANTE"
		nom.text = "Équipe %d" % gagnant.equipe
		details.text = " et ".join(membres)
		if perdant != null: # (à la fin du temps, il n'y a pas de « perdant » précis)
			details.text += "\n%s est tombé à %d %%" % [perdant.nom_affiche(), int(perdant.degats)]
	elif gagnant != null and Partie.en_mode_temps():
		details.text = "%d KO donnés, %d reçus, %d %% de dégâts infligés" % [gagnant.ko_donnes, gagnant.ko_recus, int(gagnant.degats_infliges)]
	elif gagnant != null and perdant != null:
		details.text = "%d %s restante%s, %d %% de dégâts encaissés\n%s est tombé à %d %%" % [
			gagnant.vies, "vie" if gagnant.vies == 1 else "vies", "" if gagnant.vies == 1 else "s",
			int(gagnant.degats), perdant.nom_affiche(), int(perdant.degats)]
	elif gagnant != null:
		details.text = "%d %% de dégâts encaissés" % int(gagnant.degats)
	if Partie.en_mode_temps() and gagnant != null and gagnant.equipe != 0:
		details.text = "%s\nÉquipe %d : le meilleur score" % [" et ".join(persos.filter(func(p: Personnage) -> bool: return p.equipe == gagnant.equipe).map(func(p: Personnage) -> String: return p.nom_affiche())), gagnant.equipe]
	if not survie_bilan.is_empty():
		# ❤️ Survie : pas de vainqueur, ton temps en grand et les bots éliminés dessous
		titre.text = "TU AS TENU"
		nom.text = Partie.temps_texte(float(survie_bilan["temps"]))
		details.text = "%s  ·  tombé à %d %%" % [Partie.survie_texte_bots(int(survie_bilan["bots"])), int(premier.degats)]
	details.add_theme_font_size_override("font_size", 22)
	details.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	_ombrer(details, 1)
	colonne.add_child(details)
	if gain_pieces > 0:
		# 🪙 Ce que le match a rapporté pour la boutique
		var pieces_gagnees: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("+ %d pièces pour la boutique  (tu en as %d)" % [gain_pieces, Partie.pieces], 22, ACCENT)
		pieces_gagnees.alignment = BoxContainer.ALIGNMENT_BEGIN
		_ombrer(pieces_gagnees.get_meta("etiquette"), 1)
		colonne.add_child(pieces_gagnees)
	for texte in defis_reussis:
		# 🗓️ Un défi du jour réussi pendant ce match
		var ligne_defi: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("Défi du jour réussi : %s  (+%d)" % [texte, Partie.PIECES_DEFI], 19, Color("9bffd0"))
		ligne_defi.alignment = BoxContainer.ALIGNMENT_BEGIN
		_ombrer(ligne_defi.get_meta("etiquette"), 1)
		colonne.add_child(ligne_defi)
	for d in defis_perso_reussis:
		# 🎖️ Un défi du combattant réussi pendant ce match (sa médaille, son titre, ses pièces)
		var ligne_perso: HBoxContainer = SCRIPT_BOUTIQUE.ligne_pieces("Défi %s réussi : %s  (+%d)" % [String(Partie.DefisPerso.MEDAILLES[int(d["medaille"])]).to_lower(), String(d["titre"]), int(d["pieces"])], 19, Partie.DefisPerso.COULEURS[int(d["medaille"])])
		ligne_perso.alignment = BoxContainer.ALIGNMENT_BEGIN
		_ombrer(ligne_perso.get_meta("etiquette"), 1)
		colonne.add_child(ligne_perso)
	if gain_xp > 0:
		# 🏆 Les points du match, et où on en est dans la division
		_ligne_resultat(colonne, "+%d points  ·  Ligue %s  (%s)" % [gain_xp, Partie.nom_ligue(), Partie.texte_points()], 19, Color("9fd0ff"))
	if nouveau_palier > 0:
		_ligne_promotion(colonne)
	if not nouveau_rang.is_empty():
		var couleur_rang: Color = nouveau_rang["couleur"]
		_ligne_resultat(colonne, "Rang %s avec %s !" % [String(nouveau_rang["nom"]), premier.nom_affiche()], 22, couleur_rang)
	if texte_rang != "":
		_ligne_resultat(colonne, texte_rang, 19, Color(0.85, 0.85, 0.9))
	if pieces_parrainage > 0:
		_ligne_resultat(colonne, "Premier match entre amis invités : +%d pièces" % pieces_parrainage, 19, Color("8fe3a8"))
	if bool(defi_semaine.get("reussi", false)):
		_ligne_resultat(colonne, "Défi de la semaine réussi : %s  (+%d pièces, +%d points, 1 étoile)" % [String(defi_semaine["texte"]), Partie.PIECES_DEFI_SEMAINE, Partie.XP_DEFI_SEMAINE], 19, Color("ffd36b"))
	if not arcade_bilan.is_empty():
		# 🕹️ Où en est l'Arcade : étape réussie et la suivante, Arcade finie (record ?) ou perdue
		var texte_arcade := ""
		if bool(arcade_bilan["fini"]):
			texte_arcade = "ARCADE TERMINÉE en %s" % Partie.temps_texte(Partie.arcade_temps)
			var place_record := int(arcade_bilan["record"])
			if place_record == 1:
				texte_arcade += "  ·  Nouveau record !"
			elif place_record > 0:
				texte_arcade += "  ·  %de meilleur temps" % place_record
		elif bool(arcade_bilan["perdu"]):
			texte_arcade = "Arcade terminée au %s  (%s de combat)" % [Partie.arcade_nom_etape().to_lower(), Partie.temps_texte(Partie.arcade_temps)]
		else:
			texte_arcade = "%s réussi  ·  %s de combat" % [Partie.arcade_nom_etape(), Partie.temps_texte(Partie.arcade_temps)]
		_ligne_resultat(colonne, texte_arcade, 22, Color("ff9f6b"))
		if not (bool(arcade_bilan["fini"]) or bool(arcade_bilan["perdu"])):
			_ligne_resultat(colonne, "Suivant : " + Partie.arcade_description_etape(Partie.arcade_etape + 1), 19, Color("ffc9a8"))
	if not survie_bilan.is_empty():
		# ❤️ Survie : nouveau record, ou la place de ce temps et le record à battre
		var texte_record := "Ton record : %s" % Partie.temps_texte(Partie.survie_record)
		if bool(survie_bilan["meilleur"]):
			texte_record = "Nouveau record !"
		elif int(survie_bilan["record"]) > 0:
			texte_record = "%de meilleur temps  ·  record : %s" % [int(survie_bilan["record"]), Partie.temps_texte(Partie.survie_record)]
		_ligne_resultat(colonne, texte_record, 24 if bool(survie_bilan["meilleur"]) else 19, ACCENT if bool(survie_bilan["meilleur"]) else Color("ffc9a8"))
	# 📊 Tableau détaillé de chaque combattant : KO donnés, reçus, chutes, dégâts infligés et
	# encaissés, plus gros coup ; il apparaît après l'animation du vainqueur
	var tableau := GridContainer.new()
	tableau.columns = 7
	tableau.add_theme_constant_override("h_separation", 12) # 📐 (le tableau doit tenir à droite de l'écran)
	tableau.add_theme_constant_override("v_separation", 2)
	tableau.modulate.a = 0.0
	for entete in ["", "KO donnés", "KO reçus", "Chutes", "Infligés", "Encaissés", "Plus gros coup"]:
		var e := Label.new()
		e.text = entete
		e.add_theme_font_size_override("font_size", 15)
		e.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.7))
		tableau.add_child(e)
	for p in persos:
		for texte in [p.nom_affiche(), str(p.ko_donnes), str(p.ko_recus), str(p.chutes), "%d %%" % int(p.degats_infliges), "%d %%" % int(p.degats_encaisses), "%d %%" % int(p.plus_gros_coup)]:
			var c := Label.new()
			c.text = texte
			c.add_theme_font_size_override("font_size", 17)
			c.add_theme_color_override("font_color", Color.WHITE if p == gagnant else Color(0.88, 0.88, 0.92))
			_ombrer(c, 1)
			tableau.add_child(c)
	var espace := Control.new()
	espace.custom_minimum_size = Vector2(0.0, 10.0)
	colonne.add_child(espace)
	colonne.add_child(tableau)

	# 🏁 Les deux choix en plaques, qu'on clique ou qu'on touche (au clavier : Entrée, Échap)
	var invite := HBoxContainer.new()
	invite.alignment = BoxContainer.ALIGNMENT_CENTER
	invite.add_theme_constant_override("separation", 40)
	if Partie.reseau.en_match:
		# 🌐 en ligne : pas de rejouer / quitter ici, tout se passe au salon
		invite.add_child(_plaque_fin(Partie.aide("Entrée : retour au salon", "Retour au salon"), func() -> void: rejouer.emit()))
	elif not arcade_bilan.is_empty():
		# 🕹️ Arcade : le combat suivant (ou on repart du début), ou le menu
		var en_cours: bool = not (bool(arcade_bilan["fini"]) or bool(arcade_bilan["perdu"]))
		var suite := "Combat suivant" if en_cours else ("Rejouer l'Arcade" if bool(arcade_bilan["fini"]) else "Recommencer l'Arcade")
		invite.add_child(_plaque_fin(Partie.aide("Entrée : " + suite.to_lower(), suite), func() -> void: rejouer.emit()))
		invite.add_child(_plaque_fin(Partie.aide("Échap : abandonner" if en_cours else "Échap : menu", "Abandonner" if en_cours else "Menu"), func() -> void: retour_menu.emit()))
	elif not survie_bilan.is_empty():
		# ❤️ Survie : on recommence (autre terrain, autres bots), ou le menu
		invite.add_child(_plaque_fin(Partie.aide("Entrée : recommencer", "Recommencer"), func() -> void: rejouer.emit()))
		invite.add_child(_plaque_fin(Partie.aide("Échap : menu", "Menu"), func() -> void: retour_menu.emit()))
	else:
		invite.add_child(_plaque_fin(Partie.aide("Entrée : rejouer", "Rejouer"), func() -> void: rejouer.emit()))
		invite.add_child(_plaque_fin(Partie.aide("Échap : menu", "Menu"), func() -> void: retour_menu.emit()))
	invite.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	invite.grow_horizontal = Control.GROW_DIRECTION_BOTH
	invite.grow_vertical = Control.GROW_DIRECTION_BEGIN
	invite.position.y -= 70.0
	invite.modulate.a = 0.0
	add_child(invite)
	# 📐 À gauche, sous le vainqueur, sans jamais mordre sur le tableau des stats (à droite de 45 %)
	var place := colonne.position.x - 40.0
	var largeur := invite.get_combined_minimum_size().x
	var reduction := minf(1.0, place / maxf(largeur, 1.0))
	invite.scale = Vector2(reduction, reduction)
	invite.position.x = clampf(ecran.x * 0.26 - largeur * reduction * 0.5, 20.0, maxf(20.0, 20.0 + place - largeur * reduction))

	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(voile, "color:a", 0.6, 0.4)
	tween.parallel().tween_property(bandeau, "position:x", -ecran.x * 0.3, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(vainqueur, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(colonne, "modulate:a", 1.0, 0.4)
	tween.tween_property(tableau, "modulate:a", 1.0, 0.4).set_delay(0.9) # 📊 les stats après l'animation
	tween.tween_property(invite, "modulate:a", 1.0, 0.5).set_delay(0.2)


## 🏁 Une plaque de l'écran de résultats (Rejouer, Menu) : cliquable, et touchable au doigt
func _plaque_fin(texte: String, action: Callable) -> PanelContainer:
	var plaque := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.08, 0.7)
	style.border_color = Color(ACCENT, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	plaque.add_theme_stylebox_override("panel", style)
	plaque.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", 26)
	etiquette.add_theme_color_override("font_color", ACCENT)
	_ombrer(etiquette, 2)
	plaque.add_child(etiquette)
	plaque.gui_input.connect(func(event: InputEvent) -> void:
		if pret and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
	)
	return plaque


## 🏆 « Promotion : Ligue Marée III ! (+20 pièces) », avec l'écusson gagné devant
func _ligne_promotion(colonne: VBoxContainer) -> void:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	var place := Control.new()
	place.custom_minimum_size = Vector2(40.0, 34.0)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var palier := nouveau_palier
	place.draw.connect(func() -> void: ECUSSON.dessiner(place, Vector2(19.0, 17.0), 18.0, palier))
	rangee.add_child(place)
	colonne.add_child(rangee)
	var texte: String = "Promotion : Ligue %s !" % Partie.Ligues.nom(palier)
	if pieces_ligue > 0:
		texte += "  (+%d pièces)" % pieces_ligue
	_ligne_resultat(rangee, texte, 24, ACCENT)


## 📊 Une ligne de texte de plus dans la colonne des résultats (points, ligue, rang, Arcade…)
func _ligne_resultat(parent: Node, texte: String, taille: int, couleur: Color) -> void:
	var ligne := Label.new()
	ligne.text = texte
	ligne.add_theme_font_size_override("font_size", taille)
	ligne.add_theme_color_override("font_color", couleur)
	_ombrer(ligne, 1)
	parent.add_child(ligne)


func _ombrer(label: Label, decalage: int) -> void:
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", decalage)
	label.add_theme_constant_override("shadow_offset_y", decalage)


# ❤️ --- Mode Survie ---------------------------------------------------------------------------

## ❤️ « Survie · 1:05 · 4 bots éliminés », en haut de l'écran
func _survie_afficher_rappel() -> void:
	survie_rappel.text = "Survie  ·  %s  ·  %s" % [Partie.survie_chrono(Partie.survie_temps), Partie.survie_texte_bots(Partie.survie_elimines)]


## ❤️ Un combattant est tombé : un bot de moins (combat.gd en fait arriver un autre), ou toi, et c'est fini
func _survie_elimination(perdant: Personnage) -> void:
	if perdant != persos[0]:
		Partie.survie_elimines += 1
		_survie_soigner(persos[0])
		bot_a_remplacer.emit(perdant)
		return
	fini = true
	_rafraichir_cartes()
	_survie_afficher_rappel()
	var palier_avant: int = Partie.palier()
	survie_bilan = Partie.survie_resultat()
	gain_pieces = int(survie_bilan["pieces"])
	# 🎖️ Les KO et les dégâts de la Survie comptent pour les défis du combattant (pas de victoire ici)
	defis_perso_reussis = Partie.verifier_defis_perso(persos[0].id_personnage, false, persos[0].ko_donnes, persos[0].ko_recus, persos[0].degats_infliges, true)
	for d in defis_perso_reussis:
		gain_pieces += int(d["pieces"])
	gain_xp = int(survie_bilan["xp"])
	nouveau_palier = int(survie_bilan["niveau"])
	pieces_ligue = Partie.Ligues.pieces_promotion(palier_avant, Partie.palier())
	gain_pieces += pieces_ligue
	get_tree().paused = true
	_splash_fin(false)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return # (la scène a changé pendant l'attente)
	barre.visible = false
	_ecran_resultats(perdant, null)
	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree():
		return
	pret = true


## 💚 Un bot éliminé : tu perds 75 points de dégâts (jamais sous 0), et un « −75 % » vert
## s'envole de ta pancarte
func _survie_soigner(moi: Personnage) -> void:
	var soin := minf(moi.degats, Partie.SURVIE_SOIN)
	if soin < 1.0 or moi.est_elimine:
		return
	moi.degats -= soin
	Sons.jouer("gling")
	var etiquette := Label.new()
	etiquette.name = "SoinSurvie"
	etiquette.text = "−%d %%" % int(round(soin))
	etiquette.add_theme_font_size_override("font_size", 40)
	etiquette.add_theme_color_override("font_color", Color("7dff9a"))
	etiquette.add_theme_color_override("font_outline_color", Color(0.04, 0.16, 0.08))
	etiquette.add_theme_constant_override("outline_size", 10)
	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(etiquette)
	for carte in cartes:
		if carte["perso"] == moi:
			var cadre: Control = carte["carte"]
			var boite := cadre.get_global_rect()
			etiquette.position = Vector2(boite.end.x - 150.0 * facteur - 40.0, boite.position.y - 46.0)
	var tween := create_tween()
	tween.tween_property(etiquette, "position:y", etiquette.position.y - 70.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiquette, "modulate:a", 0.0, 0.4).set_delay(0.7)
	tween.tween_callback(etiquette.queue_free)


## ❤️ La pancarte du bot tombé laisse sa place, au même endroit, à celle de son remplaçant
func survie_changer_pancarte(ancien: Personnage, nouveau: Personnage) -> void:
	nouveau.elimine.connect(_sur_elimination)
	for k in cartes.size():
		if cartes[k]["perso"] != ancien:
			continue
		var vieille: Control = cartes[k]["carte"]
		var rang := vieille.get_index()
		cartes.remove_at(k)
		barre.add_child(_pancarte(nouveau))
		barre.move_child(cartes[cartes.size() - 1]["carte"], rang)
		barre.remove_child(vieille)
		vieille.queue_free()
		return
