extends SceneTree
## 🔧 Outil : fabrique les terrains avec scripts/decor/ile_volante.gd (un thème par terrain),
## enregistre leurs maillages dans res://maillages/<terrain>/ et construit une scène par
## terrain dans res://scenes/arenes/<terrain>.tscn, avec de vrais nœuds (île, plateformes,
## rochers, décor, ciel, soleil). La caméra n'en fait pas partie : c'est la scène de
## combat qui la fournit. Le menu propose automatiquement tous les terrains du dossier.
##
## 🔧 À relancer après avoir modifié ile_volante.gd ou un thème, depuis le dossier du projet :
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 5 --script res://outils/creation/generer_arene.gd

const SCRIPT_ILE := preload("res://scripts/decor/ile_volante.gd")
const SCRIPT_LOINTAIN := preload("res://scripts/decor/lointain.gd")

## 🔧 Agrandissement des terrains par rapport aux unités du générateur (1 unité = 32 px à l'échelle 1)
const ECHELLE := 1.5
## 🔧 Plateformes flottantes, en unités du générateur : [x, y, largeur]
const PLATEFORMES := [[-7.0, 4.0, 7.0], [7.0, 4.0, 7.0]]

## 🔧 Les terrains : nom affiché (voir aussi scripts/coeur/partie.gd), thème de l'île, couleurs du ciel.
const TERRAINS := {
	"terrain_de_base": {
		# 🌿 Prairie : le plateau garde sa forme nue au premier plan, mais le fond se garnit :
		# deux arbres ronds, buissons à baies, clôture, souche et champignons, panneau, rochers,
		# fleurs des champs, lianes sous le rebord, pollen ; arbres sur les îles lointaines, oiseaux
		"theme": {
			"details": {
				"graine": 3,
				"herbes": {"nombre": 46, "couleurs": [Color("7fd257"), Color("58a83e")]},
				"fleurs": {"nombre": 22, "couleurs": [Color("fff6e0"), Color("ffd95e"), Color("f3a6c8")]},
				"cailloux": {"nombre": 10},
				"arbres": [[-10.4, -1.8, 1.75], [1.2, -4.4, 3.1]],
				"feuillage": Color("3f9a4a"),
				"feuillage_sombre": Color("2b7038"),
				"buissons": [[-5.0, -4.0, 0.8], [6.2, -3.8, 0.9], [10.9, -1.3, 0.55]],
				"buisson_couleur": Color("3f8f3f"),
				"buisson_baies": Color("e0524a"),
				"rochers": [[4.0, -4.3, 0.5], [9.4, -2.6, 0.42]],
				"souches": [[-2.6, -4.2, 0.36, 0.4]],
				"champignons": [[-1.9, -3.9, 0.3], [8.7, -3.0, 0.26]],
				"panneaux": [[7.9, -3.3, 0.0]],
				"clotures": [[-8.6, -6.0, -3.0]],
				"lianes": {"nombre": 9, "couleur": Color("3f8f3f"), "fleur": Color("fff0c2")},
				"particules": {"couleur": Color(1.0, 1.0, 0.85, 0.55), "nombre": 16, "taille": 0.08},
			},
		},
		"lointain": {
			"iles_garnies": {"couleur": Color("3f9a4a"), "forme": "boule"},
			"oiseaux": {"nombre": 7, "couleur": Color("3b4a66"), "taille": 1.5},
		},
		"ciel_haut": Color("3b78d4"),
		"ciel_horizon": Color("bcd9f2"),
		"soleil": Color.WHITE,
	},
	"ile_inondee": {
		"theme": {
			"rochers": false,
			"lac": {"rayon_x": 5.0, "rayon_z": 2.4, "profondeur": 3.0}, # 3 unités × 1,5 = 4,5 m
			"eau": Color(0.04, 0.1, 0.26, 0.78),
			"vitre": Color(0.03, 0.08, 0.22, 0.66),
			"eau_lueur": Color(0.0, 0.0, 0.0),
			"sable": Color("8a7a55"),
			"sable_sombre": Color("66583c"),
			"herbe": Color("3f7f3a"),
			"herbe_sombre": Color("2c5a2a"),
			"terre": Color("5a4030"),
			"terre_sombre": Color("3a2a22"),
			"tortues": [[-8.5, -3.4], [7.0, -3.8]],
			"fleurs": [[-10.5, -3.0], [-6.0, -4.3], [-2.5, -3.6], [1.0, -4.4], [4.0, -3.3], [8.5, -4.5], [10.8, -3.2], [-9.0, -4.6], [6.0, -3.1]],
			"anguilles": 3,
			# 🌿 Rive de nuit : roseaux au fond du lac, nénuphars (certains fleuris, qui luisent),
			# champignons turquoise qui luisent, fougères, rochers, lianes, spores ; pas de lumière
			# en plus (les anguilles éclairent déjà)
			"details": {
				"graine": 5,
				"herbes": {"nombre": 36, "couleurs": [Color("4a9146"), Color("2c5a2a")]},
				"cailloux": {"nombre": 10},
				"roseaux": [[-3.6, -1.95, 5], [-1.2, -2.65, 6], [2.2, -2.45, 5], [4.2, -1.6, 4]],
				"nenuphars": [[-2.4, -1.2, 0.42, true], [-0.6, -1.7, 0.36, false], [1.3, -1.4, 0.45, true], [2.9, -0.9, 0.34, false], [0.4, -0.9, 0.3, false], [-3.6, -0.7, 0.3, false]],
				"nenuphar": Color("4a9a5a"),
				"nenuphar_fleur": Color("e070b8"),
				"nenuphar_lueur": true,
				"champignons": [[-10.2, -2.0, 0.3], [-5.6, -3.9, 0.34], [3.9, -4.2, 0.3], [10.4, -2.2, 0.32], [9.3, -2.9, 0.26]],
				"champignon_chapeau": Color("5fe0d0"),
				"champignon_pied": Color("9fb6c8"),
				"champignon_lueur": true,
				"lueur_energie": 1.7,
				"rochers": [[-4.8, -3.4, 0.45], [10.0, -1.2, 0.4], [-11.0, -0.9, 0.35]],
				"rocher_couleur": Color("5a6478"),
				"fougeres": [[5.9, -2.9, 0.7], [-7.4, -2.3, 0.7], [-11.0, -1.7, 0.55]],
				"fougere_couleur": Color("2f6a3a"),
				"lianes": {"nombre": 16, "couleur": Color("2c5a2a"), "fleur": Color("7fb8ff")},
				"particules": {"couleur": Color(0.5, 1.0, 0.9, 0.6), "nombre": 14, "taille": 0.07, "vitesse": 0.2, "direction": Vector3(0.0, 1.0, 0.0), "ecart": 80.0, "additif": true},
			},
		},
		"lointain": {
			"etoiles": {"nombre": 110},
			"iles_garnies": {"couleur": Color("2c5a2a"), "forme": "cone"},
		},
		# 🔧 Nuit : ciel sombre, lune basse et froide, le lac n'est éclairé que par les anguilles
		"ciel_haut": Color("05081a"),
		"ciel_horizon": Color("1c2b5e"),
		"ciel_sol_horizon": Color("101a3a"),
		"ciel_sol_bas": Color("05081a"),
		"soleil": Color("9fb4ff"),
		"soleil_energie": 0.6,
		"soleil_rotation": Vector3(-38.0, -35.0, 0.0),
		"soleil_taille": 6.0,
		"soleil_courbe": 0.05,
		# 🔧 Lumière d'ambiance bleutée : les flancs de l'île restent lisibles dans la nuit
		"ambiance": Color("3a4a7a"),
		"ambiance_energie": 0.7,
	},
	"ile_rougeante": {
		"theme": {
			"herbe": Color("c8352e"),
			"herbe_sombre": Color("9b2622"),
			"terre": Color("6b4a3a"),
			"terre_sombre": Color("47302a"),
			"roche": Color("7a6c6a"),
			"tronc": Color("f2efe9"),
			"feuillage": Color("d8342e"),
			"feuillage_sombre": Color("a3231f"),
			"buisson": Color("c42f2a"),
			"arbres": [[-9.5, -3.2, 3.2], [7.5, -3.8, 3.8], [1.5, -4.4, 2.6]],
			"buissons": [[-4.0, -3.6, 0.9], [10.5, -3.0, 0.7]],
			"rochers": false,
			"feuilles": true,
			"renard": true,
			# 🍂 Sous-bois d'automne : fougères pourpres, souche et tronc couché de bouleau blanc,
			# champignons crème, fleurs pâles, deux lanternes de pierre allumées (petites lumières
			# chaudes sans ombre), lianes ; rien sur le passage du renard (z = -2,6)
			"details": {
				"graine": 9,
				"herbes": {"nombre": 40, "couleurs": [Color("e0483c"), Color("a82a25")]},
				"fleurs": {"nombre": 16, "couleurs": [Color("fff3e0"), Color("ffd27a")], "tige": Color("7a1f1c")},
				"cailloux": {"nombre": 8},
				"fougeres": [[-7.0, -3.9, 0.8], [9.0, -3.4, 0.7], [-0.9, -4.5, 0.75], [3.4, -4.4, 0.7]],
				"fougere_couleur": Color("8a1f24"),
				"souches": [[-5.9, -3.5, 0.3, 0.45]],
				"troncs": [[5.0, -3.5, 0.2, 2.2, 0.24]],
				"ecorce": Color("ece7df"),
				"bois": Color("e8c9a0"),
				"champignons": [[-5.3, -3.3, 0.28], [6.3, -3.2, 0.3], [-10.3, -1.7, 0.24]],
				"champignon_chapeau": Color("f6e2bd"),
				"rochers": [[-7.9, -3.2, 0.45]],
				"lanternes": [[-2.6, -3.9, 1.5], [11.0, -1.0, 1.2]],
				"lanterne_corps": Color("8f8684"),
				"lanterne_lueur": Color("ffc46b"),
				"lanterne_lumiere": {"energie": 1.5, "portee": 6.0},
				"lueur_battement": 0.1,
				"lianes": {"nombre": 9, "couleur": Color("9b2622"), "fleur": Color("ffe2b0")},
			},
		},
		"lointain": {
			"iles_garnies": {"couleur": Color("d8342e"), "forme": "boule", "tronc": Color("f2efe9")},
			"oiseaux": {"nombre": 9, "couleur": Color("2a1a2e"), "hauteur": 15.0, "taille": 1.4},
		},
		# 🔧 Coucher de soleil : ciel orangé vers le violet, gros soleil bas derrière l'île, lumière rasante
		"ciel_haut": Color("3a2a6e"),
		"ciel_horizon": Color("ff9a5c"),
		"ciel_sol_horizon": Color("e0705a"),
		"ciel_sol_bas": Color("3a2246"),
		"soleil": Color("ffb070"),
		"soleil_rotation": Vector3(-9.0, 150.0, 0.0),
		"soleil_taille": 38.0,
		"soleil_courbe": 0.1,
	},
	"arbre_monde": {
		# 🌲 Arbre Monde : carte classique sombre, nuit bleutée, arbres sombres autour du
		# plateau, et un arbre bien plus grand que les autres avec une entrée éclairée à sa
		# base ; lucioles et brume légère
		"theme": {
			"herbe": Color("2f5a36"),
			"herbe_sombre": Color("22422a"),
			"terre": Color("4a3a30"),
			"terre_sombre": Color("2e241e"),
			"roche": Color("4e5560"),
			"tronc": Color("3b2f2a"),
			"feuillage": Color("1f4d3a"),
			"feuillage_sombre": Color("143328"),
			"buisson": Color("1d4433"),
			"arbres": [[-9.5, -3.0, 3.0], [-6.5, -4.2, 2.6], [-2.5, -4.3, 3.4], [1.0, -4.5, 2.7], [8.0, -3.5, 3.1], [10.2, -2.3, 2.4]],
			"buissons": [[-5.0, -3.3, 0.8], [7.0, -3.0, 0.7], [-11.5, -2.4, 0.6], [11.5, -1.9, 0.5]],
			"grand_arbre": {"x": 4.2, "z": -3.2, "hauteur": 9.5},
			"porte_lueur": Color("ffb347"),
			"rochers": false,
			"lucioles": true,
			# 🍄 Sous-bois de nuit : champignons bleus qui luisent au pied des arbres, fougères,
			# rocher moussu, souche, deux lanternes de pierre de part et d'autre de l'entrée du
			# grand arbre (elles luisent sans éclairer : la porte a déjà sa lumière), lianes
			"details": {
				"graine": 12,
				"herbes": {"nombre": 30, "couleurs": [Color("3a6a40"), Color("22422a")]},
				"champignons": [[-8.0, -2.2, 0.34], [-4.4, -3.6, 0.3], [-0.6, -3.4, 0.36], [7.0, -2.0, 0.3], [11.0, -1.2, 0.26], [1.6, -1.9, 0.26]],
				"champignon_chapeau": Color("6fd6ff"),
				"champignon_pied": Color("8fa3b8"),
				"champignon_lueur": true,
				"lueur_energie": 1.8,
				"fougeres": [[-7.8, -3.4, 0.8], [-3.9, -2.4, 0.7], [0.2, -3.9, 0.7], [9.4, -1.6, 0.6]],
				"fougere_couleur": Color("2a5a3a"),
				"rochers": [[-5.4, -2.4, 0.5]],
				"rocher_coiffe": Color("3a6a40"),
				"souches": [[-10.6, -1.4, 0.34, 0.4]],
				"ecorce": Color("3b2f2a"),
				"bois": Color("8a7458"),
				"lanternes": [[2.3, -1.7, 1.1, false], [6.2, -1.7, 1.1, false]],
				"lanterne_corps": Color("4e5560"),
				"lanterne_lueur": Color("ffb347"),
				"lianes": {"nombre": 9, "couleur": Color("22422a"), "fleur": Color("6fd6ff")},
			},
		},
		"lointain": {
			"etoiles": {"nombre": 90},
			"iles_garnies": {"couleur": Color("143328"), "forme": "cone"},
		},
		"ciel_haut": Color("060a18"),
		"ciel_horizon": Color("16233f"),
		"ciel_sol_horizon": Color("0f1a30"),
		"ciel_sol_bas": Color("05070f"),
		"soleil": Color("aab8ff"),
		"soleil_energie": 0.45,
		"soleil_rotation": Vector3(-40.0, 25.0, 0.0),
		"soleil_taille": 4.0,
		"soleil_courbe": 0.05,
		"ambiance": Color("2a3350"),
		"ambiance_energie": 0.8,
		"brouillard": Color("1a2238"),
		"brouillard_densite": 0.008,
	},
	"desert": {
		# 🏜️ Désert : île de sable et de roche ocre, cactus et broussailles sèches, rochers
		# flottants, et de grands canyons rouges étagés loin derrière ; ciel chaud et voilé
		"theme": {
			"herbe": Color("e6c77e"),
			"herbe_sombre": Color("d1a95c"),
			"terre": Color("c98a4a"),
			"terre_sombre": Color("955d33"),
			"roche": Color("a67c5b"),
			"buisson": Color("9a8d4f"),
			"buissons": [[-4.5, -3.8, 0.7], [9.0, -2.9, 0.6], [-11.0, -2.3, 0.5], [2.5, -4.4, 0.6]],
			"cactus": [[-8.5, -3.4, 1.7], [6.0, -4.0, 2.1], [11.0, -2.0, 1.2]],
			"canyons": true,
			# 🦴 Piste du désert : squelette blanchi à demi ensablé, arbre mort, jarres de terre
			# cuite, panneau, rochers, touffes sèches, petites fleurs, sable qui vole ; des
			# vautours tournent au-dessus des canyons
			"details": {
				"graine": 21,
				"herbes": {"nombre": 26, "couleurs": [Color("c9b46a"), Color("a89550")], "hauteur": [0.18, 0.36]},
				"fleurs": {"nombre": 8, "couleurs": [Color("e86a8a"), Color("ffd95e")], "tige": Color("9a8d4f")},
				"cailloux": {"nombre": 14},
				"rochers": [[-6.4, -3.9, 0.6], [7.8, -3.4, 0.5]],
				"os": [[-1.6, -3.6, 0.2, 0.9]],
				"arbres_morts": [[3.9, -4.2, 2.4]],
				"pots": [[-10.3, -1.5, 0.27], [-9.7, -1.9, 0.2]],
				"panneaux": [[9.5, -1.6, 0.0]],
				"planche": Color("b08a5a"),
				"particules": {"couleur": Color(1.0, 0.9, 0.7, 0.5), "nombre": 22, "taille": 0.07, "vitesse": 1.2, "direction": Vector3(1.0, 0.05, 0.0), "ecart": 12.0, "hauteur": 1.6, "epaisseur": 1.6},
			},
		},
		"lointain": {
			"oiseaux": {"nombre": 4, "couleur": Color("3a2a22"), "cercle": true, "x": 18.0, "hauteur": 15.0, "z": -34.0, "taille": 1.5},
		},
		"ciel_haut": Color("4f98d4"),
		"ciel_horizon": Color("f6d7a0"),
		"ciel_sol_horizon": Color("e9b27a"),
		"ciel_sol_bas": Color("b37a4a"),
		"soleil": Color("fff0c8"),
		"soleil_energie": 1.3,
		"soleil_rotation": Vector3(-55.0, -20.0, 0.0),
		"soleil_taille": 20.0,
		"brouillard": Color("f0c994"),
		"brouillard_densite": 0.0025,
	},
	"neige": {
		# ❄️ Neige : plateau enneigé aux ombres bleutées, roche gris-bleu, sapins enneigés et
		# rochers derrière, flocons qui tombent ; quatre plateformes de glace et une plaque de
		# glace au milieu du plateau, toutes glissantes (voir scripts/combat/combat.gd)
		"theme": {
			"herbe": Color("f4f7fb"),
			"herbe_sombre": Color("c9d8e8"),
			"terre": Color("6e7a8a"),
			"terre_sombre": Color("4a5362"),
			"roche": Color("8d97a6"),
			"sapins": [[-10.0, -3.0, 3.2], [-6.5, -4.2, 4.0], [-1.5, -4.5, 3.4], [3.5, -4.3, 4.4], [8.5, -3.6, 3.0], [11.0, -2.4, 2.4]],
			"flocons": true,
			"glace": [[-5.0, 5.0]],
			# ⛄ Halte d'hiver : bonhomme de neige, deux lanternes de bois allumées (lumière chaude
			# sur la neige, sans ombre), clôture et souche coiffées de neige, rochers enneigés,
			# glaçons sous le rebord ; une chaîne de montagnes très loin derrière
			"details": {
				"graine": 30,
				"herbes": {"nombre": 20, "couleurs": [Color("dbe8f5"), Color("b9cfe4")], "hauteur": [0.16, 0.32]},
				"cailloux": {"nombre": 8},
				"rochers": [[-8.2, -3.2, 0.55], [6.0, -3.9, 0.5]],
				"rocher_coiffe": Color("f4f7fb"),
				"bonhommes": [[7.0, -2.3, 1.2]],
				"clotures": [[8.6, 10.6, -1.5]],
				"souches": [[-9.3, -1.5, 0.3, 0.35]],
				"coiffe": Color("f4f7fb"),
				"planche": Color("7a5a40"),
				"lanternes": [[-6.9, -2.4, 1.7], [5.4, -3.3, 1.6]],
				"lanterne_corps": Color("5a4636"),
				"lanterne_toit": Color("4a3a30"),
				"lanterne_coiffe": Color("f4f7fb"),
				"lanterne_lueur": Color("ffb85c"),
				"lanterne_lumiere": {"energie": 1.2, "portee": 5.5},
				"lueur_battement": 0.1,
				"glacons": 9,
			},
		},
		"lointain": {
			"montagnes": {"roche": Color("6f7f9a"), "neige": Color("f4f7fb"), "pied": Color("8c9bb0"), "nombre": 13, "hauteur": [11.0, 26.0], "z": -140.0},
			"iles_garnies": {"couleur": Color("2f5d3a"), "forme": "cone"},
		},
		"plateformes": [[-8.0, 4.0, 6.0, true], [8.0, 4.0, 6.0, true], [-3.5, 7.5, 5.0, true], [3.5, 7.5, 5.0, true]],
		"ciel_haut": Color("9db7d8"),
		"ciel_horizon": Color("eef3f8"),
		"ciel_sol_horizon": Color("d7dfe9"),
		"ciel_sol_bas": Color("8c9bb0"),
		"soleil": Color("fff3dc"),
		"soleil_energie": 0.95,
		"soleil_rotation": Vector3(-20.0, -45.0, 0.0),
		"soleil_taille": 14.0,
		"brouillard": Color("e3eaf2"),
		"brouillard_densite": 0.004,
	},
	"chateau_noir": {
		# 🏰 Château noir : le combat a lieu dans la grande salle d'un château de pierre noire,
		# vue en coupe : rez-de-chaussée dallé, étage (une large plateforme) relié par des
		# escaliers de chaque côté ; mur du fond percé de fenêtres en arche sur la nuit, torches,
		# colonnes, bannières et tours crénelées ; aucun mur à gauche ni à droite, on peut être
		# éjecté par les côtés
		"theme": {
			"herbe": Color("45444f"),
			"herbe_sombre": Color("34333d"),
			"terre": Color("33323b"),
			"terre_sombre": Color("1f1e25"),
			"roche": Color("4a4955"),
			"rochers": false,
			"chateau": true,
			"sol": true, # 🏰 sur la terre ferme, pas sur une île volante
			"neige_autour": true, # ❄️ la cour est enneigée, et il neige
			"flocons": true,
			"cour": Color("2e2d36"),
			"plateformes_pierre": true,
			"pierre": Color("474653"),
			"pierre_claire": Color("666575"),
			"pierre_sombre": Color("2b2a33"),
			"rampes": [[[-11.0, 0.0], [-6.0, 4.0], [-6.0, 0.0]], [[11.0, 0.0], [6.0, 4.0], [6.0, 0.0]]],
		},
		"plateformes": [[0.0, 4.0, 12.0]],
		"ciel_haut": Color("0a0718"),
		"ciel_horizon": Color("2a1f4f"),
		"ciel_sol_horizon": Color("17102e"),
		"ciel_sol_bas": Color("07050f"),
		"soleil": Color("9aa6ff"),
		"soleil_energie": 0.5,
		"soleil_rotation": Vector3(-48.0, 30.0, 0.0),
		"soleil_taille": 3.0,
		"soleil_courbe": 0.05,
		# 🏰 Ambiance assez forte : la salle reste lisible malgré la pierre sombre
		"ambiance": Color("7a7398"),
		"ambiance_energie": 1.5,
		"brouillard": Color("1a1430"),
		"brouillard_densite": 0.003,
	},
	"grotte": {
		# 🕳️ Grotte : une île volante élargie (32 unités, comme la salle du château) coiffée
		# d'une arche de roche brune : mur à droite, plafond, ouverte à gauche, donc on ne
		# peut être éjecté que par la sortie. Pas de plateforme. Au milieu, une plaque de
		# pierre avec une flaque bleue : c'est au-dessus qu'on réapparaît après une vie perdue
		"theme": {
			"herbe": Color("7a6552"),
			"herbe_sombre": Color("5b4a3b"),
			"terre": Color("5a3a2a"),
			"terre_sombre": Color("3d2619"),
			"roche": Color("6e4a36"),
			"rochers": true,
			"grotte": true,
			"elargissement": 4.0 / 3.0,
		},
		"plateformes": [],
		"reapparition": [0.0, 7.5],
		"hauteur_objets": 9.0,
		"ciel_haut": Color("2f4a74"),
		"ciel_horizon": Color("aebccb"),
		"ciel_sol_horizon": Color("8c9aa8"),
		"ciel_sol_bas": Color("4a5563"),
		"soleil": Color("fff2dc"),
		"soleil_energie": 1.0,
		"soleil_rotation": Vector3(-35.0, -60.0, 0.0),
		"ambiance": Color("7d8292"),
		"ambiance_energie": 1.3,
	},
	"ile_cristal": {
		# 💎 Île de cristal : île d'ardoise mauve au crépuscule rose. De grandes grappes de
		# cristaux violets et turquoise luisent derrière le plateau, d'autres percent les
		# flancs ou pendent sous les plateformes, des cristaux lévitent autour à la place des
		# rochers, et un immense cristal turquoise flotte loin derrière. Trois plateformes en
		# triangle : deux basses sur les côtés, une haute au milieu
		"theme": {
			"herbe": Color("525c9a"),
			"herbe_sombre": Color("3c4478"),
			"terre": Color("33315e"),
			"terre_sombre": Color("252147"),
			"roche": Color("4c4a7a"),
			"rochers": false,
			"cristaux": [[-10.2, -2.0, 2.4, 0], [-6.5, -3.9, 3.6, 1], [-2.0, -4.3, 2.2, 0], [3.0, -4.2, 4.4, 0], [7.5, -3.4, 2.8, 1], [10.6, -1.6, 1.8, 0]],
			"cristaux_flancs": [[0.35, 1, 1.5, 0], [0.75, 0, 1.6, 1], [1.25, 1, 2.2, 0], [1.6, 2, 1.8, 1], [1.9, 0, 1.4, 0], [2.4, 1, 2.0, 1], [2.85, 0, 1.3, 1]],
			"cristaux_flottants": [[-16.0, -2.0, -5.0, 2.4, 1], [17.0, -4.0, -6.0, 3.0, 0], [-12.5, -8.0, -7.0, 1.8, 0], [13.0, -10.0, -5.0, 2.0, 1], [-4.0, -13.0, -9.0, 1.4, 1], [6.0, -12.5, -8.0, 2.4, 0], [-19.0, 5.0, -9.0, 1.6, 0], [20.0, 6.5, -10.0, 2.0, 1]],
			"cristaux_plateformes": true,
			"cristal_geant": {"x": -20.0, "y": 16.0, "z": -58.0, "hauteur": 20.0},
			"poussiere_cristal": true,
		},
		"plateformes": [[-8.0, 3.5, 5.5], [8.0, 3.5, 5.5], [0.0, 7.0, 6.0]],
		# 💎 Crépuscule : indigo en haut, rose à l'horizon, soleil bas et rosé venu de devant,
		# ambiance violette pour que les flancs sombres restent lisibles, brume rose au loin
		"ciel_haut": Color("2a1b5c"),
		"ciel_horizon": Color("ff9fc6"),
		"ciel_sol_horizon": Color("c97fb0"),
		"ciel_sol_bas": Color("3b2a63"),
		"soleil": Color("ffe0e6"),
		"soleil_energie": 1.0,
		"soleil_rotation": Vector3(-28.0, -35.0, 0.0),
		"soleil_taille": 10.0,
		"ambiance": Color("7f7fc0"),
		"ambiance_energie": 0.9,
		"brouillard": Color("e39ac0"),
		"brouillard_densite": 0.0015,
	},
	"ruines_celestes": {
		# 🏛️ Ruines célestes : un temple de marbre blanc en ruines au-dessus d'une mer de nuages,
		# à l'heure dorée. Pas de grande île : trois îlots dallés séparés par du vide (3,25
		# unités, un saut), une grande colonne brisée au milieu qui porte la plateforme haute,
		# et dans chaque vide une dalle au liseré doré qui monte et descend (l'une monte quand
		# l'autre descend). On réapparaît au-dessus de la colonne.
		"theme": {
			"herbe": Color("efe9dc"),
			"herbe_sombre": Color("c9bfa8"),
			"terre": Color("9c8a78"),
			"terre_sombre": Color("6e5e56"),
			"roche": Color("544a48"),
			"rochers": false,
			"finitions": false,
			"elargissement": 13.5 / 12.0, # 🏛️ le bord du terrain est à 13,5 unités (bout des îlots)
			"ilots": [[-13.5, -7.75], [-4.5, 4.5], [7.75, 13.5]],
			"plateformes_dalles": true,
			"ruines": true,
			"mer_nuages": true,
		},
		# 🏛️ [x, y, largeur, glissante, amplitude, période (s), phase] : les deux dernières
		# bougent de haut en bas entre y = 1,2 et y = 4,8 (voir scripts/combat/combat.gd)
		"plateformes": [[0.0, 5.5, 4.0], [-6.125, 3.0, 2.6, false, 1.8, 7.0, 0.0], [6.125, 3.0, 2.6, false, 1.8, 7.0, PI]],
		"reapparition": [0.0, 10.0],
		# 🏛️ Heure dorée : bleu doux en haut, or à l'horizon, soleil bas et chaud venu de
		# devant-gauche, ombres bleutées par l'ambiance, brume dorée au loin
		"ciel_haut": Color("2f74d0"),
		"ciel_horizon": Color("ffd486"),
		"ciel_sol_horizon": Color("ffe6ba"),
		"ciel_sol_bas": Color("f0d8b4"),
		"soleil": Color("ffdca6"),
		"soleil_energie": 1.3,
		"soleil_rotation": Vector3(-26.0, -48.0, 0.0),
		"soleil_taille": 12.0,
		"ambiance": Color("8fa2c6"),
		"ambiance_energie": 0.8,
		"brouillard": Color("f4d8a8"),
		"brouillard_densite": 0.0012,
	},
	"jungle": {
		# 🌴 Jungle tropicale : île verte sous un ciel bleu très vif. Le sol est sur plusieurs
		# niveaux : à gauche un bord bas où coule un ruisseau, une longue pente qui monte vers
		# un plateau haut (2,4 unités), puis un escalier de pierre qui redescend vers la partie
		# basse de droite. Là pousse le grand arbre, dont trois branches portent des planchers.
		# Le ruisseau tombe en cascade du bord gauche : dans la chute, on est poussé vers le bas.
		"theme": {
			"herbe": Color("4cbb4c"),
			"herbe_sombre": Color("2f9140"),
			"terre": Color("8a5a3a"),
			"terre_sombre": Color("5c3a26"),
			"roche": Color("767268"),
			"tronc": Color("6f4c30"),
			"feuillage": Color("2fa044"),
			"feuillage_sombre": Color("1e7a38"),
			"relief": [[-9.5, 0.0], [-4.5, 2.4], [0.5, 2.4, true], [3.5, 0.0]],
			"plateformes_bois": true,
			"arbre_jungle": {"x": 7.0, "z": -2.7, "hauteur": 9.6},
			"palmiers": [[-7.2, -3.3, 4.2, -0.22], [-1.0, -4.2, 4.8, 0.16], [3.6, -4.3, 3.6, -0.2], [11.0, -1.7, 3.4, 0.28]],
			"plantes": [[-10.6, -1.6, 0.8], [-5.6, -3.9, 1.1], [-3.6, -4.3, 0.9], [1.6, -4.4, 1.0], [5.0, -4.2, 1.1], [9.4, -3.3, 1.2], [11.4, -0.9, 0.7], [-8.6, -2.9, 0.8]],
			"cascade": true,
			"feuilles": true,
			"lierre": Color("3fb44a"),
			"lierre_sombre": Color("23873a"),
		},
		# 🌴 Les trois planchers du grand arbre : bas à gauche du tronc, haut à droite, et le
		# plus haut qui s'avance au-dessus de l'escalier
		"plateformes": [[4.4, 3.4, 3.6], [9.3, 5.0, 3.4], [1.6, 6.0, 3.6]],
		# 🌊 Zone de la cascade [x_min, x_max, y_haut, y_bas, poussée vers le bas en px/s²]
		"courant": [-14.6, -12.15, 0.3, -22.0, 800.0],
		# 🌴 Plein midi sous les tropiques : bleu saturé, soleil haut et blanc, ombres franches
		"ciel_haut": Color("0a5cd6"),
		"ciel_horizon": Color("8fd8ff"),
		"ciel_sol_horizon": Color("7fcdf2"),
		"ciel_sol_bas": Color("1c66bf"),
		"soleil": Color("fffbe6"),
		"soleil_energie": 1.4,
		"soleil_rotation": Vector3(-52.0, -32.0, 0.0),
		"soleil_taille": 16.0,
		"brouillard": Color("bfe9ff"),
		"brouillard_densite": 0.0012,
	},
}

var fait := false


func _process(_delta: float) -> bool:
	if fait:
		return true
	fait = true
	var dossier := DirAccess.open("res://")
	dossier.make_dir_recursive("materials")
	dossier.make_dir_recursive("scenes/arenes")
	var seulement := OS.get_cmdline_user_args() # 🔧 des identifiants après « -- » : on ne refait que ceux-là
	for id in TERRAINS:
		if seulement.is_empty() or seulement.has(id):
			_generer(id, TERRAINS[id])
	return true


func _generer(id: String, config: Dictionary) -> void:
	print("=== %s ===" % id)
	var dossier := DirAccess.open("res://")
	dossier.make_dir_recursive("maillages/" + id)

	# 🔧 1. L'île générée par code (son _ready construit tout d'après le thème)
	var ile: Node3D = SCRIPT_ILE.new()
	ile.name = "IleVolante"
	ile.set("theme", config["theme"])
	# 🔧 Plateformes propres au terrain (sinon les deux de base) ; [x, y, largeur, glissante]
	var plateformes: Array = config.get("plateformes", PLATEFORMES)
	ile.set("plateformes", plateformes)
	root.add_child(ile)

	# 🔧 2. Enregistrer le matériau partagé et chaque maillage comme fichiers
	var materiau: StandardMaterial3D = ile.get("materiau")
	_enregistrer(materiau, "res://materiaux/couleurs_sommets.tres")
	for mi in _toutes_les_meshes(ile):
		if mi.mesh.resource_path != "":
			continue # maillage de Godot (cylindre, boîte...) ou déjà enregistré
		if mi.mesh is PrimitiveMesh:
			continue
		var nom := mi.name.to_lower()
		var parent := mi.get_parent()
		if parent != ile and parent.name != "Decor_Rochers":
			nom = parent.name.to_lower() + "_" + nom
		_enregistrer(mi.mesh, "res://maillages/%s/%s.res" % [id, nom])

	# 🔧 3. La scène avec de vrais nœuds, et les repères du gameplay en métadonnées
	#    (lus par scripts/combat/combat.gd pour fabriquer les collisions 2D et la zone d'eau)
	var arene := Node3D.new()
	arene.name = "Arene"
	root.add_child(arene)
	arene.add_child(_creer_ciel(config))
	arene.add_child(_creer_soleil(config))
	if not ile.get("theme")["sol"]:
		# 🌄 Îles lointaines et nuages qui dérivent derrière (construits au lancement par leur script)
		var lointain := Node3D.new()
		lointain.name = "Lointain"
		lointain.set_script(SCRIPT_LOINTAIN)
		var th: Dictionary = ile.get("theme")
		lointain.set_meta("couleurs", [th["herbe"], th["terre"], th["terre_sombre"]])
		lointain.set_meta("horizon", config.get("ciel_sol_horizon", config["ciel_horizon"]))
		lointain.set_meta("ciel", config["ciel_horizon"])
		lointain.set_meta("graine", id.hash() % 1000)
		lointain.set_meta("nuages", config.get("nuages", true))
		# 🌄 Extras facultatifs du lointain (montagnes, étoiles, oiseaux, arbres sur les îles)
		if config.has("lointain"):
			lointain.set_meta("extras", config["lointain"])
		arene.add_child(lointain)
	arene.set_meta("echelle", ECHELLE)
	arene.set_meta("profil", ile.call("profil_2d"))
	arene.set_meta("plateformes", plateformes)
	arene.set_meta("lac", ile.get("theme")["lac"])
	# 🔧 Zones glissantes [x_min, x_max] sur le plateau, et escaliers (polygones, y vers le haut)
	arene.set_meta("glace", ile.get("theme")["glace"])
	arene.set_meta("rampes", ile.call("rampes_2d"))
	# 🏛️ Vides entre les îlots [x_min, x_max] (seulement pour un terrain en îlots)
	var trous: Array = ile.call("trous_2d")
	if not trous.is_empty():
		arene.set_meta("trous", trous)
	# 🔧 Repères optionnels : demi-largeur du plateau (île élargie), point de réapparition
	# [x, y], hauteur d'où tombent les objets, zone de jeu [x, y_bas, largeur, hauteur]
	arene.set_meta("bord", 12.0 * float(ile.get("theme")["elargissement"]))
	# 🌴 Ligne du sol d'un terrain à plusieurs niveaux (pour poser les combattants au départ)
	var relief: PackedVector2Array = ile.call("relief_2d")
	if not relief.is_empty():
		arene.set_meta("relief", relief)
	for cle in ["reapparition", "hauteur_objets", "zone_de_jeu", "courant"]:
		if config.has(cle):
			arene.set_meta(cle, config[cle])
	root.remove_child(ile)
	ile.set_script(null)
	ile.scale = Vector3.ONE * ECHELLE
	arene.add_child(ile)

	_definir_proprietaire(arene, arene)
	var paquet := PackedScene.new()
	var err := paquet.pack(arene)
	if err != OK:
		push_error("Echec du pack de la scene : %d" % err)
		return
	var chemin := "res://scenes/arenes/%s.tscn" % id
	err = ResourceSaver.save(paquet, chemin)
	if err != OK:
		push_error("Echec de l'enregistrement de la scene : %d" % err)
		return
	print("Scene enregistree : ", chemin)
	root.remove_child(arene)
	arene.free()


func _enregistrer(ressource: Resource, chemin: String) -> void:
	if ressource.resource_path == chemin:
		return
	var err := ResourceSaver.save(ressource, chemin)
	if err != OK:
		push_error("Echec de l'enregistrement de %s : %d" % [chemin, err])
		return
	# 🔧 Donne son chemin de fichier à la ressource : la scène y fera référence
	# au lieu de recopier les données à l'intérieur du .tscn.
	ressource.take_over_path(chemin)
	print("Enregistre : ", chemin)


func _toutes_les_meshes(noeud: Node) -> Array[MeshInstance3D]:
	var resultat: Array[MeshInstance3D] = []
	for enfant in noeud.get_children():
		if enfant.get_script() != null:
			continue # animal animé : il se construit tout seul au lancement
		if enfant is MeshInstance3D:
			resultat.append(enfant)
		resultat.append_array(_toutes_les_meshes(enfant))
	return resultat


func _definir_proprietaire(noeud: Node, proprietaire: Node) -> void:
	for enfant in noeud.get_children():
		enfant.owner = proprietaire
		if enfant.get_script() != null:
			continue # ses enfants sont recréés par son script, inutile de les enregistrer
		_definir_proprietaire(enfant, proprietaire)


func _creer_ciel(config: Dictionary) -> WorldEnvironment:
	var materiau_ciel := ProceduralSkyMaterial.new()
	materiau_ciel.sky_top_color = config["ciel_haut"]
	materiau_ciel.sky_horizon_color = config["ciel_horizon"]
	materiau_ciel.ground_horizon_color = config.get("ciel_sol_horizon", config["ciel_horizon"])
	materiau_ciel.ground_bottom_color = config.get("ciel_sol_bas", config["ciel_haut"].lerp(config["ciel_horizon"], 0.5))
	materiau_ciel.sun_angle_max = config.get("soleil_taille", 30.0)
	materiau_ciel.sun_curve = config.get("soleil_courbe", 0.15)
	var ciel := Sky.new()
	ciel.sky_material = materiau_ciel
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ciel
	if config.has("ambiance"):
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = config["ambiance"]
		env.ambient_light_energy = config.get("ambiance_energie", 1.0)
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	if config.has("brouillard"):
		# 🔧 Brume légère : les lointains se fondent dans cette couleur, le ciel reste intact
		env.fog_enabled = true
		env.fog_light_color = config["brouillard"]
		env.fog_density = config.get("brouillard_densite", 0.01)
		env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# 🌄 Finitions : léger halo sur ce qui brille, couleurs un peu plus franches. L'occlusion
	# ambiante (SSAO) n'est pas posée ici : elle n'existe que sur le moteur Forward+ (PC), c'est
	# scripts/combat/combat.gd qui l'allume au chargement du terrain quand le moteur le permet.
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var monde := WorldEnvironment.new()
	monde.name = "Ciel"
	monde.environment = env
	return monde


func _creer_soleil(config: Dictionary) -> DirectionalLight3D:
	var soleil := DirectionalLight3D.new()
	soleil.name = "Soleil"
	soleil.rotation_degrees = config.get("soleil_rotation", Vector3(-50.0, -30.0, 0.0))
	soleil.light_energy = config.get("soleil_energie", 1.2)
	soleil.light_color = config["soleil"]
	soleil.shadow_enabled = true
	# 🌄 Ombres douces, comme un vrai soleil
	soleil.light_angular_distance = 2.5
	soleil.shadow_blur = 1.6
	return soleil
