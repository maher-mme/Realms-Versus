extends SceneTree
## ✂️ Outil : découpe les planches PNG des personnages en animations alignées.
##
## ✂️ Pour chaque planche, les rangées sont détectées (lignes vides entre elles), puis
## chaque frame d'une rangée (colonnes vides entre elles). Dans chaque frame, le corps
## du personnage est repéré par sa couleur dominante (mesurée sur la première frame
## de repos) pour placer l'ancre au milieu de ses pieds : toutes les poses s'alignent
## ainsi sur le sol, même si elles sont dessinées à des endroits différents de la planche.
##
## ✂️ Produit, pour chaque personnage listé dans PERSONNAGES :
##   personnages/<dossier>/frames/<animation>.png   une bande d'image par animation
##   personnages/<dossier>/<id>.tres                 la ressource SpriteFrames
##   personnages/<dossier>/<id>_frames.json          les mesures de chaque frame (pour les hitbox)
##   scenes/personnages/<id>.tscn                   la scène du combattant, prête à poser dans l'arène
##
## ✂️ Lancer depuis le dossier du projet :
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 3 --script res://outils/creation/decouper_planches.gd
## Un dossier passé après "--" reçoit une image d'aperçu par personnage, ancres marquées en rouge.
##
## ✂️ Format d'une rangée : {"nom", "fps", "boucle"} et en option "ecart" (colonnes vides
## minimum entre deux frames, si les dessins d'une rangée se touchent presque).
## Une rangée qui contient plusieurs animations se décrit avec "parties" : une liste de
## {"nom", "fps", "boucle", "frames": [première, dernière]}.
## Une animation nommée <nom>_gauche est jouée à la place de <nom> quand le personnage
## regarde à gauche (sinon, l'image de <nom> est simplement retournée).

const ECART_RANGEES := 60 # lignes vides minimum entre deux rangées
const ECART_FRAMES := 110 # colonnes vides minimum entre deux frames
const AIRE_MINI := 400 # en dessous, c'est une poussière, pas une frame
const ECHELLE := 0.5 # échelle du sprite dans le jeu
const MARGE_CELLULE := 2 # pixels vides autour de chaque frame dans une bande, contre les traits parasites

const PERSONNAGES := {
	"petit_cube": {
		"dossier": "petit_cube",
		"nom_scene": "PetitCube",
		# 📐 Un cube penche à l'éjection ; 📝 sa fiche pour l'écran de sélection
		"proprietes": {"inclinaison_ejection": 20.0, "poids": 0.95, "vitesse_course": 400.0, "vitesse_saut": 840.0, "fiche": "Léger et vif · tir d'énergie, ruée · Ultime : onde d'énergie tout autour de lui"},
		"projectiles": {
			"neutre": {"frame": 3, "vitesse": [900, 0], "gravite": 0, "degats": 6, "angle": 25, "force": 0.8, "duree": 1.5, "decalage": [50, -30]},
		},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true},
				{"nom": "marche", "fps": 10, "boucle": true},
				{"nom": "course", "fps": 14, "boucle": true},
				{"nom": "saut", "fps": 10, "boucle": false},
				{"parties": [
					{"nom": "chute", "fps": 8, "boucle": true, "frames": [0, 3]},
					{"nom": "atterrissage", "fps": 8, "boucle": false, "frames": [4, 4]},
				]},
				{"nom": "attaque", "fps": 12, "boucle": false},
				{"nom": "attaque_gauche", "fps": 12, "boucle": false},
				{"nom": "attaque_haut", "fps": 12, "boucle": false},
				{"nom": "attaque_bas", "fps": 12, "boucle": false},
			],
			"planche_attaques_speciales.png": [
				{"nom": "special_neutre", "fps": 10, "boucle": false},
				{"nom": "projectile_neutre", "fps": 10, "boucle": true},
				{"nom": "special_cote", "fps": 12, "boucle": false},
				{"nom": "special_haut", "fps": 12, "boucle": false},
				{"nom": "special_bas", "fps": 12, "boucle": false, "ecart": 30},
			],
			"planche_ejection_et_bord.png": [
				{"nom": "ejection", "fps": 12, "boucle": false},
				{"nom": "ejection_gauche", "fps": 12, "boucle": false},
				{"nom": "bord", "fps": 8, "boucle": false},
			],
			# 💥 Planche facultative : une seule rangée, l'attaque ultime du personnage
			"planche_attaque_supreme.png": [
				{"nom": "ultime", "fps": 10, "boucle": false, "colonnes": 8},
			],
		},
		"optionnelles": ["planche_attaque_supreme.png"],
		# ⚡ Foudre qui s'abat tout autour de lui
		"ultime": {"type": "autour", "rayon": 300, "degats": 24, "angle": 60, "force": 1.7, "frame": 5, "couleur": "ffe45c"},
		# 🏆 Coups de base un peu plus forts que le modèle commun (réglé d'après le tournoi de bots)
		"coups": {"attaque": {"degats": 8}, "attaque_haut": {"degats": 9}, "attaque_bas": {"degats": 7}},
	},
	# ✂️ Obstinate : une seule planche (fond damier retiré par code, « planche.png »).
	# Les rangées se touchent et certains dessins sont reliés par leurs traînées : rangées
	# imposées, colonnes comptées à partir de 2 pixels, miettes de moins de 8 px ignorées,
	# et listes d'images explicites pour sauter les dessins ratés (début de la rangée 2) ou collés.
	# 🥋 Obstinate : planche propre (fond transparent, une ligne par animation, 14 rangées)
	"obstinate": {
		"dossier": "obstinate",
		"nom_scene": "Obstinate",
		"ruee": true,
		"bandes": {"planche.png": [[8, 107], [129, 230], [252, 362], [402, 521], [543, 642], [660, 760], [780, 874], [898, 963], [987, 1073], [1096, 1162], [1182, 1253], [1256, 1343], [1344, 1442], [1443, 1535]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 8},
		"couleur_corps": "e8000c",
		"couleurs_corps_secours": ["1c2664"], # le sweat bleu marine, quand le pantalon est caché (accroupi)
		"tolerance": 70,
		"ancre_decalage": 14, # les baskets blanches font 14 px sous le bas du pantalon rouge
		"ancres_x": {"ultime": {2: 77}}, # le rayon a des reflets rosés : l'ancre du dessin « charge + rayon » est imposée sur le corps
		"echelle": 1.45, # les dessins sont plus petits que sur l'ancienne planche (100 px au lieu de 137)
		"proprietes": {"fiche": "Équilibré · ruée, tir d'énergie · Ultime : rayon tenu qui frappe sans arrêt devant soi", "hauteur_special_haut": 13.0},
		"coups": {"special_cote": {"actif": [0, 5], "zone": [10, -80, 110, 70]}},
		"projectiles": {"neutre": {"frame": 3, "vitesse": [900, 0], "gravite": 0, "degats": 7, "angle": 25, "force": 0.9, "duree": 1.4, "decalage": [60, -34]}},
		"ultime": {"type": "devant", "zone": [20, -170, 700, 220], "degats": 16, "angle": 30, "force": 1.9, "frame": 2, "couleur": "7fe3ff", "duree": 2.0, "cadence": 0.25, "degats_tic": 2.5},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [1, 1]}, # (le 1er dessin a un bras bizarre : retiré)
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [2, 6]},
				]},
				{"nom": "attaque", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [{"nom": "attaque_bas", "fps": 10, "boucle": false, "frames": [0, 2]}]}, # le 4e bloc est une miette
				{"nom": "attaque_cote", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 30, "parties": [ # 5 dessins du lancer, puis 4 éclats de glace (écart large : un éclat en deux morceaux)
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_neutre", "fps": 12, "boucle": true, "indices": [5, 7]}, # les deux éclats entiers
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 20, "parties": [{"nom": "special_cote", "fps": 12, "boucle": false, "frames": [0, 4]}]}, # la ruée, estocade (corps + épée réunis) en dernier
				{"ecart": 8, "parties": [{"nom": "special_haut", "fps": 10, "boucle": false, "frames": [0, 1]}]}, # les deux dessins d'ailes, sans la miette
				# 💥 Le rayon est dessiné seul, juste à droite du 3e dessin de charge : les deux sont
				# réunis en un seul dessin (le personnage + son rayon), le coup tombe à l'image 2
				{"nom": "ultime", "fps": 5, "boucle": false, "ecart": 8, "fusionner": {2: 3}},
				{"ecart": 8, "parties": [{"nom": "victoire", "fps": 6, "boucle": true, "frames": [0, 2]}]},
			],
		},
	},
	# 🌌 Astra : deuxième personnage humain, planche propre « planche.png » (même gabarit
	# qu'Obstinate : 14 rangées, dessins d'environ 108 px). Tenue noire, énergie violette.
	"astra": {
		"dossier": "astra",
		"nom_scene": "Astra",
		"ruee": true,
		# les anneaux du spécial haut et l'aura de l'ultime se touchent : coupure imposée à y = 1247
		"bandes": {"planche.png": [[10, 118], [141, 242], [258, 384], [392, 527], [540, 634], [644, 744], [755, 833], [843, 909], [920, 989], [1007, 1083], [1093, 1158], [1166, 1247], [1248, 1361], [1372, 1504]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 8},
		"alpha_min": 30, # brume violette du fond d'origine (presque transparente) effacée
		"couleur_corps": "101018", # le noir bleuté de la tenue
		"tolerance": 40,
		"ancre_decalage": 12, # les baskets blanches sous le bas du pantalon noir
		"echelle": 1.35,
		# ⚖️ Plus vive et plus légère qu'Obstinate, pour qu'ils ne se jouent pas pareil
		"proprietes": {"fiche": "Vive et légère · ruée, tir d'énergie · Ultime : rayon tenu qui frappe sans arrêt devant soi", "vitesse_course": 400.0, "poids": 0.92, "hauteur_special_haut": 13.0},
		"coups": {"special_cote": {"actif": [0, 6], "zone": [10, -80, 110, 70]}},
		"projectiles": {"neutre": {"frame": 3, "vitesse": [800, 0], "gravite": 0, "degats": 7, "angle": 25, "force": 0.9, "duree": 1.4, "decalage": [60, -50]}},
		# 🌌 Rayon violet tenu 2 s, comme celui d'Obstinate ; le rayon est dessiné avec le personnage (image 3)
		"ultime": {"type": "devant", "zone": [20, -170, 900, 240], "degats": 16, "angle": 30, "force": 1.9, "frame": 3, "couleur": "b57cff", "duree": 2.0, "cadence": 0.25, "degats_tic": 2.5},
		"planches": {
			"planche.png": [
				{"ecart": 8, "scinder": {9: 2}, "parties": [ # 4 poses d'attente puis la course ; un accroupi est collé au dernier dessin de course (séparé, inutilisé)
					{"nom": "repos", "fps": 4, "boucle": true, "frames": [0, 3]},
					{"nom": "course", "fps": 12, "boucle": true, "frames": [4, 9]},
				]},
				{"ecart": 8, "parties": [ # envol, chute, puis l'accroupi de réception
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 6]},
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [7, 7]},
				]},
				{"ecart": 8, "parties": [{"nom": "bord", "fps": 6, "boucle": false, "frames": [2, 6]}]}, # suspendu au bord puis remontée (0-1 : poses en l'air inutilisées)
				{"ecart": 8, "parties": [ # deux poses de garde, puis l'uppercut sauté
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "attaque_haut", "fps": 12, "boucle": false, "frames": [2, 5]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8}, # enchaînement de poings
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "ecart": 8}, # poing porté en avant
				{"ecart": 8, "parties": []}, # énergie au sol, debout : sans usage pour l'instant
				{"nom": "attaque_bas", "fps": 10, "boucle": false, "ecart": 8}, # balayette accroupie
				{"ecart": 8, "parties": [ # 4 dessins du lancer, puis 2 orbes avec leur traînée
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_neutre", "fps": 10, "boucle": true, "indices": [4, 5]},
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8}, # cristaux violets
				{"nom": "special_cote", "fps": 14, "boucle": false, "ecart": 8}, # la ruée
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8}, # les anneaux
				{"nom": "ultime", "fps": 5, "boucle": false, "ecart": 8}, # 3 charges puis le rayon
				{"nom": "victoire", "fps": 6, "boucle": true, "ecart": 8},
			],
		},
	},
	# 🏜️ Zahir, le djinn des dunes : personnage propre à Realms Versus. Sa planche d'origine
	# (« planche_originale.png ») a deux endroits où les rangées se chevauchent ; elle est réparée
	# en « planche.png » (rangées nettes) par un petit script, et c'est celle-ci qu'on découpe.
	# Pas de jambes : l'ancre se repère à la ceinture violette, 43 px au-dessus de la pointe du tourbillon.
	"zahir": {
		"dossier": "zahir",
		"nom_scene": "Zahir",
		"ruee": true,
		"bandes": {"planche.png": [[9, 111], [133, 224], [236, 348], [357, 456], [458, 561], [594, 701], [713, 780], [800, 903], [911, 1007], [1023, 1096], [1109, 1181], [1191, 1304], [1330, 1494], [1507, 1622]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12},
		"couleur_corps": "43174d", # la ceinture violette (elle donne le milieu du corps)
		"ancre_y": "bas", # il flotte : les « pieds » sont la pointe du tourbillon, le bas de chaque dessin
		"marge_douce": 36, # garde les bords estompés du sable
		"couleur_menu": "e3b97a", # sable doré (pancartes, aura, bulle de garde)
		"tolerance": 45,
		"ancre_decalage": 43,
		"echelle": 1.5,
		# ⚖️ Le poids lourd : lent, dur à éjecter, un seul saut en l'air
		"proprietes": {"fiche": "Djinn des dunes, lourd · ruée, tir de sable · Ultime : torrent de sable qui balaie tout devant lui", "vitesse_course": 330.0, "poids": 1.25, "gravite": 2300.0, "hauteur_special_haut": 9.0},
		"coups": {
			"attaque": {"degats": 9, "force": 1.1, "zone": [15, -90, 100, 75], "actif": [2, 4]},
			"attaque_cote": {"degats": 10, "force": 1.2, "zone": [10, -95, 130, 85], "actif": [2, 5]},
			"special_bas": {"degats": 15, "zone": [-105, -75, 210, 85], "actif": [1, 4]},
			"special_cote": {"actif": [0, 4], "zone": [10, -80, 130, 70]},
		},
		# 🏜️ Boule de sable lancée en cloche, lourde
		"projectiles": {"neutre": {"frame": 4, "vitesse": [620, -140], "gravite": 520, "degats": 8, "angle": 35, "force": 1.1, "duree": 1.6, "decalage": [60, -70]}},
		# 🌪️ Tempête de sable tenue 2,2 s : peu de dégâts, mais elle REPOUSSE sans arrêt vers le vide
		"ultime": {"type": "devant", "zone": [20, -190, 820, 230], "degats": 12, "angle": 18, "force": 1.9, "frame": 3, "couleur": "e3b97a", "duree": 2.2, "cadence": 0.2, "degats_tic": 1.2, "angle_tic": 6, "force_tic": 0.8},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"ecart": 8, "scinder": {6: 2}, "parties": [{"nom": "course", "fps": 12, "boucle": true, "frames": [0, 5]}]}, # le 7e bloc colle deux dessins (inutilisés)
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 7]},
				]},
				{"ecart": 8, "parties": [ # 3 réceptions, 1 pose debout (inutilisée), 4 accroché au bord
					{"nom": "atterrissage", "fps": 12, "boucle": false, "frames": [0, 2]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [4, 7]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [{"nom": "attaque_haut", "fps": 12, "boucle": false, "frames": [0, 4]}]},
				{"ecart": 8, "parties": [{"nom": "attaque_bas", "fps": 12, "boucle": false, "indices": [0, 1, 2, 4, 5]}]}, # le 4e bloc colle deux dessins
				{"nom": "attaque_cote", "fps": 14, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [5, 6]},
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8}, # (les deux premiers dessins sont séparés par la réparation)
				# le torrent de sable reliait trois dessins : la réparation les sépare avec un fondu (le sable s'estompe)
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"nom": "ultime", "fps": 5, "boucle": false, "ecart": 8}, # 3 charges puis la tempête
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 5]},
				]},
			],
		},
	},
	# 🌙 Sélène, la phalène de lune : personnage propre à Realms Versus (planche « planche.png »).
	# L'ancre se repère à sa tunique bleu nuit (ses chaussons sont de la même couleur).
	"selene": {
		"dossier": "selene",
		"nom_scene": "Selene",
		"ruee": true,
		"bandes": {"planche.png": [[12, 103], [149, 228], [268, 382], [406, 483], [519, 614], [630, 725], [738, 814], [831, 909], [934, 1017], [1034, 1109], [1125, 1190], [1210, 1308], [1321, 1421], [1434, 1523]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 14}, # (une miette de 11 px traîne dans la rangée de l'ultime)
		"alpha_min": 30, # brume résiduelle effacée
		"couleur_corps": "20214a", # la tunique bleu nuit (elle donne le milieu du corps)
		"ancre_y": "bas", # elle vole : les « pieds » sont le bas de chaque dessin
		"marge_douce": 36, # garde les bords estompés de la poudre et des lueurs
		"couleur_menu": "c9c6f5", # lavande nacré (pancartes, aura, bulle de garde)
		"tolerance": 40,
		"ancre_decalage": 4,
		"echelle": 1.3,
		# ⚖️ La voltigeuse : légère (elle part loin), trois sauts en l'air, elle plane en retombant
		"proprietes": {"fiche": "Phalène légère, 3 sauts en l'air · ruée, projectile · Ultime : nuée qui poursuit tout le monde", "nom_propre": "Sélène", "vitesse_course": 410.0, "poids": 0.82, "sauts_en_air": 3, "gravite": 1650.0, "chute_max": 900.0, "vitesse_saut": 740.0, "hauteur_special_haut": 11.0},
		"coups": {
			"attaque": {"degats": 6, "actif": [1, 4]},
			"attaque_cote": {"degats": 7, "zone": [-60, -90, 150, 80], "actif": [1, 4]},
			"special_bas": {"degats": 11, "zone": [-80, -60, 160, 70], "actif": [2, 5]},
			"special_cote": {"degats": 9, "actif": [0, 4], "zone": [10, -70, 110, 60]},
		},
		# 🌙 Croissant de lune, rapide et léger
		"projectiles": {"neutre": {"frame": 2, "vitesse": [900, 0], "gravite": 0, "degats": 6, "angle": 25, "force": 0.8, "duree": 1.2, "decalage": [50, -55]}},
		# 🦋 Nuée de phalènes : douze petits papillons guidés qui piquent chacun une fois
		"ultime": {"type": "essaim", "frame": 3, "couleur": "c9c6f5", "degats": 3,
			"essaim": {"nombre": 12, "intervalle": 0.14, "vitesse": 430, "guidage": 5.0, "degats": 3, "angle": 60, "force": 0.55, "duree": 5.0, "decalage": [0, -70], "decor": false}},
		"planches": {
			"planche.png": [
				{"ecart": 8, "parties": [{"nom": "repos", "fps": 4, "boucle": true, "frames": [0, 2]}]}, # (les 6 dessins suivants : un autre vol, inutilisé)
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 8]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "atterrissage", "fps": 12, "boucle": false, "frames": [0, 1]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [2, 6]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_cote", "fps": 14, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [4, 5]},
				]},
				{"nom": "special_bas", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 5 dessins de la nuée qui s'envole, puis 2 dessins d'un papillon seul
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_ultime", "fps": 6, "boucle": true, "indices": [5, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 4]},
				]},
			],
		},
	},
	# 🛡️ Vaillance, l'armure hantée : personnage propre à Realms Versus (planche « planche.png »,
	# 13 rangées : il n'a pas d'attaque de côté dessinée, son coup normal en tient lieu).
	"vaillance": {
		"dossier": "vaillance",
		"nom_scene": "Vaillance",
		"ruee": true,
		"bandes": {"planche.png": [[15, 105], [140, 226], [261, 373], [401, 510], [523, 611], [635, 727], [752, 815], [837, 936], [945, 1024], [1049, 1129], [1135, 1241], [1260, 1363], [1386, 1492]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12},
		"alpha_min": 30, # brume résiduelle effacée
		"couleur_corps": "8e989d", # le gris de l'armure (il donne le milieu du corps)
		"ancre_y": "bas", # les pieds sont le bas de chaque dessin
		"marge_douce": 30, # garde les bords estompés des flammes vertes
		"couleur_menu": "7cff6b", # le vert du feu follet (pancartes, aura, bulle de garde)
		"tolerance": 45,
		"echelle": 1.55,
		# ⚖️ Le char d'assaut : le plus lourd et le plus lent, il encaisse énormément
		"proprietes": {"fiche": "Armure hantée, très lourde · ruée · Ultime : pièces spectrales qui tournent autour d'elle", "vitesse_course": 315.0, "poids": 1.35, "gravite": 2400.0, "hauteur_special_haut": 10.0},
		"coups": {
			"attaque": {"degats": 8, "actif": [1, 4]},
			"special_bas": {"degats": 14, "zone": [-85, -70, 170, 80], "actif": [1, 3]},
			"special_cote": {"degats": 12, "actif": [1, 5], "zone": [10, -85, 115, 75]},
		},
		# 🧤 Le gantelet lancé, enveloppé de flamme verte
		"projectiles": {"neutre": {"frame": 3, "vitesse": [760, 0], "gravite": 0, "degats": 8, "angle": 28, "force": 1.0, "duree": 0.9, "decalage": [60, -75]}},
		# 🛡️ Barrière spectrale : cinq pièces (gantelet, heaume, bouclier…) tournent autour de lui 5 s
		"ultime": {"type": "orbite", "frame": 2, "couleur": "7cff6b", "degats": 3,
			"orbite": {"nombre": 5, "orbite_rayon": 125, "orbite_tours": 0.7, "vitesse": [0, 0], "degats": 3, "angle": 50, "force": 0.9, "duree": 5.0, "retouche": 0.55, "decalage": [0, -60], "decor": false}},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 11, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 6]},
				]},
				{"ecart": 8, "parties": [ # 2 réceptions accroupies, puis il agrippe le bord et s'y suspend
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [0, 1]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [2, 7]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 4 dessins du lancer, puis 2 gantelets seuls
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [4, 5]},
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 4 dessins de l'invocation, puis les 3 pièces spectrales seules
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": true, "indices": [4, 5, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 4]},
				]},
			],
		},
	},
	# 🦌 Cernal, le cerf-esprit : personnage propre à Realms Versus (planche « planche.png »,
	# 13 rangées : pas d'attaque de côté dessinée ; la rangée de la ruade tournante sert de spécial
	# neutre, avec les deux lanternes seules comme projectile).
	"cernal": {
		"dossier": "cernal",
		"nom_scene": "Cernal",
		"ruee": true,
		"bandes": {"planche.png": [[13, 126], [144, 241], [266, 387], [403, 509], [527, 612], [634, 731], [752, 824], [843, 919], [939, 1017], [1026, 1100], [1111, 1216], [1233, 1344], [1366, 1495]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12}, # (une miette de 7 px traîne dans la rangée du spécial)
		"alpha_min": 30,
		"couleur_corps": "195e5e", # la ceinture tressée bleu canard (le milieu du corps)
		"ancre_y": "bas", # les sabots sont le bas de chaque dessin
		"marge_douce": 30, # garde les feuilles et lueurs estompées
		"couleur_menu": "ff9a3c", # l'orange des fleurs-lanternes
		"tolerance": 40,
		"echelle": 1.35,
		# ⚖️ Agile : rapide, saute haut, un peu léger
		"proprietes": {"fiche": "Cerf-esprit rapide · ruade, lanternes · Ultime : racines qui jaillissent sous chaque adversaire", "vitesse_course": 420.0, "poids": 0.95, "vitesse_saut": 880.0, "hauteur_special_haut": 12.0},
		"coups": {
			"attaque": {"degats": 7, "actif": [1, 4], "zone": [15, -90, 95, 70]},
			"special_bas": {"degats": 11, "zone": [-90, -60, 180, 70], "actif": [1, 3]},
			"special_cote": {"degats": 12, "actif": [1, 5], "zone": [10, -85, 120, 75]},
		},
		# 🏮 La fleur-lanterne soufflée, en cloche
		"projectiles": {"neutre": {"frame": 2, "vitesse": [600, 0], "gravite": 600, "degats": 7, "angle": 40, "force": 0.9, "duree": 1.4, "decalage": [40, -50]}},
		# 🌿 Racines : chaque adversaire est retenu 2,2 s, et au bout d'une seconde les racines s'ouvrent et le projettent
		"ultime": {"type": "racines", "frame": 2, "couleur": "ff9a3c", "degats": 12,
			"racines": {"degats": 12, "angle": 80, "force": 1.4, "eclosion": 1.0, "colle": 2.2, "vitesse": [0, 0], "decalage": [0, 0], "decor": false}},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 7]},
				]},
				{"ecart": 8, "parties": [ # 2 réceptions, 1 pose debout (inutilisée), 5 accroché au bord
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [0, 1]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [3, 7]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # la ruade tournante sert de spécial neutre ; puis les 2 lanternes seules
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_neutre", "fps": 6, "boucle": true, "indices": [5, 6]},
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 4 dessins des bois qui s'illuminent (le 5e, petit, est inutilisé), puis racines fermées et ouvertes
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [5, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 4]},
				]},
			],
		},
	},
	# 🪼 Nérée, la sirène-méduse : personnage propre à Realms Versus (planche « planche.png »
	# du 13 nov. : 14 rangées, dont deux paires qui se touchent, coupées à y = 583, 1174 et 1289).
	# Elle flotte : pieds = bas du dessin. La bulle du spécial est dessinée à côté d'elle sur deux
	# dessins (ils restent entiers), et les deux grosses bulles seules servent de projectile.
	"neree": {
		"dossier": "neree",
		"nom_scene": "Neree",
		"ruee": true,
		"bandes": {"planche.png": [[6, 112], [131, 223], [234, 352], [363, 478], [483, 582], [584, 696], [707, 792], [801, 892], [898, 997], [1003, 1091], [1096, 1173], [1175, 1288], [1290, 1393], [1410, 1520]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12},
		"alpha_min": 30,
		"couleur_corps": "dc3272", # le rose de sa ceinture (le milieu du corps)
		"ancre_y": "bas",
		"marge_douce": 30,
		"couleur_menu": "ff7bac", # rose de sa lueur
		"tolerance": 45,
		"echelle": 1.4,
		# ⚖️ Flottante : deux sauts en l'air, chute lente, un peu légère
		"proprietes": {"fiche": "Sirène-méduse flottante · bulles, jet d'eau · Ultime : bulle d'abysse qui capture et emporte", "nom_propre": "Nérée", "vitesse_course": 390.0, "poids": 0.9, "sauts_en_air": 2, "gravite": 1900.0, "chute_max": 1000.0, "vitesse_saut": 780.0, "hauteur_special_haut": 12.0},
		"coups": {
			"attaque": {"degats": 7, "actif": [1, 4]},
			"attaque_cote": {"degats": 8, "zone": [-50, -90, 150, 85], "actif": [1, 4]},
			"special_bas": {"degats": 11, "zone": [-95, -95, 190, 105], "actif": [1, 3]},
			"special_cote": {"degats": 11, "actif": [0, 5], "zone": [10, -80, 115, 70]},
		},
		# 🫧 Petite bulle qui part bas, puis monte doucement
		"projectiles": {"neutre": {"frame": 2, "vitesse": [520, 40], "gravite": -60, "degats": 6, "angle": 70, "force": 0.9, "duree": 1.6, "decalage": [45, -30]}},
		# 🫧 Bulle d'abysse : lente et guidée, elle capture le premier touché, l'emporte 2,4 s vers le haut, puis éclate
		"ultime": {"type": "bulle", "frame": 3, "couleur": "ff7bac", "degats": 14,
			"bulle": {"degats": 14, "angle": 85, "force": 1.3, "vitesse": [230, -40], "guidage": 2.5, "duree": 3.0, "montee": 240, "capture": 2.4, "decalage": [50, -60], "decor": false}},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 7]},
				]},
				{"ecart": 8, "parties": [ # 2 réceptions, 1 pose (inutilisée), 5 accrochée au bord
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [0, 1]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [3, 7]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # elle souffle (5 dessins, la bulle à côté sur deux d'entre eux), puis les deux grosses bulles seules
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_neutre", "fps": 6, "boucle": true, "indices": [5, 6]},
				]},
				{"ecart": 8, "parties": [{"nom": "special_bas", "fps": 10, "boucle": false, "frames": [0, 4]}]}, # (le 6e dessin, un jet, est inutilisé)
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 8}, # le jet d'eau, 7 dessins
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 5 dessins (la bulle énorme en dernier), puis la bulle seule et son éclatement
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [5, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 5]},
				]},
			],
		},
	},
	# 🪨 Grondar, le golem de cristal : personnage propre à Realms Versus (planche « planche.png »,
	# 12 rangées : pas d'attaque de côté ; le pilier du spécial haut et le séisme se suivent de près,
	# coupure imposée à y = 1308).
	"grondar": {
		"dossier": "grondar",
		"nom_scene": "Grondar",
		"ruee": true,
		"bandes": {"planche.png": [[8, 101], [136, 225], [252, 364], [397, 497], [530, 618], [634, 737], [754, 845], [863, 948], [975, 1058], [1082, 1170], [1180, 1307], [1309, 1400], [1417, 1513]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12}, # (une miette de 8 px dans la rangée de la boule)
		"alpha_min": 30,
		"couleur_corps": "1db7e5", # le bleu des cristaux (dos et poings : le milieu du corps)
		"ancre_y": "bas",
		"marge_douce": 30,
		"couleur_menu": "4fc3f7",
		"tolerance": 50,
		"echelle": 1.5,
		# ⚖️ Le plus lourd de tous, lent, saute mal
		"proprietes": {"fiche": "Golem de cristal, le plus lourd et le plus lent · ruée · Ultime : séisme sous chaque adversaire", "vitesse_course": 300.0, "poids": 1.4, "gravite": 2500.0, "vitesse_saut": 760.0, "hauteur_special_haut": 9.0},
		"coups": {
			"attaque": {"degats": 9, "force": 1.1, "zone": [15, -95, 100, 80], "actif": [2, 4]},
			"attaque_haut": {"degats": 10, "actif": [2, 4]},
			"special_bas": {"degats": 15, "zone": [-100, -80, 200, 90], "actif": [1, 3]},
			"special_cote": {"degats": 13, "force": 1.4, "actif": [2, 5], "zone": [10, -80, 120, 75]},
		},
		# 💎 Éclat de cristal arraché à l'épaule
		"projectiles": {"neutre": {"frame": 3, "vitesse": [820, -60], "gravite": 500, "degats": 8, "angle": 30, "force": 1.0, "duree": 1.4, "decalage": [50, -60]}},
		# 🪨 Séisme : des cristaux jaillissent sous tous ceux qui touchent le sol, où qu'ils soient (en l'air, à l'abri)
		"ultime": {"type": "racines", "frame": 4, "couleur": "4fc3f7", "degats": 14,
			"description": "il frappe le sol : des cristaux jaillissent sous tous ceux qui le touchent, où qu'ils soient (en l'air, on est à l'abri)",
			"racines": {"degats": 14, "angle": 85, "force": 1.4, "eclosion": 0.15, "colle": 0, "au_sol": true, "secousse": 30, "vitesse": [0, 0], "decalage": [0, 0], "decor": false}},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 11, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 7]},
				]},
				{"ecart": 8, "parties": [ # 2 réceptions, 2 poses (inutilisées), 4 accroché au bord
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [0, 1]},
					{"nom": "bord", "fps": 6, "boucle": false, "frames": [4, 7]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 6 dessins du lancer, puis 2 éclats seuls
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 5]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [6, 7]},
				]},
				{"nom": "special_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [{"nom": "special_cote", "fps": 12, "boucle": false, "frames": [2, 7]}]}, # il se roule en boule et roule
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 4 dessins du coup, le 5e large avec les fissures, puis 2 bouquets de cristaux seuls
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [5, 6]},
				]},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 5]},
				]},
			],
		},
	},
	# 👻 Ghost : chevalier spectral à la cape rouge, épée de flammes et ombres violettes (planche
	# 1536 x 1024 en 9 rangées, pas le gabarit habituel : les rangées 4 à 6 se touchent, d'où les bandes)
	"ghost": {
		"dossier": "ghost",
		"nom_scene": "Ghost",
		"ruee": false, # 🔥 les entailles de feu partent de là où il est : il ne fonce pas
		"bandes": {"planche.png": [[6, 87], [104, 186], [207, 301], [322, 430], [431, 545], [546, 652], [658, 724], [730, 909], [915, 1011]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12},
		"alpha_min": 60, # (brume rouge et violette presque transparente sur toute la planche)
		"couleur_corps": "300000", # le rouge sombre de la cape
		"ancre_y": "bas",
		"ancres_x": {"ultime": {3: 200}}, # 🕳️ dernier dessin de l'ultime : plus de corps, l'ancre va sous l'éclat
		"marge_douce": 30,
		"couleur_menu": "ff3b3b",
		"tolerance": 60,
		"echelle": 1.5,
		# ⚖️ Rapide et léger, attaques de feu devant lui, ombres sous ses pieds
		"proprietes": {"fiche": "Chevalier spectral, rapide et léger · épée de flammes, pieux d'ombre · Ultime : trou noir", "vitesse_course": 420.0, "poids": 0.9, "hauteur_special_haut": 11.0},
		"coups": {
			"attaque": {"degats": 8, "force": 1.0, "zone": [10, -95, 120, 85], "actif": [2, 7]},
			"attaque_haut": {"degats": 10, "force": 1.15, "zone": [-40, -150, 110, 140], "actif": [1, 2]},
			"attaque_bas": {"degats": 7, "zone": [0, -50, 110, 50], "actif": [0, 1]},
			"special_bas": {"degats": 14, "force": 1.3, "zone": [-120, -90, 240, 95], "actif": [2, 6]},
			"special_cote": {"degats": 13, "force": 1.4, "actif": [1, 3], "zone": [10, -90, 130, 85]},
			"special_haut": {"degats": 9, "zone": [-50, -170, 100, 150], "actif": [2, 4]},
		},
		# 🔥 Boule de feu crachée par l'épée, droit devant
		"projectiles": {"neutre": {"frame": 0, "vitesse": [900, 0], "gravite": 0, "degats": 7, "angle": 20, "force": 0.9, "duree": 1.1, "decalage": [60, -60]}},
		# 🕳️ Trou noir : tout ce qui est autour de lui est happé puis projeté
		# 🕳️ Trou noir tenu 1,5 s : les petits coups ramènent les adversaires vers lui (attire), puis le
		# dernier les projette
		"ultime": {"type": "autour", "frame": 2, "rayon": 340, "couleur": "9b3bff", "degats": 24, "force": 1.7,
			"duree": 1.5, "cadence": 0.15, "degats_tic": 0.5, "angle_tic": 30.0, "force_tic": 0.5, "attire": true,
			"description": "il ouvre un trou noir au-dessus de lui : pendant 1,5 s tout ce qui est autour est aspiré, puis projeté"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 6, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 6}, # l'épée et ses traînées de feu ensemble
				{"ecart": 6, "scinder": {7: [1149, 1255]}, "parties": [ # il crache la boule, 6 boules seules, puis 3 grandes entailles de feu reliées par leur brume
					{"nom": "special_neutre", "fps": 6, "boucle": false, "frames": [0, 0]},
					{"nom": "projectile_neutre", "fps": 10, "boucle": true, "indices": [2, 3, 4, 5]},
					{"nom": "special_cote", "fps": 12, "boucle": false, "frames": [7, 9]},
				]},
				{"ecart": 6, "parties": [{"nom": "special_haut", "fps": 10, "boucle": false, "frames": [0, 4]}]}, # l'orbe d'ombre qui monte
				{"ecart": 6, "parties": [ # il frappe le sol : pieux d'ombre
					{"nom": "attaque_haut", "fps": 12, "boucle": false, "frames": [0, 2]},
					{"nom": "special_bas", "fps": 10, "boucle": false, "frames": [3, 9]},
				]},
				{"ecart": 6, "parties": [ # glissades et accroupis
					{"nom": "bord", "fps": 4, "boucle": true, "frames": [1, 1]},
					{"nom": "saut", "fps": 8, "boucle": false, "frames": [2, 3]},
					{"nom": "chute", "fps": 6, "boucle": false, "frames": [4, 4]},
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [5, 6]},
					{"nom": "attaque_bas", "fps": 10, "boucle": false, "frames": [5, 6]},
				]},
				{"nom": "ultime", "fps": 5, "boucle": false, "ecart": 6},
				{"ecart": 6, "parties": [ # poing levé, puis la bulle d'ombre
					{"nom": "victoire", "fps": 4, "boucle": true, "frames": [0, 1]},
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [4, 5]},
				]},
			],
		},
	},
	# 🐈‍⬛ Griffe, le chat des toits : personnage propre à Realms Versus (planche « planche.png »,
	# 15 rangées : ChatGPT a coupé « réception + bord » en deux rangées ; la 4e sert à la réception,
	# la 5e au bord). Griffes dorées pour les coups normaux, blocs de code bleus pour les spéciaux.
	# L'ancre se repère au sweat vert sapin, 28 px au-dessus des pattes.
	"griffe": {
		"dossier": "griffe",
		"nom_scene": "Griffe",
		"ruee": true,
		# les lueurs des griffures (8e-9e rangées) et des blocs (13e-14e) se touchent presque : bandes imposées
		"bandes": {"planche.png": [[10, 116], [138, 217], [232, 336], [358, 452], [468, 553], [572, 655], [671, 760], [776, 850], [852, 933], [944, 1016], [1026, 1117], [1130, 1184], [1195, 1300], [1302, 1409], [1418, 1518]]},
		"seuil_colonne": {"planche.png": 2},
		"largeur_min": {"planche.png": 12},
		"alpha_min": 60, # brume bleue presque transparente sur le bas de la planche
		"couleur_corps": "134f26", # le vert sapin du sweat (il donne le milieu du corps)
		"ancre_decalage": 28, # les pattes noires font 28 px sous le bas du sweat
		"marge_douce": 30, # garde les bords estompés des lueurs
		"couleur_menu": "3b8cff", # le bleu électrique des blocs de code (pancartes, aura, bulle de garde)
		"tolerance": 60,
		"echelle": 1.45,
		# ⚖️ Chat de gouttière : rapide, léger, griffes vives et blocs de code
		"proprietes": {"fiche": "Chat des toits, rapide et léger · griffes, blocs de code · Ultime : boucle infinie de blocs", "vitesse_course": 430.0, "poids": 0.85, "hauteur_special_haut": 12.0},
		"coups": {
			"attaque": {"degats": 7, "zone": [10, -85, 110, 75], "actif": [1, 3]},
			"attaque_haut": {"degats": 8, "zone": [-40, -150, 110, 140], "actif": [1, 3]},
			"attaque_bas": {"degats": 7, "zone": [0, -50, 120, 50], "actif": [0, 2]},
			"attaque_cote": {"degats": 9, "force": 1.1, "zone": [10, -95, 125, 85], "actif": [1, 2]},
			"special_bas": {"degats": 12, "force": 1.3, "zone": [-90, -80, 180, 85], "actif": [2, 4]},
			"special_cote": {"degats": 11, "force": 1.3, "actif": [1, 4], "zone": [10, -80, 120, 70]},
			"special_haut": {"degats": 8, "zone": [-50, -160, 100, 140], "actif": [1, 4]},
		},
		# 💻 Bloc de code lancé droit devant
		"projectiles": {"neutre": {"frame": 3, "vitesse": [850, 0], "gravite": 0, "degats": 7, "angle": 25, "force": 0.9, "duree": 1.3, "decalage": [55, -55]}},
		# ♾️ Boucle infinie : huit blocs de code tournent vite autour de lui pendant 4 s
		"ultime": {"type": "orbite", "frame": 2, "couleur": "3b8cff", "degats": 3,
			"orbite": {"nombre": 8, "orbite_rayon": 135, "orbite_tours": 1.0, "vitesse": [0, 0], "degats": 2.0, "angle": 50, "force": 0.9, "duree": 4.0, "retouche": 0.6, "decalage": [0, -60], "decor": false},
			"description": "il lance une boucle infinie : huit blocs de code tournent autour de lui pendant 4 s et frappent tout ce qu'ils croisent"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true, "ecart": 8},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 6]},
				]},
				{"ecart": 8, "parties": [{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [0, 1]}]}, # (5 poses debout inutilisées)
				{"ecart": 8, "parties": [{"nom": "bord", "fps": 6, "boucle": false, "frames": [2, 4]}]}, # accroché au bord (2 accroupis inutilisés)
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 8},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 8},
				{"nom": "attaque_bas", "fps": 10, "boucle": false, "ecart": 8},
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [ # 4 dessins du lancer, puis 2 blocs de code seuls (projectile, et pièces de l'ultime)
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [4, 5]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": true, "indices": [4, 5]},
				]},
				{"ecart": 8, "parties": [{"nom": "special_bas", "fps": 10, "boucle": false, "frames": [0, 3]}]}, # (le 5e bloc : des particules seules)
				{"ecart": 8, "parties": [{"nom": "special_cote", "fps": 12, "boucle": false, "indices": [0, 1, 2, 3, 5]}]}, # (le 5e bloc : un bout de traînée)
				{"nom": "special_haut", "fps": 10, "boucle": false, "ecart": 8},
				{"nom": "ultime", "fps": 6, "boucle": false, "ecart": 8},
				{"ecart": 8, "parties": [
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 1]},
					{"nom": "victoire", "fps": 5, "boucle": true, "frames": [2, 4]},
				]},
			],
		},
	},
	# ✂️ Gaiko : épéiste à la queue de dragon, lames et énergie vertes. Une planche de 12 rangées
	# (repos, course, saut/chute, dégâts/relevé, attaque, attaque haut, attaque côté/bas, spécial côté,
	# spécial haut, spécial neutre + rayon, spécial bas, ultime) ; les lueurs relient rangées et
	# dessins : rangées imposées, dessins collés scindés.
	"gaiko": {
		"dossier": "gaiko",
		"nom_scene": "Gaiko",
		"ruee": true,
		# ⚔️ Planche v2 (quatre sabres : bouche, queue, deux mains ; visage de dragon), rangée sur une grille
		# régulière : des colonnes égales suffisent.
		"bandes": {"Gaiko_planche_v2.png": [[0, 156], [165, 298], [307, 453], [462, 606], [615, 828], [837, 1043], [1052, 1253], [1262, 1467], [1476, 1618], [1627, 1794], [1803, 2006], [2015, 2204]]},
		"alpha_min": 40, # brume résiduelle du fond
		"couleur_corps": "121212", # le noir du pantalon et des chaussures (il donne les pieds)
		"marge_douce": 24, # garde les bords estompés des lueurs vertes
		"couleur_menu": "3ddc5a", # le vert de son énergie (pancartes, aura, bulle de garde)
		"tolerance": 50,
		"echelle": 1.15,
		# ⚖️ Épéiste vif, un peu plus lourd que Griffe
		"proprietes": {"fiche": "Épéiste au dragon, puissant et vif · lames vertes, rayon, tourbillon · Ultime : tempête de lames", "vitesse_course": 430.0, "poids": 1.05, "hauteur_special_haut": 12.0},
		"coups": {
			# 💪 Un des plus forts du jeu (l'utilisateur y tient), sans tricher : coups un cran au-dessus, ultime lent à charger
			"attaque": {"degats": 9, "zone": [10, -90, 125, 80], "actif": [2, 5]},
			"attaque_haut": {"degats": 10, "zone": [-30, -160, 120, 150], "actif": [2, 5]},
			"attaque_bas": {"degats": 8, "zone": [0, -55, 130, 55], "actif": [1, 3]},
			"attaque_cote": {"degats": 12, "force": 1.25, "zone": [10, -100, 145, 95], "actif": [3, 6]},
			"special_bas": {"degats": 14, "force": 1.45, "zone": [-105, -90, 210, 95], "actif": [2, 5]},
			"special_cote": {"degats": 13, "force": 1.35, "actif": [1, 5], "zone": [10, -85, 130, 75]},
			"special_haut": {"degats": 10, "force": 1.1, "zone": [-50, -165, 100, 145], "actif": [1, 4]},
		},
		# 🌪️ Rayon d'énergie verte lancé droit devant
		"projectiles": {"neutre": {"frame": 2, "vitesse": [1000, 0], "gravite": 0, "degats": 10, "angle": 20, "force": 1.1, "duree": 1.0, "decalage": [75, -40], "echelle": 0.9}},
		# 🌪️ Tempête de lames : un tourbillon géant tout autour de lui, qui fait très mal
		"ultime": {"type": "autour", "rayon": 340, "degats": 36, "angle": 60, "force": 2.0, "frame": 4, "couleur": "3ddc5a",
			"description": "il déchaîne une tempête de lames : un tourbillon vert géant frappe tout autour de lui, très fort"},
		"planches": {
			"Gaiko_planche_v2.png": [
				{"nom": "repos", "fps": 5, "boucle": true, "colonnes": 7},
				{"nom": "course", "fps": 12, "boucle": true, "colonnes": 7},
				{"colonnes": 7, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 6]},
				]},
				{"colonnes": 7, "parties": [ # 🤕 touché, puis il se relève (sert d'atterrissage)
					{"nom": "ejection", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "atterrissage", "fps": 10, "boucle": false, "frames": [4, 6]},
				]},
				{"nom": "attaque", "fps": 14, "boucle": false, "colonnes": 7},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "colonnes": 7},
				{"colonnes": 7, "parties": [ # 🗡️ grande taille circulaire : côté ; les premières poses basses : bas
					{"nom": "attaque_cote", "fps": 12, "boucle": false, "frames": [0, 6]},
					{"nom": "attaque_bas", "fps": 12, "boucle": false, "frames": [0, 3]},
				]},
				{"nom": "special_cote", "fps": 12, "boucle": false, "colonnes": 7},
				{"colonnes": 7, "parties": [{"nom": "special_haut", "fps": 10, "boucle": false, "indices": [0, 1, 2, 3, 5]}]}, # (sans les deux ailes ratées)
				{"colonnes": 6, "parties": [ # 3 poses du lancer, puis 3 rayons (projectile)
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 2], "zoom": 1.35},
					{"nom": "projectile_neutre", "fps": 10, "boucle": true, "frames": [3, 5]},
				]},
				{"nom": "special_bas", "fps": 12, "boucle": false, "colonnes": 6},
				{"nom": "ultime", "fps": 8, "boucle": false, "colonnes": 7},
			],
		},
	},
	# 🌺 Flora : la gardienne des fleurs, bâton fleuri, lianes, pollen et pétales. Planche ChatGPT de
	# 13 rangées (1024 x 1536) ; « planche.png » est la planche d'origine (Flora.png) nettoyée par script :
	# halo de fond effacé (alpha < 60) et blocs gris de la rangée « bord » retirés.
	"flora": {
		"dossier": "flora",
		"nom_scene": "Flora",
		"ruee": true,
		"bandes": {"planche.png": [[11, 125], [140, 252], [259, 376], [384, 478], [488, 577], [587, 685], [694, 808], [817, 918], [937, 1024], [1039, 1132], [1145, 1245], [1247, 1370], [1391, 1516]]},
		"couleur_corps": "5a2468", # 🟣 la ceinture violet foncé
		"tolerance": 55,
		"ancre_y": "bas", # 🦶 les pieds sont le bas de chaque dessin
		"largeur_min": {"planche.png": 24}, # ✂️ (les pétales qui flottent seuls ne sont pas des dessins)
		"couleur_menu": "f48fb8", # 🌸 le rose de ses fleurs
		"echelle": 1.45,
		# ⚖️ Légère et agile, contrôle de zone
		"proprietes": {"fiche": "Gardienne des fleurs, légère · bâton fleuri, lianes, pollen qui ralentit · Ultime : fleur géante", "vitesse_course": 400.0, "poids": 0.9, "hauteur_special_haut": 13.0},
		"coups": {
			"attaque": {"degats": 7, "zone": [10, -95, 130, 85], "actif": [2, 5]},
			"attaque_haut": {"degats": 8, "zone": [-50, -170, 120, 150], "actif": [2, 5]},
			"attaque_bas": {"degats": 7, "zone": [0, -55, 140, 55], "actif": [0, 2]},
			"attaque_cote": {"degats": 10, "force": 1.15, "zone": [10, -90, 145, 85], "actif": [3, 5]},
			"special_bas": {"degats": 6, "force": 0.9, "zone": [-120, -120, 240, 125], "actif": [2, 5], "effet": ["lent", 2.5]},
			"special_cote": {"degats": 11, "force": 1.25, "actif": [3, 5], "zone": [10, -90, 220, 80]},
			"special_haut": {"degats": 8, "force": 1.0, "zone": [-60, -170, 120, 160], "actif": [1, 3]},
		},
		# 🌱 La graine lancée en cloche
		"projectiles": {"neutre": {"frame": 3, "vitesse": [620, -420], "gravite": 1300, "degats": 8, "angle": 45, "force": 1.0, "duree": 1.6, "decalage": [50, -70]}},
		# 🌺 Une fleur géante pousse sous l'adversaire le plus proche, le retient, puis l'avale et le recrache en l'air
		"ultime": {"type": "racines", "frame": 1, "couleur": "f48fb8", "degats": 22,
			"racines": {"plus_proche": true, "partout": true, "colle": 1.2, "degats": 22, "angle": 85, "force": 1.8, "eclosion": 1.0, "vitesse": [0, 0], "decor": false},
			"description": "une fleur géante pousse sous l'adversaire le plus proche, l'avale puis le recrache très haut"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 5, "boucle": true, "ecart": 10},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 6},
				{"ecart": 10, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [4, 5]},
					{"nom": "atterrissage", "fps": 12, "boucle": false, "frames": [6, 7]},
				]},
				{"ecart": 10, "parties": [{"nom": "bord", "fps": 6, "boucle": false, "frames": [0, 3]}]},
				{"nom": "ejection", "fps": 10, "boucle": false, "ecart": 10},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 10},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 10},
				{"ecart": 10, "parties": [ # 🗡️ le grand coup de côté ; ses balayages au ras du sol servent d'attaque basse
					{"nom": "attaque_cote", "fps": 12, "boucle": false, "frames": [0, 6]},
					{"nom": "attaque_bas", "fps": 12, "boucle": false, "frames": [3, 6]},
				]},
				{"ecart": 10, "parties": [ # 🌱 5 dessins du lancer, puis la graine, la pousse et la plante seules
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [5]},
				]},
				{"nom": "special_bas", "fps": 12, "boucle": false, "ecart": 10},
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 10, "coupes": [153, 308, 486, 645, 852]}, # ✂️ les lianes relient les dessins
				{"ecart": 10, "parties": [ # 🌸 l'envol dans les pétales, puis la fleur géante (bouton, ouverte, refermée)
					{"nom": "special_haut", "fps": 10, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [4, 5]},
				]},
				{"ecart": 10, "coupes": [144, 283, 460, 636, 762, 886], "parties": [ # 🛡️ bouclier de pétales, puis la victoire (bâton levé : sert aussi d'ultime)
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 2]},
					{"nom": "victoire", "fps": 6, "boucle": true, "frames": [3, 6]},
					{"nom": "ultime", "fps": 5, "boucle": false, "indices": [3, 4, 4]},
				]},
			],
		},
	},
	# 🏹 Lyra : l'archère du vent, arc et flèches de vent. Planche ChatGPT ; « planche.png » est Lyra.png
	# nettoyée par script : halo effacé (alpha < 60), rangée « bord » ratée (accroupie SUR le rebord)
	# effacée, dernière rangée (garde + victoire) descendue de 80 px (elle touchait l'ultime), et une
	# nouvelle rangée « bord » ajoutée en bas : la pose bras levé de l'éjection, qui se balance autour
	# de son poing posé sur le coin du rebord, jambes dans le vide (retournée : le jeu la retourne
	# encore face à l’île, le poing se retrouve du côté du rebord).
	"lyra": {
		"dossier": "lyra",
		"nom_scene": "Lyra",
		"ruee": true,
		"bandes": {"planche.png": [[7, 132], [151, 259], [269, 403], [531, 637], [650, 757], [767, 879], [889, 980], [981, 1093], [1103, 1208], [1210, 1373], [1440, 1594], [1631, 1724]]},
		"ancre_y": "bas", # 🦶 les pieds sont le bas de chaque dessin
		"largeur_min": {"planche.png": 24}, # ✂️ (les bouts de vent qui flottent seuls ne sont pas des dessins)
		"couleur_menu": "5fe3e0", # 🌬️ le turquoise de son vent
		"echelle": 1.32,
		# ⚖️ Rapide et légère, elle harcèle de loin
		"proprietes": {"fiche": "Archère du vent, rapide · flèches de vent, bourrasque · Ultime : pluie de flèches", "vitesse_course": 420.0, "poids": 0.85, "hauteur_special_haut": 14.0},
		"coups": {
			"attaque": {"degats": 7, "zone": [10, -95, 125, 85], "actif": [3, 5]},
			"attaque_haut": {"degats": 8, "zone": [-50, -175, 120, 150], "actif": [1, 2]},
			"attaque_bas": {"degats": 7, "zone": [0, -60, 145, 60], "actif": [1, 3]},
			"attaque_cote": {"degats": 10, "force": 1.15, "zone": [10, -95, 150, 90], "actif": [3, 5]},
			"special_bas": {"degats": 5, "force": 1.4, "angle": 30, "zone": [-140, -130, 280, 135], "actif": [2, 4], "autour": true},
			"special_cote": {"degats": 10, "force": 1.2, "zone": [10, -95, 170, 90], "actif": [3, 5]},
			"special_haut": {"degats": 7, "force": 1.0, "zone": [-70, -150, 140, 150], "actif": [0, 1]},
		},
		# 🌬️ La flèche de vent, tendue et rapide
		"projectiles": {"neutre": {"frame": 4, "vitesse": [1150, 0], "gravite": 0, "degats": 8, "angle": 30, "force": 0.95, "duree": 1.1, "decalage": [60, -70]}},
		# 🏹 Une flèche géante part vers le ciel, puis une pluie de 24 flèches de vent retombe sur toute l'arène
		# (une tous les 100 px, à des moments un peu différents)
		"ultime": {"type": "projectiles", "frame": 2, "couleur": "5fe3e0", "degats": 6,
			"projectiles": [
				{"image": 0, "vitesse": [0, -1500], "decalage": [0, -120], "degats": 8, "angle": 85, "force": 1.2, "duree": 0.9, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.57, "vitesse": [0, 1300], "decalage": [-1150, -646], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.81, "vitesse": [0, 1300], "decalage": [-1050, -742], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.53, "vitesse": [0, 1300], "decalage": [-950, -637], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.46, "vitesse": [0, 1300], "decalage": [-850, -760], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.91, "vitesse": [0, 1300], "decalage": [-750, -635], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.56, "vitesse": [0, 1300], "decalage": [-650, -757], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.63, "vitesse": [0, 1300], "decalage": [-550, -664], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.86, "vitesse": [0, 1300], "decalage": [-450, -687], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.56, "vitesse": [0, 1300], "decalage": [-350, -626], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.86, "vitesse": [0, 1300], "decalage": [-250, -686], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.85, "vitesse": [0, 1300], "decalage": [-150, -669], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.53, "vitesse": [0, 1300], "decalage": [-50, -694], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.76, "vitesse": [0, 1300], "decalage": [50, -715], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.49, "vitesse": [0, 1300], "decalage": [150, -706], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.79, "vitesse": [0, 1300], "decalage": [250, -749], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.57, "vitesse": [0, 1300], "decalage": [350, -683], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.69, "vitesse": [0, 1300], "decalage": [450, -642], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.92, "vitesse": [0, 1300], "decalage": [550, -760], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.87, "vitesse": [0, 1300], "decalage": [650, -621], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.90, "vitesse": [0, 1300], "decalage": [750, -699], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.87, "vitesse": [0, 1300], "decalage": [850, -750], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false},
				{"image": 2, "delai": 0.55, "vitesse": [0, 1300], "decalage": [950, -728], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.75, "vitesse": [0, 1300], "decalage": [1050, -730], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
				{"image": 2, "delai": 0.68, "vitesse": [0, 1300], "decalage": [1150, -679], "degats": 7, "angle": 70, "force": 0.9, "duree": 1.2, "traverse": true, "decor": false, "muet": true},
			],
			"description": "une flèche géante part vers le ciel, puis une pluie de flèches de vent retombe sur toute l'arène"},
		"planches": {
			"planche.png": [
				{"ecart": 10, "parties": [{"nom": "repos", "fps": 5, "boucle": true, "indices": [0, 1, 3]}]}, # 🧍 (la 3e a les jambes à moitié transparentes)
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 6},
				{"ecart": 10, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 2]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [3, 5]},
					{"nom": "atterrissage", "fps": 12, "boucle": false, "frames": [6, 7]},
				]},
				{"nom": "ejection", "fps": 10, "boucle": false, "ecart": 10},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 5},
				{"ecart": 10, "parties": [ # 🗡️ l'arc balayé dans le vent ; ses premiers dessins, arc bas, servent d'attaque basse
					{"nom": "attaque_cote", "fps": 12, "boucle": false, "frames": [0, 6]},
					{"nom": "attaque_bas", "fps": 12, "boucle": false, "frames": [0, 3]},
				]},
				{"ecart": 5, "parties": [ # 🏹 6 dessins du tir, puis la flèche simple et la flèche de vent seules
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 5]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [7]},
				]},
				{"ecart": 10, "parties": [{"nom": "special_bas", "fps": 12, "boucle": false, "frames": [0, 4]}]}, # 🌪️ la bourrasque (le vent seul, à la fin, est ignoré)
				{"ecart": 10, "parties": [ # 💨 la ruée dans le vent ; la vrille dans son tourbillon sert de spécial haut
					{"nom": "special_cote", "fps": 12, "boucle": false, "frames": [1, 5]},
					{"nom": "special_haut", "fps": 10, "boucle": false, "indices": [2, 3, 3]},
				]},
				{"ecart": 10, "parties": [ # 🏹 l'arc levé dans le vent (attaque haute et ultime), puis la flèche géante, la flèche montante et la flèche qui retombe
					{"nom": "attaque_haut", "fps": 12, "boucle": false, "frames": [0, 2]},
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 3]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [4, 5, 6]},
				]},
				{"ecart": 10, "parties": [ # 🛡️ le mur de vent (seulement la 3e : sur les deux premières, genoux repliés, elle semblait sauter), puis la victoire
					{"nom": "garde", "fps": 5, "boucle": true, "indices": [2]},
					{"nom": "victoire", "fps": 6, "boucle": true, "frames": [3, 7]},
				]},
				{"ecart": 10, "parties": [{"nom": "bord", "fps": 6, "boucle": false, "frames": [0, 2]}]}, # 🧗 refaite par script
			],
		},
	},
	# ❄️ Frimia : la jeune reine des glaces, sceptre au flocon. Planche ChatGPT de 15 rangées ; « planche.png »
	# est Frimia.png nettoyée par script : halo effacé (alpha < 60), et les rangées qui se touchaient écartées
	# (le pic de glace seul descendu de 25 px, le blizzard de l'ultime coupé du pilier à y = 1354).
	"frimia": {
		"dossier": "frimia",
		"nom_scene": "Frimia",
		"ruee": true,
		"bandes": {"planche.png": [[8, 113], [129, 235], [250, 369], [375, 471], [479, 563], [575, 670], [686, 779], [794, 893], [906, 996], [997, 1098], [1118, 1213], [1225, 1291], [1301, 1378], [1409, 1489], [1521, 1615]]},
		"couleur_corps": "8e1b3a", # 🔴 la ceinture rouge cramoisi
		"tolerance": 55,
		"ancre_y": "bas", # 🦶 les pieds sont le bas de chaque dessin
		"largeur_min": {"planche.png": 24}, # ✂️ (les flocons qui flottent seuls ne sont pas des dessins)
		"couleur_menu": "7fd8ff", # ❄️ le bleu glacier de son sceptre
		"echelle": 1.5,
		# ⚖️ Posée et solide, elle contrôle le terrain
		"proprietes": {"fiche": "Reine des glaces, posée · sceptre, éclat et pic de glace · Ultime : blizzard qui gèle tout le monde", "vitesse_course": 380.0, "poids": 1.0, "hauteur_special_haut": 14.0},
		"coups": {
			"attaque": {"degats": 7, "zone": [10, -95, 135, 85], "actif": [2, 4]},
			"attaque_haut": {"degats": 8, "zone": [-50, -175, 130, 150], "actif": [2, 5]},
			"attaque_bas": {"degats": 7, "zone": [0, -65, 150, 65], "actif": [2, 4]},
			"attaque_cote": {"degats": 10, "force": 1.15, "zone": [10, -95, 160, 90], "actif": [3, 5]},
			"special_bas": {"degats": 11, "force": 1.3, "angle": 80, "zone": [30, -150, 160, 150], "actif": [2, 5]},
			"special_cote": {"degats": 9, "force": 1.1, "zone": [10, -80, 170, 80], "actif": [1, 4]},
			"special_haut": {"degats": 8, "force": 1.0, "zone": [-70, -150, 140, 160], "actif": [0, 2]},
		},
		# 🧊 L'éclat de glace, lancé tout droit
		"projectiles": {"neutre": {"frame": 4, "vitesse": [1000, 0], "gravite": 0, "degats": 8, "angle": 30, "force": 0.9, "duree": 1.2, "decalage": [60, -70]}},
		# ❄️ Un blizzard tombe sur chaque adversaire, où qu'il soit : il le gèle 2 s, puis la tempête l'éjecte
		"ultime": {"type": "racines", "frame": 2, "couleur": "7fd8ff", "degats": 12,
			"racines": {"partout": true, "suit": true, "colle": 0.0, "effet": ["gele", 2.0], "degats": 12, "angle": 70, "force": 1.3, "eclosion": 1.8, "vitesse": [0, 0], "decor": false},
			"description": "un blizzard s'abat sur tous les adversaires, les gèle deux secondes puis les éjecte"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 5, "boucle": true, "ecart": 10},
				{"nom": "course", "fps": 12, "boucle": true, "ecart": 6},
				{"ecart": 10, "parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 2]},
					{"nom": "chute", "fps": 8, "boucle": false, "frames": [3, 4]},
					{"nom": "atterrissage", "fps": 12, "boucle": false, "frames": [5, 6]},
				]},
				{"ecart": 10, "parties": [{"nom": "bord", "fps": 6, "boucle": false, "frames": [0, 3]}]}, # 🧗 pendue sous le rebord, bras levés (la 5e, la remontée, inutilisée)
				{"nom": "ejection", "fps": 10, "boucle": false, "ecart": 10},
				{"nom": "attaque", "fps": 14, "boucle": false, "ecart": 10},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "ecart": 10}, # 🗡️ la fente, sceptre bas
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "ecart": 10}, # ❄️ l'arc de givre au-dessus de sa tête
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "ecart": 10},
				{"ecart": 10, "parties": [ # 🧊 6 dessins du lancer, puis l'éclat seul
					{"nom": "special_neutre", "fps": 12, "boucle": false, "frames": [0, 5]},
					{"nom": "projectile_neutre", "fps": 8, "boucle": true, "indices": [6]},
				]},
				{"ecart": 10, "parties": [{"nom": "special_bas", "fps": 12, "boucle": false, "frames": [0, 5]}]}, # ❄️ le pic de glace (le pic seul, à la fin, est ignoré)
				{"nom": "special_cote", "fps": 12, "boucle": false, "ecart": 10, "coupes": [152, 310, 449, 596, 724]}, # 🛷 la glissade sur la glace (✂️ les traînées relient les dessins)
				{"ecart": 10, "parties": [{"nom": "special_haut", "fps": 10, "boucle": false, "frames": [0, 4]}]}, # 🧊 le pilier de glace (le 6e morceau : un éclat du blizzard)
				{"ecart": 10, "parties": [ # 🌨️ le blizzard autour d'elle, puis le blizzard seul (celui qui tombe sur les adversaires)
					{"nom": "ultime", "fps": 6, "boucle": false, "frames": [0, 4]},
					{"nom": "projectile_ultime", "fps": 1, "boucle": false, "indices": [5]},
				]},
				{"ecart": 10, "parties": [ # 🛡️ le mur de glace, puis la victoire
					{"nom": "garde", "fps": 5, "boucle": true, "frames": [0, 2]},
					{"nom": "victoire", "fps": 6, "boucle": true, "frames": [3, 7]},
				]},
			],
		},
	},
	# ⚡ Nitro : le manieur de foudre, épée rouge dans le dos. Planche en grille (20 rangées, colonnes
	# égales, pieds au milieu de chaque colonne) : les pieds sont donnés par "pieds", pas par la couleur.
	"nitro": {
		"dossier": "nitro",
		"nom_scene": "Nitro",
		"ruee": true,
		"bandes": {"planche.png": [[0, 163], [170, 338], [345, 517], [524, 687], [694, 836], [843, 993], [1000, 1171], [1178, 1409], [1416, 1673], [1680, 1865], [1872, 2115], [2122, 2275], [2282, 2457], [2464, 2636], [2643, 2806], [2813, 3083], [3090, 3441], [3448, 3706], [3713, 3907], [3914, 4154]]},
		"pieds": {"planche.png": [157, 332, 511, 680, 818, 987, 1159, 1394, 1667, 1846, 2101, 2268, 2448, 2624, 2799, 3020, 3434, 3696, 3901, 4148]},
		"couleur_corps": "d9c9a3", # le beige du pantalon
		"couleur_menu": "ffd92e", # ⚡ le jaune de sa foudre (plus clair que la veste)
		"echelle": 0.97,
		# ⚖️ Vif et un peu léger ; l'épée porte loin
		"proprietes": {"fiche": "Foudre et vent, rapide · épée rouge, tornade, éclairs · Ultime : la foudre frappe tous les rivaux", "vitesse_course": 440.0, "poids": 0.95, "hauteur_special_haut": 13.0},
		"coups": {
			"attaque": {"degats": 8, "zone": [10, -110, 140, 90], "actif": [2, 4]},
			"attaque_haut": {"degats": 9, "zone": [-60, -200, 140, 180], "actif": [1, 3]},
			"attaque_bas": {"degats": 7, "zone": [0, -60, 150, 60], "actif": [2, 3]},
			"attaque_cote": {"degats": 11, "force": 1.2, "zone": [10, -115, 155, 110], "actif": [2, 4]},
			"special_bas": {"degats": 12, "force": 1.35, "zone": [-115, -140, 230, 145], "actif": [1, 4]},
			"special_cote": {"degats": 12, "force": 1.3, "zone": [0, -105, 130, 95], "actif": [1, 4]},
			"special_haut": {"degats": 10, "force": 1.1, "zone": [-55, -190, 110, 180], "actif": [1, 4]},
		},
		# 🌪️ Tornade de sa taille, lancée droit devant
		"projectiles": {"neutre": {"frame": 2, "vitesse": [620, 0], "gravite": 0, "degats": 9, "angle": 65, "force": 1.0, "duree": 1.3, "decalage": [80, 0], "decor": false}},
		# ⚡ La foudre s'abat sur tous les adversaires à la fois, où qu'ils soient : 20 dégâts chacun
		"ultime": {"type": "racines", "frame": 3, "couleur": "ffe14a", "degats": 20,
			"racines": {"partout": true, "suit": true, "colle": 0.0, "secousse": 14.0, "degats": 20, "angle": 70, "force": 1.5, "eclosion": 0.45, "vitesse": [0, 0], "decor": false},
			"description": "la foudre s'abat sur tous les adversaires en même temps, où qu'ils soient : 20 dégâts chacun"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 5, "boucle": true, "colonnes": 6},
				{"nom": "course", "fps": 12, "boucle": true, "colonnes": 8},
				{"nom": "saut", "fps": 10, "boucle": false, "colonnes": 4},
				{"nom": "chute", "fps": 8, "boucle": false, "colonnes": 3},
				{"nom": "atterrissage", "fps": 12, "boucle": false, "colonnes": 2},
				{"nom": "bord", "fps": 6, "boucle": false, "colonnes": 3},
				{"nom": "ejection", "fps": 10, "boucle": false, "colonnes": 4},
				{"nom": "attaque", "fps": 14, "boucle": false, "colonnes": 6},
				{"nom": "attaque_haut", "fps": 12, "boucle": false, "colonnes": 5},
				{"nom": "attaque_bas", "fps": 12, "boucle": false, "colonnes": 5},
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "colonnes": 6},
				{"nom": "special_neutre", "fps": 12, "boucle": false, "colonnes": 4},
				{"nom": "projectile_neutre", "fps": 12, "boucle": true, "colonnes": 4},
				{"nom": "special_bas", "fps": 12, "boucle": false, "colonnes": 6},
				{"nom": "special_cote", "fps": 12, "boucle": false, "colonnes": 5},
				{"nom": "special_haut", "fps": 10, "boucle": false, "colonnes": 5},
				{"nom": "ultime", "fps": 8, "boucle": false, "colonnes": 6},
				{"nom": "projectile_ultime", "fps": 10, "boucle": false, "colonnes": 4},
				{"nom": "garde", "fps": 5, "boucle": true, "colonnes": 2},
				{"nom": "victoire", "fps": 7, "boucle": true, "colonnes": 6},
			],
		},
	},
	# 🏴‍☠️ Alizée : la pirate des nuages, sabre d'abordage, canon de poing, grappin et ancre. Dessins Recraft
	# (sources/modeles/alizee/, avec les scripts extraire.py et assembler.py), détourés et rangés en grille par script : une animation par rangée,
	# 8 colonnes égales, pieds au milieu de chaque colonne ("pieds", comme Nitro).
	"alizee": {
		"dossier": "alizee",
		"nom_scene": "Alizee",
		"ruee": true,
		"bandes": {"planche.png": [[0, 191], [192, 387], [388, 579], [580, 793], [794, 967], [968, 1165], [1166, 1343], [1344, 1540], [1541, 1749], [1750, 1945], [1946, 2157], [2158, 2349], [2350, 2422], [2423, 2632], [2633, 2831], [2832, 3049], [3050, 3251], [3252, 3324], [3325, 3555], [3556, 3745], [3746, 3968]]},
		"pieds": {"planche.png": [180, 376, 568, 782, 956, 1154, 1332, 1529, 1738, 1934, 2146, 2338, 2411, 2621, 2820, 3038, 3240, 3313, 3544, 3734, 3957]},
		"couleur_corps": "4590b2", # 🔵 la large ceinture bleu ciel
		"couleur_menu": "ff6a4d", # 🌅 le vermillon de sa veste, couleur d'un lever de soleil
		"echelle": 0.9,
		# ⚖️ Vive et un peu légère ; son grappin la remonte très haut et attrape le rebord de loin
		"proprietes": {"nom_propre": "Alizée", "fiche": "Pirate des nuages · canon, ancre, grappin qui attrape le bord de loin · Ultime : navire volant", "vitesse_course": 410.0, "poids": 0.95, "hauteur_special_haut": 17.0, "allonge_bord": 110.0},
		"coups": {
			"attaque": {"degats": 7, "zone": [10, -100, 125, 90], "actif": [2, 4]},
			"attaque_haut": {"degats": 8, "zone": [-65, -185, 140, 165], "actif": [2, 4]},
			"attaque_bas": {"degats": 7, "zone": [0, -65, 150, 65], "actif": [2, 4]},
			"attaque_cote": {"degats": 10, "force": 1.15, "zone": [10, -120, 150, 120], "actif": [2, 4]},
			"special_bas": {"degats": 12, "force": 1.3, "angle": 70, "zone": [-115, -90, 230, 95], "actif": [2, 3], "autour": true}, # ⚓ l'ancre plantée : l'onde repousse des deux côtés
			"special_cote": {"degats": 10, "force": 1.2, "zone": [10, -95, 150, 90], "actif": [1, 3]},
			"special_haut": {"degats": 7, "force": 1.0, "zone": [-60, -195, 120, 175], "actif": [1, 3]},
		},
		# 💣 Le boulet de canon : plus lent qu'une flèche, il retombe un peu, mais il cogne fort
		"projectiles": {"neutre": {"frame": 2, "vitesse": [860, -40], "gravite": 260, "degats": 10, "angle": 35, "force": 1.1, "duree": 1.4, "decalage": [95, -62], "recharge": 0.5}},
		# ⛵ Son navire volant traverse le ciel au-dessus d'elle et lâche douze boulets, l'un après l'autre
		# ("anim" : le navire a sa propre animation, pour que les boulets gardent une petite zone de contact)
		"ultime": {"type": "projectiles", "frame": 4, "couleur": "ff6a4d", "degats": 7,
			"projectiles": [
				{"anim": "projectile_navire", "vitesse": [430, 0], "decalage": [-700, -215], "degats": 6, "angle": 60, "force": 1.0, "duree": 3.6, "traverse": true, "decor": false, "muet": true},
				{"image": 0, "delai": 0.50, "vitesse": [150, 480], "gravite": 900, "decalage": [-485, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6},
				{"image": 0, "delai": 0.70, "vitesse": [150, 480], "gravite": 900, "decalage": [-399, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 0.90, "vitesse": [150, 480], "gravite": 900, "decalage": [-313, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 1.10, "vitesse": [150, 480], "gravite": 900, "decalage": [-227, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6},
				{"image": 0, "delai": 1.30, "vitesse": [150, 480], "gravite": 900, "decalage": [-141, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 1.50, "vitesse": [150, 480], "gravite": 900, "decalage": [-55, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 1.70, "vitesse": [150, 480], "gravite": 900, "decalage": [31, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6},
				{"image": 0, "delai": 1.90, "vitesse": [150, 480], "gravite": 900, "decalage": [117, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 2.10, "vitesse": [150, 480], "gravite": 900, "decalage": [203, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 2.30, "vitesse": [150, 480], "gravite": 900, "decalage": [289, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6},
				{"image": 0, "delai": 2.50, "vitesse": [150, 480], "gravite": 900, "decalage": [375, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
				{"image": 0, "delai": 2.70, "vitesse": [150, 480], "gravite": 900, "decalage": [461, -235], "degats": 7, "angle": 65, "force": 1.1, "duree": 1.6, "muet": true},
			],
			"description": "son navire volant traverse le ciel et lâche une salve de douze boulets de canon sur l'arène"},
		"planches": {
			"planche.png": [
				{"colonnes": 8, "parties": [{"nom": "repos", "fps": 6, "boucle": true, "indices": [0, 1, 2, 4, 5]}]}, # 🧍 sans la 4e image (cape et tresse qui s'envolent d'un coup)
				{"nom": "course", "fps": 12, "boucle": true, "colonnes": 8},
				{"nom": "saut", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "chute", "fps": 8, "boucle": false, "colonnes": 8},
				{"nom": "atterrissage", "fps": 12, "boucle": false, "colonnes": 8},
				{"nom": "bord", "fps": 6, "boucle": false, "colonnes": 8},
				{"nom": "ejection", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "attaque", "fps": 18, "boucle": false, "colonnes": 8},
				{"nom": "attaque_haut", "fps": 15, "boucle": false, "colonnes": 8},
				{"nom": "attaque_bas", "fps": 15, "boucle": false, "colonnes": 8},
				{"nom": "attaque_cote", "fps": 14, "boucle": false, "colonnes": 8},
				{"nom": "special_neutre", "fps": 12, "boucle": false, "colonnes": 8}, # 💥 le canon de poing
				{"nom": "projectile_neutre", "fps": 8, "boucle": true, "colonnes": 8},
				{"nom": "special_bas", "fps": 12, "boucle": false, "colonnes": 8}, # ⚓ l'ancre
				{"nom": "special_cote", "fps": 12, "boucle": false, "colonnes": 8}, # 🥽 la ruée, lunettes baissées
				{"nom": "special_haut", "fps": 10, "boucle": false, "colonnes": 8}, # 🪝 le grappin
				{"nom": "ultime", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "projectile_ultime", "fps": 1, "boucle": false, "colonnes": 8}, # 💣 le boulet lâché par le navire
				{"nom": "projectile_navire", "fps": 1, "boucle": false, "colonnes": 8}, # ⛵ le navire volant
				{"nom": "garde", "fps": 5, "boucle": true, "colonnes": 8},
				{"nom": "victoire", "fps": 6, "boucle": true, "colonnes": 8},
			],
		},
	},
	# 🔨 Tison : le forgeron de lave, énorme marteau de forge aux fissures de lave. Dessins Recraft
	# (sources/modeles/tison/, avec les scripts extraire.py et assembler.py), détourés et rangés en grille par
	# script : une animation par rangée, 8 colonnes égales, pieds au milieu de chaque colonne ("pieds").
	"tison": {
		"dossier": "tison",
		"nom_scene": "Tison",
		"ruee": true,
		"bandes": {"planche.png": [[0, 199], [200, 401], [402, 605], [606, 819], [820, 1003], [1004, 1220], [1221, 1412], [1413, 1630], [1631, 1851], [1852, 2049], [2050, 2259], [2260, 2466], [2467, 2669], [2670, 2873], [2874, 3042], [3043, 3338], [3339, 3544], [3545, 3744], [3745, 3946]]},
		"pieds": {"planche.png": [188, 390, 594, 808, 992, 1209, 1401, 1619, 1840, 2038, 2248, 2455, 2658, 2862, 3031, 3327, 3533, 3733, 3935]},
		"couleur_corps": "203d3f", # le pantalon bleu canard
		"couleur_menu": "ffae33", # 🌋 le jaune orangé de la lave en fusion
		"echelle": 1.0,
		# ⚖️ Très lourd et lent, saute mal ; chaque coup de marteau cogne fort
		"proprietes": {"fiche": "Forgeron de lave, lourd et lent · marteau, geysers de feu · Ultime : rangée de geysers géants", "vitesse_course": 320.0, "poids": 1.3, "gravite": 2400.0, "vitesse_saut": 800.0, "hauteur_special_haut": 10.0},
		"coups": {
			"attaque": {"degats": 10, "force": 1.15, "zone": [10, -110, 150, 95], "actif": [2, 4]},
			"attaque_haut": {"degats": 11, "zone": [-60, -205, 170, 195], "actif": [2, 4]},
			"attaque_bas": {"degats": 9, "zone": [0, -70, 175, 70], "actif": [2, 4]},
			"attaque_cote": {"degats": 13, "force": 1.3, "zone": [10, -150, 160, 150], "actif": [2, 4]},
			"special_bas": {"degats": 15, "force": 1.35, "angle": 80, "zone": [-125, -175, 250, 180], "actif": [3, 4], "autour": true}, # 🌋 deux geysers jaillissent à ses côtés
			"special_cote": {"degats": 13, "force": 1.4, "zone": [10, -100, 150, 95], "actif": [2, 4]}, # 🔥 la charge, marteau rougi en avant
			"special_haut": {"degats": 10, "force": 1.1, "zone": [-70, -215, 150, 205], "actif": [2, 5]}, # 🌋 un geyser le soulève
		},
		# 🌋 Le marteau frappe le sol : un geyser de lave jaillit devant lui et court sur le sol en grandissant
		"projectiles": {"neutre": {"frame": 3, "vitesse": [430, 0], "gravite": 0, "degats": 12, "angle": 80, "force": 1.2, "duree": 0.6, "decalage": [120, 0], "decor": false, "recharge": 0.6}},
		# 🌋 Le sol se fend : dix geysers géants jaillissent de proche en proche, cinq de chaque côté
		# ("anim" : ce sont les mêmes dessins que le geyser du spécial, agrandis)
		"ultime": {"type": "projectiles", "frame": 4, "couleur": "ffae33", "degats": 11,
			"projectiles": [
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.00, "vitesse": [1, 0], "decalage": [130, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.00, "vitesse": [-1, 0], "decalage": [-130, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false, "muet": true},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.14, "vitesse": [1, 0], "decalage": [260, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.14, "vitesse": [-1, 0], "decalage": [-260, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false, "muet": true},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.28, "vitesse": [1, 0], "decalage": [390, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.28, "vitesse": [-1, 0], "decalage": [-390, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false, "muet": true},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.42, "vitesse": [1, 0], "decalage": [520, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.42, "vitesse": [-1, 0], "decalage": [-520, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false, "muet": true},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.56, "vitesse": [1, 0], "decalage": [650, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false},
				{"anim": "projectile_neutre", "echelle": 1.5, "delai": 0.56, "vitesse": [-1, 0], "decalage": [-650, 0], "degats": 11, "angle": 80, "force": 1.5, "duree": 0.6, "traverse": true, "decor": false, "muet": true},
			],
			"description": "son marteau fend le sol : dix geysers de lave géants jaillissent de proche en proche, cinq de chaque côté"},
		"planches": {
			"planche.png": [
				{"nom": "repos", "fps": 6, "boucle": true, "colonnes": 8},
				{"nom": "course", "fps": 9, "boucle": true, "colonnes": 8},
				{"nom": "saut", "fps": 8, "boucle": false, "colonnes": 8},
				{"nom": "chute", "fps": 8, "boucle": false, "colonnes": 8},
				{"nom": "atterrissage", "fps": 12, "boucle": false, "colonnes": 8},
				{"nom": "bord", "fps": 6, "boucle": false, "colonnes": 8},
				{"nom": "ejection", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "attaque", "fps": 15, "boucle": false, "colonnes": 8},
				{"nom": "attaque_haut", "fps": 14, "boucle": false, "colonnes": 8},
				{"nom": "attaque_bas", "fps": 14, "boucle": false, "colonnes": 8},
				{"nom": "attaque_cote", "fps": 12, "boucle": false, "colonnes": 8}, # 🔨 le grand coup par-dessus la tête
				{"nom": "special_neutre", "fps": 12, "boucle": false, "colonnes": 8}, # 🔨 la frappe de forge
				{"nom": "projectile_neutre", "fps": 7, "boucle": false, "colonnes": 8}, # 🌋 le geyser : flaque, jet, colonne, retombée
				{"nom": "special_bas", "fps": 12, "boucle": false, "colonnes": 8}, # 🥾 le coup de botte et ses deux geysers
				{"nom": "special_cote", "fps": 12, "boucle": false, "colonnes": 8},
				{"nom": "special_haut", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "ultime", "fps": 10, "boucle": false, "colonnes": 8},
				{"nom": "garde", "fps": 5, "boucle": true, "colonnes": 8},
				{"nom": "victoire", "fps": 5, "boucle": true, "colonnes": 8},
			],
		},
	},
}

## 💥 Attaque ultime de chaque personnage du modèle commun (voir Personnage.ultime_config) :
## « autour » frappe dans un rayon, « devant » frappe dans une zone devant soi ([x, y, largeur,
## hauteur] depuis les pieds, tourné vers la droite) ; « frame » = image de la planche où le coup
## tombe ; « couleur » = teinte de l'onde dessinée par code.
## 💥 Vitesse de remplissage de la jauge d'ultime : plus l'ultime est puissant ou facile à
## placer, plus la jauge monte lentement (1 = vitesse normale)
const CHARGES_ULTIME := {
	"petit_cube": 1.3, "sylvain": 1.0, "mere_gertrude": 1.2, "nadir": 1.05, "demon_du_feu": 1.0, # 🏆 réglé d'après le tournoi de bots du 10 nov.
	"roi_demon": 0.75, "obstinate": 0.85, "astra": 0.85, "zahir": 0.9, "selene": 1.0, "vaillance": 0.9, "cernal": 1.0, "neree": 0.95, "grondar": 0.85, "ghost": 0.85, "griffe": 0.9, "gaiko": 0.65, "nitro": 0.7, "flora": 0.8, "lyra": 0.8, "frimia": 0.8, "alizee": 0.8, "tison": 0.8,
}

const ULTIMES := {
	"sylvain": {"type": "devant", "zone": [10, -320, 330, 320], "degats": 22, "angle": 75, "force": 1.7, "frame": 4, "couleur": "6fbf4a"}, # 🌿 ronces qui jaillissent
	# 🔮 Orbe magique géant qui traverse tout le monde devant elle
	"mere_gertrude": {"type": "projectiles", "degats": 25, "frame": 5, "couleur": "b57cff", "projectiles": [
		{"vitesse": [520, 0], "gravite": 0, "degats": 25, "angle": 35, "force": 1.8, "duree": 1.6, "decalage": [40, -60], "dessin": "orbe_ultime", "taille": 1.0, "traverse": true, "delai": 0.0},
	]},
	"nadir": {"type": "autour", "rayon": 280, "degats": 22, "angle": 45, "force": 1.6, "frame": 3, "couleur": "e8c35a"}, # 🏜️ tempête de sable
	# ☄️ Pluie de météores : cinq grosses boules de feu qui s'abattent devant lui, l'une après l'autre
	"demon_du_feu": {"type": "projectiles", "degats": 10, "frame": 4, "couleur": "ff7a2a", "projectiles": [
		{"vitesse": [120, 650], "gravite": 400, "degats": 10, "angle": 55, "force": 1.3, "duree": 1.3, "decalage": [70, -480], "dessin": "boule_de_feu", "taille": 1.6, "delai": 0.0},
		{"vitesse": [120, 650], "gravite": 400, "degats": 10, "angle": 55, "force": 1.3, "duree": 1.3, "decalage": [160, -500], "dessin": "boule_de_feu", "taille": 1.6, "delai": 0.12},
		{"vitesse": [120, 650], "gravite": 400, "degats": 10, "angle": 55, "force": 1.3, "duree": 1.3, "decalage": [250, -470], "dessin": "boule_de_feu", "taille": 1.6, "delai": 0.24},
		{"vitesse": [120, 650], "gravite": 400, "degats": 10, "angle": 55, "force": 1.3, "duree": 1.3, "decalage": [340, -510], "dessin": "boule_de_feu", "taille": 1.6, "delai": 0.36},
		{"vitesse": [120, 650], "gravite": 400, "degats": 10, "angle": 55, "force": 1.3, "duree": 1.3, "decalage": [430, -480], "dessin": "boule_de_feu", "taille": 1.6, "delai": 0.48},
	]},
	"roi_demon": {"type": "autour", "rayon": 320, "degats": 24, "angle": 50, "force": 1.8, "frame": 4, "couleur": "b23ae0"}, # 🔱 anneau de pointes géant (ramené au niveau des autres)
}

## ✂️ Personnages dessinés sur le modèle commun. Le modèle = une planche principale de
## 9 rangées (repos, marche, saut, spécial côté, spécial neutre, éjection, bord, spécial
## haut, spécial bas) et une planche « attaques basiques » de 4 rangées (droite, gauche,
## haut, bas). En option, une planche « projectiles » dont les rangées sont listées dans
## "rangees_projectiles" (projectile_cote, projectile_neutre, projectile_haut, projectile_bas),
## avec la trajectoire de chacun dans "projectiles" (voir scripts/combat/personnage.gd).
## "tolerance" sert à reconnaître la couleur du corps : plus basse quand des effets
## (étoiles, lueurs) ont une couleur proche du corps, comme la robe claire de Nadir
## ou la potion verte de Mère Gertrude. "ruee" : le spécial côté fonce en avant.
const MODELE_COMMUN := {
	# 📐 Les cubes penchent à l'éjection ; 📝 chaque fiche sert à l'écran de sélection
	"sylvain": {
		"dossier": "sylvain", "nom_scene": "Sylvain", "tolerance": 60, "ruee": false,
		# ⚖️ Chevalier solide : un peu lourd et moins vif, mais l'épée frappe fort
		"proprietes": {"inclinaison_ejection": 20.0, "poids": 1.1, "vitesse_course": 360.0, "fiche": "Chevalier solide, un peu lourd · coup d'épée, tourbillon d'épée · Ultime : ronces géantes devant lui"},
		"coups": {"attaque": {"degats": 8}, "attaque_haut": {"degats": 9}, "special_neutre": {"degats": 11}, "special_cote": {"degats": 12}},
	},
	"mere_gertrude": {
		"dossier": "mere_gertrude", "nom_scene": "MereGertrude", "tolerance": 40, "ruee": false,
		# ⚖️ Sorcière fragile et lente : coups de base modestes, mais ses orbes font mal
		"proprietes": {"inclinaison_ejection": 20.0, "poids": 0.85, "vitesse_course": 350.0, "fiche": "Sorcière fragile et lente · orbes dans trois directions · Ultime : orbe géant qui traverse tout"},
		"rangees_projectiles": ["projectile_cote", "projectile_neutre", "projectile_bas"],
		"coups": {"attaque": {"degats": 8}, "attaque_haut": {"degats": 9}, "attaque_bas": {"degats": 7}},
		"projectiles": {
			"cote": {"frame": 3, "vitesse": [820, 0], "gravite": 0, "degats": 10, "angle": 30, "force": 1.05, "duree": 1.5, "decalage": [50, -40]},
			"neutre": {"frame": 2, "vitesse": [450, -650], "gravite": 1600, "degats": 11, "angle": 60, "force": 1.2, "duree": 2.0, "decalage": [30, -70]},
			"bas": {"frame": 2, "vitesse": [0, 300], "gravite": 1400, "degats": 9, "angle": 70, "force": 1.0, "duree": 1.5, "decalage": [0, -20]},
		},
	},
	"nadir": {
		"dossier": "nadir", "nom_scene": "Nadir", "tolerance": 14, "ruee": false,
		# ⚖️ Guerrier rapide et léger, épée qui tranche large
		"proprietes": {"inclinaison_ejection": 20.0, "poids": 0.95, "vitesse_course": 420.0, "vitesse_saut": 860.0, "fiche": "Guerrier du désert, rapide · épée tournoyante · Ultime : tempête de sable tout autour de lui"},
		"coups": {"special_neutre": {"degats": 11}, "special_cote": {"degats": 12}},
	},
	"demon_du_feu": {
		"dossier": "demon_du_feu", "nom_scene": "DemonDuFeu", "tolerance": 60, "ruee": false,
		"proprietes": {"inclinaison_ejection": 20.0, "fiche": "Boules de feu devant lui et sous lui, poing enflammé · Ultime : pluie de météores"},
		"rangees_projectiles": ["projectile_neutre", "projectile_bas"],
		"coups": {"special_cote": {"degats": 12}},
		"projectiles": {
			# ✂️ "dessin" : boule de feu dessinée par code tant que la planche des projectiles n'est pas faite
			"neutre": {"frame": 3, "vitesse": [800, 0], "gravite": 0, "degats": 7, "angle": 25, "force": 0.85, "duree": 1.4, "decalage": [50, -40], "dessin": "boule_de_feu"},
			"bas": {"frame": 2, "vitesse": [0, 350], "gravite": 1400, "degats": 8, "angle": 70, "force": 1.0, "duree": 1.5, "decalage": [0, -20], "dessin": "boule_de_feu"},
		},
	},
	"roi_demon": {
		"dossier": "roi_demon", "nom_scene": "RoiDemon", "tolerance": 60, "ruee": true,
		# ⚖️ Lourd et lent : ses coups de base partent une image plus tard mais font plus mal
		"proprietes": {"inclinaison_ejection": 20.0, "poids": 1.3, "vitesse_course": 320.0, "gravite": 2400.0, "vitesse_saut": 800.0, "fiche": "Lourd et lent · ruée en avant, anneau de pointes · Ultime : anneau de pointes géant, long à charger"},
		# ✂️ Son spécial neutre est un anneau de pointes qui s'élargit : coup plus large que le tourbillon de base
		"coups": {
			"attaque": {"degats": 9, "actif": [2, 4]},
			"attaque_haut": {"degats": 10, "actif": [2, 4]},
			"attaque_bas": {"degats": 7},
			"special_neutre": {"degats": 12, "angle": 45, "force": 1.25, "zone": [-150, -110, 300, 120], "actif": [2, 5]},
			"special_cote": {"degats": 12},
			"special_bas": {"degats": 14},
		},
	},
}

var couleur_corps := Color.BLACK ## couleur de référence du personnage en cours
var tolerance_corps := 60 ## écart de couleur accepté autour de couleur_corps
## ✂️ Couleurs de secours du corps ("couleurs_corps_secours") : essayées dans l'ordre quand la
## couleur principale n'apparaît presque pas (pantalon caché par une pose accroupie)
var couleurs_secours: Array[Color] = []


func _modele_commun(m: Dictionary) -> Dictionary:
	var fichier_projectiles := "planche_projectiles.png"
	# 💥 Planche facultative de l'attaque ultime : une seule rangée « ultime »
	var fichier_ultime := "planche_attaque_supreme.png"
	var planches := {}
	# ✂️ Les effets (sable, pointes) se touchent d'une image à l'autre : découpe en 8 colonnes fixes
	planches[fichier_ultime] = [{"nom": "ultime", "fps": 10, "boucle": false, "colonnes": 8}]
	var config := {
		"dossier": m["dossier"],
		"nom_scene": m["nom_scene"],
		"tolerance": m.get("tolerance", 60),
		"ruee": m.get("ruee", true),
		"projectiles": m.get("projectiles", {}),
		"coups": m.get("coups", {}),
		"ultime": m.get("ultime", {}),
		"proprietes": m.get("proprietes", {}),
		"optionnelles": [fichier_projectiles, fichier_ultime],
		"planches": planches,
	}
	if m.has("rangees_projectiles"):
		var rangees := []
		for nom in m["rangees_projectiles"]:
			rangees.append({"nom": nom, "fps": 10, "boucle": true})
		planches[fichier_projectiles] = rangees
	planches.merge({
			"planche.png": [
				{"nom": "repos", "fps": 4, "boucle": true},
				{"nom": "marche", "fps": 10, "boucle": true},
				{"parties": [
					{"nom": "saut", "fps": 10, "boucle": false, "frames": [0, 2]},
					{"nom": "chute", "fps": 8, "boucle": true, "frames": [3, 5]},
					{"nom": "atterrissage", "fps": 8, "boucle": false, "frames": [6, 6]},
				]},
				{"nom": "special_cote", "fps": 12, "boucle": false},
				{"nom": "special_neutre", "fps": 12, "boucle": false},
				{"nom": "ejection", "fps": 12, "boucle": false},
				{"nom": "bord", "fps": 8, "boucle": false},
				{"nom": "special_haut", "fps": 12, "boucle": false},
				{"nom": "special_bas", "fps": 12, "boucle": false},
			],
			"planche_attaques_basiques.png": [
				{"nom": "attaque", "fps": 12, "boucle": false},
				{"nom": "attaque_gauche", "fps": 12, "boucle": false},
				{"nom": "attaque_haut", "fps": 12, "boucle": false},
				{"nom": "attaque_bas", "fps": 12, "boucle": false},
			],
	})
	# ✂️ La planche principale d'abord : sa première image (le repos) donne la boîte de collision
	# et la couleur du corps ; sinon c'était l'image de l'ultime, effets compris (Sylvain, Nadir)
	var ordonnees := {}
	for nom in ["planche.png", "planche_attaques_basiques.png", fichier_projectiles, fichier_ultime]:
		if planches.has(nom):
			ordonnees[nom] = planches[nom]
	config["planches"] = ordonnees
	return config


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dossier_apercu := args[0] if args.size() > 0 else ""
	var seulement := args.slice(1) # ✂️ des identifiants après le dossier : on ne découpe que ceux-là
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/personnages/"))
	var tous := PERSONNAGES.duplicate(true)
	for id in MODELE_COMMUN:
		tous[id] = _modele_commun(MODELE_COMMUN[id])
		tous[id]["ultime"] = ULTIMES.get(id, {}) # 💥 l'attaque ultime propre à chacun
	for id in tous:
		if seulement.is_empty() or seulement.has(id):
			_traiter_personnage(id, tous[id], dossier_apercu)
	quit()


## ✂️ Nom de l'animation à laquelle appartient la i-ème image d'une rangée (rangée simple, ou
## découpée en « parties » par plages « frames » ou liste « indices »)
func _nom_partie(spec: Dictionary, i: int) -> String:
	if spec.has("nom"):
		return String(spec["nom"])
	for partie in spec.get("parties", []):
		if partie.has("indices"):
			if i in partie["indices"]:
				return String(partie["nom"])
		elif i >= int(partie["frames"][0]) and i <= int(partie["frames"][1]):
			return String(partie["nom"])
	return ""


func _traiter_personnage(id: String, config: Dictionary, dossier_apercu: String) -> void:
	var base: String = "res://personnages/%s/" % config["dossier"]
	var dossier_frames := base + String(config.get("sous_dossier", "frames")) + "/" # ✂️ "sous_dossier" : une version d'essai à côté
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier_frames))
	tolerance_corps = config.get("tolerance", 60)
	couleurs_secours.clear() # ✂️ (celles du personnage précédent ne doivent pas servir ici)
	print("=== %s ===" % id)

	var animations := []
	var premiere_frame: Dictionary = {}
	for fichier in config["planches"]:
		if not FileAccess.file_exists(base + fichier) and fichier in config.get("optionnelles", []):
			print("%s : planche facultative pas encore dessinee, ignoree" % fichier)
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(base + fichier))
		if img == null:
			push_error("Impossible de lire " + base + fichier)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var alpha_min: int = int(config.get("alpha_min", 0))
		if alpha_min > 0:
			# 🌌 Brume résiduelle du fond (pixels presque transparents) effacée avant la découpe
			var donnees := img.get_data()
			for i in range(3, donnees.size(), 4):
				if donnees[i] < alpha_min:
					donnees[i] = 0
			img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, donnees)
		var attendu: Array = config["planches"][fichier]
		# ✂️ Rangées : détectées, ou imposées par la configuration ("bandes") quand les dessins
		# d'une rangée débordent sur la suivante
		var rangees: Array = []
		if config.get("bandes", {}).has(fichier):
			for b in config["bandes"][fichier]:
				rangees.append(Vector2i(int(b[0]), int(b[1])))
		else:
			rangees = _decouper_rangees(img, attendu.size())
		print("%s : %d rangees trouvees, %d attendues" % [fichier, rangees.size(), attendu.size()])
		var seuil_colonne: int = config.get("seuil_colonne", {}).get(fichier, 1)
		var largeur_min: int = config.get("largeur_min", {}).get(fichier, 1)
		for r in range(rangees.size()):
			var spec: Dictionary = attendu[r] if r < attendu.size() else {"nom": "%s_rangee_%d" % [fichier.get_basename().validate_filename(), r + 1], "fps": 10, "boucle": false}
			var ecart: int = spec.get("ecart", ECART_FRAMES)
			# 🦶 "pieds": {planche: [y par rangée]} : planche en grille dont les pieds sont au milieu de chaque
			# colonne, à cette hauteur (aucune couleur à reconnaître ; les projectiles suivent la même règle)
			var pieds: Array = config.get("pieds", {}).get(fichier, [])
			var zones := _decouper_colonnes(img, rangees[r], int(spec["colonnes"])) if spec.has("colonnes") else _decouper_frames(img, rangees[r], ecart, seuil_colonne, largeur_min, int(config.get("marge_douce", 0)))
			var rallonges: Array = config.get("rallonges", {}).get(fichier, {}).get(r + 1, [])
			if not rallonges.is_empty():
				# ✂️ "rallonges": {planche: {rangée: [[x0, x1, y_bas]]}} : les dessins qui chevauchent x0..x1
				# sont repris jusqu'à y_bas (un pied qui dépasse sous la bande, là où la rangée suivante
				# ne commence pas encore)
				var rallongees := []
				for z in zones:
					var boite: Rect2i = z["bbox"]
					var bas := boite.end.y
					for ra in rallonges:
						if boite.end.x > int(ra[0]) and boite.position.x < int(ra[1]):
							bas = maxi(bas, int(ra[2]) + 1)
					if bas != boite.end.y:
						_ajouter_frame(rallongees, img, Rect2i(boite.position.x, boite.position.y, boite.size.x, bas - boite.position.y))
					else:
						rallongees.append(z)
				zones = rallongees
			if spec.has("coupes"):
				# ✂️ "coupes": [x, x…] (colonnes de la planche) : tout dessin qui chevauche une de ces colonnes
				# est coupé là, quel que soit son rang (plus sûr que « scinder » quand les lueurs
				# relient les dessins de façon imprévisible)
				var coupees := []
				for z in zones:
					var boite: Rect2i = z["bbox"]
					var bornes := [boite.position.x]
					for x in spec["coupes"]:
						if int(x) > boite.position.x + 8 and int(x) < boite.end.x - 8:
							bornes.append(int(x))
					bornes.append(boite.end.x)
					if bornes.size() == 2:
						coupees.append(z)
						continue
					for k in bornes.size() - 1:
						_ajouter_frame(coupees, img, Rect2i(bornes[k], boite.position.y, bornes[k + 1] - bornes[k], boite.size.y))
				zones = coupees
			if spec.has("scinder"):
				# ✂️ "scinder": {indice: n} coupe une image qui contient n dessins collés en n moitiés égales
				var scindees := []
				for i in zones.size():
					var consigne: Variant = spec["scinder"].get(i, 1)
					var boite: Rect2i = zones[i]["bbox"]
					if consigne is Array:
						# ✂️ Colonnes de coupe imposées (x dans la planche) : quand la colonne la plus
						# fine n'est pas la bonne frontière (épée qui touche une traînée)
						var bornes := [boite.position.x]
						for x in consigne:
							bornes.append(int(x))
						bornes.append(boite.end.x)
						for k in bornes.size() - 1:
							_ajouter_frame(scindees, img, Rect2i(bornes[k], boite.position.y, bornes[k + 1] - bornes[k], boite.size.y))
						continue
					var n: int = int(consigne)
					if n <= 1:
						scindees.append(zones[i])
						continue
					# ✂️ Coupe aux colonnes les plus fines (là où seule la traînée relie les dessins),
					# cherchées autour des positions régulières, et pas au milieu exact
					var coupes := [boite.position.x]
					for k in range(1, n):
						var ideal := boite.position.x + boite.size.x * k / n
						var meilleur := ideal
						var minimum := 999999
						for x in range(maxi(boite.position.x + 10, ideal - boite.size.x / (2 * n)), mini(boite.end.x - 10, ideal + boite.size.x / (2 * n))):
							var nb := 0
							for y in range(boite.position.y, boite.end.y):
								if img.get_pixel(x, y).a > 0.5:
									nb += 1
							if nb < minimum:
								minimum = nb
								meilleur = x
						coupes.append(meilleur)
					coupes.append(boite.end.x)
					for k in n:
						_ajouter_frame(scindees, img, Rect2i(coupes[k], boite.position.y, coupes[k + 1] - coupes[k], boite.size.y))
				zones = scindees
			if spec.has("fusionner"):
				# ✂️ "fusionner": {i: j} réunit les dessins i à j en un seul (un rayon dessiné à part,
				# juste à droite du personnage qui le lance)
				var fusionnees := []
				var i := 0
				while i < zones.size():
					if spec["fusionner"].has(i):
						var j: int = mini(int(spec["fusionner"][i]), zones.size() - 1)
						var boite: Rect2i = zones[i]["bbox"]
						for k in range(i + 1, j + 1):
							boite = boite.merge(zones[k]["bbox"])
						_ajouter_frame(fusionnees, img, boite)
						i = j + 1
					else:
						fusionnees.append(zones[i])
						i += 1
				zones = fusionnees
			if premiere_frame.is_empty() and not zones.is_empty():
				# ✂️ La couleur du corps se mesure dans le bas de la toute première frame (repos),
				# là où sont les pieds, sauf si la configuration l'impose ("couleur_corps").
				if config.has("couleur_corps"):
					couleur_corps = Color(config["couleur_corps"])
					couleurs_secours.clear()
					for c in config.get("couleurs_corps_secours", []):
						couleurs_secours.append(Color(String(c)))
				else:
					couleur_corps = _couleur_dominante(zones[0]["image"], 0.6)
				print("Couleur du corps : ", couleur_corps.to_html(false))
			var frames := []
			for i in zones.size():
				var z: Dictionary = zones[i]
				# ✂️ Un projectile n'a pas de corps : son ancre est simplement le bas du milieu du dessin
				# (aussi quand il partage sa rangée avec le personnage, via « parties »)
				var nom_i := _nom_partie(spec, i)
				var est_projectile := nom_i.begins_with("projectile")
				var ancre := Vector2i(z["bw"] / 2, z["bh"]) if est_projectile else _ancre(z["image"])
				if not est_projectile:
					# ✂️ "ancre_decalage" : descend l'ancre quand la couleur du corps s'arrête au-dessus des pieds
					ancre.y = mini(ancre.y + int(config.get("ancre_decalage", 0)), int(z["bh"]))
					# ✂️ "ancre_y": "bas" : les pieds sont le bas du dessin, quelle que soit la couleur (personnage
					# qui flotte ou vole, dont les dessins d'une rangée sont posés sur la même ligne)
					if String(config.get("ancre_y", "")) == "bas":
						ancre.y = int(z["bh"])
					# ✂️ "ancres_x": {animation: {indice: x}} impose l'ancre d'un dessin trompeur (rayon aux reflets rosés)
					if nom_i != "" and config.get("ancres_x", {}).get(nom_i, {}).has(i):
						ancre.x = int(config["ancres_x"][nom_i][i])
				if r < pieds.size() and spec.has("colonnes"):
					var boite_i: Rect2i = z["bbox"]
					var largeur_colonne := float(img.get_width()) / float(spec["colonnes"])
					var colonne := floorf((boite_i.position.x + boite_i.size.x * 0.5) / largeur_colonne)
					ancre = Vector2i(roundi((colonne + 0.5) * largeur_colonne) - boite_i.position.x, int(pieds[r]) - boite_i.position.y)
				z["ax"] = ancre.x
				z["ay"] = ancre.y
				frames.append(z)
			if premiere_frame.is_empty() and not frames.is_empty():
				premiere_frame = frames[0]
			if spec.has("parties"):
				for partie in spec["parties"]:
					var sous := []
					if partie.has("indices"):
						# ✂️ Liste explicite d'images (pour sauter celles qui sont ratées ou collées)
						for i in partie["indices"]:
							if int(i) < frames.size():
								sous.append(frames[int(i)])
						print("  rangee %d -> %-16s images %s (%d)" % [r + 1, partie["nom"], partie["indices"], sous.size()])
					else:
						var debut: int = partie["frames"][0]
						var fin: int = mini(partie["frames"][1], frames.size() - 1)
						sous = frames.slice(debut, fin + 1) if debut < frames.size() else []
						print("  rangee %d -> %-16s frames %d-%d (%d)" % [r + 1, partie["nom"], debut, fin, sous.size()])
					sous = _zoomer(sous, float(partie.get("zoom", 1.0)))
					animations.append({"nom": partie["nom"], "fps": _fps_de(String(partie["nom"]), int(partie["fps"]), sous.size()), "boucle": partie["boucle"], "frames": sous, "planche": fichier})
			else:
				animations.append({"nom": spec["nom"], "fps": _fps_de(String(spec["nom"]), int(spec["fps"]), frames.size()), "boucle": spec["boucle"], "frames": frames, "planche": fichier})
				var ancres := ""
				for f in frames:
					ancres += " (%d,%d)" % [f["ax"], f["ay"]]
				print("  rangee %d -> %-16s %d frames, ancres :%s" % [r + 1, spec["nom"], frames.size(), ancres])

	# ✂️ Canevas commun au personnage : même position d'ancre pour toutes ses animations
	var ancre_x := 0
	var ancre_y := 0
	var droite := 0
	var bas := 0
	for a in animations:
		for f in a["frames"]:
			ancre_x = maxi(ancre_x, f["ax"])
			ancre_y = maxi(ancre_y, f["ay"])
			droite = maxi(droite, f["bw"] - f["ax"])
			bas = maxi(bas, f["bh"] - f["ay"])
	var canevas := Vector2i(ancre_x + droite, ancre_y + bas)
	var ancre := Vector2i(ancre_x, ancre_y)
	print("Canevas : %s, ancre en (%d, %d)" % [canevas, ancre_x, ancre_y])

	_ecrire_bandes(animations, dossier_frames)
	_ecrire_tres(animations, canevas, ancre, base + id + ".tres")
	_ecrire_json(animations, canevas, ancre, base + id + "_frames.json")
	# 💥 Vitesse de charge de l'ultime propre au personnage (voir CHARGES_ULTIME)
	var proprietes: Dictionary = config.get("proprietes", {}).duplicate()
	if CHARGES_ULTIME.has(id):
		proprietes["charge_ultime"] = CHARGES_ULTIME[id]
	_ecrire_scene(id, config["nom_scene"], base + id + ".tres", ancre, premiere_frame, config.get("ruee", true), config.get("projectiles", {}), config.get("coups", {}), config.get("ultime", {}), Color(String(config["couleur_menu"])) if config.has("couleur_menu") else couleur_corps, float(config.get("echelle", ECHELLE)), proprietes)
	if dossier_apercu != "":
		_ecrire_apercu(animations, dossier_apercu.path_join("apercu_%s.png" % id))


## ✂️ Rangées de la planche : paires (ligne de début, ligne de fin).
## S'il en manque par rapport au nombre attendu (un dessin haut frôle la rangée du
## dessus), la rangée la plus haute est coupée à son plus grand espace vide interne.
func _decouper_rangees(img: Image, attendu: int) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var pleines := PackedByteArray()
	pleines.resize(h)
	for y in h:
		pleines[y] = 1 if img.get_region(Rect2i(0, y, w, 1)).get_used_rect().has_area() else 0

	var rangees := []
	var debut := -1
	var fin := -1
	var vide := 0
	for y in h:
		if pleines[y] == 1:
			if debut < 0:
				debut = y
			fin = y
			vide = 0
		elif debut >= 0:
			vide += 1
			if vide >= ECART_RANGEES:
				rangees.append(Vector2i(debut, fin))
				debut = -1
	if debut >= 0:
		rangees.append(Vector2i(debut, fin))

	while rangees.size() < attendu:
		# ✂️ Cherche, dans toutes les rangées, le plus grand espace vide interne
		var meilleur_r := -1
		var meilleur_debut := 0
		var meilleur_long := 0
		for r in rangees.size():
			var y0: int = rangees[r].x
			var y1: int = rangees[r].y
			var y := y0
			while y <= y1:
				if pleines[y] == 0:
					var d := y
					while y <= y1 and pleines[y] == 0:
						y += 1
					if y - d > meilleur_long:
						meilleur_long = y - d
						meilleur_debut = d
						meilleur_r = r
				else:
					y += 1
		if meilleur_r < 0 or meilleur_long < 8:
			break
		var ancienne: Vector2i = rangees[meilleur_r]
		rangees[meilleur_r] = Vector2i(ancienne.x, meilleur_debut - 1)
		rangees.insert(meilleur_r + 1, Vector2i(meilleur_debut + meilleur_long, ancienne.y))
		print("  rangee %d coupee en deux (espace vide de %d lignes)" % [meilleur_r + 1, meilleur_long])
	return rangees


## ✂️ Frames d'une rangée : dictionnaires {image, bbox, bw, bh}.
## ✂️ Rangée découpée en colonnes de largeur égale (quand les dessins se touchent) ;
## chaque case est ensuite réduite à ce qu'elle contient vraiment.
func _decouper_colonnes(img: Image, rangee: Vector2i, colonnes: int) -> Array:
	var y0: int = rangee.x
	var hauteur: int = rangee.y - rangee.x + 1
	var frames := []
	var largeur := img.get_width() / colonnes
	for i in colonnes:
		var case_rect := Rect2i(i * largeur, y0, largeur, hauteur)
		var utile := img.get_region(case_rect).get_used_rect()
		if utile.has_area():
			_ajouter_frame(frames, img, Rect2i(case_rect.position + utile.position, utile.size))
	return frames


## ✂️ Découpe une rangée en frames aux colonnes vides. « seuil » = nombre minimal de pixels
## opaques pour qu'une colonne compte (pour séparer des dessins reliés par un trait fin) ;
## « largeur_min » écarte les miettes. « marge » (pixels) élargit ensuite chaque dessin vers ses
## bords estompés (sable, lueur qui s'efface), sans dépasser le milieu du vide qui le sépare du
## voisin : sinon le dessin est rogné là où il devient à moitié transparent, et le bord est net.
func _decouper_frames(img: Image, rangee: Vector2i, ecart: int, seuil := 1, largeur_min := 1, marge := 0) -> Array:
	var y0: int = rangee.x
	var hauteur: int = rangee.y - rangee.x + 1
	var frames := []
	var blocs: Array = [] # [première colonne pleine, dernière colonne pleine]
	var debut := -1
	var fin := -1
	var vide := 0
	for x in img.get_width():
		var pleine: bool
		if seuil <= 1:
			pleine = img.get_region(Rect2i(x, y0, 1, hauteur)).get_used_rect().has_area()
		else:
			var n := 0
			for y in range(y0, y0 + hauteur):
				if img.get_pixel(x, y).a > 0.5:
					n += 1
					if n >= seuil:
						break
			pleine = n >= seuil
		if pleine:
			if debut < 0:
				debut = x
			fin = x
			vide = 0
		elif debut >= 0:
			vide += 1
			if vide >= ecart:
				if fin - debut + 1 >= largeur_min:
					blocs.append([debut, fin])
				debut = -1
	if debut >= 0 and fin - debut + 1 >= largeur_min:
		blocs.append([debut, fin])
	for i in blocs.size():
		var gauche: int = blocs[i][0]
		var droite: int = blocs[i][1]
		if marge > 0:
			var limite_gauche: int = maxi(0, gauche - marge)
			if i > 0:
				limite_gauche = maxi(limite_gauche, (int(blocs[i - 1][1]) + gauche) / 2 + 1)
			var limite_droite: int = mini(img.get_width() - 1, droite + marge)
			if i < blocs.size() - 1:
				limite_droite = mini(limite_droite, (droite + int(blocs[i + 1][0])) / 2)
			while gauche > limite_gauche and img.get_region(Rect2i(gauche - 1, y0, 1, hauteur)).get_used_rect().has_area():
				gauche -= 1
			while droite < limite_droite and img.get_region(Rect2i(droite + 1, y0, 1, hauteur)).get_used_rect().has_area():
				droite += 1
		_ajouter_frame(frames, img, Rect2i(gauche, y0, droite - gauche + 1, hauteur))
	return frames


## ✂️ "zoom": agrandit les images d'une animation dessinée plus petite que les autres sur la planche
## (le spécial neutre de Gaiko) ; l'ancre suit.
func _zoomer(frames: Array, zoom: float) -> Array:
	if is_equal_approx(zoom, 1.0):
		return frames
	var sortie := []
	for f in frames:
		var im: Image = f["image"].duplicate()
		im.resize(int(round(f["bw"] * zoom)), int(round(f["bh"] * zoom)), Image.INTERPOLATE_LANCZOS)
		sortie.append({"image": im, "bbox": f["bbox"], "bw": im.get_width(), "bh": im.get_height(), "ax": int(round(f["ax"] * zoom)), "ay": int(round(f["ay"] * zoom))})
	return sortie


func _ajouter_frame(frames: Array, img: Image, zone: Rect2i) -> void:
	var sous := img.get_region(zone)
	var utile := sous.get_used_rect()
	if utile.get_area() < AIRE_MINI:
		return
	frames.append({
		"image": sous.get_region(utile),
		"bbox": Rect2i(zone.position + utile.position, utile.size),
		"bw": utile.size.x,
		"bh": utile.size.y,
	})


## ✂️ Couleur la plus présente parmi les pixels opaques (moyenne du groupe dominant).
## depuis = fraction de la hauteur à partir de laquelle on regarde (0.6 = les 40 % du bas).
func _couleur_dominante(im: Image, depuis := 0.0) -> Color:
	var data := im.get_data()
	var w := im.get_width()
	var n := w * im.get_height()
	var premier := int(im.get_height() * depuis) * w
	var comptes := {}
	var sommes := {}
	for i in range(premier, n):
		var a := data[i * 4 + 3]
		if a < 200:
			continue
		var r := data[i * 4]
		var g := data[i * 4 + 1]
		var b := data[i * 4 + 2]
		var cle := (r / 24) * 10000 + (g / 24) * 100 + (b / 24)
		comptes[cle] = comptes.get(cle, 0) + 1
		var s: Vector3 = sommes.get(cle, Vector3.ZERO)
		sommes[cle] = s + Vector3(r, g, b)
	var meilleure := -1
	var maximum := 0
	for cle in comptes:
		if comptes[cle] > maximum:
			maximum = comptes[cle]
			meilleure = cle
	if meilleure < 0:
		return Color.BLACK
	var moyenne: Vector3 = sommes[meilleure] / float(maximum)
	return Color8(int(moyenne.x), int(moyenne.y), int(moyenne.z))


## ✂️ Ancre d'une frame : milieu des pieds du corps (centre horizontal des pixels de la
## couleur du corps, ligne juste sous leur dernière rangée pleine).
## Si la couleur de référence n'apparaît pas (frame de flash), on prend la couleur
## dominante du bas de la frame elle-même. Sans rien de fiable, bas du milieu de la frame.
func _ancre(im: Image) -> Vector2i:
	var resultat := _ancre_pour_couleur(im, couleur_corps, tolerance_corps)
	for secours in couleurs_secours:
		if resultat.x >= 0:
			break
		resultat = _ancre_pour_couleur(im, secours, tolerance_corps)
	if resultat.x < 0:
		resultat = _ancre_pour_couleur(im, _couleur_dominante(im, 0.6), 40)
	if resultat.x < 0:
		return Vector2i(im.get_width() / 2, im.get_height())
	return resultat


func _ancre_pour_couleur(im: Image, ref: Color, tolerance: int) -> Vector2i:
	var w := im.get_width()
	var h := im.get_height()
	var data := im.get_data()
	var r0 := int(ref.r8)
	var g0 := int(ref.g8)
	var b0 := int(ref.b8)
	var comptes := PackedInt32Array()
	comptes.resize(h)
	var colonnes := PackedInt32Array()
	colonnes.resize(w)
	var total := 0
	var plus_large := 0
	for y in h:
		var c := 0
		for x in w:
			var i := (y * w + x) * 4
			if data[i + 3] > 100 and absi(data[i] - r0) <= tolerance and absi(data[i + 1] - g0) <= tolerance and absi(data[i + 2] - b0) <= tolerance:
				c += 1
				colonnes[x] += 1
		comptes[y] = c
		total += c
		plus_large = maxi(plus_large, c)
	if total < 50:
		return Vector2i(-1, -1)
	var seuil := int(plus_large * 0.4)
	var bas := h - 1
	for y in range(h - 1, -1, -1):
		if comptes[y] >= seuil:
			bas = y
			break
	# ✂️ Centre horizontal : la colonne médiane des pixels de cette couleur (la moitié des
	# pixels à gauche, l'autre à droite). Proche de la moyenne pour un corps normal, mais
	# des miettes de la même couleur loin du corps (bout d'une traînée, poignée d'épée)
	# ne le décalent pas, contrairement à la moyenne ou à la ligne la plus large
	var cumul := 0
	var mediane := w / 2
	for x in w:
		cumul += colonnes[x]
		if cumul * 2 >= total:
			mediane = x
			break
	return Vector2i(mediane, bas + 1)


func _ecrire_bandes(animations: Array, dossier_frames: String) -> void:
	for a in animations:
		var frames: Array = a["frames"]
		if frames.is_empty():
			continue
		var cellule := Vector2i(2 * MARGE_CELLULE, 2 * MARGE_CELLULE)
		for f in frames:
			cellule.x = maxi(cellule.x, f["bw"] + 2 * MARGE_CELLULE)
			cellule.y = maxi(cellule.y, f["bh"] + 2 * MARGE_CELLULE)
		a["cellule"] = cellule
		var bande := Image.create_empty(cellule.x * frames.size(), cellule.y, false, Image.FORMAT_RGBA8)
		for i in frames.size():
			var f: Dictionary = frames[i]
			bande.blit_rect(f["image"], Rect2i(0, 0, f["bw"], f["bh"]), Vector2i(i * cellule.x + MARGE_CELLULE, MARGE_CELLULE))
		var chemin: String = dossier_frames + a["nom"] + ".png"
		var err := bande.save_png(ProjectSettings.globalize_path(chemin))
		if err != OK:
			push_error("Echec de l'enregistrement de " + chemin)
		a["fichier"] = chemin


## ✂️ Écrit la ressource SpriteFrames en texte. Chaque frame est un AtlasTexture dont la
## marge replace la zone serrée dans le canevas commun, ancre comprise.
func _ecrire_tres(animations: Array, canevas: Vector2i, ancre: Vector2i, chemin_tres: String) -> void:
	var ext := ""
	var subs := ""
	var anims := ""
	var nb := 0
	var id_ext := 0
	for a in animations:
		if a["frames"].is_empty():
			continue
		id_ext += 1
		var id_tex := "%d_%s" % [id_ext, a["nom"]]
		ext += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"%s\"]\n" % [a["fichier"], id_tex]
		nb += 1
		var liste := ""
		var frames: Array = a["frames"]
		var cellule: Vector2i = a["cellule"]
		for i in frames.size():
			var f: Dictionary = frames[i]
			var id_sub := "Atlas_%s_%d" % [a["nom"], i]
			var marge := Rect2i(ancre.x - f["ax"], ancre.y - f["ay"], canevas.x - f["bw"], canevas.y - f["bh"])
			subs += "[sub_resource type=\"AtlasTexture\" id=\"%s\"]\n" % id_sub
			subs += "atlas = ExtResource(\"%s\")\n" % id_tex
			subs += "region = Rect2(%d, %d, %d, %d)\n" % [i * cellule.x + MARGE_CELLULE, MARGE_CELLULE, f["bw"], f["bh"]]
			subs += "margin = Rect2(%d, %d, %d, %d)\n" % [marge.position.x, marge.position.y, marge.size.x, marge.size.y]
			subs += "filter_clip = true\n\n"
			nb += 1
			if liste != "":
				liste += ", "
			liste += "{\n\"duration\": 1.0,\n\"texture\": SubResource(\"%s\")\n}" % id_sub
		if anims != "":
			anims += ", "
		anims += "{\n\"frames\": [%s],\n\"loop\": %s,\n\"name\": &\"%s\",\n\"speed\": %s\n}" % [liste, "true" if a["boucle"] else "false", a["nom"], float(a["fps"])]
	var texte := "[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]\n\n" % (nb + 1)
	texte += ext + "\n" + subs + "[resource]\nanimations = [" + anims + "]\n"
	var fichier := FileAccess.open(chemin_tres, FileAccess.WRITE)
	fichier.store_string(texte)
	fichier.close()
	print("Ecrit : ", chemin_tres)


func _ecrire_json(animations: Array, canevas: Vector2i, ancre: Vector2i, chemin_json: String) -> void:
	var sortie := {
		"canevas": {"largeur": canevas.x, "hauteur": canevas.y, "ancre_x": ancre.x, "ancre_y": ancre.y},
		"marge_cellule": MARGE_CELLULE,
		"animations": {},
	}
	for a in animations:
		if a["frames"].is_empty():
			continue
		var liste := []
		for f in a["frames"]:
			var b: Rect2i = f["bbox"]
			liste.append({
				"largeur": f["bw"], "hauteur": f["bh"], "ancre_x": f["ax"], "ancre_y": f["ay"],
				"planche_x": b.position.x, "planche_y": b.position.y,
			})
		sortie["animations"][a["nom"]] = {
			"fichier": a["fichier"], "fps": a["fps"], "boucle": a["boucle"],
			"planche": a["planche"], "cellule_largeur": a["cellule"].x, "cellule_hauteur": a["cellule"].y,
			"frames": liste,
		}
	var fichier := FileAccess.open(chemin_json, FileAccess.WRITE)
	fichier.store_string(JSON.stringify(sortie, "\t"))
	fichier.close()
	print("Ecrit : ", chemin_json)


## ✂️ Scène du combattant : CharacterBody2D + sprite animé aligné sur l'ancre + collision
## taillée sur la frame de repos.
func _ecrire_scene(id: String, nom_scene: String, chemin_tres: String, ancre: Vector2i, repos: Dictionary, ruee: bool, projectiles: Dictionary, coups: Dictionary, ultime: Dictionary, couleur: Color, echelle := ECHELLE, proprietes := {}) -> void:
	var largeur := int(repos.get("bw", 136) * echelle * 0.85)
	var hauteur := int(repos.get("bh", 136) * echelle * 0.95)
	var texte := "[gd_scene load_steps=4 format=3]\n\n"
	texte += "[ext_resource type=\"Script\" path=\"res://scripts/combat/personnage.gd\" id=\"1_perso\"]\n"
	texte += "[ext_resource type=\"SpriteFrames\" path=\"%s\" id=\"2_frames\"]\n\n" % chemin_tres
	texte += "[sub_resource type=\"RectangleShape2D\" id=\"Corps\"]\nsize = Vector2(%d, %d)\n\n" % [largeur, hauteur]
	texte += "[node name=\"%s\" type=\"CharacterBody2D\" groups=[\"joueurs\"]]\ncollision_mask = 3\nscript = ExtResource(\"1_perso\")\n" % nom_scene
	texte += "couleur = Color(%.3f, %.3f, %.3f, 1)\n" % [couleur.r, couleur.g, couleur.b]
	if not ruee:
		texte += "ruee_special_cote = false\n"
	if not projectiles.is_empty():
		texte += "projectiles = %s\n" % var_to_str(projectiles)
	if not coups.is_empty():
		texte += "coups = %s\n" % var_to_str(coups)
	if not ultime.is_empty():
		texte += "ultime_config = %s\n" % var_to_str(ultime)
	# ✂️ Autres réglages propres au personnage (exports de personnage.gd), ex. hauteur_special_haut
	for cle in proprietes:
		texte += "%s = %s\n" % [cle, var_to_str(proprietes[cle])]
	texte += "\n"
	texte += "[node name=\"Sprite\" type=\"AnimatedSprite2D\" parent=\".\"]\nscale = Vector2(%s, %s)\nsprite_frames = ExtResource(\"2_frames\")\nanimation = &\"repos\"\ncentered = false\noffset = Vector2(%d, %d)\n\n" % [echelle, echelle, -ancre.x, -ancre.y]
	texte += "[node name=\"Forme\" type=\"CollisionShape2D\" parent=\".\"]\nposition = Vector2(0, %d)\nshape = SubResource(\"Corps\")\n" % (-hauteur / 2)
	var chemin := "res://scenes/personnages/%s.tscn" % id
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	fichier.store_string(texte)
	fichier.close()
	print("Ecrit : ", chemin)


## ✂️ Image d'aperçu : toutes les bandes à moitié taille, ancres en rouge.
func _ecrire_apercu(animations: Array, chemin: String) -> void:
	var largeur := 0
	var hauteur := 0
	for a in animations:
		if a["frames"].is_empty():
			continue
		var c: Vector2i = a["cellule"]
		largeur = maxi(largeur, c.x * a["frames"].size() / 2)
		hauteur += c.y / 2 + 12
	var apercu := Image.create_empty(largeur, hauteur, false, Image.FORMAT_RGBA8)
	apercu.fill(Color(0.92, 0.92, 0.92))
	var y := 0
	for a in animations:
		if a["frames"].is_empty():
			continue
		var c: Vector2i = a["cellule"]
		var bande := Image.load_from_file(ProjectSettings.globalize_path(a["fichier"]))
		bande.convert(Image.FORMAT_RGBA8)
		bande.resize(bande.get_width() / 2, bande.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		apercu.blend_rect(bande, Rect2i(0, 0, bande.get_width(), bande.get_height()), Vector2i(0, y))
		for i in a["frames"].size():
			var f: Dictionary = a["frames"][i]
			var px: int = (i * c.x + MARGE_CELLULE + f["ax"]) / 2
			var py: int = y + (MARGE_CELLULE + f["ay"]) / 2
			apercu.fill_rect(Rect2i(px - 4, py - 1, 9, 3), Color.RED)
			apercu.fill_rect(Rect2i(px - 1, py - 4, 3, 9), Color.RED)
		y += c.y / 2
		apercu.fill_rect(Rect2i(0, y + 4, largeur, 2), Color(0.5, 0.5, 0.5))
		y += 12
	apercu.save_png(chemin)
	print("Apercu : ", chemin)


## 🏃 La course dure toujours à peu près une seconde par cycle : une rangée de 6 dessins à 12 images
## par seconde défilait deux fois trop vite (Astra, Zahir marchaient bizarrement)
func _fps_de(nom: String, fps: int, nombre: int) -> int:
	if nom == "course" and nombre > 0 and fps <= 12:
		return clampi(nombre, 6, 12) # (au-delà de 12 : voulu, comme la course nerveuse de Petit Cube)
	return fps
