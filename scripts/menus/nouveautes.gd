extends PanelContainer
## 📰 Les nouveautés du jeu, façon pancarte d'actualités : une carte en haut à gauche du menu
## principal (illustration dessinée par code, titre, une ligne) qui tourne entre les nouveautés
## de la version en cours, et ce panneau qui les détaille toutes quand on l'ouvre.
## Un ruban « NOUVEAU » reste sur la carte tant que le joueur n'a pas ouvert le panneau depuis
## la dernière mise à jour (Partie.version_vue).

signal ferme

const ACCENT := Color("f2c14e")
const ENCRE := Color(0.1, 0.06, 0.16)
const ECUSSON := preload("res://scripts/menus/ecusson_ligue.gd")
const BULLE := preload("res://scripts/combat/bulle_emote.gd") ## 💬 pour dessiner les émojis du jeu en ligne
const CREDITS := preload("res://scripts/menus/credits.gd") ## 🔗 pour les liens vers les auteurs (LIENS_AUTEURS)
const DUREE_CARTE := 6.0 ## 📰 secondes avant que la carte passe à la nouveauté suivante
## 📰 Par version, de la plus récente à la plus ancienne : titre, une ligne, et la clé du dessin
## (voir dessiner_illustration). Les nouveautés de la version en cours tournent sur la carte.
const MAX_PANNEAU := 10 ## 📰 nouveautés affichées dans le panneau : les dix plus récentes

const LISTE := [
	{"version": "1.46", "titre": "Seul contre trois, une seule vie", "texte": "Nouveau mode Survie (Jouer, Jouer en local, Survie) : toi contre trois bots, une seule vie pour tout le monde. Un bot éliminé t'enlève 75 % de dégâts, et son remplaçant arrive trois secondes plus tard. Ton score, c'est le temps tenu : tes 5 meilleurs records sont gardés, et chaque bot éliminé rapporte 2 pièces (40 au plus).", "dessin": "survie"},
	{"version": "1.46", "titre": "À l'abordage, par les nuages !", "texte": "Alizée, la pirate des nuages, est la 22e combattante (150 pièces) : un grappin qui attrape le bord de l'île de loin, un canon, une ancre, et un ultime où son navire-ballon traverse l'arène.", "dessin": "navire_ballon"},
	{"version": "1.46", "titre": "Dix geysers, un seul marteau", "texte": "Tison, le forgeron de lave, est le 23e combattant (220 pièces) : un marteau qui cogne lourd, un geyser de lave qui jaillit du sol, et un ultime qui en fait surgir dix, géants, d'un bout à l'autre du terrain.", "dessin": "forge_lave"},
	{"version": "1.46", "titre": "Bronze, argent, or : rafle tout", "texte": "Chaque combattant a maintenant ses trois défis, de plus en plus durs : une médaille de bronze (+5 pièces), d'argent (+10) et d'or (+15). Retrouve-les dans le panneau Défis du menu Jouer ; quand les trois sont faits, une médaille dorée brille sur la tuile du combattant.", "dessin": "medailles"},
	{"version": "1.46", "titre": "« Jouer » fait le tri", "texte": "Le menu Jouer est rangé en trois entrées : Jouer en local, qui ouvre Combat libre, Arcade et Survie, puis Jouer en ligne, et Défis.", "dessin": "menu_jouer"},
	{"version": "1.46", "titre": "Ça grimpe dans la jungle", "texte": "Nouveau terrain : la Jungle tropicale. Un sol sur plusieurs niveaux, avec une longue pente et un escalier de pierre, un grand arbre dont les branches portent trois planchers, des palmiers, et une cascade qui tombe du bord de l'île : gare au courant.", "dessin": "jungle"},
	{"version": "1.46", "titre": "Des coups qui ont de l'élan", "texte": "Les coups sont plus fluides : la pose d'avant reste un instant en fantôme qui s'efface, le corps s'élance quand il frappe et s'écrase quand il est touché. Et un objet ramassé va vraiment dans la main du combattant, qu'il suit pendant la course, le saut et l'attaque.", "dessin": "elan"},
	{"version": "1.46", "titre": "Six terrains se font beaux", "texte": "Terrain de base, Île rougeante, Île inondée, Désert, Neige et Arbre Monde ont des décors plus détaillés : arbres, buissons, lanternes, champignons lumineux, oiseaux, étoiles, montagnes. Leur forme jouable ne change pas.", "dessin": "decors"},
	{"version": "1.45", "titre": "Attention à la marche", "texte": "Nouveau terrain 3D : les Ruines célestes. Trois îlots de marbre séparés par des vides, une colonne brisée au milieu, et deux dalles dorées qui montent et descendent. Les bots savent sauter les vides : ne compte pas sur eux pour tomber tout seuls.", "dessin": "ruines_celestes"},
	{"version": "1.45", "titre": "Personne ? Un bot prend la place", "texte": "En partie publique, si aucun adversaire n'arrive en 5 minutes, une fenêtre te propose de jouer tout de suite contre un bot, qui porte un vrai pseudo de joueur. Tu préfères attendre ? Refuse : la fenêtre se ferme et la recherche continue.", "dessin": "bot_public"},
	{"version": "1.44", "titre": "Ça brille, et ça cogne", "texte": "Nouveau terrain 3D : l'Île de cristal. Une île d'ardoise sous un crépuscule rose, des grappes de cristaux violets et turquoise qui brillent, un cristal géant qui flotte au-dessus, et trois plateformes en triangle.", "dessin": "ile_cristal"},
	{"version": "1.44", "titre": "Plus rien à déballer", "texte": "Sur PC, les prochaines mises à jour s'installeront plus vite : quand seul le contenu du jeu a changé, il arrive tel quel, prêt à jouer, sans paquet à ouvrir. Plus rien à déballer, et toujours rien à faire de ton côté.", "dessin": "maj_rapide"},
	{"version": "1.44", "titre": "Un ami vaut une victoire", "texte": "Inviter un ami rapporte maintenant {parrainage} pièces chacun à votre premier match en ligne ensemble, au lieu de 50 : autant qu'une victoire en ligne. La boutique reste équilibrée et chaque combattant garde sa valeur. Toujours jusqu'à 10 amis !", "dessin": "parrainage_20"},
	{"version": "1.43", "titre": "Une étagère par version", "texte": "Les téléchargements du jeu, sur PC comme sur Android, ont maintenant leur entrepôt, avec une étagère pour chaque version : le jeu peut continuer à grandir, nouveaux combattants compris, sans jamais bloquer les mises à jour, qui arrivent toujours toutes seules. Et le colis est un peu plus léger !", "dessin": "releases"},
	{"version": "1.42", "titre": "Un ami, un lien, 50 pièces", "texte": "Nouveau bouton « Inviter un ami » dans le menu : donne ton lien ou ton pseudo à un ami, et à votre premier match en ligne ensemble, vous gagnez 50 pièces chacun. Jusqu'à 10 amis !", "dessin": "inviter"},
	{"version": "1.42", "titre": "Privé ou public ? À toi de choisir", "texte": "« Jouer en ligne » tient en deux grandes cartes : Privé, pour créer une partie avec un ami ou le rejoindre avec son code, et Public, pour affronter n'importe qui. L'aide et les autres façons de jouer attendent en petits boutons dessous.", "dessin": "prive_public"},
	{"version": "1.41", "titre": "Une fleur qui a du mordant", "texte": "Flora, gardienne des fleurs, rejoint les combattants (150 pièces) : bâton fleuri, pollen qui ralentit, lianes, et un ultime où une fleur géante avale l'adversaire le plus proche et le recrache très haut.", "dessin": "fleur_geante"},
	{"version": "1.41", "titre": "Le ciel vous tombe dessus", "texte": "Lyra, archère du vent, rejoint les combattants (150 pièces) : flèche de vent, bourrasque qui repousse tout le monde, et un ultime où une flèche géante file vers le ciel puis retombe en pluie sur toute l'arène.", "dessin": "pluie_fleches"},
	{"version": "1.41", "titre": "Tout le monde au frais !", "texte": "Frimia, reine des cimes gelées, rejoint les combattants (150 pièces) : éclat de glace, pic jailli du sol, mur de glace, et un ultime dont le blizzard gèle tous les adversaires deux secondes avant de les éjecter.", "dessin": "blizzard"},
	{"version": "1.41", "titre": "Décembre blanchit le menu", "texte": "Chaque décembre, le menu principal passe à l'heure d'hiver : ciel de givre, îles enneigées et leurs glaçons, flocons sur trois plans, congère en bas. Tout fond de lui-même le 1er janvier.", "dessin": "menu_neige"},
	{"version": "1.41", "titre": "Tombé ? Remonte !", "texte": "Le tutoriel a une nouvelle étape, « Remonter sur l'île » : tombé à côté de l'île, au-dessus du vide, tu apprends que le spécial vers le haut te ramène sur l'herbe.", "dessin": "remonter"},
	{"version": "1.41", "titre": "Six rubriques, zéro fouillis", "texte": "Les paramètres sont rangés en rubriques, chacune sous son titre doré : Son, Affichage, Commandes, Combats, Compte et aide, À propos.", "dessin": "rubriques"},
	{"version": "1.41", "titre": "Kyoto, et des noms qui cliquent", "texte": "Le Jardin des cerisiers a sa propre musique, « Kyoto », composée par roalteck. Dans les Crédits comme ici, les noms de roalteck et d'Obstinate mènent à leurs pages Scratch.", "dessin": "kyoto"},
	{"version": "1.40", "titre": "La boutique fait sa vitrine", "texte": "La boutique devient une vitrine : ton combattant en grand sur son île, sa fiche et son ultime, un gros bouton d'achat avec la jauge de tes économies, et les 18 combattants en tuiles.", "dessin": "vitrine"},
	{"version": "1.40", "titre": "À chacun sa vraie taille", "texte": "Sur l'écran de chargement, chaque combattant s'affiche à sa vraie taille de combat (Nitro n'est plus minuscule) et les cartes ne restent plus vides.", "dessin": "chargement"},
	{"version": "1.39", "titre": "Un émoji vaut mille mots", "texte": "En ligne, envoie « Bien joué », « Rire », « Grr » ou « Oups » : la bulle s'affiche au-dessus de ton combattant, chez toi et chez ton adversaire.", "dessin": "emotes"},
	{"version": "1.39", "titre": "Le silicium a son tempo", "texte": "Le Cœur de silicium a enfin sa propre musique : « Éclat Électrique », composée par roalteck.", "dessin": "eclat"},
	{"version": "1.39", "titre": "Sous les cerisiers en fleurs", "texte": "Nouveau terrain 2D : le Jardin des cerisiers, avec son torii rouge, ses bambous qui ploient au vent et ses pétales qui tombent.", "dessin": "cerisiers"},
	{"version": "1.38", "titre": "Avis de foudre générale", "texte": "Nitro rejoint les combattants : grande épée rouge, tornade, charge dans l'éclair, et un ultime qui foudroie tous les adversaires d'un coup.", "dessin": "foudre"},
	{"version": "1.38", "titre": "Ton champion s'affiche", "texte": "L'écran des stats est refait : ton combattant favori en scène, tes médailles, ta ligue et le bilan de chaque combattant.", "dessin": "champion"},
	{"version": "1.38", "titre": "La montée se mérite", "texte": "Les ligues sont plus longues à grimper : battre un bot Expert rapporte cinq fois plus que battre un bot très facile.", "dessin": "montee"},
	{"version": "1.38", "titre": "Gros plan sur le vainqueur", "texte": "À la fin du match, la caméra s'avance sur le gagnant pendant que « FIN ! » s'affiche.", "dessin": "vainqueur"},
	{"version": "1.38", "titre": "Mise à jour sans détour", "texte": "Sur Android, les prochaines versions se téléchargent dans le jeu : il reste juste à confirmer l'installation.", "dessin": "telephone"},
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
	# 📐 Le dessin garde son format (150 × 84), centré en hauteur : quand un long texte agrandit la
	# rangée, il ne grossit pas avec elle (il débordait alors sur les côtés)
	dessin.draw.connect(func() -> void: dessiner_illustration(dessin, String(info["dessin"]), Rect2(Vector2(0.0, (dessin.size.y - 84.0) * 0.5), Vector2(dessin.size.x, 84.0))))
	rangee.add_child(dessin)
	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_theme_constant_override("separation", 2)
	var titre := Label.new()
	titre.text = String(info["titre"])
	titre.add_theme_font_size_override("font_size", 22)
	textes.add_child(titre)
	textes.add_child(_texte_avec_liens(texte_de(info)))
	rangee.add_child(textes)
	return rangee


## 🪙 Le texte d'une nouveauté, ses montants lus dans le jeu : « {parrainage} » devient la prime
## de parrainage (Partie.PIECES_PARRAINAGE), pour ne jamais l'écrire en dur
static func texte_de(info: Dictionary) -> String:
	return String(info["texte"]).replace("{parrainage}", str(Partie.PIECES_PARRAINAGE))


## 🔗 Le texte d'une nouveauté ; un auteur connu (voir LIENS_AUTEURS des crédits) devient un lien
func _texte_avec_liens(brut: String) -> Control:
	var liens: Dictionary = CREDITS.LIENS_AUTEURS
	var a_un_lien := false
	for nom: String in liens:
		a_un_lien = a_un_lien or brut.contains(nom)
	if not a_un_lien:
		var texte := Label.new()
		texte.text = brut
		texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texte.add_theme_font_size_override("font_size", 16)
		texte.add_theme_color_override("font_color", Color(0.86, 0.86, 0.9))
		return texte
	return CREDITS.texte_avec_liens(brut, 16, Color(0.86, 0.86, 0.9))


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
	# 📐 Un titre long passe à la ligne au lieu d'élargir la carte (le menu la cale sur 270 px pour
	# qu'elle s'arrête avant le « R » du titre du jeu)
	titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titre.custom_minimum_size = Vector2(246.0, 0.0)
	colonne.add_child(titre)
	var texte := Label.new()
	texte.name = "Texte"
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.custom_minimum_size = Vector2(246.0, 0.0)
	# 📐 Cinq lignes au plus, finies par « … » : la carte ne descend pas sur la mascotte (le texte
	# entier se lit dans le panneau « Quoi de neuf »)
	texte.max_lines_visible = 5
	texte.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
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
	texte.text = texte_de(info)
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
		"survie":
			# ❤️ Le mode Survie : toi, au milieu de l'île, ton unique cœur au-dessus de la tête, un bot de chaque côté, un troisième qui tombe dans le vide, et son remplaçant qui attend déjà en pointillé pendant que le chrono tourne
			var police_sv := ThemeDB.fallback_font
			var trait_sv: float = maxf(1.0, u * 0.035)
			var corps_sv: int = maxi(9, int(u * 0.3))
			var sol_sv := centre + Vector2(-0.1, 0.52) * u
			# 🤖 un bot, posé sur « pied », penché de « angle », plus ou moins effacé
			var robot_sv := func(pied: Vector2, angle: float, alpha: float) -> void:
				c.draw_set_transform(pied, angle, Vector2.ONE)
				var boite_sv := Rect2(Vector2(-0.2, -0.4) * u, Vector2(0.4, 0.4) * u)
				c.draw_line(Vector2(0.0, -0.4) * u, Vector2(0.0, -0.5) * u, Color(ENCRE, alpha), maxf(1.0, u * 0.04))
				c.draw_circle(Vector2(0.0, -0.52) * u, u * 0.05, Color(Color("e5484d"), alpha))
				c.draw_rect(boite_sv, Color(Color("9aa3b5"), alpha))
				c.draw_rect(boite_sv, Color(ENCRE, alpha), false, trait_sv)
				c.draw_rect(Rect2(Vector2(-0.16, -0.32) * u, Vector2(0.32, 0.13) * u), Color(ENCRE, alpha))
				for x_sv: float in [-0.11, 0.03]:
					c.draw_rect(Rect2(Vector2(x_sv, -0.29) * u, Vector2(0.07, 0.07) * u), Color(Color("4fe0d8"), alpha))
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 🏝️ l'île : son dessous de terre en pointe, son herbe
			c.draw_colored_polygon(PackedVector2Array([sol_sv + Vector2(-1.1, 0.04) * u, sol_sv + Vector2(1.1, 0.04) * u, sol_sv + Vector2(0.62, 0.3) * u, sol_sv + Vector2(-0.1, 0.38) * u, sol_sv + Vector2(-0.75, 0.26) * u]), Color("7a5236"))
			c.draw_rect(Rect2(sol_sv + Vector2(-1.16, 0.0) * u, Vector2(2.32, 0.1) * u), Color("5fb33f"))
			c.draw_rect(Rect2(sol_sv + Vector2(-1.16, 0.0) * u, Vector2(2.32, 0.04) * u), Color("8fd45a"))
			# 🤖 les deux bots qui t'encerclent
			robot_sv.call(sol_sv + Vector2(-0.82, 0.0) * u, 0.0, 1.0)
			robot_sv.call(sol_sv + Vector2(0.78, 0.0) * u, 0.0, 1.0)
			# 🟦 toi, au milieu
			var joueur_sv := Rect2(sol_sv + Vector2(-0.24, -0.48) * u, Vector2(0.48, 0.48) * u)
			c.draw_rect(joueur_sv, Color("5b8cff"))
			c.draw_rect(joueur_sv, ENCRE, false, trait_sv)
			for x_sv: float in [0.12, 0.3]:
				c.draw_rect(Rect2(joueur_sv.position + Vector2(x_sv, 0.1) * u, Vector2(0.07, 0.15) * u), Color.WHITE)
			# ❤️ ton unique vie : un seul cœur, bien gros
			var coeur_sv := sol_sv + Vector2(0.0, -0.84) * u
			c.draw_circle(coeur_sv + Vector2(-0.085, 0.0) * u, u * 0.115, Color("e5484d"))
			c.draw_circle(coeur_sv + Vector2(0.085, 0.0) * u, u * 0.115, Color("e5484d"))
			c.draw_colored_polygon(PackedVector2Array([coeur_sv + Vector2(-0.19, 0.045) * u, coeur_sv + Vector2(0.19, 0.045) * u, coeur_sv + Vector2(0.0, 0.26) * u]), Color("e5484d"))
			c.draw_circle(coeur_sv + Vector2(-0.1, -0.04) * u, u * 0.035, Color(1.0, 1.0, 1.0, 0.85))
			# 💥 le bot éliminé, qui bascule dans le vide, ses traits de chute au-dessus de lui
			var chute_sv := sol_sv + Vector2(1.36, 0.2) * u
			for k in 3:
				c.draw_line(chute_sv + Vector2(-0.3 + k * 0.14, -0.62) * u, chute_sv + Vector2(-0.24 + k * 0.14, -0.4 - k * 0.04) * u, Color(1.0, 1.0, 1.0, 0.6), maxf(1.0, u * 0.03))
			robot_sv.call(chute_sv, 0.9, 1.0)
			# ⏳ son remplaçant, déjà là-haut dans sa case en pointillé : « 3 s »
			var case_sv := Rect2(sol_sv + Vector2(1.2, -1.34) * u, Vector2(0.5, 0.6) * u)
			var coins_sv: Array[Vector2] = [case_sv.position, Vector2(case_sv.end.x, case_sv.position.y), case_sv.end, Vector2(case_sv.position.x, case_sv.end.y)]
			for k in 4:
				c.draw_dashed_line(coins_sv[k], coins_sv[(k + 1) % 4], Color(1.0, 1.0, 1.0, 0.55), maxf(1.0, u * 0.03), u * 0.08)
			robot_sv.call(Vector2(case_sv.get_center().x, case_sv.end.y - u * 0.04), 0.0, 0.45)
			c.draw_string(police_sv, case_sv.position + Vector2(-0.82, 0.42) * u, "3 s", HORIZONTAL_ALIGNMENT_RIGHT, u * 0.7, corps_sv, ACCENT)
			# ⏱️ le chrono, en haut à gauche : le temps tenu, c'est le score
			var chrono_sv := centre + Vector2(-1.46, -0.62) * u
			c.draw_rect(Rect2(chrono_sv + Vector2(-0.04, -0.27) * u, Vector2(0.08, 0.08) * u), Color.WHITE)
			c.draw_circle(chrono_sv, u * 0.19, Color.WHITE)
			c.draw_circle(chrono_sv, u * 0.14, Color(0.09, 0.07, 0.18))
			c.draw_line(chrono_sv, chrono_sv + Vector2(0.0, -0.1) * u, ACCENT, maxf(1.0, u * 0.035))
			c.draw_line(chrono_sv, chrono_sv + Vector2(0.07, 0.03) * u, ACCENT, maxf(1.0, u * 0.035))
			c.draw_string(police_sv, chrono_sv + Vector2(0.26, 0.11) * u, "1:27", HORIZONTAL_ALIGNMENT_LEFT, -1.0, corps_sv, Color("ffe9a8"))
		"navire_ballon":
			# 🏴‍☠️ Alizée, la pirate des nuages : son navire-ballon au-dessus d'une mer de nuages, le canon qui tonne à la poupe, l'ancre qui pend sous la coque, et le grappin lancé de la proue, accroché de loin au bord d'une île
			var trait_nb: float = maxf(1.0, u * 0.03)
			var bois_nb := Color("8a5a3a")
			var creme_nb := Color("f4ead8")
			var navire_nb := centre + Vector2(-0.3, 0.0) * u
			# ☁️ la mer de nuages, tout en bas : une nappe arrondie et ses bosses
			var nappe_nb := StyleBoxFlat.new()
			nappe_nb.bg_color = Color("4a4580")
			nappe_nb.corner_radius_bottom_left = 10
			nappe_nb.corner_radius_bottom_right = 10
			nappe_nb.draw(c.get_canvas_item(), Rect2(r.position.x, r.end.y - u * 0.2, r.size.x, u * 0.2))
			var bosses_nb: int = int(r.size.x / (u * 0.42))
			for k in bosses_nb:
				c.draw_circle(Vector2(r.position.x + (k + 0.5) * r.size.x / bosses_nb, r.end.y - u * 0.2), u * (0.19 if k % 2 == 0 else 0.13), Color("4a4580"))
			# 🏝️ le bord de l'île, à droite : la terre, l'herbe
			var bord_nb := centre + Vector2(1.3, -0.4) * u
			c.draw_colored_polygon(PackedVector2Array([bord_nb, bord_nb + Vector2(0.44, 0.0) * u, bord_nb + Vector2(0.44, 0.62) * u, bord_nb + Vector2(0.24, 0.42) * u, bord_nb + Vector2(0.08, 0.2) * u]), Color("7a5236"))
			c.draw_rect(Rect2(bord_nb + Vector2(-0.03, -0.04) * u, Vector2(0.47, 0.1) * u), Color("5fb33f"))
			# 🪢 le grappin : sa corde qui part de la proue, ses deux griffes plantées dans le bord
			var corde_nb := PackedVector2Array()
			for k in 9:
				var t_nb: float = k / 8.0
				corde_nb.append((navire_nb + Vector2(0.86, 0.2) * u).lerp(bord_nb + Vector2(-0.02, -0.06) * u, t_nb) + Vector2(0.0, sin(t_nb * PI) * 0.16) * u)
			c.draw_polyline(corde_nb, Color("ffe9a8"), maxf(1.0, u * 0.035), true)
			for a_nb: float in [-0.5, 0.75]:
				c.draw_line(bord_nb + Vector2(-0.04, -0.07) * u, bord_nb + Vector2(-0.04, -0.07) * u + Vector2(cos(a_nb), sin(a_nb)) * u * 0.15, Color("c9d3e0"), maxf(1.5, u * 0.05))
			# 🎈 le ballon : ses fuseaux crème et rouges, son contour
			var ballon_nb := navire_nb + Vector2(0.0, -0.5) * u
			var ovale_nb := func(demi: float) -> PackedVector2Array:
				var points_nb := PackedVector2Array()
				for k in 24:
					points_nb.append(ballon_nb + Vector2(cos(k * TAU / 24.0) * demi, sin(k * TAU / 24.0) * 0.38) * u)
				return points_nb
			var tour_nb: PackedVector2Array = ovale_nb.call(0.64)
			c.draw_colored_polygon(tour_nb, creme_nb)
			c.draw_colored_polygon(ovale_nb.call(0.43), Color("e5484d"))
			c.draw_colored_polygon(ovale_nb.call(0.17), creme_nb)
			tour_nb.append(tour_nb[0])
			c.draw_polyline(tour_nb, ENCRE, trait_nb, true)
			# 🪢 les cordages, du ballon à la coque
			for x_nb: float in [-0.5, -0.2, 0.2, 0.5]:
				c.draw_line(ballon_nb + Vector2(x_nb, 0.38 - absf(x_nb) * 0.28) * u, navire_nb + Vector2(x_nb * 0.9, 0.24) * u, Color("ffe9a8"), maxf(1.0, u * 0.02))
			# 💣 le canon, à la poupe : son fût, sa fumée, son boulet qui file
			c.draw_rect(Rect2(navire_nb + Vector2(-0.98, 0.25) * u, Vector2(0.36, 0.13) * u), Color("6a6f86"))
			c.draw_rect(Rect2(navire_nb + Vector2(-0.98, 0.25) * u, Vector2(0.36, 0.13) * u), ENCRE, false, trait_nb)
			c.draw_circle(navire_nb + Vector2(-1.06, 0.3) * u, u * 0.1, Color(1.0, 1.0, 1.0, 0.75))
			c.draw_circle(navire_nb + Vector2(-1.13, 0.2) * u, u * 0.07, Color(1.0, 1.0, 1.0, 0.5))
			c.draw_circle(navire_nb + Vector2(-1.32, 0.34) * u, u * 0.085, Color("6a6f86"))
			c.draw_circle(navire_nb + Vector2(-1.34, 0.32) * u, u * 0.03, Color(1.0, 1.0, 1.0, 0.7))
			# ⛵ la coque : ses planches, son liseré doré, ses deux hublots
			var coque_nb := PackedVector2Array([navire_nb + Vector2(-0.72, 0.24) * u, navire_nb + Vector2(0.62, 0.24) * u, navire_nb + Vector2(0.9, 0.17) * u, navire_nb + Vector2(0.56, 0.54) * u, navire_nb + Vector2(-0.5, 0.54) * u])
			c.draw_colored_polygon(coque_nb, bois_nb)
			c.draw_line(navire_nb + Vector2(-0.6, 0.41) * u, navire_nb + Vector2(0.67, 0.41) * u, bois_nb.darkened(0.3), maxf(1.0, u * 0.025))
			coque_nb.append(coque_nb[0])
			c.draw_polyline(coque_nb, ENCRE, trait_nb, true)
			c.draw_line(navire_nb + Vector2(-0.72, 0.24) * u, navire_nb + Vector2(0.62, 0.24) * u, ACCENT, maxf(1.5, u * 0.05))
			for x_nb: float in [-0.25, 0.2]:
				c.draw_circle(navire_nb + Vector2(x_nb, 0.4) * u, u * 0.055, Color("4fe0d8"))
			# ⚓ l'ancre, au bout de sa chaîne : l'anneau, la tige, la barre et les deux pattes
			var ancre_nb := navire_nb + Vector2(-0.2, 0.74) * u
			c.draw_dashed_line(navire_nb + Vector2(-0.2, 0.54) * u, ancre_nb + Vector2(0.0, -0.1) * u, Color("c9d3e0"), maxf(1.0, u * 0.03), u * 0.05)
			c.draw_circle(ancre_nb + Vector2(0.0, -0.07) * u, u * 0.045, Color("c9d3e0"), false, maxf(1.0, u * 0.03))
			c.draw_line(ancre_nb + Vector2(0.0, -0.03) * u, ancre_nb + Vector2(0.0, 0.2) * u, Color("c9d3e0"), maxf(1.5, u * 0.045))
			c.draw_line(ancre_nb + Vector2(-0.09, 0.02) * u, ancre_nb + Vector2(0.09, 0.02) * u, Color("c9d3e0"), maxf(1.5, u * 0.045))
			c.draw_arc(ancre_nb + Vector2(0.0, 0.07) * u, u * 0.13, 0.15, PI - 0.15, 10, Color("c9d3e0"), maxf(1.5, u * 0.045))
		"forge_lave":
			# 🔨 Tison, le forgeron de lave : le marteau s'abat au milieu du terrain, le sol se fend, et dix geysers de lave jaillissent en rang, de plus en plus hauts vers les bords
			var trait_fl: float = maxf(1.0, u * 0.035)
			var sol_fl := centre + Vector2(0.0, 0.6) * u
			# 🔥 la lueur de la forge, de plus en plus rouge vers le sol
			for k in 8:
				var haut_fl: float = lerpf(centre.y - u * 0.5, sol_fl.y, k / 8.0)
				c.draw_rect(Rect2(r.position.x, haut_fl, r.size.x, sol_fl.y - haut_fl), Color(1.0, 0.3, 0.1, 0.05))
			# 🌋 les dix geysers : la colonne orange, son cœur jaune, la gerbe au sommet et deux gouttes
			for k in 10:
				var ecart_fl: float = absf(k - 4.5) / 4.5
				var jet_fl: float = 0.34 + 0.62 * ecart_fl + (0.14 if k % 2 == 0 else 0.0)
				var pied_fl := sol_fl + Vector2((k - 4.5) * 0.355, 0.0) * u
				var tete_fl := pied_fl + Vector2(0.0, -jet_fl) * u
				c.draw_colored_polygon(PackedVector2Array([pied_fl + Vector2(-0.12, 0.0) * u, tete_fl + Vector2(-0.07, 0.0) * u, tete_fl + Vector2(0.07, 0.0) * u, pied_fl + Vector2(0.12, 0.0) * u]), Color("ff7a1a"))
				c.draw_colored_polygon(PackedVector2Array([pied_fl + Vector2(-0.05, 0.0) * u, tete_fl + Vector2(-0.03, 0.0) * u, tete_fl + Vector2(0.03, 0.0) * u, pied_fl + Vector2(0.05, 0.0) * u]), Color("ffd34d"))
				c.draw_circle(tete_fl, u * 0.11, Color("ff7a1a"))
				c.draw_circle(tete_fl + Vector2(0.0, -0.01) * u, u * 0.06, Color("ffd34d"))
				c.draw_circle(tete_fl + Vector2(-0.14, 0.1) * u, u * 0.035, Color("ff7a1a"))
				c.draw_circle(tete_fl + Vector2(0.13, 0.17) * u, u * 0.03, Color("ffd34d"))
			# 🪨 le sol de basalte, sa croûte incandescente, et les fissures qui partent du coup
			var basalte_fl := StyleBoxFlat.new()
			basalte_fl.bg_color = Color("2a1a2e")
			basalte_fl.corner_radius_bottom_left = 10
			basalte_fl.corner_radius_bottom_right = 10
			basalte_fl.draw(c.get_canvas_item(), Rect2(r.position.x, sol_fl.y, r.size.x, r.end.y - sol_fl.y))
			c.draw_rect(Rect2(r.position.x, sol_fl.y, r.size.x, u * 0.045), Color("ff8a2a"))
			for sens_fl: float in [-1.0, 1.0]:
				c.draw_polyline(PackedVector2Array([sol_fl + Vector2(sens_fl * 0.1, 0.05) * u, sol_fl + Vector2(sens_fl * 0.35, 0.16) * u, sol_fl + Vector2(sens_fl * 0.55, 0.1) * u, sol_fl + Vector2(sens_fl * 0.85, 0.24) * u, sol_fl + Vector2(sens_fl * 1.2, 0.17) * u]), Color("ffd34d"), maxf(1.0, u * 0.035), true)
			# 🔨 le marteau, penché, qui vient de frapper : le manche, la tête d'acier, sa face rougie
			c.draw_set_transform(sol_fl + Vector2(0.0, -0.07) * u, 0.2, Vector2.ONE)
			var manche_fl := Rect2(Vector2(-0.055, -1.18) * u, Vector2(0.11, 0.8) * u)
			c.draw_rect(manche_fl, Color("8a5a3a"))
			c.draw_rect(manche_fl, ENCRE, false, trait_fl)
			var tete_marteau_fl := Rect2(Vector2(-0.38, -0.44) * u, Vector2(0.76, 0.44) * u)
			c.draw_rect(tete_marteau_fl, Color("aab2c8"))
			c.draw_rect(Rect2(tete_marteau_fl.position, Vector2(0.76, 0.1) * u), Color("dfe5f2"))
			c.draw_rect(Rect2(Vector2(-0.38, -0.11) * u, Vector2(0.76, 0.11) * u), Color("ff8a2a"))
			c.draw_rect(tete_marteau_fl, ENCRE, false, trait_fl)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# ✨ les étincelles du coup
			for k in 6:
				var a_fl: float = PI + 0.25 + k * (PI - 0.5) / 5.0
				var loin_fl: float = 0.56 if k % 2 == 0 else 0.7
				c.draw_line(sol_fl + Vector2(cos(a_fl) * 0.46, sin(a_fl) * 0.3 - 0.02) * u, sol_fl + Vector2(cos(a_fl) * loin_fl, sin(a_fl) * loin_fl * 0.62 - 0.02) * u, Color("ffe9a8"), maxf(1.0, u * 0.035))
		"medailles":
			# 🏅 Les défis par combattant : les trois médailles pendues à leur ruban, bronze, argent, or, de plus en plus grosses, leur prime dessous, et la tuile du combattant qui a tout fait, sa médaille dorée dans le coin
			var police_md := ThemeDB.fallback_font
			var trait_md: float = maxf(1.0, u * 0.03)
			var corps_md: int = maxi(9, int(u * 0.3))
			var metaux_md: Array[Color] = [Color("d08a4a"), Color("c9d3e0"), ACCENT]
			var primes_md: Array[String] = ["+5", "+10", "+15"]
			# ⭐ une étoile à cinq branches
			var etoile_md := func(o: Vector2, rayon: float, couleur: Color) -> void:
				var branches_md := PackedVector2Array()
				for k in 10:
					branches_md.append(o + Vector2.UP.rotated(k * TAU / 10.0) * rayon * (1.0 if k % 2 == 0 else 0.45))
				c.draw_colored_polygon(branches_md, couleur)
			for k in 3:
				var rayon_md: float = u * (0.2 + k * 0.045)
				var medaille_md := centre + Vector2(-1.36 + k * 0.6, 0.04 + k * 0.03) * u
				# 🎀 le ruban, en deux pans
				c.draw_colored_polygon(PackedVector2Array([Vector2(medaille_md.x - u * 0.19, centre.y - u * 0.86), Vector2(medaille_md.x - u * 0.03, centre.y - u * 0.86), medaille_md + Vector2(0.08, -0.1) * u, medaille_md + Vector2(-0.08, -0.1) * u]), Color("5b8cff"))
				c.draw_colored_polygon(PackedVector2Array([Vector2(medaille_md.x + u * 0.03, centre.y - u * 0.86), Vector2(medaille_md.x + u * 0.19, centre.y - u * 0.86), medaille_md + Vector2(0.08, -0.1) * u, medaille_md + Vector2(-0.08, -0.1) * u]), Color("3d63c9"))
				# 🏅 le disque, son liseré, son étoile
				c.draw_circle(medaille_md, rayon_md, metaux_md[k])
				c.draw_circle(medaille_md, rayon_md * 0.76, metaux_md[k].darkened(0.22))
				etoile_md.call(medaille_md, rayon_md * 0.58, metaux_md[k].lightened(0.45))
				c.draw_circle(medaille_md, rayon_md, ENCRE, false, trait_md)
				c.draw_string(police_md, Vector2(medaille_md.x - u * 0.4, centre.y + u * 0.8), primes_md[k], HORIZONTAL_ALIGNMENT_CENTER, u * 0.8, corps_md, Color("ffe9a8"))
			# 🟪 la tuile du combattant : son cadre doré, son petit sol, lui
			var tuile_md := Rect2(centre + Vector2(0.56, -0.5) * u, Vector2(0.9, 0.9) * u)
			var cadre_md := StyleBoxFlat.new()
			cadre_md.bg_color = Color(0.2, 0.16, 0.32)
			cadre_md.border_color = ACCENT
			cadre_md.set_border_width_all(int(maxf(1.0, u * 0.045)))
			cadre_md.set_corner_radius_all(int(u * 0.12))
			cadre_md.draw(c.get_canvas_item(), tuile_md)
			c.draw_rect(Rect2(tuile_md.position + Vector2(0.14, 0.68) * u, Vector2(0.62, 0.07) * u), Color("5fb33f"))
			var heros_md := Rect2(tuile_md.position + Vector2(0.25, 0.28) * u, Vector2(0.4, 0.4) * u)
			c.draw_rect(heros_md, Color("5b8cff"))
			c.draw_rect(heros_md, ENCRE, false, trait_md)
			for x_md: float in [0.1, 0.24]:
				c.draw_rect(Rect2(heros_md.position + Vector2(x_md, 0.09) * u, Vector2(0.06, 0.13) * u), Color.WHITE)
			# 🥇 la médaille dorée dans le coin de la tuile, et ses éclats
			var coin_md := Vector2(tuile_md.end.x - u * 0.04, tuile_md.position.y + u * 0.04)
			for k in 8:
				var a_md: float = k * TAU / 8.0
				c.draw_line(coin_md + Vector2(cos(a_md), sin(a_md)) * u * 0.25, coin_md + Vector2(cos(a_md), sin(a_md)) * u * 0.34, Color("ffe9a8"), maxf(1.0, u * 0.03))
			c.draw_circle(coin_md, u * 0.2, ACCENT)
			etoile_md.call(coin_md, u * 0.13, Color("fff6d6"))
			c.draw_circle(coin_md, u * 0.2, ENCRE, false, trait_md)
		"menu_jouer":
			# 🗂️ Le menu Jouer réorganisé : le bouton doré à gauche, ses trois entrées (en local, en ligne, Défis), et la première qui s'ouvre sur ses trois modes : Combat libre, Arcade, Survie
			var trait_mj: float = maxf(1.0, u * 0.03)
			var fil_mj := Color(1.0, 1.0, 1.0, 0.5)
			var teintes_mj: Array[Color] = [Color("5b8cff"), Color("4fe0d8"), ACCENT]
			# ▶️ le bouton « Jouer »
			var bouton_mj := StyleBoxFlat.new()
			bouton_mj.bg_color = ACCENT
			bouton_mj.set_corner_radius_all(int(u * 0.14))
			var jouer_mj := Rect2(centre + Vector2(-1.66, -0.28) * u, Vector2(0.62, 0.56) * u)
			bouton_mj.draw(c.get_canvas_item(), jouer_mj)
			c.draw_colored_polygon(PackedVector2Array([jouer_mj.get_center() + Vector2(-0.11, -0.16) * u, jouer_mj.get_center() + Vector2(0.17, 0.0) * u, jouer_mj.get_center() + Vector2(-0.11, 0.16) * u]), ENCRE)
			# 🗂️ les trois entrées, reliées au bouton
			for k in 3:
				var entree_mj := Rect2(centre + Vector2(-0.62, -0.88 + k * 0.63) * u, Vector2(0.6, 0.5) * u)
				var milieu_mj := entree_mj.get_center()
				c.draw_polyline(PackedVector2Array([Vector2(jouer_mj.end.x, centre.y), Vector2(jouer_mj.end.x + u * 0.2, centre.y), Vector2(jouer_mj.end.x + u * 0.2, milieu_mj.y), Vector2(entree_mj.position.x, milieu_mj.y)]), fil_mj, trait_mj, true)
				var cadre_mj := StyleBoxFlat.new()
				cadre_mj.bg_color = Color(0.2, 0.16, 0.32)
				cadre_mj.border_color = teintes_mj[k]
				cadre_mj.set_border_width_all(int(maxf(1.0, u * 0.04)))
				cadre_mj.set_corner_radius_all(int(u * 0.1))
				cadre_mj.draw(c.get_canvas_item(), entree_mj)
				if k == 0:
					# 🛋️ en local : deux combattants côte à côte
					c.draw_rect(Rect2(milieu_mj + Vector2(-0.19, -0.1) * u, Vector2(0.17, 0.2) * u), Color("5b8cff"))
					c.draw_rect(Rect2(milieu_mj + Vector2(0.02, -0.1) * u, Vector2(0.17, 0.2) * u), Color("e5484d"))
				elif k == 1:
					# 🌐 en ligne : un globe, son équateur, son méridien
					c.draw_circle(milieu_mj, u * 0.15, teintes_mj[1], false, trait_mj)
					c.draw_line(milieu_mj + Vector2(-0.15, 0.0) * u, milieu_mj + Vector2(0.15, 0.0) * u, teintes_mj[1], trait_mj)
					c.draw_line(milieu_mj + Vector2(0.0, -0.15) * u, milieu_mj + Vector2(0.0, 0.15) * u, teintes_mj[1], trait_mj)
				else:
					# 🏅 Défis : une médaille au bout de son ruban
					c.draw_colored_polygon(PackedVector2Array([milieu_mj + Vector2(-0.11, -0.19) * u, milieu_mj + Vector2(0.11, -0.19) * u, milieu_mj + Vector2(0.0, 0.0) * u]), Color("5b8cff"))
					c.draw_circle(milieu_mj + Vector2(0.0, 0.05) * u, u * 0.11, ACCENT)
			# 🎮 « Jouer en local » s'ouvre sur ses trois modes : une pastille chacun, son pictogramme et son nom en barres
			var depart_mj := centre + Vector2(-0.02, -0.63) * u
			for k in 3:
				var mode_mj := Rect2(centre + Vector2(0.52, -0.9 + k * 0.4) * u, Vector2(1.1, 0.3) * u)
				var hauteur_mj: float = mode_mj.get_center().y
				c.draw_polyline(PackedVector2Array([depart_mj, depart_mj + Vector2(0.28, 0.0) * u, Vector2(depart_mj.x + u * 0.28, hauteur_mj), Vector2(mode_mj.position.x, hauteur_mj)]), fil_mj, trait_mj, true)
				var pastille_mj := StyleBoxFlat.new()
				pastille_mj.bg_color = Color(0.2, 0.16, 0.32)
				pastille_mj.border_color = Color("e5484d") if k == 2 else teintes_mj[0]
				pastille_mj.set_border_width_all(int(maxf(1.0, u * 0.035)))
				pastille_mj.set_corner_radius_all(int(u * 0.15))
				pastille_mj.draw(c.get_canvas_item(), mode_mj)
				var picto_mj := Vector2(mode_mj.position.x + u * 0.22, hauteur_mj)
				if k == 0:
					# ⚔️ Combat libre : deux lames croisées
					c.draw_line(picto_mj + Vector2(-0.08, -0.08) * u, picto_mj + Vector2(0.08, 0.08) * u, Color.WHITE, maxf(1.0, u * 0.04))
					c.draw_line(picto_mj + Vector2(0.08, -0.08) * u, picto_mj + Vector2(-0.08, 0.08) * u, Color.WHITE, maxf(1.0, u * 0.04))
				elif k == 1:
					# 🪜 Arcade : trois marches à gravir
					for m in 3:
						c.draw_rect(Rect2(picto_mj + Vector2(-0.1 + m * 0.07, 0.08 - (m + 1) * 0.055) * u, Vector2(0.065, (m + 1) * 0.055) * u), ACCENT)
				else:
					# ❤️ Survie : un cœur
					c.draw_circle(picto_mj + Vector2(-0.04, -0.03) * u, u * 0.055, Color("e5484d"))
					c.draw_circle(picto_mj + Vector2(0.04, -0.03) * u, u * 0.055, Color("e5484d"))
					c.draw_colored_polygon(PackedVector2Array([picto_mj + Vector2(-0.09, -0.005) * u, picto_mj + Vector2(0.09, -0.005) * u, picto_mj + Vector2(0.0, 0.11) * u]), Color("e5484d"))
				c.draw_rect(Rect2(Vector2(mode_mj.position.x + u * 0.42, hauteur_mj - u * 0.04), Vector2(0.34 + (k % 2) * 0.14, 0.08) * u), Color(1.0, 1.0, 1.0, 0.85))
		"jungle":
			# 🌴 La Jungle tropicale : plein midi, l'île et son sol à plusieurs niveaux (la longue pente, le plateau, l'escalier de pierre), le grand arbre dont les branches portent trois planchers, des palmiers, et la cascade qui tombe du bord gauche
			var trait_jg: float = maxf(1.0, u * 0.03)
			var herbe_jg := Color("4cbb4c")
			var tronc_jg := Color("6f4c30")
			var sol_jg := centre + Vector2(0.0, 0.46) * u
			# ☀️ le ciel bleu vif des tropiques, plus clair vers l'horizon, et le soleil
			var ciel_jg := StyleBoxFlat.new()
			ciel_jg.bg_color = Color("0a5cd6")
			ciel_jg.set_corner_radius_all(10)
			ciel_jg.draw(c.get_canvas_item(), r)
			var marge_jg: float = minf(10.0, r.size.y * 0.12)
			for k in 8:
				var haut_jg: float = lerpf(r.position.y + marge_jg, r.end.y - marge_jg, k / 8.0)
				c.draw_rect(Rect2(r.position.x, haut_jg, r.size.x, r.end.y - marge_jg - haut_jg), Color(0.6, 0.9, 1.0, 0.07))
			c.draw_circle(centre + Vector2(-0.55, -0.66) * u, u * 0.2, Color(1.0, 1.0, 1.0, 0.35))
			c.draw_circle(centre + Vector2(-0.55, -0.66) * u, u * 0.13, Color("fffbe0"))
			# 🌴 un palmier, planté en « pied » : son tronc courbe, ses cinq palmes
			var palmier_jg := func(pied: Vector2, hauteur: float, penche: float) -> void:
				var cime_jg := pied + Vector2(penche, -hauteur) * u
				c.draw_polyline(PackedVector2Array([pied, pied + Vector2(penche * 0.2, -hauteur * 0.5) * u, cime_jg]), tronc_jg, maxf(1.5, u * 0.06), true)
				for a_jg: float in [-2.8, -2.2, -1.57, -0.94, -0.34]:
					var bout_jg := cime_jg + Vector2(cos(a_jg) * 0.3, sin(a_jg) * 0.2 + 0.1) * u
					c.draw_colored_polygon(PackedVector2Array([cime_jg + Vector2(0.0, 0.03) * u, cime_jg + Vector2(cos(a_jg) * 0.14, sin(a_jg) * 0.2 - 0.03) * u, bout_jg]), Color("2fa044"))
			palmier_jg.call(sol_jg + Vector2(-0.3, -0.42) * u, 0.4, 0.1)
			# 🌊 la cascade, qui tombe du bord gauche jusqu'en bas, et son écume
			var chute_jg := Rect2(sol_jg + Vector2(-1.6, -0.02) * u, Vector2(0.16, 0.0))
			chute_jg.size.y = r.end.y - marge_jg - chute_jg.position.y
			c.draw_rect(chute_jg, Color("8fdcff"))
			c.draw_rect(Rect2(chute_jg.position + Vector2(0.05, 0.0) * u, Vector2(u * 0.04, chute_jg.size.y)), Color.WHITE)
			for k in 3:
				c.draw_circle(Vector2(chute_jg.position.x + u * (0.0 + k * 0.08), chute_jg.end.y), u * 0.07, Color.WHITE)
			# 🏝️ l'île : sa terre, taillée en pointe dessous, et sa ligne de sol à plusieurs niveaux
			var ligne_jg := PackedVector2Array([sol_jg + Vector2(-1.5, 0.0) * u, sol_jg + Vector2(-1.17, 0.0) * u, sol_jg + Vector2(-0.55, -0.44) * u, sol_jg + Vector2(0.06, -0.44) * u, sol_jg + Vector2(0.43, 0.0) * u, sol_jg + Vector2(1.6, 0.0) * u])
			var terre_jg := ligne_jg.duplicate()
			terre_jg.append_array(PackedVector2Array([sol_jg + Vector2(1.2, 0.26) * u, sol_jg + Vector2(0.2, 0.42) * u, sol_jg + Vector2(-0.9, 0.3) * u]))
			c.draw_colored_polygon(terre_jg, Color("8a5a3a"))
			c.draw_colored_polygon(PackedVector2Array([sol_jg + Vector2(-1.5, 0.0) * u, sol_jg + Vector2(0.2, 0.0) * u, sol_jg + Vector2(0.2, 0.42) * u, sol_jg + Vector2(-0.9, 0.3) * u]), Color("5c3a26"))
			c.draw_colored_polygon(PackedVector2Array([ligne_jg[1], ligne_jg[2], ligne_jg[3], ligne_jg[4]]), Color("2f9140"))
			# 🪨 l'escalier de pierre, qui redescend du plateau
			for k in 4:
				var marche_jg := Rect2(sol_jg + Vector2(0.06 + k * 0.0925, -0.44 + k * 0.11) * u, Vector2(0.0925, 0.44 - k * 0.11) * u)
				c.draw_rect(marche_jg, Color("9a9478"))
				c.draw_rect(Rect2(marche_jg.position, Vector2(0.0925, 0.035) * u), Color("c4bea0"))
			# 🌿 l'herbe : la pente, le plateau, puis le bas de droite ; et le ruisseau du bord gauche
			c.draw_polyline(PackedVector2Array([ligne_jg[1], ligne_jg[2], ligne_jg[3]]), herbe_jg, maxf(2.0, u * 0.08), true)
			c.draw_line(ligne_jg[4], ligne_jg[5], herbe_jg, maxf(2.0, u * 0.08))
			c.draw_line(sol_jg + Vector2(-1.6, 0.0) * u, ligne_jg[1], Color("8fdcff"), maxf(2.0, u * 0.08))
			# 🌳 le grand arbre : son tronc, ses trois branches, sa ramure
			var arbre_jg := sol_jg + Vector2(0.9, 0.0) * u
			c.draw_colored_polygon(PackedVector2Array([arbre_jg + Vector2(-0.13, 0.0) * u, arbre_jg + Vector2(-0.07, -1.1) * u, arbre_jg + Vector2(0.07, -1.1) * u, arbre_jg + Vector2(0.13, 0.0) * u]), tronc_jg)
			for feuille_jg: Vector2 in [Vector2(-0.4, -1.0), Vector2(0.38, -1.02), Vector2(0.0, -1.14), Vector2(-0.75, -1.06), Vector2(0.58, -0.86)]:
				c.draw_circle(arbre_jg + feuille_jg * u, u * 0.26, Color("1e7a38"))
			for feuille_jg: Vector2 in [Vector2(-0.2, -1.1), Vector2(0.22, -1.12), Vector2(-0.6, -1.08)]:
				c.draw_circle(arbre_jg + feuille_jg * u, u * 0.17, Color("2fa044"))
			# 🪵 les trois planchers, chacun au bout de sa branche
			for plancher_jg: Vector2 in [Vector2(-0.36, -0.6), Vector2(0.4, -0.86), Vector2(-0.72, -1.02)]:
				c.draw_line(arbre_jg + Vector2(0.0, plancher_jg.y + 0.16) * u, arbre_jg + Vector2(plancher_jg.x * 0.8, plancher_jg.y + 0.04) * u, tronc_jg, maxf(1.5, u * 0.06))
				var planches_jg := Rect2(arbre_jg + Vector2(plancher_jg.x - 0.22, plancher_jg.y) * u, Vector2(0.44, 0.07) * u)
				c.draw_rect(planches_jg, Color("d9a765"))
				c.draw_rect(planches_jg, ENCRE, false, trait_jg)
			# 🌴 les palmiers du premier plan
			palmier_jg.call(sol_jg + Vector2(-0.98, -0.14) * u, 0.5, -0.12)
			palmier_jg.call(sol_jg + Vector2(1.38, 0.0) * u, 0.42, 0.05)
		"elan":
			# 💨 Des coups qui ont de l'élan : les poses d'avant restent en fantômes qui s'effacent, la batte suit la main de pose en pose, le corps s'étire en frappant, et l'adversaire s'écrase à l'impact
			var trait_el: float = maxf(1.0, u * 0.035)
			var sol_el := centre + Vector2(0.0, 0.6) * u
			c.draw_rect(Rect2(sol_el + Vector2(-1.66, 0.0) * u, Vector2(3.32, 0.08) * u), Color(0.5, 0.45, 0.78))
			c.draw_rect(Rect2(sol_el + Vector2(-1.66, 0.0) * u, Vector2(3.32, 0.03) * u), Color(0.5, 0.45, 0.78).lightened(0.3))
			# 👻 les trois poses d'avant, de plus en plus nettes : le corps, et la batte dans la main, qui se lève
			for k in 3:
				var alpha_el: float = 0.28 + k * 0.17
				var pied_el := sol_el + Vector2(-1.4 + k * 0.42, 0.0) * u
				c.draw_rect(Rect2(pied_el + Vector2(-0.2, -0.42) * u, Vector2(0.4, 0.42) * u), Color(Color("5b8cff"), alpha_el))
				var main_el := pied_el + Vector2(0.2, -0.24) * u
				var a_el: float = -2.5 + k * 0.5
				c.draw_line(main_el, main_el + Vector2(cos(a_el), sin(a_el)) * u * 0.46, Color(ACCENT, alpha_el), maxf(2.0, u * 0.08))
				c.draw_circle(main_el, u * 0.06, Color(1.0, 1.0, 1.0, alpha_el))
			# 🌀 l'arc du coup, de derrière la tête jusqu'à l'adversaire
			var frappeur_el := sol_el + Vector2(-0.02, 0.0) * u
			c.draw_arc(frappeur_el + Vector2(0.34, -0.3) * u, u * 0.62, -2.3, 0.1, 16, Color(1.0, 1.0, 1.0, 0.45), maxf(1.5, u * 0.07))
			# 🟦 le corps qui s'élance : étiré vers l'avant, plus bas, penché
			var elance_el := PackedVector2Array([frappeur_el + Vector2(-0.34, 0.0) * u, frappeur_el + Vector2(0.2, 0.0) * u, frappeur_el + Vector2(0.48, -0.36) * u, frappeur_el + Vector2(-0.06, -0.36) * u])
			c.draw_colored_polygon(elance_el, Color("5b8cff"))
			elance_el.append(elance_el[0])
			c.draw_polyline(elance_el, ENCRE, trait_el, true)
			for x_el: float in [0.2, 0.32]:
				c.draw_rect(Rect2(frappeur_el + Vector2(x_el, -0.29) * u, Vector2(0.06, 0.13) * u), Color.WHITE)
			# 🏏 la batte, dans la main, au bout du coup
			var poing_el := frappeur_el + Vector2(0.46, -0.16) * u
			c.draw_line(poing_el, poing_el + Vector2(0.4, -0.08) * u, ENCRE, maxf(3.0, u * 0.13))
			c.draw_line(poing_el, poing_el + Vector2(0.4, -0.08) * u, ACCENT, maxf(2.0, u * 0.08))
			c.draw_circle(poing_el, u * 0.07, Color.WHITE)
			# 🟥 l'adversaire, écrasé par le coup : tout mince, tout haut, les yeux en croix
			var touche_el := Rect2(sol_el + Vector2(1.16, -0.66) * u, Vector2(0.25, 0.66) * u)
			c.draw_rect(touche_el, Color("ff7a5c"))
			c.draw_rect(touche_el, ENCRE, false, trait_el)
			for y_el: float in [0.14, 0.3]:
				c.draw_line(touche_el.position + Vector2(0.06, y_el) * u, touche_el.position + Vector2(0.17, y_el + 0.08) * u, ENCRE, trait_el)
				c.draw_line(touche_el.position + Vector2(0.17, y_el) * u, touche_el.position + Vector2(0.06, y_el + 0.08) * u, ENCRE, trait_el)
			for k in 3:
				c.draw_line(sol_el + Vector2(1.47, -0.56 + k * 0.2) * u, sol_el + Vector2(1.66, -0.56 + k * 0.2) * u, Color(1.0, 1.0, 1.0, 0.7), maxf(1.0, u * 0.035))
			# 💥 l'éclat de l'impact, entre la batte et lui
			var eclat_el := PackedVector2Array()
			for k in 16:
				eclat_el.append(sol_el + Vector2(0.98, -0.34) * u + Vector2.UP.rotated(k * TAU / 16.0) * u * (0.27 if k % 2 == 0 else 0.12))
			c.draw_colored_polygon(eclat_el, Color("ffd34d"))
			c.draw_circle(sol_el + Vector2(0.98, -0.34) * u, u * 0.09, Color.WHITE)
		"decors":
			# 🏮 Des décors plus détaillés : une île à la nuit tombée, des montagnes au fond, un arbre, un buisson à baies, une lanterne allumée, trois champignons lumineux, et des oiseaux qui passent
			var trait_dc: float = maxf(1.0, u * 0.03)
			var sol_dc := centre + Vector2(0.0, 0.52) * u
			# ⛰️ les montagnes, au fond
			c.draw_colored_polygon(PackedVector2Array([sol_dc + Vector2(-1.5, 0.0) * u, sol_dc + Vector2(-0.7, -0.8) * u, sol_dc + Vector2(0.0, 0.0) * u]), Color(0.17, 0.14, 0.32))
			c.draw_colored_polygon(PackedVector2Array([sol_dc + Vector2(-0.4, 0.0) * u, sol_dc + Vector2(0.55, -1.05) * u, sol_dc + Vector2(1.5, 0.0) * u]), Color(0.21, 0.17, 0.38))
			c.draw_colored_polygon(PackedVector2Array([sol_dc + Vector2(0.37, -0.85) * u, sol_dc + Vector2(0.55, -1.05) * u, sol_dc + Vector2(0.73, -0.85) * u, sol_dc + Vector2(0.55, -0.78) * u]), Color(0.86, 0.86, 0.95))
			# 🐦 trois oiseaux, les ailes en accent
			for oiseau_dc: Vector2 in [Vector2(-1.3, -1.18), Vector2(-0.98, -1.32), Vector2(1.25, -1.24)]:
				c.draw_polyline(PackedVector2Array([sol_dc + (oiseau_dc + Vector2(-0.12, -0.03)) * u, sol_dc + (oiseau_dc + Vector2(-0.05, -0.08)) * u, sol_dc + oiseau_dc * u, sol_dc + (oiseau_dc + Vector2(0.05, -0.08)) * u, sol_dc + (oiseau_dc + Vector2(0.12, -0.03)) * u]), Color.WHITE, maxf(1.0, u * 0.035), true)
			# 🏝️ l'île : sa terre en pointe, son herbe
			c.draw_colored_polygon(PackedVector2Array([sol_dc + Vector2(-1.55, 0.04) * u, sol_dc + Vector2(1.55, 0.04) * u, sol_dc + Vector2(0.9, 0.3) * u, sol_dc + Vector2(-0.1, 0.4) * u, sol_dc + Vector2(-1.0, 0.28) * u]), Color("7a5236"))
			c.draw_rect(Rect2(sol_dc + Vector2(-1.6, 0.0) * u, Vector2(3.2, 0.1) * u), Color("5fb33f"))
			c.draw_rect(Rect2(sol_dc + Vector2(-1.6, 0.0) * u, Vector2(3.2, 0.04) * u), Color("8fd45a"))
			# 🌳 l'arbre : son tronc, ses trois boules de feuilles
			c.draw_rect(Rect2(sol_dc + Vector2(-1.25, -0.5) * u, Vector2(0.12, 0.5) * u), Color("6f4c30"))
			for feuille_dc: Vector2 in [Vector2(-1.36, -0.62), Vector2(-1.02, -0.62), Vector2(-1.19, -0.84)]:
				c.draw_circle(sol_dc + feuille_dc * u, u * 0.24, Color("2f9140"))
			c.draw_circle(sol_dc + Vector2(-1.25, -0.88) * u, u * 0.12, Color("4cbb4c"))
			# 🌿 le buisson et ses baies rouges
			for feuille_dc: Vector2 in [Vector2(-0.66, -0.1), Vector2(-0.46, -0.16), Vector2(-0.27, -0.09)]:
				c.draw_circle(sol_dc + feuille_dc * u, u * 0.15, Color("3aa64a"))
			for baie_dc: Vector2 in [Vector2(-0.62, -0.15), Vector2(-0.42, -0.22), Vector2(-0.3, -0.1)]:
				c.draw_circle(sol_dc + baie_dc * u, u * 0.035, Color("e5484d"))
			# 🏮 la lanterne : son halo, son poteau, sa potence, sa cage et sa flamme
			var lanterne_dc := sol_dc + Vector2(0.3, -0.52) * u
			c.draw_circle(lanterne_dc, u * 0.36, Color(1.0, 0.82, 0.4, 0.14))
			c.draw_circle(lanterne_dc, u * 0.23, Color(1.0, 0.82, 0.4, 0.2))
			c.draw_line(sol_dc + Vector2(0.08, 0.0) * u, sol_dc + Vector2(0.08, -0.76) * u, ENCRE.lightened(0.35), maxf(1.5, u * 0.05))
			c.draw_line(sol_dc + Vector2(0.06, -0.76) * u, sol_dc + Vector2(0.3, -0.76) * u, ENCRE.lightened(0.35), maxf(1.5, u * 0.05))
			c.draw_line(sol_dc + Vector2(0.3, -0.76) * u, lanterne_dc + Vector2(0.0, -0.12) * u, ENCRE.lightened(0.35), maxf(1.0, u * 0.025))
			var cage_dc := Rect2(lanterne_dc + Vector2(-0.09, -0.12) * u, Vector2(0.18, 0.24) * u)
			c.draw_rect(cage_dc, Color("ffd34d"))
			c.draw_rect(Rect2(cage_dc.position + Vector2(0.05, 0.07) * u, Vector2(0.08, 0.12) * u), Color("fff6d6"))
			c.draw_rect(cage_dc, Color("e5484d"), false, maxf(1.0, u * 0.035))
			# 🍄 les trois champignons lumineux : le halo, le pied, le chapeau turquoise
			for k in 3:
				var taille_dc: float = [0.15, 0.21, 0.12][k]
				var champi_dc := sol_dc + Vector2(0.86 + k * 0.26, 0.0) * u
				var chapeau_dc := champi_dc + Vector2(0.0, -taille_dc * 1.1) * u
				c.draw_circle(chapeau_dc, u * taille_dc * 1.5, Color(0.31, 0.88, 0.85, 0.16))
				c.draw_rect(Rect2(champi_dc + Vector2(-taille_dc * 0.2, -taille_dc * 1.1) * u, Vector2(taille_dc * 0.4, taille_dc * 1.1) * u), Color("f4ead8"))
				var dome_dc := PackedVector2Array()
				for m in 9:
					dome_dc.append(chapeau_dc + Vector2(cos(PI + m * PI / 8.0), sin(PI + m * PI / 8.0) * 0.8) * u * taille_dc * 0.75)
				c.draw_colored_polygon(dome_dc, Color("4fe0d8"))
				dome_dc.append(dome_dc[0])
				c.draw_polyline(dome_dc, ENCRE, trait_dc, true)
				c.draw_circle(chapeau_dc + Vector2(-0.2, -0.3) * u * taille_dc, u * taille_dc * 0.13, Color.WHITE)
		"ruines_celestes":
			# 🏛️ Les Ruines célestes : une aube pâle au-dessus d'une mer de nuages, trois îlots de marbre séparés par des vides, la colonne brisée au milieu, les deux dalles dorées qui montent et descendent dans les vides, et un bot qui saute par-dessus
			var trait_rc: float = maxf(1.0, u * 0.03)
			var marbre_rc := Color("ece6f2")
			var roche_rc := Color("8a6a55")
			var lierre_rc := Color("5fb33f")
			# 🌅 l'aube : un ciel lavande, de plus en plus pêche vers les nuages
			var marge_rc: float = minf(10.0, r.size.y * 0.12)
			var ciel_rc := StyleBoxFlat.new()
			ciel_rc.bg_color = Color("56529c")
			ciel_rc.set_corner_radius_all(10)
			ciel_rc.draw(c.get_canvas_item(), r)
			var bas_rc: float = r.end.y - marge_rc
			for k in 12:
				var haut_rc: float = lerpf(r.position.y + marge_rc, bas_rc, k / 12.0)
				c.draw_rect(Rect2(r.position.x, haut_rc, r.size.x, bas_rc - haut_rc), Color(1.0, 0.76, 0.6, 0.06))
			# ☁️ la mer de nuages, tout en bas : une nappe arrondie et ses bosses
			var nappe_rc := StyleBoxFlat.new()
			nappe_rc.bg_color = Color("f6eef0")
			nappe_rc.corner_radius_bottom_left = 10
			nappe_rc.corner_radius_bottom_right = 10
			nappe_rc.draw(c.get_canvas_item(), Rect2(r.position.x, r.end.y - u * 0.24, r.size.x, u * 0.24))
			var bosses_rc: int = int(r.size.x / (u * 0.4))
			for k in bosses_rc:
				var rayon_rc: float = u * (0.2 if k % 2 == 0 else 0.14)
				c.draw_circle(Vector2(r.position.x + (k + 0.5) * r.size.x / bosses_rc, r.end.y - u * 0.24), rayon_rc, Color("f6eef0"))
			# 🏛️ une colonne de marbre, plantée en « pied » : son socle, son fût cannelé, puis son chapiteau, ou sa cassure en dents si elle est brisée
			var colonne_rc := func(pied: Vector2, hauteur: float, brisee: bool) -> void:
				var fut_rc := PackedVector2Array([pied + Vector2(-0.075, 0.0) * u, pied + Vector2(-0.075 * u, -hauteur), pied + Vector2(0.075 * u, -hauteur), pied + Vector2(0.075, 0.0) * u])
				if brisee:
					fut_rc = PackedVector2Array([pied + Vector2(-0.075, 0.0) * u, pied + Vector2(-0.075 * u, -hauteur), pied + Vector2(-0.02 * u, -hauteur + u * 0.1), pied + Vector2(0.03 * u, -hauteur + u * 0.03), pied + Vector2(0.075 * u, -hauteur + u * 0.16), pied + Vector2(0.075, 0.0) * u])
				c.draw_colored_polygon(fut_rc, marbre_rc)
				c.draw_line(pied + Vector2(0.03 * u, -u * 0.04), pied + Vector2(0.03 * u, -hauteur + u * 0.2), marbre_rc.darkened(0.22), maxf(1.0, u * 0.03))
				fut_rc.append(fut_rc[0])
				c.draw_polyline(fut_rc, ENCRE, trait_rc, true)
				var socle_rc := Rect2(pied + Vector2(-0.12, -0.06) * u, Vector2(0.24, 0.06) * u)
				c.draw_rect(socle_rc, marbre_rc.darkened(0.12))
				c.draw_rect(socle_rc, ENCRE, false, trait_rc)
				if not brisee:
					var chapiteau_rc := Rect2(pied + Vector2(-0.12 * u, -hauteur - u * 0.06), Vector2(0.24, 0.07) * u)
					c.draw_rect(chapiteau_rc, marbre_rc)
					c.draw_rect(chapiteau_rc, ENCRE, false, trait_rc)
			# 🏝️ les trois îlots : leur dessous de roche taillé en pointe, leur dalle de marbre, un brin de lierre qui pend
			var sol_rc := centre + Vector2(0.0, 0.3) * u
			for k in 3:
				var demi_rc: float = 0.42 if k == 1 else 0.36
				var ilot_rc := sol_rc + Vector2((k - 1) * 1.2, 0.0) * u
				c.draw_colored_polygon(PackedVector2Array([ilot_rc + Vector2(-demi_rc, 0.08) * u, ilot_rc + Vector2(demi_rc, 0.08) * u, ilot_rc + Vector2(demi_rc * 0.45, 0.36) * u, ilot_rc + Vector2(0.05, 0.52) * u, ilot_rc + Vector2(-demi_rc * 0.6, 0.34) * u]), roche_rc)
				c.draw_colored_polygon(PackedVector2Array([ilot_rc + Vector2(-demi_rc, 0.08) * u, ilot_rc + Vector2(0.05, 0.08) * u, ilot_rc + Vector2(0.05, 0.52) * u, ilot_rc + Vector2(-demi_rc * 0.6, 0.34) * u]), roche_rc.darkened(0.25))
				c.draw_rect(Rect2(ilot_rc + Vector2(-demi_rc - 0.04, 0.0) * u, Vector2(demi_rc * 2.0 + 0.08, 0.12) * u), marbre_rc.darkened(0.2))
				c.draw_rect(Rect2(ilot_rc + Vector2(-demi_rc - 0.04, 0.0) * u, Vector2(demi_rc * 2.0 + 0.08, 0.05) * u), marbre_rc)
				c.draw_rect(Rect2(ilot_rc + Vector2(demi_rc * (0.5 if k == 0 else -0.8), 0.03) * u, Vector2(0.07, 0.24) * u), lierre_rc)
				c.draw_rect(Rect2(ilot_rc + Vector2(demi_rc * (0.5 if k == 0 else -0.8) + 0.07, 0.03) * u, Vector2(0.05, 0.13) * u), lierre_rc.lightened(0.25))
			# 🏛️ les ruines : une colonne entière à gauche, la colonne brisée au milieu et son tambour tombé, un portique à droite
			colonne_rc.call(sol_rc + Vector2(-1.3, 0.0) * u, u * 0.56, false)
			colonne_rc.call(sol_rc + Vector2(1.04, 0.0) * u, u * 0.42, false)
			colonne_rc.call(sol_rc + Vector2(1.38, 0.0) * u, u * 0.42, false)
			var linteau_rc := Rect2(sol_rc + Vector2(0.88, -0.58) * u, Vector2(0.66, 0.1) * u)
			c.draw_rect(linteau_rc, marbre_rc)
			c.draw_rect(linteau_rc, ENCRE, false, trait_rc)
			c.draw_set_transform(sol_rc + Vector2(-0.24, -0.05) * u, -0.2, Vector2.ONE)
			c.draw_rect(Rect2(Vector2(-0.1, -0.06) * u, Vector2(0.2, 0.12) * u), marbre_rc.darkened(0.1))
			c.draw_rect(Rect2(Vector2(-0.1, -0.06) * u, Vector2(0.2, 0.12) * u), ENCRE, false, trait_rc)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			colonne_rc.call(sol_rc + Vector2(0.06, 0.0) * u, u * 0.72, true)
			# 🟨 les deux dalles dorées, chacune sur son rail en pointillé au-dessus d'un vide : celle de gauche monte, celle de droite descend
			for k in 2:
				var sens_rc: float = -1.0 if k == 0 else 1.0
				var dalle_rc := sol_rc + Vector2(-0.81 if k == 0 else 0.81, -0.5 if k == 0 else -0.08) * u
				c.draw_dashed_line(Vector2(dalle_rc.x, sol_rc.y - u * 0.78), Vector2(dalle_rc.x, sol_rc.y + u * 0.16), Color(1.0, 1.0, 1.0, 0.35), maxf(1.0, u * 0.025), u * 0.07)
				var plaque_rc := Rect2(dalle_rc + Vector2(-0.19, -0.05) * u, Vector2(0.38, 0.1) * u)
				c.draw_rect(plaque_rc, ACCENT)
				c.draw_rect(Rect2(plaque_rc.position, Vector2(0.38, 0.04) * u), Color("ffe9a8"))
				c.draw_rect(plaque_rc, ENCRE, false, trait_rc)
				var fleche_rc := dalle_rc + Vector2(0.0, sens_rc * 0.2) * u
				c.draw_colored_polygon(PackedVector2Array([fleche_rc + Vector2(-0.09, 0.0) * u, fleche_rc + Vector2(0.09, 0.0) * u, fleche_rc + Vector2(0.0, sens_rc * 0.11) * u]), Color("ffe9a8"))
			# 🤖 le bot qui saute le vide de droite : sa trajectoire en pointillé, puis lui, en l'air
			var saut_rc := PackedVector2Array()
			for k in 9:
				var t_rc: float = k / 8.0
				saut_rc.append(sol_rc + Vector2(lerpf(0.3, 0.74, t_rc), -0.06 - 0.76 * sin(t_rc * PI * 0.5)) * u)
			for k in 4:
				c.draw_line(saut_rc[k * 2], saut_rc[k * 2 + 1], Color(1.0, 1.0, 1.0, 0.75), maxf(1.0, u * 0.035))
			var bot_rc := Rect2(sol_rc + Vector2(0.52, -1.06) * u, Vector2(0.26, 0.26) * u)
			c.draw_line(bot_rc.position + Vector2(0.13, 0.0) * u, bot_rc.position + Vector2(0.13, -0.09) * u, ENCRE, maxf(1.0, u * 0.04))
			c.draw_circle(bot_rc.position + Vector2(0.13, -0.1) * u, u * 0.045, Color("e5484d"))
			c.draw_rect(bot_rc, Color("9aa3b5"))
			c.draw_rect(bot_rc, ENCRE, false, trait_rc)
			c.draw_rect(Rect2(bot_rc.position + Vector2(0.06, 0.07) * u, Vector2(0.2, 0.09) * u), ENCRE)
			for x_rc: float in [0.1, 0.19]:
				c.draw_rect(Rect2(bot_rc.position + Vector2(x_rc, 0.09) * u, Vector2(0.045, 0.05) * u), Color("4fe0d8"))
		"bot_public":
			# ⏳ Personne ? Un bot prend la place : le joueur attend sur le quai, le sablier de 5 minutes s'est vidé, et dans la case en pointillé de l'adversaire qui n'est jamais venu se tient un bot, une étiquette de vrai pseudo au-dessus de la tête
			var police_bp := ThemeDB.fallback_font
			var trait_bp: float = maxf(1.0, u * 0.035)
			var acier_bp := Color(0.5, 0.45, 0.78)
			var quai_bp := centre + Vector2(0.0, 0.72) * u
			# 🛤️ le quai d'attente
			c.draw_rect(Rect2(quai_bp + Vector2(-1.62, 0.0) * u, Vector2(3.24, 0.08) * u), acier_bp)
			c.draw_rect(Rect2(quai_bp + Vector2(-1.62, 0.0) * u, Vector2(3.24, 0.03) * u), acier_bp.lightened(0.3))
			# 🟦 le joueur, à gauche, qui regarde le sablier ; ses trois points d'attente dans une bulle
			var joueur_bp := Rect2(quai_bp + Vector2(-1.42, -0.5) * u, Vector2(0.5, 0.5) * u)
			c.draw_rect(joueur_bp, Color("5b8cff"))
			c.draw_rect(joueur_bp, ENCRE, false, trait_bp)
			for x_bp: float in [0.04, 0.16]:
				c.draw_rect(Rect2(joueur_bp.get_center() + Vector2(x_bp, -0.17) * u, Vector2(0.07, 0.15) * u), Color.WHITE)
			var bulle_bp := StyleBoxFlat.new()
			bulle_bp.bg_color = Color.WHITE
			bulle_bp.set_corner_radius_all(int(u * 0.12))
			var cadre_bp := Rect2(joueur_bp.position + Vector2(0.0, -0.4) * u, Vector2(0.5, 0.24) * u)
			bulle_bp.draw(c.get_canvas_item(), cadre_bp)
			c.draw_colored_polygon(PackedVector2Array([cadre_bp.position + Vector2(0.12, 0.22) * u, cadre_bp.position + Vector2(0.26, 0.22) * u, cadre_bp.position + Vector2(0.15, 0.33) * u]), Color.WHITE)
			for k in 3:
				c.draw_circle(cadre_bp.position + Vector2(0.13 + k * 0.12, 0.12) * u, u * 0.035, ENCRE)
			# ⏳ le sablier de 5 minutes, vide en haut, tout son sable doré en bas
			var sablier_bp := centre + Vector2(-0.12, 0.0) * u
			var haut_bp: float = -0.42
			var bas_bp: float = 0.64
			var noeud_bp := sablier_bp + Vector2(0.0, (haut_bp + bas_bp) * 0.5) * u
			var verre_bp := PackedVector2Array([sablier_bp + Vector2(-0.32, haut_bp) * u, sablier_bp + Vector2(0.32, haut_bp) * u, noeud_bp + Vector2(0.04, 0.0) * u, sablier_bp + Vector2(0.32, bas_bp) * u, sablier_bp + Vector2(-0.32, bas_bp) * u, noeud_bp + Vector2(-0.04, 0.0) * u])
			c.draw_colored_polygon(PackedVector2Array([verre_bp[0], verre_bp[1], verre_bp[2], verre_bp[5]]), Color(0.75, 0.9, 1.0, 0.22))
			c.draw_colored_polygon(PackedVector2Array([verre_bp[5], verre_bp[2], verre_bp[3], verre_bp[4]]), Color(0.75, 0.9, 1.0, 0.22))
			c.draw_colored_polygon(PackedVector2Array([sablier_bp + Vector2(-0.32, bas_bp) * u, sablier_bp + Vector2(-0.2, bas_bp - 0.22) * u, sablier_bp + Vector2(0.0, bas_bp - 0.38) * u, sablier_bp + Vector2(0.2, bas_bp - 0.22) * u, sablier_bp + Vector2(0.32, bas_bp) * u]), ACCENT)
			c.draw_line(noeud_bp, sablier_bp + Vector2(0.0, bas_bp - 0.36) * u, ACCENT, maxf(1.0, u * 0.03))
			verre_bp.append(verre_bp[0])
			c.draw_polyline(verre_bp, ENCRE, trait_bp, true)
			for y_bp: float in [haut_bp - 0.09, bas_bp]:
				var barre_bp := Rect2(sablier_bp + Vector2(-0.4, y_bp) * u, Vector2(0.8, 0.09) * u)
				c.draw_rect(barre_bp, Color("c98a1e"))
				c.draw_rect(barre_bp, ENCRE, false, trait_bp)
			var corps_bp: int = maxi(9, int(u * 0.3))
			c.draw_string(police_bp, sablier_bp + Vector2(-0.7, haut_bp - 0.2) * u, "5 min", HORIZONTAL_ALIGNMENT_CENTER, u * 1.4, corps_bp, Color("ffe9a8"))
			# 🔲 la case de l'adversaire attendu, en pointillé : personne n'est venu
			var case_bp := Rect2(quai_bp + Vector2(0.78, -0.66) * u, Vector2(0.66, 0.66) * u)
			var coins_bp: Array[Vector2] = [case_bp.position, Vector2(case_bp.end.x, case_bp.position.y), case_bp.end, Vector2(case_bp.position.x, case_bp.end.y)]
			for k in 3:
				c.draw_dashed_line(coins_bp[(k + 3) % 4], coins_bp[k], Color(1.0, 1.0, 1.0, 0.6), maxf(1.0, u * 0.03), u * 0.09)
			# 🤖 le bot qui prend la place : son antenne, sa visière et ses deux yeux turquoise
			var robot_bp := Rect2(quai_bp + Vector2(0.87, -0.5) * u, Vector2(0.5, 0.5) * u)
			c.draw_line(robot_bp.position + Vector2(0.25, 0.0) * u, robot_bp.position + Vector2(0.25, -0.13) * u, ENCRE, maxf(1.5, u * 0.05))
			c.draw_circle(robot_bp.position + Vector2(0.25, -0.15) * u, u * 0.06, Color("e5484d"))
			c.draw_rect(robot_bp, Color("9aa3b5"))
			c.draw_rect(Rect2(robot_bp.position + Vector2(0.0, 0.38) * u, Vector2(0.5, 0.12) * u), Color("7a8398"))
			c.draw_rect(robot_bp, ENCRE, false, trait_bp)
			c.draw_rect(Rect2(robot_bp.position + Vector2(0.0, 0.1) * u, Vector2(0.4, 0.17) * u), ENCRE)
			for x_bp: float in [0.06, 0.22]:
				c.draw_rect(Rect2(robot_bp.position + Vector2(x_bp, 0.14) * u, Vector2(0.08, 0.09) * u), Color("4fe0d8"))
			# 🏷️ son étiquette de pseudo, comme celle d'un vrai joueur : la pastille verte « en ligne » et le nom
			var etiquette_bp := StyleBoxFlat.new()
			etiquette_bp.bg_color = ENCRE
			etiquette_bp.border_color = ACCENT
			etiquette_bp.set_border_width_all(int(maxf(1.0, u * 0.035)))
			etiquette_bp.set_corner_radius_all(int(u * 0.1))
			var nom_bp := Rect2(quai_bp + Vector2(0.62, -1.24) * u, Vector2(1.0, 0.3) * u)
			etiquette_bp.draw(c.get_canvas_item(), nom_bp)
			c.draw_circle(nom_bp.position + Vector2(0.15, 0.15) * u, u * 0.06, Color("5bffb0"))
			c.draw_rect(Rect2(nom_bp.position + Vector2(0.28, 0.1) * u, Vector2(0.36, 0.1) * u), Color.WHITE)
			c.draw_rect(Rect2(nom_bp.position + Vector2(0.68, 0.1) * u, Vector2(0.2, 0.1) * u), ACCENT)
		"ile_cristal":
			# 💎 L'Île de cristal : un crépuscule rose qui monte de l'horizon, l'île d'ardoise et ses grappes de cristaux violets et turquoise, les trois plateformes en triangle, et le cristal géant qui flotte, penché, dans son halo
			var trait_c: float = maxf(1.0, u * 0.03)
			var violet_c := Color("9a5cff")
			var turquoise_c := Color("4fe0d8")
			var ardoise_c := Color("5a4fa8")
			# 🌇 le crépuscule : des bandes roses de plus en plus claires vers l'horizon
			var horizon_c: float = centre.y + u * 0.42
			var marge_c: float = minf(10.0, r.size.y * 0.12)
			var ciel_c := StyleBoxFlat.new()
			ciel_c.bg_color = Color("38224f")
			ciel_c.set_corner_radius_all(10)
			ciel_c.draw(c.get_canvas_item(), r)
			for k in 12:
				var haut_c: float = lerpf(r.position.y + marge_c, horizon_c, k / 12.0)
				c.draw_rect(Rect2(r.position.x, haut_c, r.size.x, horizon_c - haut_c), Color(1.0, 0.5, 0.74, 0.065))
			c.draw_rect(Rect2(r.position.x, horizon_c, r.size.x, r.end.y - marge_c - horizon_c), Color(0.3, 0.17, 0.5, 0.6))
			# 🔷 un cristal : un prisme pointu, sa facette claire à gauche, planté en « pied » et penché de « angle »
			var cristal_c := func(pied: Vector2, hauteur: float, largeur: float, angle: float, teinte: Color) -> void:
				c.draw_set_transform(pied, angle, Vector2.ONE)
				var prisme_c := PackedVector2Array([Vector2(-largeur * 0.5, 0.0), Vector2(-largeur * 0.5, -hauteur * 0.62), Vector2(0.0, -hauteur), Vector2(largeur * 0.5, -hauteur * 0.62), Vector2(largeur * 0.5, 0.0)])
				c.draw_colored_polygon(prisme_c, teinte)
				c.draw_colored_polygon(PackedVector2Array([prisme_c[0], prisme_c[1], prisme_c[2], Vector2(0.0, 0.0)]), teinte.lightened(0.35))
				prisme_c.append(prisme_c[0])
				c.draw_polyline(prisme_c, ENCRE, trait_c, true)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 🏝️ l'île d'ardoise : son dessous taillé en pointe, son plateau plus clair
			var sol_c := centre + Vector2(0.0, 0.52) * u
			c.draw_colored_polygon(PackedVector2Array([sol_c + Vector2(-1.5, 0.08) * u, sol_c + Vector2(1.5, 0.08) * u, sol_c + Vector2(0.8, 0.34) * u, sol_c + Vector2(0.15, 0.46) * u, sol_c + Vector2(-0.9, 0.32) * u]), ardoise_c.darkened(0.45))
			c.draw_rect(Rect2(sol_c + Vector2(-1.56, 0.0) * u, Vector2(3.12, 0.13) * u), ardoise_c)
			c.draw_rect(Rect2(sol_c + Vector2(-1.56, 0.0) * u, Vector2(3.12, 0.045) * u), ardoise_c.lightened(0.3))
			# 🟪 les trois plateformes, en triangle
			for place_c: Vector2 in [Vector2(-0.72, -0.12), Vector2(0.72, -0.12), Vector2(0.0, -0.6)]:
				var dalle_c := centre + place_c * u
				c.draw_colored_polygon(PackedVector2Array([dalle_c + Vector2(-0.36, 0.04) * u, dalle_c + Vector2(0.36, 0.04) * u, dalle_c + Vector2(0.12, 0.17) * u, dalle_c + Vector2(-0.16, 0.15) * u]), ardoise_c.darkened(0.45))
				c.draw_rect(Rect2(dalle_c + Vector2(-0.4, -0.04) * u, Vector2(0.8, 0.09) * u), ardoise_c.lightened(0.3))
			# 💠 les grappes de cristaux, plantées sur l'île : un grand au milieu, deux petits penchés
			var grappes_c: Array[float] = [-1.2, -0.3, 0.45, 1.25]
			for k in 4:
				var grappe_c := sol_c + Vector2(grappes_c[k], 0.02) * u
				var grand_c: Color = violet_c if k % 2 == 0 else turquoise_c
				var petit_c: Color = turquoise_c if k % 2 == 0 else violet_c
				var taille_c: float = (0.38 if k % 2 == 0 else 0.29) * u
				c.draw_circle(grappe_c + Vector2(0.0, -taille_c * 0.5), taille_c * 0.7, Color(grand_c, 0.16))
				cristal_c.call(grappe_c + Vector2(-0.1, 0.0) * u, taille_c * 0.55, u * 0.1, -0.6, petit_c)
				cristal_c.call(grappe_c + Vector2(0.1, 0.0) * u, taille_c * 0.62, u * 0.1, 0.55, petit_c)
				cristal_c.call(grappe_c, taille_c, u * 0.15, 0.0, grand_c)
			# 🔮 le cristal géant, qui flotte en haut à gauche : son halo, ses deux éclats, ses étincelles
			var geant_c := centre + Vector2(-1.48, -0.16) * u
			c.draw_circle(geant_c + Vector2(0.1, -0.42) * u, u * 0.4, Color(turquoise_c, 0.12))
			c.draw_circle(geant_c + Vector2(0.1, -0.42) * u, u * 0.27, Color(turquoise_c, 0.14))
			cristal_c.call(geant_c, u * 0.78, u * 0.26, 0.22, turquoise_c)
			c.draw_set_transform(geant_c, 0.22, Vector2.ONE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-0.13, 0.0) * u, Vector2(0.13, 0.0) * u, Vector2(0.0, 0.2) * u]), turquoise_c.darkened(0.25))
			c.draw_polyline(PackedVector2Array([Vector2(-0.13, 0.0) * u, Vector2(0.0, 0.2) * u, Vector2(0.13, 0.0) * u]), ENCRE, trait_c, true)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			cristal_c.call(geant_c + Vector2(0.42, -0.02) * u, u * 0.26, u * 0.09, -0.3, violet_c)
			for k in 7:
				var eclat_c := centre + Vector2(-1.5 + fposmod(k * 0.53, 3.0), -0.8 + fposmod(k * 0.37, 1.1)) * u
				c.draw_rect(Rect2(eclat_c, Vector2.ONE * maxf(1.5, u * 0.045)), Color(0.85, 1.0, 1.0, 0.9))
		"maj_rapide":
			# ⚡ Plus rien à déballer : le carton, ouvert et vide, reste sur son étagère ; le jeu (sa gemme aux six couleurs) file tout seul, sans emballage, droit vers le cube qui l'attend sur son île, et la coche verte dit que c'est déjà installé
			var trait_m: float = maxf(1.0, u * 0.035)
			# 🪜 l'étagère de l'entrepôt, où le carton est resté
			c.draw_rect(Rect2(centre + Vector2(-1.74, 0.76) * u, Vector2(1.3, 0.07) * u), Color(0.5, 0.45, 0.78))
			# 📦 le carton vide : ses deux rabats ouverts, son fond sombre, son ruban défait qui pend
			var carton_m := Rect2(centre + Vector2(-1.5, 0.26) * u, Vector2(0.8, 0.5) * u)
			var kraft_m := Color("a57c52")
			for s_m: float in [-1.0, 1.0]:
				var coin_m := Vector2(carton_m.get_center().x + s_m * carton_m.size.x * 0.5, carton_m.position.y)
				var rabat_m := PackedVector2Array([coin_m, coin_m + Vector2(-s_m * 0.2, 0.0) * u, coin_m + Vector2(s_m * 0.04, -0.3) * u, coin_m + Vector2(s_m * 0.22, -0.24) * u])
				c.draw_colored_polygon(rabat_m, kraft_m.lightened(0.12))
				rabat_m.append(rabat_m[0])
				c.draw_polyline(rabat_m, ENCRE, trait_m, true)
			c.draw_rect(carton_m, kraft_m)
			c.draw_rect(Rect2(carton_m.position, Vector2(0.8, 0.13) * u), Color(0.06, 0.04, 0.12))
			c.draw_rect(Rect2(carton_m.position + Vector2(0.34, 0.13) * u, Vector2(0.12, 0.37) * u), kraft_m.lightened(0.22))
			c.draw_rect(carton_m, ENCRE, false, trait_m)
			# 💨 les traits de vitesse : le jeu passe au-dessus du carton sans s'y arrêter
			var gemme_m := centre + Vector2(0.16, -0.36) * u
			c.draw_set_transform(gemme_m, 0.16, Vector2.ONE)
			var debuts_m: Array[float] = [-1.25, -1.6, -1.4, -1.1]
			for k in 4:
				var haut_m: float = (k - 1.5) * 0.17 * u
				c.draw_line(Vector2(debuts_m[k] * u, haut_m), Vector2(-0.95 * u, haut_m), Color(1.0, 1.0, 1.0, 0.22), maxf(1.5, u * 0.05))
				c.draw_line(Vector2(-0.95 * u, haut_m), Vector2(-0.5 * u, haut_m), Color(1.0, 1.0, 1.0, 0.75) if k % 2 == 0 else ACCENT, maxf(1.5, u * 0.05))
			# 💎 le jeu lui-même, sans emballage : la gemme de son icône
			var faces_m: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.6, -0.4), Vector2(0.5, 0.6), Vector2(0.0, 1.0), Vector2(-0.5, 0.6), Vector2(-0.6, -0.4)]
			var tour_m := PackedVector2Array()
			for face_m in faces_m:
				tour_m.append(face_m * u * 0.42)
			for k in 6:
				c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tour_m[k], tour_m[(k + 1) % 6]]), Color.from_hsv(k / 6.0, 0.7, 1.0))
			tour_m.append(tour_m[0])
			c.draw_polyline(tour_m, ENCRE, trait_m, true)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 🏝️ l'île du joueur, à droite
			var pied_m := centre + Vector2(1.12, 0.48) * u
			c.draw_colored_polygon(PackedVector2Array([pied_m + Vector2(-0.44, 0.06) * u, pied_m + Vector2(0.44, 0.06) * u, pied_m + Vector2(0.2, 0.3) * u, pied_m + Vector2(0.06, 0.44) * u, pied_m + Vector2(-0.3, 0.28) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(pied_m + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.13) * u), Color("5fb33f"))
			c.draw_rect(Rect2(pied_m + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.045) * u), Color("9be36a"))
			# 🟦 le cube, les yeux tournés vers le jeu qui arrive
			var cube_m := Rect2(pied_m + Vector2(-0.2, -0.46) * u, Vector2(0.46, 0.46) * u)
			c.draw_rect(cube_m, Color("5b8cff"))
			c.draw_rect(cube_m, ENCRE, false, trait_m)
			for x_m: float in [-0.17, -0.03]:
				c.draw_rect(Rect2(cube_m.get_center() + Vector2(u * x_m, -u * 0.17), Vector2(u * 0.07, u * 0.15)), Color.WHITE)
			# ✅ la coche : déjà installé, rien à ouvrir
			var coche_m := pied_m + Vector2(0.36, -0.78) * u
			c.draw_circle(coche_m, u * 0.2, ENCRE)
			c.draw_circle(coche_m, u * 0.2 - trait_m, Color("5bffb0"))
			c.draw_polyline(PackedVector2Array([coche_m + Vector2(-0.09, 0.0) * u, coche_m + Vector2(-0.02, 0.07) * u, coche_m + Vector2(0.1, -0.07) * u]), ENCRE, maxf(1.5, u * 0.055), true)
		"parrainage_20":
			# ⚖️ Un ami vaut une victoire : une balance bien droite, deux amis sur un plateau, la coupe d'une victoire en ligne sur l'autre, et au pivot la pièce qui donne le montant (lu dans Partie.PIECES_PARRAINAGE)
			var police_p := ThemeDB.fallback_font
			var trait_p: float = maxf(1.0, u * 0.035)
			var acier_p := Color(0.5, 0.45, 0.78)
			var pivot_p := centre + Vector2(0.0, -0.42) * u
			# 🗼 le pied, le mât et le fléau, parfaitement à l'horizontale
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-0.4, 0.9) * u, centre + Vector2(0.4, 0.9) * u, centre + Vector2(0.16, 0.7) * u, centre + Vector2(-0.16, 0.7) * u]), acier_p)
			c.draw_rect(Rect2(centre + Vector2(-0.05, -0.42) * u, Vector2(0.1, 1.17) * u), acier_p)
			c.draw_rect(Rect2(pivot_p + Vector2(-1.2, -0.045) * u, Vector2(2.4, 0.09) * u), acier_p.lightened(0.18))
			var robes_p: Array[Color] = [Color("ff6a3d"), Color("5b8cff")]
			for cote_p: float in [-1.0, 1.0]:
				var bout_p := pivot_p + Vector2(cote_p * 1.15, 0.0) * u
				var plateau_p := bout_p + Vector2(0.0, 0.86) * u
				# ⛓️ les deux fils du plateau
				for s_p: float in [-1.0, 1.0]:
					c.draw_line(bout_p, plateau_p + Vector2(s_p * 0.45, 0.0) * u, Color(1.0, 1.0, 1.0, 0.55), maxf(1.0, u * 0.025))
				c.draw_circle(bout_p, u * 0.07, acier_p.lightened(0.4))
				# 🥣 le plateau
				c.draw_colored_polygon(PackedVector2Array([plateau_p + Vector2(-0.5, 0.0) * u, plateau_p + Vector2(0.5, 0.0) * u, plateau_p + Vector2(0.28, 0.15) * u, plateau_p + Vector2(-0.28, 0.15) * u]), acier_p)
				c.draw_rect(Rect2(plateau_p + Vector2(-0.5, 0.0) * u, Vector2(1.0, 0.05) * u), acier_p.lightened(0.3))
				if cote_p < 0.0:
					# 🟧 deux amis, côte à côte, qui se regardent
					for k in 2:
						var ami_p := Rect2(plateau_p + Vector2(-0.3 + k * 0.32, -0.28) * u, Vector2(0.28, 0.28) * u)
						c.draw_rect(ami_p, robes_p[k])
						c.draw_rect(ami_p, ENCRE, false, trait_p)
						for x_p: float in [-0.02, 0.06]:
							var oeil_p: float = x_p if k == 0 else -x_p - 0.045
							c.draw_rect(Rect2(ami_p.get_center() + Vector2(u * oeil_p, -u * 0.09), Vector2(u * 0.045, u * 0.1)), Color.WHITE)
				else:
					# 🏆 la coupe d'une victoire en ligne : son socle, sa tige, ses deux anses
					c.draw_rect(Rect2(plateau_p + Vector2(-0.17, -0.08) * u, Vector2(0.34, 0.08) * u), Color("c98a1e"))
					c.draw_rect(Rect2(plateau_p + Vector2(-0.04, -0.2) * u, Vector2(0.08, 0.13) * u), Color("c98a1e"))
					for s_p: float in [-1.0, 1.0]:
						c.draw_arc(plateau_p + Vector2(s_p * 0.18, -0.35) * u, u * 0.075, 0.0, TAU, 12, ACCENT, maxf(1.5, u * 0.045), true)
					var coupe_p := PackedVector2Array([plateau_p + Vector2(-0.2, -0.46) * u, plateau_p + Vector2(0.2, -0.46) * u, plateau_p + Vector2(0.15, -0.27) * u, plateau_p + Vector2(0.06, -0.19) * u, plateau_p + Vector2(-0.06, -0.19) * u, plateau_p + Vector2(-0.15, -0.27) * u])
					c.draw_colored_polygon(coupe_p, ACCENT)
					c.draw_colored_polygon(PackedVector2Array([coupe_p[0], coupe_p[0] + Vector2(0.1, 0.0) * u, plateau_p + Vector2(-0.07, -0.27) * u, coupe_p[5]]), Color("ffe9a8"))
					coupe_p.append(coupe_p[0])
					c.draw_polyline(coupe_p, ENCRE, trait_p, true)
			# 🪙 au pivot, la pièce et son montant : le même des deux côtés
			c.draw_circle(pivot_p, u * 0.36, ENCRE)
			c.draw_circle(pivot_p, u * 0.36 - trait_p, Color("c98a1e"))
			c.draw_circle(pivot_p, u * 0.27, Color("ffe9a8"))
			var corps_p: int = maxi(9, int(u * 0.3))
			c.draw_string(police_p, pivot_p + Vector2(-u * 0.4, corps_p * 0.36), str(Partie.PIECES_PARRAINAGE), HORIZONTAL_ALIGNMENT_CENTER, u * 0.8, corps_p, ENCRE)
		"releases":
			# 📦 L'entrepôt des versions : un grand rayonnage où chaque version a sa caisse (la 1.43, dorée, vient d'être rangée), des places libres au-dessus pour la suite, et un colis qui s'envole sous son ballon (il est plus léger) vers le cube qui l'attend sur son île
			var police_e := ThemeDB.fallback_font
			var corps_e: int = maxi(8, int(u * 0.19))
			var trait_e: float = maxf(1.0, u * 0.035)
			var acier_e := Color(0.5, 0.45, 0.78)
			var gauche_e: float = -1.64
			var droite_e: float = -0.14
			# 🧱 le fond du rayonnage, un peu plus clair que la nuit
			c.draw_rect(Rect2(centre + Vector2(gauche_e, -0.9) * u, Vector2(droite_e - gauche_e, 1.76) * u), Color(0.15, 0.12, 0.28))
			# 📦 les caisses : deux anciennes en bas, la 1.42 et la toute nouvelle au milieu, deux places libres en haut
			var noms_e: Array[String] = ["1.40", "1.41", "1.42", "1.43", "", ""]
			for k in 6:
				var etage_e: int = floori(k / 2.0)
				var caisse_e := Rect2(centre + Vector2(gauche_e + 0.12 + (k % 2) * 0.68, 0.4 - etage_e * 0.58) * u, Vector2(0.6, 0.4) * u)
				if k >= 4:
					# ➕ une place libre : le contour seul, et un « + » pour la prochaine version
					c.draw_rect(caisse_e, Color(1.0, 1.0, 1.0, 0.22), false, trait_e)
					var plus_e := caisse_e.get_center()
					c.draw_line(plus_e + Vector2(-0.08, 0.0) * u, plus_e + Vector2(0.08, 0.0) * u, Color(1.0, 1.0, 1.0, 0.4), maxf(1.5, u * 0.04))
					c.draw_line(plus_e + Vector2(0.0, -0.08) * u, plus_e + Vector2(0.0, 0.08) * u, Color(1.0, 1.0, 1.0, 0.4), maxf(1.5, u * 0.04))
					continue
				var neuve_e: bool = k == 3
				var bois_e := StyleBoxFlat.new()
				bois_e.bg_color = ACCENT if neuve_e else Color(0.33, 0.27, 0.56)
				bois_e.border_color = ENCRE
				bois_e.set_border_width_all(maxi(1, int(u * 0.035)))
				bois_e.set_corner_radius_all(int(u * 0.05))
				bois_e.draw(c.get_canvas_item(), caisse_e)
				c.draw_string(police_e, Vector2(caisse_e.position.x, caisse_e.get_center().y + corps_e * 0.36), noms_e[k], HORIZONTAL_ALIGNMENT_CENTER, caisse_e.size.x, corps_e, ENCRE if neuve_e else Color(0.86, 0.84, 1.0))
			# 🪜 les montants et les trois planches du rayonnage
			for k in 3:
				c.draw_rect(Rect2(centre + Vector2(gauche_e, 0.8 - k * 0.58) * u, Vector2(droite_e - gauche_e, 0.07) * u), acier_e)
			for x: float in [gauche_e, droite_e - 0.07]:
				c.draw_rect(Rect2(centre + Vector2(x, -0.9) * u, Vector2(0.07, 1.82) * u), acier_e.lightened(0.18))
			# 🏝️ l'île du joueur, à droite
			var pied_e := centre + Vector2(1.08, 0.48) * u
			c.draw_colored_polygon(PackedVector2Array([pied_e + Vector2(-0.44, 0.06) * u, pied_e + Vector2(0.44, 0.06) * u, pied_e + Vector2(0.2, 0.3) * u, pied_e + Vector2(0.06, 0.44) * u, pied_e + Vector2(-0.3, 0.28) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(pied_e + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.13) * u), Color("5fb33f"))
			c.draw_rect(Rect2(pied_e + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.045) * u), Color("9be36a"))
			# 🟦 le cube, les yeux levés vers son colis
			var cube_e := Rect2(pied_e + Vector2(-0.05, -0.46) * u, Vector2(0.46, 0.46) * u)
			c.draw_rect(cube_e, Color("5b8cff"))
			c.draw_rect(cube_e, ENCRE, false, trait_e)
			for x: float in [-0.16, -0.02]:
				c.draw_rect(Rect2(cube_e.get_center() + Vector2(u * x, -u * 0.17), Vector2(u * 0.07, u * 0.15)), Color.WHITE)
			# 🌀 le trajet du colis, en pointillés : du rayonnage jusqu'au joueur
			var depart_e := centre + Vector2(-0.02, 0.02) * u
			var sommet_e := centre + Vector2(0.5, -0.62) * u
			var arrivee_e := pied_e + Vector2(-0.2, -0.5) * u
			var vol_e: float = 0.5
			for j in 15:
				var t: float = (j + 1) / 16.0
				if absf(t - vol_e) < 0.14:
					continue
				var p_e := depart_e.lerp(sommet_e, t).lerp(sommet_e.lerp(arrivee_e, t), t)
				c.draw_circle(p_e, maxf(1.2, u * 0.04), Color(1.0, 1.0, 1.0, 0.85 if t < vol_e else 0.35))
			var colis_e := depart_e.lerp(sommet_e, vol_e).lerp(sommet_e.lerp(arrivee_e, vol_e), vol_e)
			# 🎈 le ballon qui le porte : le téléchargement s'est allégé
			var ballon_e := colis_e + Vector2(0.06, -0.5) * u
			c.draw_line(colis_e + Vector2(0.02, -0.14) * u, ballon_e + Vector2(0.0, 0.15) * u, Color(1.0, 1.0, 1.0, 0.7), maxf(1.0, u * 0.025))
			c.draw_circle(ballon_e, u * 0.17, ENCRE)
			c.draw_circle(ballon_e, u * 0.17 - trait_e, Color("ff6a3d"))
			c.draw_circle(ballon_e + Vector2(-0.05, -0.06) * u, u * 0.04, Color(1.0, 1.0, 1.0, 0.7))
			# 🎁 le colis : un carton clair, son ruban rouge en croix
			c.draw_set_transform(colis_e, 0.14, Vector2.ONE)
			var carton_e := Rect2(Vector2(-0.2, -0.15) * u, Vector2(0.4, 0.3) * u)
			c.draw_rect(carton_e, Color("f3e3c0"))
			c.draw_rect(Rect2(Vector2(-0.04, -0.15) * u, Vector2(0.08, 0.3) * u), Color("e8504a"))
			c.draw_rect(Rect2(Vector2(-0.2, -0.035) * u, Vector2(0.4, 0.07) * u), Color("e8504a"))
			c.draw_rect(carton_e, ENCRE, false, trait_e)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"inviter":
			# 💌 Deux îles, un cube sur chacune : l'invitation part en avion de papier de l'un vers l'autre, le lien (une plaque et ses deux maillons d'or) fait le pont entre elles, une pièce « +50 » pour chacun, et dessous les dix places d'amis dont trois déjà prises
			var police_i := ThemeDB.fallback_font
			var trait_i: float = maxf(1.5, u * 0.04)
			var corps_i: int = maxi(9, int(u * 0.26))
			var robes_i: Array[Color] = [Color("ff6a3d"), Color("5b8cff")]
			for k in 2:
				var sens_i: float = -1.0 if k == 0 else 1.0
				var pied_i := centre + Vector2(sens_i * 1.2, 0.34) * u
				# 🏝️ l'île de chacun
				c.draw_colored_polygon(PackedVector2Array([pied_i + Vector2(-0.44, 0.06) * u, pied_i + Vector2(0.44, 0.06) * u, pied_i + Vector2(0.24 - sens_i * 0.04, 0.36) * u, pied_i + Vector2(sens_i * 0.1, 0.54) * u, pied_i + Vector2(-0.26 - sens_i * 0.04, 0.32) * u]), Color("6b4a33"))
				c.draw_rect(Rect2(pied_i + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.13) * u), Color("5fb33f"))
				c.draw_rect(Rect2(pied_i + Vector2(-0.48, 0.0) * u, Vector2(0.96, 0.045) * u), Color("9be36a"))
				# 🟧 le cube, les yeux tournés vers son ami
				var cube_i := Rect2(pied_i + Vector2(-0.25, -0.5) * u, Vector2(0.5, 0.5) * u)
				c.draw_rect(cube_i, robes_i[k])
				c.draw_rect(cube_i, ENCRE, false, trait_i)
				for x: float in [-0.05, 0.11]:
					var oeil_i: float = x if k == 0 else -x - 0.075
					c.draw_rect(Rect2(cube_i.get_center() + Vector2(u * oeil_i, -u * 0.15), Vector2(u * 0.075, u * 0.16)), Color.WHITE)
				# 🪙 la récompense : une pièce et « +50 », la même pour les deux
				var piece_i := pied_i + Vector2(-0.34, -0.8) * u
				c.draw_circle(piece_i, u * 0.17, ENCRE)
				c.draw_circle(piece_i, u * 0.135, Color("ffe9a8"))
				c.draw_circle(piece_i, u * 0.07, Color("c98a1e"))
				var ou_i := pied_i + Vector2(-0.13, -0.8) * u + Vector2(0.0, corps_i * 0.36)
				c.draw_string_outline(police_i, ou_i, "+50", HORIZONTAL_ALIGNMENT_LEFT, -1.0, corps_i, maxi(2, int(u * 0.09)), ENCRE)
				c.draw_string(police_i, ou_i, "+50", HORIZONTAL_ALIGNMENT_LEFT, -1.0, corps_i, ACCENT)
			# 🔗 le lien qui relie les deux îles : une plaque cerclée d'or, deux maillons, et l'adresse à copier
			var plaque_i := Rect2(centre + Vector2(-0.6, 0.02) * u, Vector2(1.2, 0.4) * u)
			var fond_i := StyleBoxFlat.new()
			fond_i.bg_color = Color(0.21, 0.16, 0.37)
			fond_i.border_color = ACCENT
			fond_i.set_border_width_all(maxi(1, int(u * 0.04)))
			fond_i.set_corner_radius_all(int(u * 0.2))
			fond_i.draw(c.get_canvas_item(), plaque_i)
			var maillon_i := StyleBoxFlat.new()
			maillon_i.draw_center = false
			maillon_i.border_color = ACCENT
			maillon_i.set_border_width_all(maxi(2, int(u * 0.05)))
			maillon_i.set_corner_radius_all(int(u * 0.09))
			for s: float in [-1.0, 1.0]:
				c.draw_set_transform(plaque_i.position + Vector2(0.3, 0.2) * u + Vector2.from_angle(-0.6) * s * u * 0.085, -0.6, Vector2.ONE)
				maillon_i.draw(c.get_canvas_item(), Rect2(Vector2(-0.14, -0.08) * u, Vector2(0.28, 0.16) * u))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c.draw_line(plaque_i.position + Vector2(0.56, 0.15) * u, plaque_i.position + Vector2(1.04, 0.15) * u, Color("8fd0ff"), maxf(2.0, u * 0.06))
			c.draw_line(plaque_i.position + Vector2(0.56, 0.27) * u, plaque_i.position + Vector2(0.86, 0.27) * u, Color(1.0, 1.0, 1.0, 0.4), maxf(1.5, u * 0.045))
			# ✈️ l'invitation, en avion de papier : sa trace en pointillés, et le chemin qu'il lui reste
			var depart_i := centre + Vector2(-0.76, -0.04) * u
			var sommet_i := centre + Vector2(0.0, -1.36) * u
			var arrivee_i := centre + Vector2(0.76, -0.04) * u
			var vol_i: float = 0.62
			for j in 15:
				var t: float = (j + 1) / 16.0
				if absf(t - vol_i) < 0.09 or t < 0.12 or t > 0.9:
					continue
				var p_i := depart_i.lerp(sommet_i, t).lerp(sommet_i.lerp(arrivee_i, t), t)
				c.draw_circle(p_i, u * 0.04, Color(1.0, 1.0, 1.0, 0.85 if t < vol_i else 0.3))
			var avion_i := depart_i.lerp(sommet_i, vol_i).lerp(sommet_i.lerp(arrivee_i, vol_i), vol_i)
			var cap_i: float = ((sommet_i - depart_i) * (1.0 - vol_i) + (arrivee_i - sommet_i) * vol_i).angle()
			c.draw_set_transform(avion_i, cap_i, Vector2.ONE)
			var coque_i := PackedVector2Array([Vector2(0.3, 0.0) * u, Vector2(-0.24, -0.2) * u, Vector2(-0.12, 0.0) * u, Vector2(-0.24, 0.2) * u])
			c.draw_colored_polygon(coque_i, Color.WHITE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(0.3, 0.0) * u, Vector2(-0.12, 0.0) * u, Vector2(-0.24, 0.2) * u]), Color("c9d2f2"))
			coque_i.append(coque_i[0])
			c.draw_polyline(coque_i, ENCRE, trait_i, true)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 👥 les dix places d'amis : trois déjà prises
			for k in 10:
				var place_i := Rect2(centre + Vector2(-0.585 + k * 0.13 - 0.045, 0.66) * u, Vector2(0.09, 0.09) * u)
				if k < 3:
					c.draw_rect(place_i, ACCENT)
				else:
					c.draw_rect(place_i, Color(1.0, 1.0, 1.0, 0.16))
		"prive_public":
			# 🚪 Les deux grandes cartes de « Jouer en ligne » : Privé, cerclée d'or, deux amis reliés par un cadenas ; Public, cerclée de bleu, toi, le monde, et un inconnu marqué « ? » ; dessous, les deux petits boutons (l'aide et les autres façons)
			var police_o := ThemeDB.fallback_font
			var corps_o: int = maxi(9, int(u * 0.26))
			var trait_o: float = maxf(1.0, u * 0.028)
			var bleu_o := Color("5b8cff")
			var noms_o: Array[String] = ["Privé", "Public"]
			for k in 2:
				var teinte_o: Color = ACCENT if k == 0 else bleu_o
				var carte_o := Rect2(centre + Vector2(-1.66 + k * 1.72, -0.92) * u, Vector2(1.6, 1.32) * u)
				var fond_o := StyleBoxFlat.new()
				fond_o.bg_color = Color(0.21, 0.16, 0.37)
				fond_o.border_color = teinte_o
				fond_o.set_border_width_all(maxi(1, int(u * 0.045)))
				fond_o.border_width_bottom = maxi(2, int(u * 0.1))
				fond_o.set_corner_radius_all(int(u * 0.14))
				fond_o.draw(c.get_canvas_item(), carte_o)
				var milieu_o := Vector2(carte_o.get_center().x, carte_o.position.y + u * 0.48)
				# 🧵 le fil en pointillés entre les deux joueurs
				for j in 9:
					c.draw_circle(Vector2(milieu_o.x + (j - 4) * u * 0.1, carte_o.position.y + u * 0.7), maxf(1.0, u * 0.025), Color(teinte_o, 0.75))
				# 🟧 toi à gauche ; à droite ton ami (vert), ou un inconnu (sombre, marqué « ? »)
				for j in 2:
					var joueur_o := Rect2(Vector2(milieu_o.x + (j * 2 - 1) * u * 0.54 - u * 0.16, carte_o.position.y + u * 0.54), Vector2(0.32, 0.32) * u)
					var inconnu_o: bool = k == 1 and j == 1
					c.draw_rect(joueur_o, Color("ff6a3d") if j == 0 else (Color(0.12, 0.1, 0.22) if inconnu_o else Color("5be07a")))
					c.draw_rect(joueur_o, bleu_o if inconnu_o else ENCRE, false, trait_o)
					if inconnu_o:
						c.draw_string(police_o, joueur_o.position + Vector2(0.0, u * 0.16 + corps_o * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, joueur_o.size.x, corps_o, ACCENT)
					else:
						for x: float in [-0.085, 0.03]:
							c.draw_rect(Rect2(joueur_o.get_center() + Vector2(u * (x + (0.03 if j == 0 else -0.03)), -u * 0.09), Vector2(u * 0.055, u * 0.11)), Color.WHITE)
				if k == 0:
					# 🔒 le cadenas doré : une partie rien que pour vous deux
					var anse_o: Color = ACCENT.lightened(0.3)
					var large_o: float = maxf(2.0, u * 0.075)
					c.draw_arc(milieu_o + Vector2(0.0, -0.12) * u, u * 0.15, PI, TAU, 14, anse_o, large_o, true)
					for s: float in [-1.0, 1.0]:
						c.draw_line(milieu_o + Vector2(s * 0.15, -0.12) * u, milieu_o + Vector2(s * 0.15, 0.02) * u, anse_o, large_o)
					var coffre_o := Rect2(milieu_o + Vector2(-0.25, -0.02) * u, Vector2(0.5, 0.4) * u)
					var plaque_o := StyleBoxFlat.new()
					plaque_o.bg_color = ACCENT
					plaque_o.border_color = ENCRE
					plaque_o.set_border_width_all(maxi(1, int(u * 0.035)))
					plaque_o.set_corner_radius_all(int(u * 0.07))
					plaque_o.draw(c.get_canvas_item(), coffre_o)
					c.draw_circle(coffre_o.get_center() + Vector2(0.0, -0.05) * u, u * 0.065, ENCRE)
					c.draw_rect(Rect2(coffre_o.get_center() + Vector2(-0.028, -0.04) * u, Vector2(0.056, 0.15) * u), ENCRE)
				else:
					# 🌍 le globe bleu : n'importe qui, n'importe où
					var rayon_o: float = u * 0.31
					var mer_o := milieu_o + Vector2(0.0, 0.04) * u
					var grille_o := Color(0.36, 0.55, 1.0, 0.6)
					c.draw_circle(mer_o, rayon_o, Color(0.1, 0.24, 0.42))
					c.draw_line(mer_o + Vector2(-rayon_o, 0.0), mer_o + Vector2(rayon_o, 0.0), grille_o, maxf(1.0, u * 0.025))
					for s: float in [-1.0, 1.0]:
						var demi_o: float = sqrt(rayon_o * rayon_o - rayon_o * rayon_o * 0.25)
						c.draw_line(mer_o + Vector2(-demi_o, s * rayon_o * 0.5), mer_o + Vector2(demi_o, s * rayon_o * 0.5), grille_o, maxf(1.0, u * 0.025))
					c.draw_line(mer_o + Vector2(0.0, -rayon_o), mer_o + Vector2(0.0, rayon_o), grille_o, maxf(1.0, u * 0.025))
					c.draw_set_transform(mer_o, 0.0, Vector2(0.5, 1.0)) # 🌍 (un méridien : un cercle écrasé)
					c.draw_arc(Vector2.ZERO, rayon_o, 0.0, TAU, 32, grille_o, maxf(1.5, u * 0.04), true)
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					c.draw_arc(mer_o, rayon_o, 0.0, TAU, 40, bleu_o, maxf(1.5, u * 0.05), true)
				# 🏷️ le nom de la carte
				c.draw_string(police_o, Vector2(carte_o.position.x, carte_o.position.y + u * 1.02 + corps_o * 0.36), noms_o[k], HORIZONTAL_ALIGNMENT_CENTER, carte_o.size.x, corps_o, ACCENT if k == 0 else Color("a9c4ff"))
			# 🔘 dessous, les deux petits boutons : « Comment ça marche ? » et « Autres façons »
			for k in 2:
				var bouton_o := Rect2(centre + Vector2(-1.0 + k * 1.03, 0.54) * u, Vector2(0.97, 0.3) * u)
				var pastille_o := StyleBoxFlat.new()
				pastille_o.bg_color = Color(0.16, 0.13, 0.27)
				pastille_o.border_color = Color(0.4, 0.33, 0.62)
				pastille_o.set_border_width_all(maxi(1, int(u * 0.03)))
				pastille_o.set_corner_radius_all(int(u * 0.15))
				pastille_o.draw(c.get_canvas_item(), bouton_o)
				var signe_o := bouton_o.position + Vector2(0.2, 0.15) * u
				if k == 0:
					var petit_o: int = maxi(8, int(u * 0.2))
					c.draw_circle(signe_o, u * 0.1, ACCENT)
					c.draw_string(police_o, signe_o + Vector2(-u * 0.1, petit_o * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, u * 0.2, petit_o, ENCRE)
				else:
					for j in 3:
						c.draw_circle(signe_o + Vector2((j - 1) * 0.08, 0.0) * u, maxf(1.2, u * 0.03), Color(0.8, 0.8, 0.9))
				c.draw_line(bouton_o.position + Vector2(0.38, 0.15) * u, bouton_o.position + Vector2(0.38 + (0.44 if k == 0 else 0.36), 0.15) * u, Color(1.0, 1.0, 1.0, 0.45), maxf(1.5, u * 0.045))
		"fleur_geante":
			# 🌺 Sur son île, une fleur géante vient de recracher un petit cube très haut (traînée de pétales) ; à droite, le bâton fleuri planté dans son îlot et son nuage de pollen
			var rose_f := Color("f48fb8")
			var prune_f := Color("5a2468")
			var pied_f := centre + Vector2(-0.55, 0.76) * u
			var coeur_f := centre + Vector2(-0.5, 0.24) * u
			var axe_f := Vector2(0.42, -1.0).normalized() # 🌺 la fleur vise le ciel, un peu penchée
			c.draw_colored_polygon(PackedVector2Array([pied_f + Vector2(-0.8, 0.04) * u, pied_f + Vector2(0.8, 0.04) * u, pied_f + Vector2(0.3, 0.3) * u, pied_f + Vector2(-0.36, 0.26) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(pied_f + Vector2(-0.86, -0.03) * u, Vector2(1.72, 0.12) * u), Color("5fb33f"))
			# 🌿 la tige, épaisse, et ses deux feuilles
			var tige_f := PackedVector2Array([pied_f, pied_f + Vector2(-0.2, -0.26) * u, coeur_f + Vector2(-0.14, 0.2) * u, coeur_f])
			c.draw_polyline(tige_f, Color("2f6b3c"), u * 0.17, true)
			c.draw_polyline(tige_f, Color("58a651"), u * 0.08, true)
			for s: float in [-1.0, 1.0]:
				var attache := pied_f + Vector2(-0.14, -0.2) * u
				c.draw_colored_polygon(PackedVector2Array([attache, attache + Vector2(s * 0.24, -0.15) * u, attache + Vector2(s * 0.5, -0.06) * u, attache + Vector2(s * 0.26, 0.05) * u]), Color("58a651") if s > 0.0 else Color("3f8a47"))
			# 🌺 la corolle : les pétales du fond, la gorge prune, puis les deux lèvres devant
			for passe in 2:
				for a: float in ([-0.55, 0.0, 0.55] if passe == 0 else [-1.25, 1.25]):
					var dir_f := axe_f.rotated(a)
					c.draw_set_transform(coeur_f + dir_f * u * 0.3, dir_f.angle(), Vector2(1.0, 0.56))
					c.draw_circle(Vector2.ZERO, u * 0.34, ENCRE)
					c.draw_circle(Vector2.ZERO, u * 0.3, Color("fbc4d8") if is_zero_approx(a) else (rose_f if passe == 0 else Color("e0699c")))
				if passe == 0:
					c.draw_set_transform(coeur_f + axe_f * u * 0.27, axe_f.angle(), Vector2(0.62, 1.0))
					c.draw_circle(Vector2.ZERO, u * 0.26, prune_f)
					c.draw_circle(Vector2(u * 0.05, 0.0), u * 0.11, ACCENT)
			c.draw_set_transform(Vector2.ZERO)
			c.draw_circle(coeur_f - axe_f * u * 0.03, u * 0.15, Color("2f6b3c"))
			# 🟦 le cube recraché, tout là-haut, qui tourne ; sa traînée et les pétales qu'il emporte
			var proie := coeur_f + axe_f * u * 0.98
			for k in 3:
				var trait_f := coeur_f + axe_f * u * (0.62 - absi(k - 1) * 0.08) + axe_f.orthogonal() * u * (k - 1) * 0.17
				c.draw_line(trait_f, trait_f + axe_f * u * 0.2, Color(1.0, 1.0, 1.0, 0.75), maxf(1.5, u * 0.04))
			c.draw_set_transform(proie, 0.5)
			var cube_f := Rect2(Vector2(-0.14, -0.14) * u, Vector2(0.28, 0.28) * u)
			c.draw_rect(cube_f.grow(maxf(1.0, u * 0.03)), ENCRE)
			c.draw_rect(cube_f, Color("5b8cff"))
			for x: float in [-0.09, 0.03]:
				c.draw_rect(Rect2(Vector2(u * x, -u * 0.08), Vector2(u * 0.06, u * 0.11)), Color.WHITE)
			for k in 6: # 🌸 les pétales qui volent
				var p_f := centre + Vector2([-1.3, -1.05, 0.2, 0.45, 0.1, -1.45][k], [-0.5, 0.2, -0.3, 0.3, -0.72, -0.1][k]) * u
				c.draw_set_transform(p_f, 0.5 + k * 0.9, Vector2(1.0, 0.5))
				c.draw_circle(Vector2.ZERO, u * 0.08, rose_f if k % 2 == 0 else Color("fbc4d8"))
			c.draw_set_transform(Vector2.ZERO)
			# 🪄 le bâton fleuri, planté dans son îlot, et le pollen qui flotte autour
			var pied_b := centre + Vector2(1.12, 0.74) * u
			var tete_b := pied_b + Vector2(0.1, -0.98) * u
			c.draw_colored_polygon(PackedVector2Array([pied_b + Vector2(-0.34, 0.04) * u, pied_b + Vector2(0.34, 0.04) * u, pied_b + Vector2(0.1, 0.24) * u, pied_b + Vector2(-0.12, 0.22) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(pied_b + Vector2(-0.38, -0.03) * u, Vector2(0.76, 0.11) * u), Color("5fb33f"))
			c.draw_line(pied_b, tete_b, Color("3b2630"), u * 0.13, true)
			c.draw_line(pied_b, tete_b, Color("b5803f"), u * 0.07, true)
			c.draw_line(pied_b.lerp(tete_b, 0.38) - Vector2(0.06, 0.0) * u, pied_b.lerp(tete_b, 0.38) + Vector2(0.06, 0.0) * u, prune_f, u * 0.1)
			for k in 5:
				c.draw_circle(tete_b + Vector2.UP.rotated(k * TAU / 5.0) * u * 0.15, u * 0.12, rose_f if k % 2 == 0 else Color("fbc4d8"))
			c.draw_circle(tete_b, u * 0.09, ACCENT)
			for k in 7: # ✨ le pollen
				var grain := tete_b + Vector2([-0.45, -0.3, 0.36, 0.44, -0.5, 0.3, -0.2][k], [-0.05, 0.36, 0.3, 0.62, 0.62, 0.9, 0.78][k]) * u
				c.draw_circle(grain, u * (0.05 if k % 2 == 0 else 0.035), Color(1.0, 0.9, 0.4, 0.9 if k % 2 == 0 else 0.6))
		"pluie_fleches":
			# 🏹 L'arc vient de lâcher une flèche géante qui perce le ciel dans un anneau de vent, et la pluie de petites flèches turquoise s'abat déjà sur toute l'arène
			var vent_l := Color("5fe3e0")
			var sarcelle := Color("1f8a8c")
			var sol_l: float = centre.y + u * 0.72
			c.draw_colored_polygon(PackedVector2Array([Vector2(centre.x - u * 1.55, sol_l), Vector2(centre.x + u * 1.55, sol_l), Vector2(centre.x + u * 1.2, sol_l + u * 0.22), Vector2(centre.x - u * 1.25, sol_l + u * 0.22)]), Color("33235a"))
			c.draw_rect(Rect2(centre.x - u * 1.62, sol_l - u * 0.03, u * 3.24, u * 0.1), Color("a9c8ff"))
			var axe_l := Vector2(0.12, -1.0).normalized()
			var cote_l := axe_l.orthogonal()
			var base_l := Vector2(centre.x - u * 0.2, sol_l - u * 0.2)
			var pointe_l := base_l + axe_l * u * 1.5
			# 🌀 l'anneau de vent là où la flèche perce le ciel
			var anneau := base_l + axe_l * u * 1.08
			c.draw_set_transform(anneau, axe_l.angle() + PI * 0.5, Vector2(1.0, 0.3))
			for k in 2:
				c.draw_arc(Vector2.ZERO, u * (0.42 + k * 0.26), 0.0, TAU, 28, Color(vent_l, 0.85 - k * 0.45), maxf(1.5, u * 0.06), true)
			c.draw_set_transform(Vector2.ZERO)
			# 🏹 la flèche géante : sa lueur, son fût, sa pointe et son empennage
			c.draw_line(base_l, pointe_l - axe_l * u * 0.2, Color(vent_l, 0.22), u * 0.36)
			c.draw_line(base_l, pointe_l - axe_l * u * 0.2, vent_l, u * 0.15)
			c.draw_line(base_l, pointe_l - axe_l * u * 0.2, Color("eafffe"), u * 0.06)
			var tete_l := PackedVector2Array([pointe_l, pointe_l - axe_l * u * 0.4 + cote_l * u * 0.24, pointe_l - axe_l * u * 0.3, pointe_l - axe_l * u * 0.4 - cote_l * u * 0.24])
			c.draw_colored_polygon(tete_l, Color("eafffe"))
			c.draw_polyline(PackedVector2Array([tete_l[1], tete_l[0], tete_l[3]]), vent_l, maxf(1.5, u * 0.05), true)
			for s: float in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([base_l + axe_l * u * 0.3, base_l + axe_l * u * 0.08 + cote_l * s * u * 0.2, base_l - axe_l * u * 0.06 + cote_l * s * u * 0.2, base_l + axe_l * u * 0.06]), sarcelle)
			# 🏹 l'arc, couché sur l'arène, la corde encore tendue vers le haut
			var centre_arc := Vector2(base_l.x, sol_l - u * 0.5)
			c.draw_arc(centre_arc, u * 0.5, 0.12, PI - 0.12, 16, ENCRE, u * 0.17, true)
			c.draw_arc(centre_arc, u * 0.5, 0.12, PI - 0.12, 16, sarcelle, u * 0.1, true)
			for s: float in [-1.0, 1.0]:
				var bout_l := centre_arc + Vector2(s * cos(0.12), sin(0.12)) * u * 0.5
				c.draw_line(bout_l, base_l, Color(1.0, 1.0, 1.0, 0.8), maxf(1.0, u * 0.025), true)
				c.draw_circle(bout_l, u * 0.07, ACCENT)
			# 🌧️ la pluie de flèches de vent : une traînée pâle, un fût, une pointe
			var chute_l := Vector2(-0.16, 1.0).normalized()
			var travers_l := chute_l.orthogonal()
			for k in 8:
				var p_l := centre + Vector2([-1.5, -1.12, -0.74, 0.34, 0.7, 1.06, 1.42, -1.3][k], [0.3, -0.25, 0.42, -0.1, 0.46, -0.2, 0.36, -0.66][k]) * u
				c.draw_line(p_l - chute_l * u * 0.62, p_l - chute_l * u * 0.2, Color(vent_l, 0.3), maxf(1.0, u * 0.035))
				c.draw_line(p_l - chute_l * u * 0.34, p_l - chute_l * u * 0.1, vent_l, maxf(1.5, u * 0.055))
				c.draw_colored_polygon(PackedVector2Array([p_l, p_l - chute_l * u * 0.17 + travers_l * u * 0.085, p_l - chute_l * u * 0.17 - travers_l * u * 0.085]), Color("eafffe"))
			# 🟧 deux cubes pris sous l'averse
			for k in 2:
				var cube_l := Rect2(Vector2(centre.x + [-1.0, 0.9][k] * u, sol_l - u * 0.31), Vector2(0.28, 0.28) * u)
				c.draw_rect(cube_l.grow(maxf(1.0, u * 0.03)), ENCRE)
				c.draw_rect(cube_l, [Color("ff6a3d"), Color("c78bff")][k])
				for x: float in [0.05, 0.16]:
					c.draw_rect(Rect2(cube_l.position + Vector2(u * x, u * 0.04), Vector2(u * 0.055, u * 0.1)), Color.WHITE)
		"blizzard":
			# 🧊 Le sceptre au grand cristal de neige déchaîne le blizzard : ses volutes tournent au-dessus de l'arène, et chaque cube, sur son îlot, est pris dans un bloc de glace
			var glacier := Color("7fd8ff")
			var glace_pale := Color("bff4ff")
			# 🌀 les volutes du blizzard : trois arcs aplatis qui s'enroulent, puis les rafales qui descendent
			c.draw_set_transform(centre + Vector2(0.45, -0.5) * u, -0.08, Vector2(1.0, 0.36))
			for k in 3:
				c.draw_arc(Vector2.ZERO, u * (0.4 + k * 0.38), 0.6 + k * 1.9, 0.6 + k * 1.9 + 4.4, 26, Color(glacier, 0.9 - k * 0.2), u * (0.13 - k * 0.025), true)
				c.draw_arc(Vector2.ZERO, u * (0.4 + k * 0.38), 1.4 + k * 1.9, 1.4 + k * 1.9 + 2.2, 16, Color.WHITE, maxf(1.0, u * 0.04), true)
			c.draw_set_transform(Vector2.ZERO)
			for k in 6:
				var haut_z := centre + Vector2(-0.5 + k * 0.4, -0.3 + (k % 2) * 0.12) * u
				c.draw_line(haut_z, haut_z + Vector2(-0.14, 0.34) * u, Color(glace_pale, 0.55), maxf(1.0, u * 0.035), true)
			# 🧊 les trois îlots, et sur chacun un cube figé dans son bloc de glace hérissé
			var robes_z: Array[Color] = [Color("ff6a3d"), Color("5be07a"), Color("c78bff")]
			for k in 3:
				var pied_z := centre + Vector2([-0.3, 0.55, 1.35][k], [0.74, 0.52, 0.7][k]) * u
				c.draw_colored_polygon(PackedVector2Array([pied_z + Vector2(-0.34, 0.04) * u, pied_z + Vector2(0.34, 0.04) * u, pied_z + Vector2(0.1, 0.26) * u, pied_z + Vector2(-0.12, 0.22) * u]), Color("33235a"))
				c.draw_rect(Rect2(pied_z + Vector2(-0.38, -0.03) * u, Vector2(0.76, 0.1) * u), Color("f7fbff"))
				var cube_z := Rect2(pied_z + Vector2(-0.15, -0.36) * u, Vector2(0.3, 0.3) * u)
				c.draw_rect(cube_z, robes_z[k])
				for x: float in [0.05, 0.17]:
					c.draw_rect(Rect2(cube_z.position + Vector2(u * x, u * 0.07), Vector2(u * 0.07, u * 0.12)), Color.WHITE)
				var bloc := PackedVector2Array()
				for p: Vector2 in [Vector2(-0.27, -0.03), Vector2(-0.3, -0.42), Vector2(-0.19, -0.66), Vector2(-0.08, -0.5), Vector2(0.03, -0.76), Vector2(0.13, -0.5), Vector2(0.23, -0.62), Vector2(0.3, -0.38), Vector2(0.27, -0.03)]:
					bloc.append(pied_z + p * u)
				c.draw_colored_polygon(bloc, Color(glace_pale, 0.36))
				bloc.append(bloc[0])
				c.draw_polyline(bloc, glacier, maxf(1.5, u * 0.045), true)
				c.draw_line(pied_z + Vector2(-0.2, -0.38) * u, pied_z + Vector2(-0.08, -0.14) * u, Color(1.0, 1.0, 1.0, 0.9), maxf(1.2, u * 0.04), true)
			# 👑 le sceptre d'argent, levé à gauche : écharpe cramoisie, lueur, et le grand cristal à six branches
			var bas_z := centre + Vector2(-1.38, 0.86) * u
			var cristal_z := centre + Vector2(-1.05, -0.3) * u
			c.draw_line(bas_z, cristal_z, ENCRE, u * 0.15, true)
			c.draw_line(bas_z, cristal_z, Color("d6dfec"), u * 0.08, true)
			c.draw_line(bas_z.lerp(cristal_z, 0.5), bas_z.lerp(cristal_z, 0.62), Color("8e1b3a"), u * 0.13)
			c.draw_circle(cristal_z, u * 0.5, Color(glacier, 0.16))
			c.draw_circle(cristal_z, u * 0.32, Color(glacier, 0.22))
			for passe in 2:
				for b in 6:
					var dir_z := Vector2.UP.rotated(b * TAU / 6.0)
					var bout_z := cristal_z + dir_z * u * 0.4
					var teinte_z: Color = Color("1d2a5c") if passe == 0 else glace_pale
					var large_z: float = u * (0.14 if passe == 0 else 0.07)
					c.draw_line(cristal_z, bout_z, teinte_z, large_z, true)
					for s: float in [-1.0, 1.0]:
						c.draw_line(cristal_z + dir_z * u * 0.24, cristal_z + dir_z * u * 0.24 + dir_z.rotated(s * 0.95) * u * 0.14, teinte_z, large_z * 0.8, true)
			c.draw_circle(cristal_z, u * 0.09, Color.WHITE)
			for k in 5: # ❄️ quelques flocons dans la tourmente
				c.draw_circle(centre + Vector2([-0.55, -0.1, 0.95, 1.5, 0.25][k], [-0.7, 0.2, 0.05, 0.25, -0.05][k]) * u, u * 0.045, Color.WHITE)
		"menu_neige":
			# ❄️ Le menu en hiver : ciel de givre, soleil pâle, île enneigée à glaçons et son cube à bonnet blanc, plaques du menu coiffées de neige, flocons sur trois plans, cristaux devant, congère en bas
			var cadre_n := Rect2(centre + Vector2(-1.62, -0.84) * u, Vector2(3.24, 1.68) * u)
			var ciels: Array[Color] = [Color("24457c"), Color("6690c4"), Color("bcd3ea")]
			for k in 3:
				c.draw_rect(Rect2(cadre_n.position + Vector2(0.0, cadre_n.size.y * [0.0, 0.34, 0.68][k]), Vector2(cadre_n.size.x, cadre_n.size.y * 0.34)), ciels[k])
			c.draw_circle(centre + Vector2(0.05, 0.18) * u, u * 0.34, Color(1.0, 0.97, 0.86, 0.55))
			c.draw_circle(centre + Vector2(0.05, 0.18) * u, u * 0.22, Color("fff7dc"))
			for k in 9: # ❄️ les flocons lointains
				c.draw_circle(cadre_n.position + Vector2(fposmod(0.2 + k * 0.83, 3.1), fposmod(0.15 + k * 0.47, 1.2)) * u, maxf(0.9, u * 0.022), Color(1.0, 1.0, 1.0, 0.6))
			# 🏝️ l'île flottante : terre brune, calotte de neige, trois glaçons, et le cube à bonnet blanc
			var ile_n := centre + Vector2(-0.82, 0.12) * u
			c.draw_colored_polygon(PackedVector2Array([ile_n + Vector2(-0.56, 0.0) * u, ile_n + Vector2(0.56, 0.0) * u, ile_n + Vector2(0.2, 0.4) * u, ile_n + Vector2(-0.1, 0.48) * u, ile_n + Vector2(-0.34, 0.3) * u]), Color("6b4a33"))
			for k in 3:
				var racine := ile_n + Vector2([-0.5, 0.18, 0.5][k], 0.02) * u
				c.draw_colored_polygon(PackedVector2Array([racine + Vector2(-0.07, 0.0) * u, racine + Vector2(0.07, 0.0) * u, racine + Vector2(0.0, [0.34, 0.24, 0.4][k]) * u]), Color("d1e8f8"))
			var cube_n := Rect2(ile_n + Vector2(-0.2, -0.5) * u, Vector2(0.4, 0.4) * u)
			c.draw_rect(cube_n.grow(maxf(1.0, u * 0.03)), ENCRE)
			c.draw_rect(cube_n, Color("3b78d4"))
			for x: float in [0.09, 0.24]:
				c.draw_rect(Rect2(cube_n.position + Vector2(u * x, u * 0.14), Vector2(u * 0.07, u * 0.13)), Color.WHITE)
			c.draw_rect(Rect2(cube_n.position + Vector2(-0.05, -0.07) * u, Vector2(0.5, 0.13) * u), Color.WHITE)
			c.draw_rect(Rect2(ile_n + Vector2(-0.62, -0.1) * u, Vector2(1.24, 0.14) * u), Color.WHITE)
			for k in 4:
				c.draw_circle(ile_n + Vector2(-0.48 + k * 0.32, -0.1) * u, u * 0.1, Color.WHITE)
			# 🏠 les quatre plaques du menu, la première dorée, toutes coiffées de neige
			for k in 4:
				var plaque_n := Rect2(centre + Vector2(0.5, -0.4 + k * 0.27) * u, Vector2(1.0, 0.2) * u)
				c.draw_rect(plaque_n, ACCENT if k == 0 else Color(0.06, 0.04, 0.12, 0.88))
				c.draw_rect(Rect2(plaque_n.position, Vector2(u * 0.06, plaque_n.size.y)), Color.WHITE if k == 0 else ACCENT)
				c.draw_rect(Rect2(plaque_n.position + Vector2(-0.03, -0.05) * u, Vector2(1.06, 0.07) * u), Color.WHITE)
			for k in 6: # ❄️ les flocons du milieu
				c.draw_circle(cadre_n.position + Vector2(fposmod(0.5 + k * 1.37, 3.0), fposmod(0.3 + k * 0.61, 1.25)) * u, u * 0.045, Color(1.0, 1.0, 1.0, 0.85))
			# ⛄ la congère, en bas, bosselée
			var congere := PackedVector2Array([cadre_n.position + Vector2(0.0, cadre_n.size.y)])
			for k in 13:
				var t_n := k / 12.0
				congere.append(Vector2(cadre_n.position.x + cadre_n.size.x * t_n, cadre_n.end.y - u * (0.2 + 0.09 * sin(t_n * 9.0 + 0.6) + 0.05 * sin(t_n * 23.0))))
			congere.append(cadre_n.end)
			c.draw_colored_polygon(congere, Color("f7fbff"))
			# ❄️ les cristaux du premier plan : six branches à barbes
			for k in 3:
				var o_n := centre + Vector2([-1.3, 0.12, 1.3][k], [-0.5, -0.5, 0.5][k]) * u
				var rayon_n: float = u * [0.2, 0.15, 0.17][k]
				for b in 6:
					var dir_n := Vector2.RIGHT.rotated([0.3, 0.0, 0.5][k] + b * TAU / 6.0)
					c.draw_line(o_n, o_n + dir_n * rayon_n, Color.WHITE, maxf(1.2, u * 0.04), true)
					for s: float in [-1.0, 1.0]:
						c.draw_line(o_n + dir_n * rayon_n * 0.55, o_n + dir_n * rayon_n * 0.55 + dir_n.rotated(s * 0.9) * rayon_n * 0.38, Color.WHITE, maxf(1.0, u * 0.03), true)
			c.draw_rect(cadre_n, ENCRE, false, maxf(2.0, u * 0.08))
			c.draw_rect(cadre_n, Color("d1e8f8"), false, maxf(1.0, u * 0.03))
		"cerisiers":
			# 🌸 Un torii rouge devant un grand soleil corail, des bambous à gauche, une branche de cerisier en fleurs et des pétales qui tombent
			c.draw_circle(centre + Vector2(u * 0.15, -u * 0.12), u * 0.72, Color("f29a80"))
			for k in 3: # ⛰️ les pitons dans la brume
				var x0: float = centre.x + [-1.3, -0.35, 0.75][k] * u
				var haut_p: float = centre.y + [-0.25, 0.05, -0.1][k] * u
				c.draw_colored_polygon(PackedVector2Array([Vector2(x0 - u * 0.62, r.end.y), Vector2(x0 - u * 0.22, haut_p + u * 0.1), Vector2(x0, haut_p), Vector2(x0 + u * 0.24, haut_p + u * 0.12), Vector2(x0 + u * 0.66, r.end.y)]), Color("6f9fa0") if k != 1 else Color("93b9b8"))
			c.draw_rect(Rect2(r.position.x, centre.y + u * 0.62, r.size.x, r.end.y - centre.y - u * 0.62), Color("cbc2ad"))
			c.draw_line(Vector2(r.position.x, centre.y + u * 0.62), Vector2(r.end.x, centre.y + u * 0.62), Color("efe8d6"), maxf(1.5, u * 0.04))
			var laque := Color("cf3a2e")
			for s: float in [-1.0, 1.0]: # ⛩️ le torii
				c.draw_rect(Rect2(centre.x + s * u * 0.42 - u * 0.06, centre.y - u * 0.42, u * 0.12, u * 1.04), laque)
			c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-u * 0.78, -u * 0.6), centre + Vector2(u * 0.78, -u * 0.6), centre + Vector2(u * 0.66, -u * 0.47), centre + Vector2(-u * 0.66, -u * 0.47)]), Color("2c2629"))
			c.draw_rect(Rect2(centre + Vector2(-u * 0.6, -u * 0.32), Vector2(u * 1.2, u * 0.09)), laque)
			for k in 4: # 🎋 les bambous
				var x := r.position.x + u * (0.18 + k * 0.17)
				var vert: Color = [Color("2f6b3c"), Color("58a651"), Color("3f8a47"), Color("58a651")][k]
				c.draw_line(Vector2(x, centre.y + u * 0.64), Vector2(x + u * 0.05, r.position.y + u * 0.06), vert, u * 0.075)
				for j in 4:
					var y := centre.y + u * (0.4 - j * 0.38)
					c.draw_line(Vector2(x - u * 0.045, y), Vector2(x + u * 0.05, y), Color("cfe08a"), maxf(1.0, u * 0.025))
					c.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + u * (0.32 if j % 2 == 0 else -0.28), y - u * 0.1), Vector2(x + u * 0.04, y - u * 0.05)]), vert.lightened(0.15))
			var branche := PackedVector2Array([Vector2(r.end.x, centre.y - u * 0.45), centre + Vector2(u * 1.2, -u * 0.52), centre + Vector2(u * 0.95, -u * 0.7)])
			c.draw_polyline(branche, Color("3b2630"), u * 0.09, true)
			for k in 11: # 🌸 les fleurs de la branche
				var p := centre + Vector2(u * (0.9 + fposmod(k * 0.37, 0.95)), -u * (0.5 + fposmod(k * 0.23, 0.32)))
				c.draw_circle(p, u * (0.13 if k % 3 else 0.17), [Color("f4a3c4"), Color("fcd3e2"), Color("d9719d")][k % 3])
			for k in 9: # 🌸 les pétales qui tombent
				var p := centre + Vector2(u * (-0.9 + k * 0.27), u * (-0.15 + fposmod(k * 0.41, 0.7)))
				c.draw_set_transform(p, 0.6 + k * 0.7, Vector2(1.0, 0.55))
				c.draw_circle(Vector2.ZERO, u * 0.055, Color("fcd3e2"))
			c.draw_set_transform(Vector2.ZERO)
		"emotes":
			# 💬 Deux cubes face à face sur leurs îlots, chacun sa bulle d'émoji (liseré rouge du joueur 1, bleu du joueur 2), le pavé des touches 1 à 4 et les ondes du jeu en ligne
			var trait_e: float = maxf(1.5, u * 0.04)
			var places_e: Array[float] = [-1.15, 0.05]
			var corps_e: Array[Color] = [Color("5b8cff"), Color("5be07a")]
			var liseres_e: Array[Color] = [Color("e0362e"), Color("3f8cff")]
			var numeros_e: Array[int] = [1, 3]
			for k in 2:
				var pied := centre + Vector2(places_e[k], 0.74) * u
				var regard: float = 1.0 if k == 0 else -1.0
				# 🏝️ l'îlot et le cube, qui regarde l'autre
				c.draw_colored_polygon(PackedVector2Array([pied + Vector2(-0.4, 0.04) * u, pied + Vector2(0.4, 0.04) * u, pied + Vector2(0.14, 0.26) * u, pied + Vector2(-0.16, 0.22) * u]), Color("33235a"))
				c.draw_rect(Rect2(pied + Vector2(-0.45, 0.0) * u, Vector2(0.9, 0.09) * u), Color("a9c8ff"))
				var cube := Rect2(pied + Vector2(-0.26, -0.52) * u, Vector2(0.52, 0.52) * u)
				c.draw_rect(cube, corps_e[k])
				c.draw_rect(cube, ENCRE, false, trait_e)
				for x: float in [-0.13, 0.05]:
					c.draw_rect(Rect2(cube.get_center() + Vector2(u * (x + 0.05 * regard), -u * 0.13), Vector2(u * 0.08, u * 0.16)), Color.WHITE)
				# 💬 la bulle : la pointe d'abord, puis le papier cerclé d'encre et de la couleur du joueur
				var pointe_b := PackedVector2Array([pied + Vector2(-0.14, -0.92) * u, pied + Vector2(0.16, -0.92) * u, pied + Vector2(0.03 * regard, -0.6) * u, pied + Vector2(-0.14, -0.92) * u])
				c.draw_colored_polygon(pointe_b, liseres_e[k])
				c.draw_polyline(pointe_b, ENCRE, trait_e, true)
				var boite := Rect2(pied + Vector2(-0.46, -1.66) * u, Vector2(0.92, 0.8) * u)
				var encre_b := StyleBoxFlat.new()
				encre_b.bg_color = ENCRE
				encre_b.set_corner_radius_all(int(u * 0.26))
				encre_b.draw(c.get_canvas_item(), boite.grow(trait_e * 0.7))
				var papier_b := StyleBoxFlat.new()
				papier_b.bg_color = Color("fff8e6")
				papier_b.border_color = liseres_e[k]
				papier_b.set_border_width_all(maxi(2, int(u * 0.07)))
				papier_b.set_corner_radius_all(int(u * 0.24))
				papier_b.draw(c.get_canvas_item(), boite)
				BULLE.dessiner_icone(c, boite.get_center(), u * 0.6, numeros_e[k])
			# ⌨️ le pavé des touches 1 à 4 : la 1 et la 3 enfoncées, aux couleurs des deux bulles
			var police_e := ThemeDB.fallback_font
			for k in 4:
				var touche := Rect2(centre + Vector2(0.84 + (k % 2) * 0.43, 0.04 + (k >> 1) * 0.45) * u, Vector2(0.37, 0.34) * u)
				var teinte_t := Color(0.24, 0.19, 0.42)
				if k == 0:
					teinte_t = liseres_e[0]
				elif k == 2:
					teinte_t = liseres_e[1]
				var enfoncee: bool = k == 0 or k == 2
				c.draw_rect(Rect2(touche.position + Vector2(0.0, u * 0.07), touche.size), ENCRE)
				if enfoncee:
					touche.position.y += u * 0.04
				c.draw_rect(touche, teinte_t)
				c.draw_rect(touche, Color.WHITE if enfoncee else ACCENT, false, 1.0)
				c.draw_string(police_e, touche.position + Vector2(0.0, u * 0.27), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, touche.size.x, int(u * 0.25), Color.WHITE if enfoncee else Color(1.0, 0.96, 0.8))
			# 📶 les ondes : c'est en ligne que ça se passe
			var antenne := centre + Vector2(1.25, -0.22) * u
			c.draw_circle(antenne, u * 0.06, ACCENT)
			for k in 3:
				c.draw_arc(antenne, u * (0.2 + k * 0.17), -PI * 0.78, -PI * 0.22, 10, Color(ACCENT, 0.95 - k * 0.25), maxf(1.5, u * 0.055), true)
		"eclat":
			# 🎶 La puce sert de clé à une portée de cinq pistes dorées qui file devant le soleil de silicium ; les notes sont des pastilles de soudure aux hampes en éclair
			var astre := centre + Vector2(0.75, -0.18) * u
			c.draw_circle(astre, u * 0.8, Color("f3dfa6"))
			c.draw_circle(astre, u * 0.74, Color("e6bf6c"))
			for k in 3: # 🔊 le soleil pulse comme un haut-parleur
				c.draw_arc(astre, u * (0.2 + k * 0.18), 0.0, TAU, 28, Color("f3dfa6"), maxf(1.0, u * 0.03), true)
			var vert_s := Color("123b33")
			# 🎼 la portée : un ruban de circuit vert sombre, puis ses cinq pistes dorées qui font le même coude
			for passe in 2:
				for k in 5:
					var y_piste: float = centre.y + u * (0.7 - k * 0.2)
					var piste := PackedVector2Array([Vector2(centre.x - u * 0.75, y_piste), Vector2(centre.x - u * 0.5, y_piste), Vector2(centre.x - u * 0.3, y_piste - u * 0.2), Vector2(r.end.x, y_piste - u * 0.2)])
					if passe == 0:
						c.draw_polyline(piste, vert_s, u * 0.3)
					else:
						c.draw_polyline(piste, ACCENT, maxf(1.2, u * 0.035), true)
			# 💾 la puce, vue de dessus : pattes dorées, liseré cuivre, cœur doré frappé d'un éclair
			var puce_c := centre + Vector2(-1.15, 0.3) * u
			for b in 4:
				var decal: float = (b - 1.5) * 0.22 * u
				for s: float in [-1.0, 1.0]:
					c.draw_rect(Rect2(puce_c.x + decal - u * 0.04, puce_c.y + s * u * 0.5 - u * 0.07, u * 0.08, u * 0.14), ACCENT)
				c.draw_rect(Rect2(puce_c.x - u * 0.57, puce_c.y + decal - u * 0.04, u * 0.14, u * 0.08), ACCENT)
			var boitier := Rect2(puce_c - Vector2(0.45, 0.45) * u, Vector2(0.9, 0.9) * u)
			c.draw_rect(boitier, vert_s)
			c.draw_rect(boitier, Color("c9833f"), false, maxf(1.5, u * 0.05))
			c.draw_rect(Rect2(puce_c - Vector2(0.25, 0.25) * u, Vector2(0.5, 0.5) * u), ACCENT)
			var eclair_c := PackedVector2Array()
			for p: Vector2 in [Vector2(0.06, -0.2), Vector2(-0.13, 0.03), Vector2(-0.02, 0.03), Vector2(-0.07, 0.2), Vector2(0.13, -0.04), Vector2(0.02, -0.04)]:
				eclair_c.append(puce_c + p * u)
			c.draw_colored_polygon(eclair_c, vert_s)
			# 🎵 les trois notes, qui montent : la première a son crochet, les deux autres partagent une barre
			var orange_n := Color("e08a12")
			var jaune_n := Color("ffe14a")
			var tetes: Array[Vector2] = [Vector2(-0.05, 0.5), Vector2(0.6, 0.3), Vector2(1.25, 0.1)]
			var hampes: Array[PackedVector2Array] = []
			for t: Vector2 in tetes:
				var o_n := centre + t * u
				hampes.append(PackedVector2Array([o_n + Vector2(0.12, 0.0) * u, o_n + Vector2(0.12, -0.4) * u, o_n + Vector2(0.0, -0.33) * u, o_n + Vector2(0.12, -0.8) * u]))
			var crochet_n := PackedVector2Array([hampes[0][3], hampes[0][3] + Vector2(0.2, 0.1) * u, hampes[0][3] + Vector2(0.24, 0.3) * u])
			var barre_n := PackedVector2Array([hampes[1][3], hampes[2][3]])
			for passe in 2:
				var teinte_n: Color = orange_n if passe == 0 else jaune_n
				var large_n: float = u * (0.12 if passe == 0 else 0.055)
				for h in hampes:
					c.draw_polyline(h, teinte_n, large_n, true)
				c.draw_polyline(crochet_n, teinte_n, large_n, true)
				c.draw_polyline(barre_n, teinte_n, large_n + u * 0.05, true)
			for t: Vector2 in tetes:
				var o_n := centre + t * u
				c.draw_circle(o_n, u * 0.17, ENCRE)
				c.draw_circle(o_n, u * 0.135, jaune_n)
				c.draw_circle(o_n, u * 0.05, vert_s)
			for e: Vector2 in [Vector2(0.45, -0.72), Vector2(-0.35, -0.55), Vector2(1.05, -0.2)]: # ✨ les étincelles
				var o_e := centre + e * u
				c.draw_colored_polygon(PackedVector2Array([o_e + Vector2(0.0, -0.11) * u, o_e + Vector2(0.035, -0.035) * u, o_e + Vector2(0.11, 0.0) * u, o_e + Vector2(0.035, 0.035) * u, o_e + Vector2(0.0, 0.11) * u, o_e + Vector2(-0.035, 0.035) * u, o_e + Vector2(-0.11, 0.0) * u, o_e + Vector2(-0.035, -0.035) * u]), Color.WHITE)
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
		"vitrine":
			# 🛍️ Une devanture : le combattant sur son île derrière la vitre, sous le store rayé et le projecteur ; à droite le gros bouton d'achat, la jauge des économies et les tuiles des combattants
			var vitre := Rect2(centre + Vector2(-1.34, -0.56) * u, Vector2(1.34, 1.4) * u)
			c.draw_rect(vitre, Color("2456b8"))
			c.draw_colored_polygon(PackedVector2Array([vitre.position + Vector2(0.0, 0.62) * u, vitre.position + Vector2(1.34, 0.2) * u, vitre.position + Vector2(1.34, 0.62) * u, vitre.position + Vector2(0.0, 1.04) * u]), Color("5b8cff"))
			var socle: Vector2 = Vector2(vitre.get_center().x, vitre.end.y - u * 0.34)
			# 🔦 le projecteur qui tombe sur le combattant
			c.draw_colored_polygon(PackedVector2Array([Vector2(socle.x - u * 0.1, vitre.position.y), Vector2(socle.x + u * 0.1, vitre.position.y), Vector2(socle.x + u * 0.58, socle.y), Vector2(socle.x - u * 0.58, socle.y)]), Color(1.0, 1.0, 1.0, 0.2))
			# 🏝️ l'île et le cube en grand
			c.draw_colored_polygon(PackedVector2Array([socle + Vector2(-0.52, 0.0) * u, socle + Vector2(0.52, 0.0) * u, socle + Vector2(0.2, 0.28) * u, socle + Vector2(-0.24, 0.24) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(socle + Vector2(-0.58, -0.06) * u, Vector2(1.16, 0.12) * u), Color("5fb33f"))
			var vedette := Rect2(socle + Vector2(-0.33, -0.72) * u, Vector2(0.66, 0.66) * u)
			c.draw_rect(vedette, Color("ff6a3d"))
			c.draw_rect(vedette, ENCRE, false, maxf(1.5, u * 0.04))
			for x: float in [-0.16, 0.07]:
				c.draw_rect(Rect2(vedette.get_center() + Vector2(u * x, -u * 0.15), Vector2(u * 0.09, u * 0.18)), Color.WHITE)
			# ✨ les reflets de la vitre, puis son cadre
			for k in 2:
				var reflet: Vector2 = vitre.position + Vector2(0.12 + k * 0.14, 0.1) * u
				c.draw_line(reflet + Vector2(0.22, 0.0) * u, reflet + Vector2(0.0, 0.3) * u, Color(1.0, 1.0, 1.0, 0.4), maxf(1.5, u * 0.05))
			c.draw_rect(vitre, ENCRE, false, maxf(3.0, u * 0.11))
			c.draw_rect(vitre, ACCENT, false, maxf(1.5, u * 0.05))
			# ⛱️ le store rayé rouge et blanc, à festons
			var largeur_raie: float = (vitre.size.x + u * 0.12) / 7.0
			for k in 7:
				var raie := Rect2(vitre.position.x - u * 0.06 + k * largeur_raie, vitre.position.y - u * 0.34, largeur_raie, u * 0.3)
				var teinte: Color = Color("e5484d") if k % 2 == 0 else Color("eef0ff")
				c.draw_rect(raie, teinte)
				c.draw_circle(Vector2(raie.get_center().x, raie.end.y), largeur_raie * 0.5, teinte)
			c.draw_rect(Rect2(vitre.position.x - u * 0.06, vitre.position.y - u * 0.38, vitre.size.x + u * 0.12, u * 0.07), ENCRE)
			# 🪙 le gros bouton d'achat : une pièce et son prix
			var bouton := Rect2(centre + Vector2(0.14, -0.86) * u, Vector2(1.34, 0.46) * u)
			var plaque_b := StyleBoxFlat.new()
			plaque_b.bg_color = ACCENT
			plaque_b.border_color = ENCRE
			plaque_b.set_border_width_all(int(maxf(1.0, u * 0.04)))
			plaque_b.border_width_bottom = int(maxf(2.0, u * 0.1))
			plaque_b.set_corner_radius_all(int(u * 0.14))
			plaque_b.draw(c.get_canvas_item(), bouton)
			var piece: Vector2 = bouton.position + Vector2(0.3, 0.2) * u
			c.draw_circle(piece, u * 0.15, ENCRE)
			c.draw_circle(piece, u * 0.12, Color("ffe9a8"))
			c.draw_circle(piece, u * 0.06, Color("c98a1e"))
			c.draw_rect(Rect2(bouton.position + Vector2(0.54, 0.11) * u, Vector2(0.62, 0.09) * u), ENCRE)
			c.draw_rect(Rect2(bouton.position + Vector2(0.54, 0.25) * u, Vector2(0.4, 0.06) * u), Color("9a6412"))
			# 💰 la jauge des économies, presque pleine, une pièce au bout
			var jauge := Rect2(centre + Vector2(0.14, -0.26) * u, Vector2(1.34, 0.12) * u)
			c.draw_rect(jauge, Color(1.0, 1.0, 1.0, 0.18))
			c.draw_rect(Rect2(jauge.position, Vector2(jauge.size.x * 0.72, jauge.size.y)), Color("5bffb0"))
			var bout: Vector2 = jauge.position + Vector2(jauge.size.x * 0.72, jauge.size.y * 0.5)
			c.draw_circle(bout, u * 0.11, ENCRE)
			c.draw_circle(bout, u * 0.08, ACCENT)
			# 🧩 les tuiles : la choisie cerclée d'or, les débloquées en couleur, les trop chères éteintes
			var robes: Array[Color] = [Color("ff6a3d"), Color("5be07a"), Color("c78bff"), Color("5b8cff"), Color("ff8ad0"), Color("7df6ff"), Color("e5484d"), Color("eef0ff")]
			for k in 8:
				var tuile := Rect2(centre + Vector2(0.14 + (k % 4) * 0.345, floori(k / 4.0) * 0.46) * u, Vector2(0.305, 0.4) * u)
				var eteinte: bool = k >= 6
				c.draw_rect(tuile, Color(0.16, 0.13, 0.27) if eteinte else Color(0.3, 0.22, 0.5))
				var figurine := Rect2(tuile.get_center() - Vector2(0.1, 0.07) * u, Vector2(0.2, 0.2) * u)
				c.draw_rect(figurine, Color(0.36, 0.33, 0.5) if eteinte else robes[k])
				if not eteinte:
					for x: float in [-0.055, 0.02]:
						c.draw_rect(Rect2(figurine.get_center() + Vector2(u * x, -u * 0.05), Vector2(u * 0.035, u * 0.07)), ENCRE)
				if k == 0:
					c.draw_rect(tuile, ACCENT, false, maxf(1.5, u * 0.05))
		"remonter":
			# 🪂 Le cube est tombé à côté de l'île, au-dessus du vide rouge : le spécial vers le haut (chevrons dorés) le renvoie en cloche jusqu'au fanion planté sur l'herbe
			var trait_r: float = maxf(1.5, u * 0.04)
			for k in 3: # 🕳️ le vide, de plus en plus rouge vers le bas
				var gouffre := StyleBoxFlat.new()
				gouffre.bg_color = Color(0.9, 0.2, 0.25, 0.17)
				gouffre.corner_radius_bottom_left = 10
				gouffre.corner_radius_bottom_right = 10
				var haut_v: float = r.end.y - u * (0.45 - k * 0.15)
				gouffre.draw(c.get_canvas_item(), Rect2(r.position.x, haut_v, r.size.x, r.end.y - haut_v))
			# 🏝️ l'île, à droite, et son fanion doré : c'est là qu'il faut revenir
			var coin_i := centre + Vector2(0.02, 0.1) * u
			c.draw_colored_polygon(PackedVector2Array([coin_i + Vector2(0.06, 0.08) * u, coin_i + Vector2(1.3, 0.08) * u, coin_i + Vector2(1.02, 0.46) * u, coin_i + Vector2(0.62, 0.72) * u, coin_i + Vector2(0.3, 0.5) * u]), Color("6b4a33"))
			c.draw_rect(Rect2(coin_i, Vector2(1.36, 0.13) * u), Color("5fb33f"))
			c.draw_rect(Rect2(coin_i, Vector2(1.36, 0.045) * u), Color("9be36a"))
			var mat_f := coin_i + Vector2(1.12, 0.0) * u
			c.draw_line(mat_f, mat_f + Vector2(0.0, -0.62) * u, Color("eef0ff"), maxf(1.5, u * 0.045))
			c.draw_colored_polygon(PackedVector2Array([mat_f + Vector2(0.0, -0.62) * u, mat_f + Vector2(-0.34, -0.5) * u, mat_f + Vector2(0.0, -0.38) * u]), ACCENT)
			# 🌀 la cloche : du bas de la chute jusqu'à l'herbe, en pointillés
			var depart_r := centre + Vector2(-1.43, 0.6) * u
			var sommet_r := centre + Vector2(-1.28, -1.55) * u
			var arrivee_r := centre + Vector2(0.44, -0.14) * u
			var demi_r: float = u * 0.24
			var cube_r := Vector2.ZERO
			for j in 15:
				var t: float = (j + 1) / 16.0
				var p := depart_r.lerp(sommet_r, t).lerp(sommet_r.lerp(arrivee_r, t), t)
				if j == 5:
					cube_r = p
				elif j > 6 and j < 14:
					c.draw_circle(p, u * 0.045, Color(1.0, 1.0, 1.0, 0.85))
			# 👻 là où il flottait : le cube en fantôme, et les traits de sa chute
			var fantome_r := Rect2(depart_r - Vector2(demi_r, demi_r), Vector2(demi_r, demi_r) * 2.0)
			c.draw_rect(fantome_r, Color(0.36, 0.55, 1.0, 0.28))
			c.draw_rect(fantome_r, Color(0.66, 0.78, 1.0, 0.6), false, 1.0)
			# ⏫ le spécial vers le haut : trois chevrons dorés qui poussent le cube
			for k in 3:
				var pointe_c := cube_r + Vector2(0.0, 0.36 + k * 0.2) * u
				var aile: float = u * (0.26 - k * 0.04)
				c.draw_polyline(PackedVector2Array([pointe_c + Vector2(-aile, aile * 0.6), pointe_c, pointe_c + Vector2(aile, aile * 0.6)]), Color(ACCENT, 1.0 - k * 0.28), maxf(2.0, u * (0.09 - k * 0.015)), true)
			# 🟦 le cube, en pleine remontée, les yeux sur l'île
			var corps_r := Rect2(cube_r - Vector2(demi_r, demi_r), Vector2(demi_r, demi_r) * 2.0)
			c.draw_rect(corps_r, Color("5b8cff"))
			c.draw_rect(corps_r, ENCRE, false, trait_r)
			for x: float in [-0.07, 0.1]:
				c.draw_rect(Rect2(cube_r + Vector2(u * x, -u * 0.15), Vector2(u * 0.075, u * 0.15)), Color.WHITE)
			# 🎯 la place qui l'attend sur l'herbe
			c.draw_rect(Rect2(arrivee_r - Vector2(demi_r, demi_r), Vector2(demi_r, demi_r) * 2.0), Color(1.0, 1.0, 1.0, 0.55), false, 1.0)
		"rubriques":
			# 🗂️ Les six rubriques des paramètres, chacune avec son pictogramme et son titre doré souligné, puis ses réglages : curseurs, interrupteurs, touches, boutons, lignes de texte
			var sortes_p: Array[int] = [0, 0, 1, 2, 3, 3, 0, 1, 4, 4, 5, 5] # 🎚️ deux réglages par rubrique
			var trait_p: float = maxf(1.0, u * 0.03)
			for k in 6:
				var bloc := Rect2(centre + Vector2(-1.68 + (k % 3) * 1.14, -0.9 + floori(k / 3.0) * 0.94) * u, Vector2(1.08, 0.86) * u)
				var fiche_p := StyleBoxFlat.new()
				fiche_p.bg_color = Color(0.21, 0.16, 0.37)
				fiche_p.set_corner_radius_all(int(u * 0.1))
				fiche_p.draw(c.get_canvas_item(), bloc)
				# 🏷️ le titre doré et son filet
				c.draw_rect(Rect2(bloc.position + Vector2(0.42, 0.13) * u, Vector2([0.3, 0.52, 0.56, 0.46, 0.58, 0.44][k] * u, 0.14 * u)), ACCENT)
				c.draw_line(bloc.position + Vector2(0.08, 0.4) * u, bloc.position + Vector2(1.0, 0.4) * u, Color(ACCENT, 0.55), trait_p)
				# 🔣 le pictogramme : haut-parleur, écran, croix de manette, épées croisées, joueur, « i »
				var o_p := bloc.position + Vector2(0.22, 0.2) * u
				var e_p: float = u * 0.13
				match k:
					0:
						c.draw_colored_polygon(PackedVector2Array([o_p + Vector2(-1.0, -0.4) * e_p, o_p + Vector2(-0.45, -0.4) * e_p, o_p + Vector2(0.2, -1.0) * e_p, o_p + Vector2(0.2, 1.0) * e_p, o_p + Vector2(-0.45, 0.4) * e_p, o_p + Vector2(-1.0, 0.4) * e_p]), ACCENT)
						c.draw_arc(o_p + Vector2(0.2, 0.0) * e_p, e_p * 0.75, -0.9, 0.9, 8, ACCENT, maxf(1.2, e_p * 0.25), true)
					1:
						c.draw_rect(Rect2(o_p + Vector2(-1.05, -0.85) * e_p, Vector2(2.1, 1.35) * e_p), ACCENT)
						c.draw_rect(Rect2(o_p + Vector2(-0.75, -0.58) * e_p, Vector2(1.5, 0.8) * e_p), Color(0.21, 0.16, 0.37))
						c.draw_rect(Rect2(o_p + Vector2(-0.55, 0.72) * e_p, Vector2(1.1, 0.26) * e_p), ACCENT)
					2:
						c.draw_rect(Rect2(o_p + Vector2(-0.33, -1.0) * e_p, Vector2(0.66, 2.0) * e_p), ACCENT)
						c.draw_rect(Rect2(o_p + Vector2(-1.0, -0.33) * e_p, Vector2(2.0, 0.66) * e_p), ACCENT)
					3:
						for s: float in [-1.0, 1.0]:
							c.draw_line(o_p + Vector2(-0.9 * s, 0.95) * e_p, o_p + Vector2(0.9 * s, -0.95) * e_p, ACCENT, maxf(1.5, e_p * 0.36), true)
							c.draw_line(o_p + Vector2(-0.95 * s, 0.25) * e_p, o_p + Vector2(-0.3 * s, 0.9) * e_p, ACCENT, maxf(1.2, e_p * 0.28), true)
					4:
						c.draw_circle(o_p + Vector2(0.0, -0.5) * e_p, e_p * 0.5, ACCENT)
						c.draw_colored_polygon(PackedVector2Array([o_p + Vector2(-0.95, 1.0) * e_p, o_p + Vector2(-0.55, 0.2) * e_p, o_p + Vector2(0.55, 0.2) * e_p, o_p + Vector2(0.95, 1.0) * e_p]), ACCENT)
					5:
						c.draw_circle(o_p, e_p, ACCENT)
						c.draw_circle(o_p + Vector2(0.0, -0.5) * e_p, e_p * 0.19, ENCRE)
						c.draw_rect(Rect2(o_p + Vector2(-0.17, -0.15) * e_p, Vector2(0.34, 0.8) * e_p), ENCRE)
				# 🎚️ les deux réglages de la rubrique
				for j in 2:
					var gauche_p := bloc.position + Vector2(0.1, 0.54 + j * 0.19) * u
					var large_p: float = u * 0.88
					match sortes_p[k * 2 + j]:
						0: # 🎚️ un curseur
							var plein: float = large_p * [0.74, 0.42, 0.6][(k + j) % 3]
							c.draw_line(gauche_p, gauche_p + Vector2(large_p, 0.0), Color(1.0, 1.0, 1.0, 0.22), maxf(2.0, u * 0.06))
							c.draw_line(gauche_p, gauche_p + Vector2(plein, 0.0), Color("5bffb0"), maxf(2.0, u * 0.06))
							c.draw_circle(gauche_p + Vector2(plein, 0.0), maxf(2.5, u * 0.07), Color.WHITE)
						1, 2: # 🔘 un interrupteur, allumé ou éteint, après son libellé
							var allume: bool = sortes_p[k * 2 + j] == 1
							c.draw_line(gauche_p, gauche_p + Vector2(large_p * 0.5, 0.0), Color(1.0, 1.0, 1.0, 0.45), maxf(1.5, u * 0.045))
							var bascule := gauche_p + Vector2(large_p * 0.7, 0.0)
							c.draw_line(bascule, bascule + Vector2(large_p * 0.3, 0.0), Color("5bffb0") if allume else Color(0.45, 0.42, 0.6), maxf(3.0, u * 0.13), true)
							c.draw_circle(bascule + Vector2(large_p * (0.3 if allume else 0.0), 0.0), maxf(2.0, u * 0.065), Color.WHITE)
						3: # ⌨️ une rangée de touches
							for t in 4:
								var touche_p := Rect2(gauche_p + Vector2(t * 0.23 * u, -0.07 * u), Vector2(0.19, 0.14) * u)
								c.draw_rect(touche_p, Color("5b8cff") if t == j + 1 else Color(0.4, 0.33, 0.62))
						4: # 🔲 deux boutons : le compte en bleu, l'aide en doré
							var bouton_p := StyleBoxFlat.new()
							bouton_p.bg_color = Color("5b8cff") if j == 0 else Color(0.4, 0.33, 0.62)
							bouton_p.set_corner_radius_all(int(u * 0.06))
							bouton_p.draw(c.get_canvas_item(), Rect2(gauche_p + Vector2(0.0, -0.07 * u), Vector2(large_p * (0.8 if j == 0 else 0.6), 0.14 * u)))
						5: # 📄 des lignes de texte
							c.draw_line(gauche_p, gauche_p + Vector2(large_p * (0.9 if j == 0 else 0.55), 0.0), Color(1.0, 1.0, 1.0, 0.45), maxf(1.5, u * 0.045))
		"kyoto":
			# 🎶 Un petit torii sur son îlot devant le soleil corail, des notes dont la tête est une fleur de cerisier ; à droite les deux noms soulignés comme des liens, et le pointeur qui clique sur le second
			var astre_k := centre + Vector2(-0.98, -0.02) * u
			c.draw_circle(astre_k, u * 0.74, Color("f29a80"))
			var pied_k := centre + Vector2(-0.98, 0.62) * u
			c.draw_colored_polygon(PackedVector2Array([pied_k + Vector2(-0.62, 0.04) * u, pied_k + Vector2(0.62, 0.04) * u, pied_k + Vector2(0.24, 0.32) * u, pied_k + Vector2(-0.2, 0.28) * u]), Color("6f6480"))
			c.draw_rect(Rect2(pied_k + Vector2(-0.68, 0.0) * u, Vector2(1.36, 0.1) * u), Color("efe8d6"))
			var laque_k := Color("cf3a2e")
			for s: float in [-1.0, 1.0]: # ⛩️ le torii
				c.draw_rect(Rect2(pied_k.x + s * u * 0.3 - u * 0.045, pied_k.y - u * 0.74, u * 0.09, u * 0.74), laque_k)
			c.draw_colored_polygon(PackedVector2Array([pied_k + Vector2(-0.56, -0.88) * u, pied_k + Vector2(0.56, -0.88) * u, pied_k + Vector2(0.47, -0.77) * u, pied_k + Vector2(-0.47, -0.77) * u]), Color("2c2629"))
			c.draw_rect(Rect2(pied_k + Vector2(-0.43, -0.66) * u, Vector2(0.86, 0.07) * u), laque_k)
			# 🎵 les notes-fleurs : hampe et crochet crème cernés d'encre, cinq pétales roses pour tête
			for n: Vector2 in [Vector2(-1.54, -0.52), Vector2(-0.36, -0.5)]:
				var tete_k := centre + n * u
				var hampe_k := PackedVector2Array([tete_k + Vector2(0.14, 0.0) * u, tete_k + Vector2(0.14, -0.36) * u, tete_k + Vector2(0.3, -0.27) * u, tete_k + Vector2(0.32, -0.14) * u])
				c.draw_polyline(hampe_k, ENCRE, u * 0.12, true)
				for q in 5:
					c.draw_circle(tete_k + Vector2.from_angle(q * TAU / 5.0 - PI * 0.5) * u * 0.1, u * 0.115, ENCRE)
				c.draw_polyline(hampe_k, Color("fff8e6"), maxf(1.5, u * 0.055), true)
				for q in 5:
					c.draw_circle(tete_k + Vector2.from_angle(q * TAU / 5.0 - PI * 0.5) * u * 0.1, u * 0.085, Color("fcd3e2") if q % 2 == 0 else Color("f4a3c4"))
				c.draw_circle(tete_k, u * 0.05, Color("ffe14a"))
			# 🔗 les deux noms, soulignés : celui que le pointeur survole s'éclaire et se cercle d'or
			var police_k := ThemeDB.fallback_font
			var corps_k: int = maxi(8, int(u * 0.27))
			var noms_k: Array[String] = ["roalteck", "Obstinate"]
			for k in 2:
				var plaque_k := Rect2(centre + Vector2(-0.06, -0.72 + k * 0.66) * u, Vector2(1.72, 0.52) * u)
				var survol: bool = k == 1
				var fond_k := StyleBoxFlat.new()
				fond_k.bg_color = Color(0.21, 0.16, 0.37)
				fond_k.border_color = ACCENT if survol else Color(0.4, 0.33, 0.62)
				fond_k.set_border_width_all(maxi(1, int(u * 0.04)))
				fond_k.set_corner_radius_all(int(u * 0.14))
				fond_k.draw(c.get_canvas_item(), plaque_k)
				var bleu_k: Color = Color("c4e6ff") if survol else Color("8fd0ff")
				var large_k: float = police_k.get_string_size(noms_k[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, corps_k).x
				var base_k := Vector2(plaque_k.get_center().x - large_k * 0.5, plaque_k.get_center().y + corps_k * 0.32)
				c.draw_string(police_k, base_k, noms_k[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, corps_k, bleu_k)
				c.draw_line(base_k + Vector2(0.0, u * 0.07), base_k + Vector2(large_k, u * 0.07), bleu_k, maxf(1.0, u * 0.03))
			# 🖱️ le pointeur, et les trois traits du clic
			var bec_k := centre + Vector2(1.5, 0.36) * u
			for a: float in [-1.15, -0.5, 0.15]:
				c.draw_line(bec_k + Vector2.from_angle(a) * u * 0.1, bec_k + Vector2.from_angle(a) * u * 0.24, ACCENT, maxf(1.5, u * 0.045), true)
			var fleche_k := PackedVector2Array()
			for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(0.26, 0.76), Vector2(0.44, 1.16), Vector2(0.6, 1.08), Vector2(0.42, 0.7), Vector2(0.74, 0.7)]:
				fleche_k.append(bec_k + p * u * 0.42)
			c.draw_colored_polygon(fleche_k, Color.WHITE)
			fleche_k.append(fleche_k[0])
			c.draw_polyline(fleche_k, ENCRE, maxf(1.2, u * 0.04), true)
		"chargement":
			# 📏 Deux cartes de chargement devant la toise : l'ancien cube minuscule en pointillés, le même à sa vraie taille de combat, son voisin plus grand, et la barre qui se remplit
			var sol_c: float = centre.y + u * 0.4
			var toise_x: float = centre.x - u * 1.27
			var cartes_x: Array[float] = [-1.2, 0.16]
			var bandes: Array[Color] = [Color("5be07a"), Color("c78bff")]
			for k in 2:
				var fiche_c := Rect2(centre + Vector2(cartes_x[k], -0.86) * u, Vector2(1.24, 1.42) * u)
				c.draw_rect(fiche_c, Color(0.16, 0.12, 0.28))
				c.draw_rect(Rect2(fiche_c.position, Vector2(fiche_c.size.x, u * 0.12)), bandes[k])
				c.draw_rect(Rect2(fiche_c.position.x, sol_c, fiche_c.size.x, fiche_c.end.y - sol_c), Color(0.24, 0.19, 0.42))
				c.draw_rect(fiche_c, Color(0.62, 0.56, 0.85), false, maxf(1.0, u * 0.03))
			# 📏 la toise et ses graduations, et le trait doré de la vraie taille qui traverse la première carte
			var haut_vrai: float = sol_c - u * 0.66
			c.draw_line(Vector2(toise_x, sol_c), Vector2(toise_x, centre.y - u * 0.86), Color("eef0ff"), maxf(1.5, u * 0.045))
			for k in 7:
				var y_g: float = sol_c - k * u * 0.2
				c.draw_line(Vector2(toise_x, y_g), Vector2(toise_x + u * (0.16 if k % 2 == 0 else 0.09), y_g), Color("eef0ff"), maxf(1.0, u * 0.03))
			c.draw_dashed_line(Vector2(toise_x, haut_vrai), Vector2(centre.x + u * 0.04, haut_vrai), ACCENT, maxf(1.0, u * 0.035), u * 0.09)
			c.draw_colored_polygon(PackedVector2Array([Vector2(toise_x - u * 0.14, haut_vrai - u * 0.09), Vector2(toise_x - u * 0.02, haut_vrai), Vector2(toise_x - u * 0.14, haut_vrai + u * 0.09)]), ACCENT)
			# 🐜 avant : le cube minuscule, en pointillés
			var petit_carre := Rect2(centre.x - u * 1.08, sol_c - u * 0.2, u * 0.2, u * 0.2)
			var coins_m: Array[Vector2] = [petit_carre.position, Vector2(petit_carre.end.x, petit_carre.position.y), petit_carre.end, Vector2(petit_carre.position.x, petit_carre.end.y)]
			for k in 4:
				c.draw_dashed_line(coins_m[k], coins_m[(k + 1) % 4], Color(1.0, 1.0, 1.0, 0.6), maxf(1.0, u * 0.03), u * 0.05)
			# ⬆️ la flèche qui le fait grandir
			var pointe: Vector2 = Vector2(petit_carre.get_center().x, haut_vrai + u * 0.1)
			c.draw_line(Vector2(pointe.x, petit_carre.position.y - u * 0.07), pointe + Vector2(0.0, u * 0.1), ACCENT, maxf(1.5, u * 0.05))
			c.draw_colored_polygon(PackedVector2Array([pointe, pointe + Vector2(-0.1, 0.14) * u, pointe + Vector2(0.1, 0.14) * u]), ACCENT)
			# 🟩 après : le même, à sa vraie taille de combat
			var grand := Rect2(centre.x - u * 0.78, haut_vrai, u * 0.66, u * 0.66)
			c.draw_rect(grand, Color("5be07a"))
			c.draw_rect(grand, ENCRE, false, maxf(1.5, u * 0.04))
			for x: float in [-0.16, 0.07]:
				c.draw_rect(Rect2(grand.get_center() + Vector2(u * x, -u * 0.16), Vector2(u * 0.09, u * 0.18)), Color.WHITE)
			# 🟪 le voisin, plus grand : chacun sa taille, les pieds sur la même ligne
			var voisin := Rect2(centre.x + u * 0.47, sol_c - u * 0.96, u * 0.62, u * 0.96)
			c.draw_rect(voisin, Color("c78bff"))
			c.draw_rect(voisin, ENCRE, false, maxf(1.5, u * 0.04))
			for x: float in [-0.16, 0.07]:
				c.draw_rect(Rect2(Vector2(voisin.get_center().x + u * x, voisin.position.y + u * 0.16), Vector2(u * 0.09, u * 0.18)), Color.WHITE)
			# ✅ la pastille verte : la carte est bien remplie
			var pastille: Vector2 = centre + Vector2(1.24, -0.56) * u
			c.draw_circle(pastille, u * 0.15, ENCRE)
			c.draw_circle(pastille, u * 0.12, Color("5bffb0"))
			c.draw_polyline(PackedVector2Array([pastille + Vector2(-0.06, 0.0) * u, pastille + Vector2(-0.015, 0.05) * u, pastille + Vector2(0.065, -0.05) * u]), ENCRE, maxf(1.0, u * 0.035))
			# ⏳ la barre de chargement
			var barre_c := Rect2(centre + Vector2(-1.4, 0.72) * u, Vector2(2.8, 0.14) * u)
			c.draw_rect(barre_c, Color(1.0, 1.0, 1.0, 0.18))
			c.draw_rect(Rect2(barre_c.position, Vector2(barre_c.size.x * 0.8, barre_c.size.y)), ACCENT)
		"champion":
			# 🏆 Le favori couronné sur son île, devant son bandeau oblique, sa médaille à côté, et à droite le bilan de trois combattants
			var sc: Vector2 = centre + Vector2(-u * 0.62, 0.0)
			var bandeau := PackedVector2Array([sc + Vector2(-0.95, -0.4) * u, sc + Vector2(0.95, -0.86) * u, sc + Vector2(0.95, 0.44) * u, sc + Vector2(-0.95, 0.86) * u])
			c.draw_colored_polygon(bandeau, Color("2456b8"))
			c.draw_colored_polygon(PackedVector2Array([bandeau[0], bandeau[1], bandeau[1] + Vector2(0.0, u * 0.13), bandeau[0] + Vector2(0.0, u * 0.13)]), Color("5b8cff"))
			# 🏝️ l'île, le cube et sa couronne
			c.draw_colored_polygon(PackedVector2Array([sc + Vector2(-0.5, 0.5) * u, sc + Vector2(0.5, 0.5) * u, sc + Vector2(0.18, 0.8) * u, sc + Vector2(-0.2, 0.75) * u]), Color("33235a"))
			c.draw_rect(Rect2(sc + Vector2(-0.56, 0.42) * u, Vector2(1.12, 0.11) * u), Color("a9c8ff"))
			var heros := Rect2(sc + Vector2(-0.3, -0.18) * u, Vector2(0.6, 0.6) * u)
			c.draw_rect(heros, Color("ff6a3d"))
			c.draw_rect(heros, ENCRE, false, maxf(1.5, u * 0.04))
			for x: float in [-0.14, 0.06]:
				c.draw_rect(Rect2(heros.get_center() + Vector2(u * x, -u * 0.12), Vector2(u * 0.08, u * 0.16)), Color.WHITE)
			var couronne := PackedVector2Array()
			for p: Vector2 in [Vector2(-0.24, -0.22), Vector2(-0.26, -0.5), Vector2(-0.12, -0.36), Vector2(0.0, -0.56), Vector2(0.12, -0.36), Vector2(0.26, -0.5), Vector2(0.24, -0.22)]:
				couronne.append(sc + p * u)
			c.draw_colored_polygon(couronne, ACCENT)
			couronne.append(couronne[0])
			c.draw_polyline(couronne, ENCRE, maxf(1.0, u * 0.03), true)
			# 🏅 la médaille : deux pans de ruban, le disque doré et son étoile
			var med: Vector2 = sc + Vector2(0.62, -0.34) * u
			for s: float in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([med + Vector2(s * 0.02, 0.0) * u, med + Vector2(s * 0.19, 0.0) * u, med + Vector2(s * 0.21, 0.42) * u, med + Vector2(s * 0.11, 0.34) * u, med + Vector2(s * 0.02, 0.42) * u]), Color("e5484d"))
			c.draw_circle(med, u * 0.22, ENCRE)
			c.draw_circle(med, u * 0.19, ACCENT)
			var etoile_m := PackedVector2Array()
			for k in 10:
				etoile_m.append(med + Vector2.from_angle(-PI * 0.5 + TAU * k / 10.0) * u * (0.13 if k % 2 == 0 else 0.055))
			c.draw_colored_polygon(etoile_m, Color("9a6412"))
			# 📊 le bilan : trois lignes (portrait, barre, médaille), le favori en tête
			var portraits: Array[Color] = [Color("ff6a3d"), Color("5be07a"), Color("c78bff")]
			var parts: Array[float] = [0.9, 0.55, 0.3]
			var rangs: Array[Color] = [ACCENT, Color("c9cdf2"), Color("c98a4a")]
			for k in 3:
				var ligne := Rect2(centre + Vector2(0.5, -0.32 + k * 0.42) * u, Vector2(1.14, 0.34) * u)
				c.draw_rect(ligne, Color(0.3, 0.22, 0.5) if k == 0 else Color(0.2, 0.16, 0.34))
				if k == 0:
					c.draw_rect(Rect2(ligne.position, Vector2(maxf(1.5, u * 0.05), ligne.size.y)), ACCENT)
				var portrait := Rect2(ligne.position + Vector2(0.09, 0.04) * u, Vector2(0.26, 0.26) * u)
				c.draw_rect(portrait, portraits[k])
				for x: float in [-0.07, 0.03]:
					c.draw_rect(Rect2(portrait.get_center() + Vector2(u * x, -u * 0.06), Vector2(u * 0.04, u * 0.09)), Color.WHITE)
				var piste := Rect2(ligne.position + Vector2(0.43, 0.13) * u, Vector2(0.4, 0.08) * u)
				c.draw_rect(piste, Color(1.0, 1.0, 1.0, 0.18))
				c.draw_rect(Rect2(piste.position, Vector2(piste.size.x * parts[k], piste.size.y)), Color("eef0ff"))
				c.draw_circle(ligne.position + Vector2(0.99, 0.17) * u, u * 0.09, rangs[k])
		"montee":
			# 🧗 Deux piles de points : une seule marche sous le bot très facile, cinq sous le bot Expert, et l'écusson à gagner sur son îlot
			var sol_m: float = centre.y + u * 0.88
			var colonnes: Array[float] = [-1.22, -0.3]
			var hauteurs: Array[int] = [1, 5]
			for k in 2:
				var x: float = centre.x + colonnes[k] * u
				for j in hauteurs[k]:
					var bloc := Rect2(x - u * 0.27, sol_m - u * 0.19 * (j + 1), u * 0.54, u * 0.16)
					c.draw_rect(bloc.grow(maxf(1.0, u * 0.03)), ENCRE)
					c.draw_rect(bloc, ACCENT)
					c.draw_rect(Rect2(bloc.position, Vector2(bloc.size.x, u * 0.05)), Color("ffe9a8"))
				var expert: bool = k == 1
				var l: float = u * (0.62 if expert else 0.46)
				var h: float = u * (0.48 if expert else 0.36)
				var tete := Rect2(x - l * 0.5, sol_m - u * 0.19 * hauteurs[k] - u * 0.03 - h, l, h)
				# 🤖 la tête du bot : grise et endormie, ou rouge et sourcils froncés
				c.draw_line(Vector2(x, tete.position.y), Vector2(x, tete.position.y - u * 0.13), Color("8d90b8"), maxf(1.5, u * 0.05))
				c.draw_circle(Vector2(x, tete.position.y - u * 0.15), u * 0.065, Color("ffe14a") if expert else Color(0.75, 0.77, 0.85))
				c.draw_rect(tete, Color("d2414a") if expert else Color(0.6, 0.63, 0.72))
				c.draw_rect(tete, ENCRE, false, maxf(1.5, u * 0.04))
				for s: float in [-1.0, 1.0]:
					var oeil_b: Vector2 = tete.get_center() + Vector2(s * l * 0.23, -h * 0.08)
					c.draw_circle(oeil_b, l * 0.15, ENCRE)
					if expert:
						c.draw_circle(oeil_b, l * 0.09, Color("ffe14a"))
						c.draw_line(oeil_b + Vector2(s * l * 0.2, -l * 0.27), oeil_b + Vector2(-s * l * 0.16, -l * 0.1), ENCRE, maxf(1.5, u * 0.06))
					else:
						c.draw_rect(Rect2(oeil_b + Vector2(-l * 0.1, 0.0), Vector2(l * 0.2, l * 0.05)), Color("5bffb0"))
				c.draw_rect(Rect2(x - l * 0.2, tete.end.y - h * 0.24, l * 0.4, h * 0.1), ENCRE)
			# 🏅 l'écusson sur son îlot, et les points dorés qui y mènent
			var but: Vector2 = centre + Vector2(1.15, 0.08) * u
			var demi_ile: float = u * 0.46
			var y_ile: float = but.y + u * 0.46
			c.draw_colored_polygon(PackedVector2Array([Vector2(but.x - demi_ile, y_ile), Vector2(but.x + demi_ile, y_ile), Vector2(but.x + demi_ile * 0.35, y_ile + u * 0.17), Vector2(but.x - demi_ile * 0.2, y_ile + u * 0.21)]), Color("6b4a33"))
			c.draw_rect(Rect2(but.x - demi_ile, y_ile - u * 0.07, demi_ile * 2.0, u * 0.13), Color("5fb33f"))
			for j in 4:
				var t: float = j / 3.0
				c.draw_circle(centre + Vector2(lerpf(0.16, 0.7, t), -0.22 - 0.12 * sin(t * PI)) * u, u * 0.05, ACCENT)
			ECUSSON.dessiner(c, but, u * 0.36, 12)
		"vainqueur":
			# 🎥 Le gagnant bras levés sous les confettis, serré dans le viseur, et la caméra qui s'avance vers lui
			var cadre := Rect2(centre + Vector2(-1.32, -0.6) * u, Vector2(1.5, 1.42) * u)
			var objectif: Vector2 = centre + Vector2(0.78, 0.14) * u
			c.draw_colored_polygon(PackedVector2Array([objectif, Vector2(cadre.end.x, cadre.position.y), cadre.end]), Color(1.0, 1.0, 1.0, 0.1))
			# 🏝️ la plateforme et le vainqueur
			var sol_v: float = centre.y + u * 0.56
			c.draw_rect(Rect2(centre.x - u * 1.7, sol_v, u * 2.3, u * 0.24), Color("6b4a33"))
			c.draw_rect(Rect2(centre.x - u * 1.7, sol_v, u * 2.3, u * 0.1), Color("5fb33f"))
			var gagnant := Rect2(centre.x - u * 0.88, sol_v - u * 0.62, u * 0.62, u * 0.62)
			for s: float in [-1.0, 1.0]: # 🙌 les bras levés
				var epaule: Vector2 = gagnant.get_center() + Vector2(s * 0.31, -0.08) * u
				var poing: Vector2 = epaule + Vector2(s * 0.17, -0.36) * u
				c.draw_line(epaule, poing, Color("3f6ad8"), maxf(2.0, u * 0.09))
				c.draw_rect(Rect2(poing - Vector2(0.09, 0.09) * u, Vector2(0.18, 0.18) * u), ENCRE)
				c.draw_rect(Rect2(poing - Vector2(0.06, 0.06) * u, Vector2(0.12, 0.12) * u), Color("5b8cff"))
			c.draw_rect(gagnant, Color("5b8cff"))
			c.draw_rect(gagnant, ENCRE, false, maxf(1.5, u * 0.04))
			for x: float in [-0.15, 0.07]:
				c.draw_rect(Rect2(gagnant.get_center() + Vector2(u * x, -u * 0.17), Vector2(u * 0.08, u * 0.16)), Color.WHITE)
			c.draw_arc(gagnant.get_center() + Vector2(0.0, u * 0.06), u * 0.12, 0.25, PI - 0.25, 8, ENCRE, maxf(1.5, u * 0.05), true)
			var confettis: Array[Color] = [ACCENT, Color("ff6a3d"), Color("5be07a"), Color("ff8ad0"), Color("eef0ff")]
			for k in 9: # 🎉
				var grain: Vector2 = centre + Vector2(-1.14 + k * 0.145, -0.34 + 0.13 * sin(k * 2.4)) * u
				if absf(grain.x - gagnant.get_center().x) < u * 0.12:
					grain.y -= u * 0.12
				c.draw_set_transform(grain, k * 0.9, Vector2.ONE)
				c.draw_rect(Rect2(-u * 0.045, -u * 0.03, u * 0.09, u * 0.06), confettis[k % 5])
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 🔲 le viseur : quatre coins blancs
			var epais_v: float = maxf(2.0, u * 0.06)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var coin_v: Vector2 = cadre.get_center() + Vector2(sx * cadre.size.x, sy * cadre.size.y) * 0.5
					c.draw_line(coin_v + Vector2(sx * epais_v * 0.5, 0.0), coin_v + Vector2(-sx * u * 0.3, 0.0), Color.WHITE, epais_v)
					c.draw_line(coin_v, coin_v + Vector2(0.0, -sy * u * 0.3), Color.WHITE, epais_v)
			# 🎥 la caméra : trépied, deux bobines, le boîtier, l'objectif, et ses traits de vitesse
			var boitier := Rect2(centre + Vector2(0.98, -0.08) * u, Vector2(0.56, 0.46) * u)
			for s: float in [-1.0, 1.0]:
				c.draw_line(Vector2(boitier.get_center().x, boitier.end.y), Vector2(boitier.get_center().x + s * u * 0.24, centre.y + u * 0.9), Color("8d90b8"), maxf(1.5, u * 0.05))
			for b: Vector3 in [Vector3(0.14, -0.15, 0.17), Vector3(0.42, -0.12, 0.14)]:
				var bobine: Vector2 = boitier.position + Vector2(b.x, b.y) * u
				c.draw_circle(bobine, b.z * u + maxf(1.0, u * 0.03), ENCRE)
				c.draw_circle(bobine, b.z * u, Color("8d90b8"))
				c.draw_circle(bobine, b.z * u * 0.35, ENCRE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(boitier.position.x, boitier.position.y + u * 0.12), Vector2(boitier.position.x, boitier.end.y - u * 0.1), Vector2(objectif.x, boitier.end.y), Vector2(objectif.x, boitier.position.y + u * 0.02)]), Color("3b3760"))
			c.draw_line(Vector2(objectif.x, boitier.position.y + u * 0.02), Vector2(objectif.x, boitier.end.y), Color("7df6ff"), maxf(1.5, u * 0.05))
			c.draw_rect(boitier.grow(maxf(1.0, u * 0.03)), ENCRE)
			c.draw_rect(boitier, Color("d8dcf5"))
			c.draw_circle(boitier.position + Vector2(0.44, 0.12) * u, u * 0.06, Color("e5484d"))
			for k in 3: # 💨
				c.draw_line(centre + Vector2(1.6, 0.02 + k * 0.14) * u, centre + Vector2(1.7 - (k % 2) * 0.05, 0.02 + k * 0.14) * u, Color(1.0, 1.0, 1.0, 0.55), maxf(1.0, u * 0.035))
		"telephone":
			# 📱 Le téléphone qui reçoit la mise à jour tout droit (flèche dorée) au lieu du détour en boucles, jauge pleine, et le bouton vert à confirmer
			var tel := Rect2(centre + Vector2(-0.3, -0.86) * u, Vector2(0.94, 1.72) * u)
			var detour := PackedVector2Array() # ➰ l'ancien détour : un chemin pâle qui fait deux boucles
			for k in 49:
				var t: float = k / 48.0
				detour.append(centre + Vector2(lerpf(-1.48, -0.62, t) - 0.17 * sin(t * TAU * 2.0), 0.5 + 0.2 * cos(t * TAU * 2.0)) * u)
			c.draw_polyline(detour, Color(0.8, 0.78, 0.95, 0.5), maxf(1.5, u * 0.045), true)
			# ➡️ le chemin direct
			var fleche := Rect2(centre + Vector2(-1.64, -0.36) * u, Vector2(0.86, 0.2) * u)
			c.draw_rect(fleche, ACCENT)
			c.draw_colored_polygon(PackedVector2Array([Vector2(fleche.end.x - 1.0, fleche.position.y - u * 0.16), Vector2(tel.position.x - u * 0.06, fleche.get_center().y), Vector2(fleche.end.x - 1.0, fleche.end.y + u * 0.16)]), ACCENT)
			var coque := StyleBoxFlat.new()
			coque.bg_color = Color("24408a")
			coque.border_color = Color("d8dcf5")
			coque.set_border_width_all(maxi(2, int(u * 0.07)))
			coque.set_corner_radius_all(int(u * 0.16))
			coque.draw(c.get_canvas_item(), tel)
			c.draw_line(Vector2(tel.get_center().x - u * 0.12, tel.position.y + u * 0.17), Vector2(tel.get_center().x + u * 0.12, tel.position.y + u * 0.17), Color("d8dcf5"), maxf(1.5, u * 0.04))
			# 💎 à l'écran : le cristal du jeu et la jauge pleine
			var gemme: Vector2 = tel.get_center() + Vector2(0.0, -0.2) * u
			var faces := PackedVector2Array()
			for p: Vector2 in [Vector2(0.0, -1.0), Vector2(0.6, -0.4), Vector2(0.5, 0.6), Vector2(0.0, 1.0), Vector2(-0.5, 0.6), Vector2(-0.6, -0.4)]:
				faces.append(gemme + p * u * 0.34)
			for i in 6:
				c.draw_colored_polygon(PackedVector2Array([gemme, faces[i], faces[(i + 1) % 6]]), Color.from_hsv(i / 6.0, 0.7, 1.0))
			faces.append(faces[0])
			c.draw_polyline(faces, ENCRE, maxf(1.0, u * 0.03), true)
			var jauge := Rect2(Vector2(tel.position.x + u * 0.15, tel.get_center().y + u * 0.32), Vector2(tel.size.x - u * 0.3, u * 0.12))
			c.draw_rect(jauge.grow(maxf(1.0, u * 0.025)), ENCRE)
			c.draw_rect(jauge, Color("5bffb0"))
			# ✅ le bouton à confirmer
			var bouton: Vector2 = tel.end + Vector2(0.06, -0.3) * u
			c.draw_circle(bouton, u * 0.33, ENCRE)
			c.draw_circle(bouton, u * 0.29, Color("34c26a"))
			c.draw_polyline(PackedVector2Array([bouton + Vector2(-0.15, 0.0) * u, bouton + Vector2(-0.04, 0.12) * u, bouton + Vector2(0.16, -0.11) * u]), Color.WHITE, maxf(2.0, u * 0.08), true)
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
