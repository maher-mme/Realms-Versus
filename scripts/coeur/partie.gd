extends Node
## 💾 État global de la partie (autoload « Partie ») : personnages et terrain choisis,
## niveau du bot, et listes de ce qui est disponible, c'est-à-dire les scènes présentes
## dans scenes/personnages/ et scenes/arenes/.

const DOSSIER_PERSONNAGES := "res://scenes/personnages/"
const DOSSIER_TERRAINS := "res://scenes/arenes/"
const DOSSIER_MUSIQUE := "res://musique/"
## 💾 Niveaux des bots, les mêmes à 2, 3 ou 4 joueurs (voir NIVEAUX_IA dans scripts/combat/ia_simple.gd)
const NIVEAUX := ["Très facile", "Facile", "Normal", "Difficile", "Expert"]
## 💾 Nombre de combattants possibles : toi + 1, 2 ou 3 bots
const NOMBRES_JOUEURS := [2, 3, 4]
## 🏠 Combattant montré sur le menu principal quand on n'a encore jamais joué
const NOUVEAU_PERSONNAGE := "astra"
## 💾 Nom affiché des terrains (sinon le nom de fichier mis en forme)
const NOMS_TERRAINS := {
	"terrain_de_base": "Terrain de base",
	"ile_rougeante": "L'île rougeante",
	"ile_inondee": "L'île inondée",
	"arbre_monde": "Arbre Monde",
	"desert": "Désert",
	"neige": "Neige",
	"chateau_noir": "Château noir",
	"grotte": "Grotte",
	"ile_cristal": "Île de cristal",
	"ruines_celestes": "Ruines célestes",
	"jungle": "Jungle tropicale",
	"foret_lanternes": "Forêt des lanternes",
	"toits_cite": "Toits de la cité",
	"plage_coraux": "Plage des coraux",
	"volcan": "Cœur du volcan",
	"sanctuaire_nuages": "Sanctuaire des nuages",
	"ruelle_neon": "Ruelle néon",
	"abysses": "Abysses",
	"canyon": "Canyon ardent",
	"aurore": "Toundra des aurores",
	"marais": "Marais hanté",
	"coeur_silicium": "Le Cœur de silicium",
	"jardin_cerisiers": "Jardin des cerisiers",
}
## 🖼️ Terrains dessinés en 2D (scripts/arenes_2d), montrés dans l'onglet « Terrains 2D » ;
## les autres sont des arènes 3D
const TERRAINS_2D := ["foret_lanternes", "toits_cite", "plage_coraux", "volcan", "sanctuaire_nuages", "ruelle_neon", "abysses", "canyon", "aurore", "marais", "coeur_silicium", "jardin_cerisiers"]

## 💾 Réglages et statistiques conservés d'une partie à l'autre, dans le dossier
## utilisateur de Godot (user://), donc jamais remis à zéro par une mise à jour du jeu
const FICHIER_REGLAGES := "user://reglages.cfg"
const FICHIER_SECOURS := "user://reglages_secours.cfg" ## 🛟 double de la sauvegarde, repris si l'autre est illisible, vide ou tronqué
const FICHIER_ABIME := "user://reglages_abime.cfg" ## 🛟 une sauvegarde illisible pour de bon est mise de côté ici, jamais jetée
const ESSAIS_LECTURE := 15 ## 🛟 un antivirus ou une autre copie du jeu peut bloquer le fichier un instant
const PAUSE_LECTURE := 100 ## 🛟 ms entre deux essais
const CLE_STOCKAGE_WEB := "realms_versus_reglages" ## 🌐 copie des réglages dans le stockage du navigateur
## 🌐 Le réseau (jeu en ligne), créé au lancement comme enfant de Partie : voir en_ligne/reseau.gd
const SCRIPT_RESEAU := preload("res://en_ligne/reseau.gd")
## ⚙️ Bus audio de la musique, créé au lancement : son volume se règle à part
const BUS_MUSIQUE := "Musique"
## 🔊 Bus audio des effets sonores (voir scripts/coeur/sons.gd), réglé à part lui aussi
const BUS_EFFETS := "Effets"
## 🎵 Nom de la musique des menus dans le dossier musique (menu.mp3, .ogg ou .wav)
const MUSIQUE_MENU := "menu"
## 🎵 Mots (français ou anglais) qui, dans le nom d'un fichier de musique, désignent un
## terrain : « marlowemusic-snowfall-608469.mp3 » va à la neige sans être renommé
const MOTS_MUSIQUE := {
	"neige": ["neige", "snow", "ice", "glace", "winter", "hiver"],
	"grotte": ["grotte", "cave", "cavern"],
	"chateau_noir": ["chateau", "castle"],
	"desert": ["desert", "sand", "dune"],
	"arbre_monde": ["arbre", "tree", "forest", "foret"],
	"ile_inondee": ["inond", "flood", "lake", "lac"],
	"ile_rougeante": ["rouge", "red", "sunset"],
	"terrain_de_base": ["base"],
	"menu": ["menu", "title", "titre"],
	"jardin_cerisiers": ["kyoto", "cerisier", "sakura"],
	"ile_cristal": ["cristal", "crystal"],
	"ruines_celestes": ["ruine", "ruin", "temple", "celeste"],
	"jungle": ["jungle", "tropic"],
}
## 🎵 Terrains sans musique à eux : ils empruntent celle d'un terrain à l'ambiance proche
const MUSIQUE_EMPRUNTEE := {
	"ile_cristal": "neige", # 💎 cristaux et glace, même ambiance froide
	"foret_lanternes": "arbre_monde", # 🌲 forêt
	"toits_cite": "terrain_de_base",
	"plage_coraux": "ile_inondee", # 🌊 eau
	"volcan": "ile_rougeante", # 🔥 rouge
	"sanctuaire_nuages": "neige", # ☁️ calme
	"ruelle_neon": "terrain_de_base",
	"abysses": "grotte", # 🕳️ profondeurs
	"canyon": "desert", # 🏜️ roche et sable
	"aurore": "neige", # ❄️ nuit polaire
	"marais": "chateau_noir", # 👻 hanté
	"ruines_celestes": "arbre_monde", # 🏛️ vieilles pierres et lierre
	"jungle": "terrain_de_base", # 🌴 plein soleil, entraînant
}

var joueur1 := "petit_cube"
var joueur2 := "sylvain" ## deuxième joueur au clavier (pas encore proposé par le menu)
var nombre_joueurs := 2
## 🤝 À 4 joueurs : 2 contre 2 (toi + un bot allié contre deux bots) au lieu de chacun pour soi
var equipes := false
## 🧪 false = rien n'est écrit dans user://reglages.cfg (utilisé par les scripts de vérification)
var sauvegarde_active := true
## 🛟 true = la sauvegarde existe mais reste bloquée : rien n'est écrit tant qu'elle n'a pas été relue
## (sinon la progression d'un joueur tout neuf l'écraserait, avec un nouveau code en ligne)
var lecture_ratee := false
var numero_sauvegarde := 0 ## 🛟 compte les enregistrements : entre le fichier et son double, le plus grand est le plus récent
var fichier_reglages := FICHIER_REGLAGES ## 🧪 (les tests utilisent d'autres fichiers)
var fichier_secours := FICHIER_SECOURS
var fichier_abime := FICHIER_ABIME
## 🧪 Jeu lancé depuis Godot (bouton Lecture) : il a sa propre progression, à part de l'application,
## et tous les combattants y sont ouverts. Faux dans les tests (--script), l'exe, l'apk et le site.
var essai_godot := false
## 💾 Niveau de chaque bot (jusqu'à trois) : indice dans NIVEAUX (2 = Normal)
var niveaux_bots: Array[int] = [2, 2, 2]
## 💾 Combattants des bots, tirés au hasard par choisir_pnjs()
var pnjs: Array[String] = ["sylvain"]
## 🎯 Combattant imposé à chaque bot par les jetons du menu (« ? » = tiré au hasard à chaque match)
var choix_bots: Array[String] = ["?", "?", "?"]
## 🎨 Couleur choisie sur chaque pancarte du menu (indice dans Personnage.DECALAGES_VARIANTES)
var couleur_joueur1 := 0
var couleur_joueur2 := 0
var couleurs_bots: Array[int] = [0, 0, 0]
## 🎲 Sac du hasard : les combattants mélangés, tirés un par un ; rempli à nouveau quand il
## est vide, pour que chacun apparaisse avant qu'un même revienne
var sac_hasard: Array[String] = []
var terrain := "terrain_de_base"
## 💾 true une fois le tutoriel joué ou passé : il ne se relance plus tout seul
var tutoriel_fait := false
var version_vue := "" ## 📰 dernière version dont le joueur a ouvert « Quoi de neuf » (ruban NOUVEAU sinon)
var victoires := 0
var defaites := 0
## 📊 Bilan par combattant joué : id → {parties, victoires, ko_donnes, ko_recus, degats}
var stats_persos := {}
var niveaux_joues := {} ## 🤖 niveau de bot -> nombre de matchs joués contre (pour le bot d'attente en ligne)
## ⚙️ Réglages du menu Paramètres (voir scripts/menus/parametres.gd)
var volume_general := 100 ## en pourcents
var volume_musique := 80
var volume_effets := 80 ## 🔊 effets sonores
var plein_ecran := false
var tactile := 0 ## 📱 commandes tactiles : 0 auto (si écran tactile), 1 oui, 2 non
var code_sauvegarde := "" ## ☁️ code de la sauvegarde partagée (voir scripts/coeur/sauvegarde_en_ligne.gd)
var sauvegarde_en_ligne: Node = null
var classement: Node = null ## 🏆 classement de la semaine (en_ligne/classement.gd)
const SCRIPT_SAUVEGARDE := preload("res://scripts/coeur/sauvegarde_en_ligne.gd")
const SCRIPT_CLASSEMENT := preload("res://en_ligne/classement.gd")
const Ligues := preload("res://scripts/coeur/ligues.gd")
const DefisPerso := preload("res://scripts/coeur/defis_perso.gd") ## 🎖️ défis par combattant (données et règles)
var commandes_tactiles: CanvasLayer = null ## 📱 voir scripts/coeur/commandes_tactiles.gd
const SCRIPT_TACTILE := preload("res://scripts/coeur/commandes_tactiles.gd")
const SCRIPT_MISE_A_JOUR := preload("res://scripts/coeur/mise_a_jour.gd")
var maj_prete := "" ## 🔄 dossier de la nouvelle version déjà téléchargée : installée à la fermeture du jeu (voir mise_a_jour.gd)
var maj_version := "" ## 🔄 son numéro
var mise_a_jour: PanelContainer = null ## 🔄 le panneau (sous un calque, pour rester au-dessus des menus)
const AIDE_RETOUR_TACTILE := "Bouton ← en bas à gauche : retour" ## 📱 rappel du bouton Retour des menus tactiles
## 🔤 Police de secours : Open Sans (police par défaut) n'a ni les flèches ni ◀ ▶ ⇧ ⌫ ; sur le web il
## n'y a pas de police système pour les remplacer (petits carrés), DejaVu Sans prend le relais partout
const POLICE_SECOURS := preload("res://polices/DejaVuSans.ttf")
## ⚙️ Fréquence des objets qui tombent du ciel : 0 aucun, 1 rares, 2 normaux, 3 fréquents
var frequence_objets := 2
var vies := 3 ## vies de chaque combattant au début d'un match
## 🎮 Mode de jeu choisi avant chaque match : 0 = normal (vies, le dernier debout), 1 = temps
## (le plus de KO avant la fin), 2 = entraînement (mannequin immobile, vies sans fin)
var mode_jeu := 0
## 💥 Secousses de caméra, arrêts sur image et chiffres de dégâts à chaque coup
var effets_coups := true
## ⚡ Mode temps : à égalité, une mort subite (une vie chacun, le premier KO gagne) plutôt qu'un match nul
var mort_subite := true
## 🎮 Un deuxième humain à la manette (deuxième pancarte du menu) à la place du bot 1
var joueur2_actif := false
## 🎯 Comportement du mannequin d'entraînement (menu pause) : 0 immobile, 1 en garde, 2 riposte
const MANNEQUINS := ["Immobile", "En garde", "Riposte"]
var mode_mannequin := 0
var duree_match := 1 ## ⏱️ indice dans DUREES
const DUREES := [120, 180, 300]
## 🛒 Boutique : les combattants offerts au départ (un de chaque style), le prix des autres en
## pièces par paliers (60, 100, 150, 220, 300 : 3 020 pièces en tout, soit ~300 victoires, pour
## ne pas tout avoir trop vite), et ce que rapporte un match (10 pièces une partie gagnée en
## local, 5 une partie perdue ; en ligne 20 et 10)
const GRATUITS := ["petit_cube", "sylvain", "neree", "grondar"]
const PRIX := {"astra": 60, "mere_gertrude": 60, "obstinate": 100, "nadir": 100, "demon_du_feu": 100, "zahir": 150, "selene": 150, "cernal": 150, "vaillance": 220, "ghost": 220, "griffe": 150, "gaiko": 220, "nitro": 220, "flora": 150, "lyra": 150, "frimia": 150, "alizee": 150, "tison": 220, "roi_demon": 300}
const PRIX_DEFAUT := 150 ## 🛒 un combattant ajouté plus tard sans prix dans PRIX
const PIECES_VICTOIRE := 10
const PIECES_DEFAITE := 5
const PIECES_VICTOIRE_LIGNE := 20
const PIECES_DEFAITE_LIGNE := 10
var pieces := 0 ## 🪙 pièces en poche (enregistrées)
var debloques: Array[String] = [] ## 🛒 combattants achetés (les GRATUITS n'y sont pas)
var en_ligne := false ## 🌐 match en ligne en cours : les gains doublent, deux humains
var reseau: Node = null ## 🌐 Partie.reseau : hôte / invité, salon, synchronisation du match
var adresse_en_ligne := "" ## 🌐 dernière adresse rejointe (enregistrée)
var pseudo := "" ## 🏷️ demandé une fois à la première ouverture du jeu en ligne, affiché au-dessus de toi
var pseudo_reserve := false ## 🏷️ le pseudo est enregistré dans la base (unique entre tous les joueurs)
var aide_en_ligne_vue := false ## 🌐 le diaporama « comment ça marche » a été montré une fois
var parrain := "" ## 🤝 pseudo de l'ami qui m'a invité ("" : personne)
var parrain_recompense := false ## 🤝 le premier match en ligne avec mon parrain a déjà rapporté ses pièces
var filleuls: Array = [] ## 🤝 clés des pseudos des amis invités qui m'ont déjà rapporté des pièces
## 🎮 Actions du joueur 1 modifiables dans Paramètres > Commandes, et leur nom
const ACTIONS_JOUEUR := [["p1_gauche", "Gauche"], ["p1_droite", "Droite"], ["p1_haut", "Haut"], ["p1_bas", "Bas"], ["p1_saut", "Saut"], ["p1_attaque", "Attaque"], ["p1_special", "Spécial"], ["p1_ultime", "Ultime"], ["p1_garde", "Garde"]]
## 🎮 Manette par défaut : stick gauche et croix pour les directions, A saut, X attaque,
## B spécial, Y ultime, gâchettes hautes (RB ou LB) garde, Start = pause / retour (comme Échap)
const MANETTE_DEFAUT := {
	"p1_gauche": [["axe", JOY_AXIS_LEFT_X, -1.0], ["bouton", JOY_BUTTON_DPAD_LEFT]],
	"p1_droite": [["axe", JOY_AXIS_LEFT_X, 1.0], ["bouton", JOY_BUTTON_DPAD_RIGHT]],
	"p1_haut": [["axe", JOY_AXIS_LEFT_Y, -1.0], ["bouton", JOY_BUTTON_DPAD_UP]],
	"p1_bas": [["axe", JOY_AXIS_LEFT_Y, 1.0], ["bouton", JOY_BUTTON_DPAD_DOWN]],
	"p1_saut": [["bouton", JOY_BUTTON_A]],
	"p1_attaque": [["bouton", JOY_BUTTON_X]],
	"p1_special": [["bouton", JOY_BUTTON_B]],
	"p1_ultime": [["bouton", JOY_BUTTON_Y]],
	"p1_garde": [["bouton", JOY_BUTTON_RIGHT_SHOULDER], ["bouton", JOY_BUTTON_LEFT_SHOULDER]],
}
const NOMS_BOUTONS := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 9: "LB", 10: "RB", 11: "Croix haut", 12: "Croix bas", 13: "Croix gauche", 14: "Croix droite", 7: "Stick G", 8: "Stick D"}
## 🎮 Touches changées par l'auteur : action -> {"clavier": code physique, "manette": [type, indice, valeur]}
var commandes := {}
## 🎵 Lecteur de la musique des menus : il vit sous l'autoload, donc il continue sans
## repartir du début quand on passe du menu principal à la sélection et retour
var lecteur_menu: AudioStreamPlayer = null
## ⏳ Scène que l'écran de chargement doit lancer, et ressources qu'il a chargées
## (gardées ici pour qu'elles restent en mémoire jusqu'au combat suivant)
var scene_a_charger := ""
var prechargees := {}


## 🔤 Les symboles absents de la police par défaut viennent de DejaVu Sans (sinon : carré « glyphe manquant »)
func _police_de_secours() -> void:
	var police := ThemeDB.fallback_font
	if police is FontFile:
		var secours: Array[Font] = [POLICE_SECOURS]
		(police as FontFile).fallbacks = secours


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # 🖥️ F11 marche aussi pendant la pause et les résultats
	set_process(false) # ⏳ (_process ne sert qu'au préchargement des combattants)
	_police_de_secours()
	reseau = SCRIPT_RESEAU.new()
	reseau.name = "Reseau"
	add_child(reseau)
	_creer_bus(BUS_MUSIQUE)
	_creer_bus(BUS_EFFETS)
	commandes_tactiles = SCRIPT_TACTILE.new()
	commandes_tactiles.name = "CommandesTactiles"
	add_child(commandes_tactiles)
	sauvegarde_en_ligne = SCRIPT_SAUVEGARDE.new()
	sauvegarde_en_ligne.name = "SauvegardeEnLigne"
	add_child(sauvegarde_en_ligne)
	classement = SCRIPT_CLASSEMENT.new()
	classement.name = "Classement"
	add_child(classement)
	# 🔄 Mise à jour (Windows) : ici et pas dans le menu, pour qu'un téléchargement survive aux
	# changements de scène (il était tué dès qu'on lançait un combat)
	var calque_maj := CanvasLayer.new()
	calque_maj.name = "CalqueMiseAJour"
	calque_maj.layer = 60
	add_child(calque_maj)
	mise_a_jour = SCRIPT_MISE_A_JOUR.new()
	mise_a_jour.name = "MiseAJour"
	calque_maj.add_child(mise_a_jour)
	_autopilote()
	essai_godot = OS.has_feature("editor") and get_tree().get_script() == null
	if essai_godot:
		_separer_progression()
	var reglages := ConfigFile.new()
	if _lire_reglages(reglages):
		_prendre_reglages(reglages)
		if not FileAccess.file_exists(fichier_secours):
			reglages.save(fichier_secours) # 🛟 (première fois avec cette version : le double existe tout de suite)
	elif lecture_ratee:
		tutoriel_fait = true # 🛟 (ce joueur a déjà une sauvegarde : pas de tutoriel en attendant qu'elle se débloque)
		_reessayer_lecture()
	_parrain_du_lien()
	# 🛒 Un humain ne joue qu'un combattant débloqué (les bots, eux, peuvent tout jouer)
	if not est_debloque(joueur1):
		joueur1 = GRATUITS[0]
	if not est_debloque(joueur2):
		joueur2 = GRATUITS[1]
	terrain = terrain_jouable(terrain) # 🌐 (un terrain 3D enregistré ne se joue pas dans le navigateur)
	appliquer_reglages()
	_poser_touches_par_lettre()
	_appliquer_commandes()
	# ☁️ Sauvegarde partagée : un code existe toujours ; la copie en ligne est lue une seconde plus
	# tard (les scripts de test ont alors coupé l'enregistrement, et ne touchent pas à la base)
	get_tree().create_timer(1.0).timeout.connect(_demarrer_sauvegarde_en_ligne)


## 🧪 Les essais dans Godot écrivent dans leurs propres fichiers. La première fois, ils partent d'une
## copie de la progression de l'application ; ensuite les deux vivent chacune de leur côté.
func _separer_progression() -> void:
	fichier_reglages = "user://godot_reglages.cfg"
	fichier_secours = "user://godot_reglages_secours.cfg"
	fichier_abime = "user://godot_reglages_abime.cfg"
	if not FileAccess.file_exists(fichier_reglages) and FileAccess.file_exists(FICHIER_REGLAGES):
		DirAccess.copy_absolute(FICHIER_REGLAGES, fichier_reglages)


## 🛟 Lit la sauvegarde dans « reglages ». Renvoie false s'il n'y en a pas (nouveau joueur) ou si elle
## est bloquée par un autre programme (lecture_ratee passe alors à true : surtout ne rien écrire).
func _lire_reglages(reglages: ConfigFile, essais := ESSAIS_LECTURE) -> bool:
	lecture_ratee = false
	var principal := ConfigFile.new()
	var double := ConfigFile.new()
	var bloque := false
	for essai in essais:
		var etat_principal := _lire_fichier(fichier_reglages, principal)
		var etat_double := _lire_fichier(fichier_secours, double)
		if etat_principal == OK:
			# 🛟 Les deux se lisent : le plus récent (l'écriture de l'autre a pu être coupée en route)
			var mieux := etat_double == OK and _numero(double) > _numero(principal)
			reglages.parse((double if mieux else principal).encode_to_text())
			return true
		bloque = etat_principal == ERR_FILE_CANT_OPEN or etat_double == ERR_FILE_CANT_OPEN
		if etat_principal == ERR_FILE_NOT_FOUND and not bloque:
			break # (rien à attendre : le double, s'il existe, est déjà lu)
		if essai < essais - 1:
			OS.delay_msec(PAUSE_LECTURE)
	if _lire_fichier(fichier_secours, double) == OK:
		reglages.parse(double.encode_to_text())
		return true
	if OS.has_feature("web"):
		# 🌐 Le fichier a disparu (le navigateur n'a pas gardé son disque virtuel) : la copie de secours
		var texte := String(JavaScriptBridge.eval("window.localStorage.getItem('%s') || ''" % CLE_STOCKAGE_WEB, true))
		if texte != "" and reglages.parse(texte) == OK:
			return true
	if bloque:
		lecture_ratee = true
		push_warning("🛟 Sauvegarde bloquée par un autre programme : rien ne sera écrit tant qu'elle n'est pas relue")
		return false
	if FileAccess.file_exists(fichier_reglages):
		return _sauver_les_restes(reglages)
	return false


## 🛟 OK, ERR_FILE_NOT_FOUND (pas de fichier), ERR_FILE_CANT_OPEN (bloqué) ou ERR_FILE_CORRUPT (vide, illisible)
func _lire_fichier(chemin: String, dans: ConfigFile) -> int:
	if not FileAccess.file_exists(chemin):
		return ERR_FILE_NOT_FOUND
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		return ERR_FILE_CANT_OPEN
	var texte := fichier.get_as_text()
	fichier.close()
	dans.clear()
	if dans.parse(texte) != OK or dans.get_sections().is_empty():
		return ERR_FILE_CORRUPT
	return OK


func _numero(reglages: ConfigFile) -> int:
	return int(reglages.get_value("fichier", "numero", 0))


## 🛟 Fichier abîmé et pas de double : on le met de côté et on en tire au moins le code de
## sauvegarde, pour que la copie en ligne rende la progression
func _sauver_les_restes(reglages: ConfigFile) -> bool:
	var texte := FileAccess.get_file_as_string(fichier_reglages)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fichier_reglages), ProjectSettings.globalize_path(fichier_abime))
	var motif := RegEx.create_from_string("code_sauvegarde=\"([A-Z2-9]{16})\"")
	var trouve := motif.search(texte)
	if trouve == null:
		return false
	reglages.set_value("progression", "code_sauvegarde", trouve.get_string(1))
	reglages.set_value("tutoriel", "fait", true)
	return true


## 🛟 La sauvegarde était bloquée au lancement : un essai par seconde jusqu'à ce qu'elle se lise
func _reessayer_lecture() -> void:
	while lecture_ratee:
		await get_tree().create_timer(1.0, true, false, true).timeout
		var reglages := ConfigFile.new()
		if not _lire_reglages(reglages, 1):
			continue
		_prendre_reglages(reglages)
		appliquer_reglages()
		_appliquer_commandes()
		_demarrer_sauvegarde_en_ligne()
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == "res://scenes/menu_principal.tscn":
			get_tree().reload_current_scene() # 🏠 le menu affiche la vraie progression


## 💾 Reprend tout ce que la sauvegarde contient
func _prendre_reglages(reglages: ConfigFile) -> void:
	numero_sauvegarde = _numero(reglages)
	tutoriel_fait = reglages.get_value("tutoriel", "fait", false)
	version_vue = str(reglages.get_value("nouveautes", "version_vue", ""))
	victoires = reglages.get_value("stats", "victoires", 0)
	defaites = reglages.get_value("stats", "defaites", 0)
	var json_stats: Variant = JSON.parse_string(String(reglages.get_value("stats", "personnages", "{}")))
	stats_persos = json_stats if json_stats is Dictionary else {}
	var json_niveaux: Variant = JSON.parse_string(String(reglages.get_value("stats", "niveaux_joues", "{}")))
	niveaux_joues = json_niveaux if json_niveaux is Dictionary else {}
	volume_general = reglages.get_value("audio", "volume_general", 100)
	volume_musique = reglages.get_value("audio", "volume_musique", 80)
	volume_effets = reglages.get_value("audio", "volume_effets", 80)
	plein_ecran = reglages.get_value("affichage", "plein_ecran", false)
	tactile = clampi(int(reglages.get_value("affichage", "tactile", 0)), 0, 2)
	code_sauvegarde = String(reglages.get_value("progression", "code_sauvegarde", ""))
	sauvegarde_en_ligne.horodatage = float(reglages.get_value("progression", "horodatage", 0.0))
	frequence_objets = reglages.get_value("jeu", "frequence_objets", 2)
	vies = reglages.get_value("jeu", "vies", 3)
	mode_jeu = reglages.get_value("jeu", "mode_jeu", 0)
	duree_match = reglages.get_value("jeu", "duree_match", 1)
	effets_coups = reglages.get_value("jeu", "effets_coups", true)
	mort_subite = reglages.get_value("jeu", "mort_subite", true)
	joueur2_actif = reglages.get_value("partie", "joueur2_actif", false)
	var json: Variant = JSON.parse_string(String(reglages.get_value("commandes", "json", "{}")))
	commandes = json if json is Dictionary else {}
	nombre_joueurs = reglages.get_value("partie", "nombre_joueurs", 2)
	joueur1 = String(reglages.get_value("partie", "joueur1", joueur1)) # 🏠 ton dernier combattant
	joueur2 = String(reglages.get_value("partie", "joueur2", joueur2))
	couleur_joueur1 = int(reglages.get_value("partie", "couleur_joueur1", 0))
	couleur_joueur2 = int(reglages.get_value("partie", "couleur_joueur2", 0))
	pieces = int(reglages.get_value("progression", "pieces", 0))
	xp = maxi(int(reglages.get_value("progression", "xp", 0)), 0)
	etoiles = maxi(int(reglages.get_value("progression", "etoiles", 0)), 0)
	arcade_finies = maxi(int(reglages.get_value("arcade", "finies", 0)), 0)
	var json_records: Variant = JSON.parse_string(String(reglages.get_value("arcade", "records", "[]")))
	arcade_records = json_records if json_records is Array else []
	survie_record = maxf(float(reglages.get_value("survie", "record", 0.0)), 0.0)
	var json_survie: Variant = JSON.parse_string(String(reglages.get_value("survie", "records", "[]")))
	survie_records = json_survie if json_survie is Array else []
	var json_semaine: Variant = JSON.parse_string(String(reglages.get_value("defis", "semaine", "{}")))
	defi_semaine = json_semaine if json_semaine is Dictionary else {}
	var json_ligue: Variant = JSON.parse_string(String(reglages.get_value("progression", "ligue_semaine", "{}")))
	ligue_semaine = json_ligue if json_ligue is Dictionary else {}
	defis_date = String(reglages.get_value("defis", "date", ""))
	matchs_du_jour = int(reglages.get_value("defis", "matchs", 0))
	var json_defis: Variant = JSON.parse_string(String(reglages.get_value("defis", "json", "[]")))
	defis = json_defis if json_defis is Array else []
	var json_defis_perso: Variant = JSON.parse_string(String(reglages.get_value("defis", "perso", "{}")))
	defis_perso = json_defis_perso if json_defis_perso is Dictionary else {}
	adresse_en_ligne = String(reglages.get_value("reseau", "adresse", ""))
	pseudo = String(reglages.get_value("reseau", "pseudo", "")).substr(0, 12)
	pseudo_reserve = bool(reglages.get_value("reseau", "pseudo_reserve", false))
	aide_en_ligne_vue = bool(reglages.get_value("reseau", "aide_vue", false))
	parrain = String(reglages.get_value("parrainage", "parrain", "")).substr(0, 12)
	parrain_recompense = bool(reglages.get_value("parrainage", "recompense", false))
	var json_filleuls: Variant = JSON.parse_string(String(reglages.get_value("parrainage", "filleuls", "[]")))
	filleuls = json_filleuls if json_filleuls is Array else []
	var json_debloques: Variant = JSON.parse_string(String(reglages.get_value("progression", "debloques", "[]")))
	if json_debloques is Array:
		debloques.assign(json_debloques)
	equipes = reglages.get_value("partie", "equipes", false)
	for b in niveaux_bots.size():
		niveaux_bots[b] = clampi(int(reglages.get_value("partie", "niveau_bot_%d" % (b + 1), 2)), 0, NIVEAUX.size() - 1)
		choix_bots[b] = String(reglages.get_value("partie", "choix_bot_%d" % (b + 1), "?"))
		couleurs_bots[b] = int(reglages.get_value("partie", "couleur_bot_%d" % (b + 1), 0))
	# 💾 Bornes, au cas où le fichier aurait été modifié à la main
	vies = clampi(int(vies), 1, 5)
	mode_jeu = clampi(int(mode_jeu), 0, 2)
	volume_general = clampi(int(volume_general), 0, 100)
	volume_musique = clampi(int(volume_musique), 0, 100)
	volume_effets = clampi(int(volume_effets), 0, 100)
	nombre_joueurs = clampi(int(nombre_joueurs), 2, 4)
	frequence_objets = clampi(int(frequence_objets), 0, 3)
	duree_match = clampi(int(duree_match), 0, DUREES.size() - 1)
	pieces = maxi(pieces, 0)


## 🖥️ F11 (ou Alt + Entrée) bascule le plein écran depuis n'importe quel écran, et le réglage est gardé
## (pas dans le navigateur : Échap en sortirait sans arrêt)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not OS.has_feature("web"):
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			regler("plein_ecran", not plein_ecran)
			get_viewport().set_input_as_handled()


## 💾 Combattants humains : toi, plus le joueur 2 à la manette s'il a pris la deuxième pancarte
func nombre_humains() -> int:
	return 2 if (joueur2_actif or en_ligne) else 1


## 🌐 Indice (dans les combattants du match) de celui que ce joueur dirige : 0, sauf l'invité en ligne (1)
func indice_local() -> int:
	return reseau.indice_local() if en_ligne and reseau != null else 0


func nombre_bots() -> int:
	return nombre_joueurs - nombre_humains()


## 🤝 Le mode équipes ne vaut qu'à 4 joueurs
func en_equipes() -> bool:
	return equipes and nombre_joueurs == 4


## 💾 Le menu enregistre le nombre de joueurs et les niveaux des bots pour la prochaine fois
func enregistrer_choix() -> void:
	_sauver_reglages()


func _demarrer_sauvegarde_en_ligne() -> void:
	if not sauvegarde_active or lecture_ratee or OS.has_feature("editor") and OS.has_environment("ROLE"):
		return
	if essai_godot:
		return # 🧪 (les essais dans Godot n'écrasent pas la copie en ligne de l'application)
	if code_sauvegarde == "":
		code_sauvegarde = SCRIPT_SAUVEGARDE.tirer_code()
		_sauver_reglages()
	sauvegarde_en_ligne.code = code_sauvegarde
	sauvegarde_en_ligne.demarrer()


func marquer_tutoriel_fait() -> void:
	tutoriel_fait = true
	_sauver_reglages()


## 📰 Le joueur a ouvert « Quoi de neuf » : plus de ruban NOUVEAU jusqu'à la prochaine version
func marquer_nouveautes_vues() -> void:
	if version_vue == reseau.VERSION_JEU:
		return
	version_vue = reseau.VERSION_JEU
	_sauver_reglages()


## 💾 À la fin d'un vrai match : une victoire ou une défaite de plus pour le joueur
func enregistrer_resultat(gagne: bool) -> void:
	if gagne:
		victoires += 1
	else:
		defaites += 1
	_sauver_reglages()


## 📊 Bilan d'un match pour le combattant du joueur 1 : une partie de plus, la victoire ou non,
## ses KO donnés et reçus, ses dégâts infligés (arrondis)
func enregistrer_stats_perso(id: String, gagne: bool, ko_donnes: int, ko_recus: int, degats: float) -> void:
	var s: Dictionary = stats_persos.get(id, {"parties": 0, "victoires": 0, "ko_donnes": 0, "ko_recus": 0, "degats": 0})
	s["parties"] = int(s.get("parties", 0)) + 1
	s["victoires"] = int(s.get("victoires", 0)) + (1 if gagne else 0)
	s["ko_donnes"] = int(s.get("ko_donnes", 0)) + ko_donnes
	s["ko_recus"] = int(s.get("ko_recus", 0)) + ko_recus
	s["degats"] = int(s.get("degats", 0)) + int(degats)
	stats_persos[id] = s
	_sauver_reglages()


signal reglage_change(cle: String) ## ⚙️ la page Paramètres ouverte se met à jour (F11, par exemple)


## ⚙️ Change un réglage depuis le menu Paramètres, l'applique et l'enregistre
func regler(cle: String, valeur: Variant) -> void:
	set(cle, valeur)
	appliquer_reglages()
	_sauver_reglages()
	reglage_change.emit(cle)


## ⚙️ Par combien multiplier le délai entre deux objets selon la fréquence choisie
## (rares : deux fois plus d'attente, fréquents : deux fois moins)
func facteur_delai_objets() -> float:
	return [INF, 2.0, 1.0, 0.5][clampi(frequence_objets, 0, 3)]


## ⚙️ Applique les réglages au jeu : volumes des bus audio et mode de la fenêtre
func appliquer_reglages() -> void:
	AudioServer.set_bus_volume_db(0, _decibels(volume_general))
	var bus := AudioServer.get_bus_index(BUS_MUSIQUE)
	if bus != -1:
		AudioServer.set_bus_volume_db(bus, _decibels(volume_musique))
	var bus_effets := AudioServer.get_bus_index(BUS_EFFETS)
	if bus_effets != -1:
		AudioServer.set_bus_volume_db(bus_effets, _decibels(volume_effets))
	if OS.has_feature("web"):
		plein_ecran = false # 🌐 (jamais de plein écran dans le navigateur)
		return
	var mode := DisplayServer.window_get_mode()
	var est_plein := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if plein_ecran != est_plein:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED)


func _decibels(pourcent: int) -> float:
	return linear_to_db(pourcent / 100.0) if pourcent > 0 else -80.0


## ⚙️ Crée un bus audio qui envoie vers Master, s'il n'existe pas déjà. (Les deux bus du jeu sont
## dans default_bus_layout.tres : un bus créé par code reste muet dans le navigateur.)
func _creer_bus(nom: String) -> void:
	if AudioServer.get_bus_index(nom) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, nom)
	AudioServer.set_bus_send(index, "Master")


func _sauver_reglages() -> void:
	if not sauvegarde_active:
		return # 🧪 les scripts de test coupent l'enregistrement pour ne pas toucher aux vrais réglages
	if lecture_ratee:
		return # 🛟 la vraie sauvegarde n'a pas encore pu être lue : on ne l'écrase pas
	var reglages := ConfigFile.new()
	_lire_fichier(fichier_reglages, reglages)
	numero_sauvegarde += 1
	reglages.set_value("tutoriel", "fait", tutoriel_fait)
	reglages.set_value("nouveautes", "version_vue", version_vue)
	reglages.set_value("stats", "victoires", victoires)
	reglages.set_value("stats", "defaites", defaites)
	reglages.set_value("stats", "personnages", JSON.stringify(stats_persos))
	reglages.set_value("stats", "niveaux_joues", JSON.stringify(niveaux_joues))
	reglages.set_value("audio", "volume_general", volume_general)
	reglages.set_value("audio", "volume_musique", volume_musique)
	reglages.set_value("audio", "volume_effets", volume_effets)
	reglages.set_value("affichage", "plein_ecran", plein_ecran)
	reglages.set_value("affichage", "tactile", tactile)
	reglages.set_value("progression", "code_sauvegarde", code_sauvegarde)
	if sauvegarde_en_ligne != null:
		sauvegarde_en_ligne.prevenir() # ☁️ (si la progression a changé : date locale, envoi en ligne dans quelques secondes)
	reglages.set_value("progression", "horodatage", sauvegarde_en_ligne.horodatage)
	reglages.set_value("jeu", "frequence_objets", frequence_objets)
	reglages.set_value("jeu", "vies", vies)
	reglages.set_value("jeu", "mode_jeu", mode_jeu)
	reglages.set_value("jeu", "duree_match", duree_match)
	reglages.set_value("jeu", "effets_coups", effets_coups)
	reglages.set_value("jeu", "mort_subite", mort_subite)
	reglages.set_value("partie", "joueur2_actif", joueur2_actif)
	reglages.set_value("commandes", "json", JSON.stringify(commandes))
	if not en_entrainement():
		reglages.set_value("partie", "nombre_joueurs", nombre_joueurs) # 🎯 (l'entraînement impose 2 sans l'enregistrer)
	reglages.set_value("partie", "joueur1", joueur1)
	reglages.set_value("partie", "joueur2", joueur2)
	reglages.set_value("partie", "equipes", equipes)
	reglages.set_value("progression", "pieces", pieces)
	reglages.set_value("progression", "xp", xp)
	reglages.set_value("progression", "etoiles", etoiles)
	reglages.set_value("progression", "ligue_semaine", JSON.stringify(ligue_semaine))
	reglages.set_value("arcade", "finies", arcade_finies)
	reglages.set_value("arcade", "records", JSON.stringify(arcade_records))
	reglages.set_value("survie", "record", survie_record)
	reglages.set_value("survie", "records", JSON.stringify(survie_records))
	reglages.set_value("defis", "semaine", JSON.stringify(defi_semaine))
	reglages.set_value("defis", "date", defis_date)
	reglages.set_value("defis", "matchs", matchs_du_jour)
	reglages.set_value("defis", "json", JSON.stringify(defis))
	reglages.set_value("defis", "perso", JSON.stringify(defis_perso))
	reglages.set_value("reseau", "adresse", adresse_en_ligne)
	reglages.set_value("reseau", "pseudo", pseudo)
	reglages.set_value("reseau", "pseudo_reserve", pseudo_reserve)
	reglages.set_value("reseau", "aide_vue", aide_en_ligne_vue)
	reglages.set_value("parrainage", "parrain", parrain)
	reglages.set_value("parrainage", "recompense", parrain_recompense)
	reglages.set_value("parrainage", "filleuls", JSON.stringify(filleuls))
	reglages.set_value("progression", "debloques", JSON.stringify(debloques))
	for b in choix_bots.size():
		reglages.set_value("partie", "choix_bot_%d" % (b + 1), choix_bots[b])
	for b in niveaux_bots.size():
		reglages.set_value("partie", "niveau_bot_%d" % (b + 1), niveaux_bots[b])
	reglages.set_value("partie", "couleur_joueur1", couleur_joueur1)
	reglages.set_value("partie", "couleur_joueur2", couleur_joueur2)
	for b in couleurs_bots.size():
		reglages.set_value("partie", "couleur_bot_%d" % (b + 1), couleurs_bots[b])
	if arcade_actif:
		# 🕹️ Pendant une Arcade, ce sont TES réglages d'avant qui sont gardés sur le disque
		# (si le jeu est fermé en pleine Arcade, tu retrouves ton mode, tes vies, tes bots)
		reglages.set_value("jeu", "vies", arcade_reglages["vies"])
		reglages.set_value("jeu", "mode_jeu", arcade_reglages["mode_jeu"])
		reglages.set_value("partie", "nombre_joueurs", arcade_reglages["nombre_joueurs"])
		reglages.set_value("partie", "joueur2_actif", arcade_reglages["joueur2_actif"])
		reglages.set_value("partie", "equipes", arcade_reglages["equipes"])
		reglages.set_value("partie", "joueur1", arcade_reglages["joueur1"])
		for b in 3:
			reglages.set_value("partie", "niveau_bot_%d" % (b + 1), arcade_reglages["niveaux_bots"][b])
			reglages.set_value("partie", "choix_bot_%d" % (b + 1), arcade_reglages["choix_bots"][b])
	if survie_actif:
		survie_ecrire_reglages(reglages) # ❤️ (pareil pendant une Survie, voir la section Survie)
	# 🛟 Le numéro en dernier : un fichier coupé en route ne l'a pas, et c'est son double qui est repris
	if reglages.has_section("fichier"):
		reglages.erase_section("fichier")
	reglages.set_value("fichier", "numero", numero_sauvegarde)
	if reglages.save(fichier_reglages) != OK:
		push_warning("🛟 Sauvegarde bloquée : l'enregistrement est gardé dans son double")
	reglages.save(fichier_secours)
	if OS.has_feature("web"):
		# 🌐 Copie de secours dans le navigateur (le disque virtuel de Godot peut être perdu)
		JavaScriptBridge.eval("window.localStorage.setItem('%s', %s)" % [CLE_STOCKAGE_WEB, JSON.stringify(reglages.encode_to_text())], true)


func personnages_disponibles() -> Array[String]:
	return _scenes_du_dossier(DOSSIER_PERSONNAGES)


# 🛒 --- Boutique ------------------------------------------------------------------------

var tout_debloque := false ## 🧪 tests et captures seulement (jamais enregistré) : tous les combattants ouverts


## 🛒 Offert au départ ou acheté (ou le créateur qui teste)
func est_debloque(id: String) -> bool:
	# 🧪 Lancé depuis Godot : tout est ouvert pour tester les combattants. Rien n'est enregistré, donc
	# l'application garde ses vrais achats
	if essai_godot:
		return true
	return tout_debloque or GRATUITS.has(id) or debloques.has(id) # 🛒 seul l'achat débloque (plus de pseudo magique)


func prix_de(id: String) -> int:
	return int(PRIX.get(id, PRIX_DEFAUT))


## 🛒 Les combattants qu'un humain peut jouer (menu de sélection, tirage « ? » des humains)
func personnages_debloques() -> Array[String]:
	var liste: Array[String] = []
	for id in personnages_disponibles():
		if est_debloque(id):
			liste.append(id)
	return liste


## 🛒 Achète un combattant si on a de quoi ; renvoie false sinon (ou s'il est déjà débloqué)
func acheter(id: String) -> bool:
	if est_debloque(id) or pieces < prix_de(id) or not personnages_disponibles().has(id):
		return false
	pieces -= prix_de(id)
	debloques.append(id)
	_sauver_reglages()
	return true


## 🪙 Pièces que rapporte un match : 10 gagné, 5 perdu (20 et 10 en ligne) ; un match nul compte
## comme perdu. Appelé par le HUD à la fin d'un vrai match (ni entraînement, ni tutoriel).
func calculer_gain(victoire: bool) -> int:
	if en_ligne:
		return PIECES_VICTOIRE_LIGNE if victoire else PIECES_DEFAITE_LIGNE
	return PIECES_VICTOIRE if victoire else PIECES_DEFAITE


func gagner_pieces(n: int) -> void:
	pieces += maxi(n, 0)
	_sauver_reglages()


# 🤝 --- Inviter un ami (parrainage) ------------------------------------------------------
# 🤝 L'ami ouvre mon lien (ou tape mon pseudo) : je deviens son parrain. À notre premier match en
# ligne ensemble, chacun gagne PIECES_PARRAINAGE. Il faut vraiment jouer ensemble : impossible
# de se parrainer seul, et un parrain est payé pour MAX_FILLEULS amis au plus.

const PIECES_PARRAINAGE := 20
const MAX_FILLEULS := 10
const SITE_JEU := "https://maher-mme.github.io/Realms-Versus/"


## 🤝 Le lien à donner à un ami ("" tant que je n'ai pas de pseudo réservé)
func lien_invitation() -> String:
	if pseudo == "" or not pseudo_reserve:
		return ""
	return SITE_JEU + "?ami=" + pseudo.uri_encode()


## 🤝 Note l'ami qui m'a invité ; renvoie "" si c'est fait, sinon la raison du refus
func definir_parrain(nom: String) -> String:
	var propre := nom.strip_edges().substr(0, 12)
	var cle: String = reseau.cle_pseudo(propre)
	if cle.length() < 2:
		return "Tape le pseudo de l'ami qui t'a invité"
	if parrain != "":
		return "Tu as déjà été invité par %s" % parrain
	if pseudo != "" and cle == reseau.cle_pseudo(pseudo):
		return "Tu ne peux pas t'inviter toi-même"
	parrain = propre
	_sauver_reglages()
	return ""


## 🤝 Jeu web ouvert par un lien d'invitation (…/jeu/?ami=Pseudo) : l'ami devient mon parrain
func _parrain_du_lien() -> void:
	if not OS.has_feature("web") or parrain != "":
		return
	var ami := String(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('ami') || ''", true))
	if ami != "":
		definir_parrain(ami.uri_decode())


## 🤝 Fin d'un match en ligne contre ce joueur : pièces de parrainage gagnées (0 le plus souvent)
func recompense_parrainage(pseudo_adversaire: String, parrain_adversaire: String) -> int:
	var cle_adversaire: String = reseau.cle_pseudo(pseudo_adversaire)
	if cle_adversaire.length() < 2 or pseudo == "":
		return 0
	var gain := 0
	if parrain != "" and not parrain_recompense and reseau.cle_pseudo(parrain) == cle_adversaire:
		parrain_recompense = true # 🤝 je joue enfin avec l'ami qui m'a invité
		gain += PIECES_PARRAINAGE
	if reseau.cle_pseudo(parrain_adversaire) == reseau.cle_pseudo(pseudo) and not filleuls.has(cle_adversaire) and filleuls.size() < MAX_FILLEULS:
		filleuls.append(cle_adversaire) # 🤝 un ami que j'ai invité joue avec moi
		gain += PIECES_PARRAINAGE
	if gain > 0:
		gagner_pieces(gain)
	return gain


# 🗓️ --- Défis du jour --------------------------------------------------------------------

const PIECES_DEFI := 5 ## 🗓️ ce que rapporte chaque défi du jour
const NOMBRE_DEFIS := 3
const TYPES_DEFIS := ["perso", "ko", "deux_d", "terrain", "quatre", "expert", "sans_chute", "degats", "matchs", "equipes", "temps"]
var defis: Array = [] ## 🗓️ {type, param, texte, fait}
var defis_date := "" ## 🗓️ le jour (AAAA-MM-JJ) pour lequel les défis ont été tirés
var matchs_du_jour := 0 ## 🗓️ matchs joués aujourd'hui (défi « joue 3 matchs »)


## 🗓️ Les trois défis d'aujourd'hui : tirés d'après la date (les mêmes toute la journée, même
## après un redémarrage), renouvelés le lendemain
func defis_du_jour() -> Array:
	var aujourd_hui := Time.get_date_string_from_system()
	var valides := defis.size() == NOMBRE_DEFIS
	for d in defis:
		if not (d is Dictionary and d.has_all(["type", "param", "texte", "fait"])):
			valides = false # 💾 (fichier abîmé ou ancien format : on retire)
	if defis_date != aujourd_hui or not valides:
		defis_date = aujourd_hui
		matchs_du_jour = 0
		defis = tirer_defis(aujourd_hui)
		_sauver_reglages()
	return defis


## 🗓️ Trois défis de types différents, toujours les mêmes pour une date donnée
func tirer_defis(date: String) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = hash(date)
	var restants := TYPES_DEFIS.duplicate()
	var resultat: Array = []
	while resultat.size() < NOMBRE_DEFIS and not restants.is_empty():
		var type: String = restants[g.randi_range(0, restants.size() - 1)]
		restants.erase(type)
		var d := _defi(type, g)
		if not d.is_empty():
			resultat.append(d)
	return resultat


func _defi(type: String, g: RandomNumberGenerator) -> Dictionary:
	var param: Variant = ""
	var texte := ""
	match type:
		"perso":
			var ids := personnages_debloques()
			if ids.is_empty():
				return {}
			param = ids[g.randi_range(0, ids.size() - 1)]
			texte = "Gagne un match avec %s" % nom_affiche(String(param))
		"ko":
			param = 3
			texte = "Fais 3 KO en un seul match"
		"deux_d":
			texte = "Gagne un match sur un terrain en 2D"
		"terrain":
			var ids := terrains_disponibles()
			if ids.is_empty():
				return {}
			param = ids[g.randi_range(0, ids.size() - 1)]
			texte = "Gagne un match sur %s" % nom_terrain(String(param))
		"quatre":
			texte = "Gagne un match à 4 joueurs"
		"expert":
			texte = "Gagne un match contre un bot Expert"
		"sans_chute":
			texte = "Gagne un match sans perdre une seule vie"
		"degats":
			param = 150
			texte = "Inflige 150 % de dégâts en un seul match"
		"matchs":
			param = 3
			texte = "Joue 3 matchs aujourd'hui"
		"equipes":
			texte = "Gagne un match en 2 contre 2"
		"temps":
			texte = "Gagne un match en mode Temps"
	return {"type": type, "param": param, "texte": texte, "fait": false}


## 🗓️ À la fin d'un vrai match (ton combattant, ses KO, ses dégâts) : coche les défis réussis,
## donne leurs pièces et renvoie leurs textes pour l'écran de résultats
func verifier_defis(id_perso: String, victoire: bool, ko_donnes: int, ko_recus: int, degats: float) -> Array[String]:
	var reussis: Array[String] = []
	defis_du_jour()
	matchs_du_jour += 1
	var expert := bot_expert_present()
	for d in defis:
		if bool(d["fait"]):
			continue
		var ok := false
		match String(d["type"]):
			"perso":
				ok = victoire and id_perso == String(d["param"])
			"ko":
				ok = ko_donnes >= int(d["param"])
			"deux_d":
				ok = victoire and est_terrain_2d(terrain)
			"terrain":
				ok = victoire and terrain == String(d["param"])
			"quatre":
				ok = victoire and nombre_joueurs == 4
			"expert":
				ok = victoire and expert
			"sans_chute":
				ok = victoire and ko_recus == 0
			"degats":
				ok = degats >= float(d["param"])
			"matchs":
				ok = matchs_du_jour >= int(d["param"])
			"equipes":
				ok = victoire and en_equipes()
			"temps":
				ok = victoire and en_mode_temps()
		if ok:
			d["fait"] = true
			pieces += PIECES_DEFI
			reussis.append(String(d["texte"]))
	_sauver_reglages()
	return reussis


## 🤖 Un bot Expert en face (pas mon allié en 2 contre 2)
func bot_expert_present() -> bool:
	for b in nombre_bots():
		if en_equipes() and b == 0:
			continue # 🤝 (le bot 1 est mon allié en 2 contre 2)
		if b < niveaux_bots.size() and niveaux_bots[b] == NIVEAUX.size() - 1:
			return true
	return false


# 🏅 --- Progression : points, ligues, rangs par combattant --------------------------------
# 🏆 Les ligues (scripts/coeur/ligues.gd) ont remplacé les niveaux et leurs titres : « xp » garde tous les
# points gagnés depuis le début, un palier (1 à 24) = une division d'une ligue.

## 🏆 Une victoire rapporte selon le plus fort des bots battus (même ordre que NIVEAUX) : gagner
## contre des bots faciles ne suffit plus à monter de ligue
const XP_VICTOIRE_BOT := [10, 18, 25, 35, 50]
const XP_VICTOIRE_HUMAIN := 25 ## 🏆 à deux sur le même écran, sans bot
const XP_VICTOIRE_EN_LIGNE := 60
const XP_DEFAITE := 5
const XP_DEFAITE_EN_LIGNE := 10
const XP_ETAPE_ARCADE := 30
const XP_ARCADE_FINIE := 150
const XP_DEFI_SEMAINE := 300
## 🏅 Rang d'un combattant d'après tes victoires avec lui : [victoires, nom, couleur]
const RANGS := [[3, "Bronze", Color("d08a4a")], [10, "Argent", Color("cfd3e0")], [25, "Or", Color("f2c14e")], [60, "Diamant", Color("8ef0ff")]]
var xp := 0 ## 🏅 points gagnés depuis le début (enregistrés) ; ils ne baissent jamais
var etoiles := 0 ## ⭐ défis de la semaine réussis (enregistrés)
var ligue_semaine := {} ## 🏆 {semaine, points, jeton, finie} : voir en_ligne/classement.gd (enregistré)


## 🏆 Points qu'il faut pour passer du palier n au suivant : 120 au premier, 40 de plus à chaque fois
## dans les deux premières ligues, puis 160 de plus à partir de Dunes (Couronne I : 31 240 points)
static func points_du_palier(n: int) -> int:
	return 80 + 40 * maxi(n, 1) if n <= 6 else 320 + 160 * (n - 6)


## 🏆 Palier atteint avec un total de points (1 au départ, 24 au plus)
static func palier_pour(points: int) -> int:
	var n := 1
	var reste := maxi(points, 0)
	while n < Ligues.palier_max() and reste >= points_du_palier(n):
		reste -= points_du_palier(n)
		n += 1
	return n


func palier() -> int:
	return palier_pour(xp)


## 🏆 [points déjà faits dans le palier en cours, points qu'il demande] ; [1, 1] tout en haut
func progres_palier() -> Array[int]:
	var n := 1
	var reste := maxi(xp, 0)
	while n < Ligues.palier_max() and reste >= points_du_palier(n):
		reste -= points_du_palier(n)
		n += 1
	if n >= Ligues.palier_max():
		return [1, 1]
	return [reste, points_du_palier(n)]


## 🏆 « Marée II »
func nom_ligue() -> String:
	return Ligues.nom(palier())


## 🏆 « 120 / 200 points », ou le total tout en haut du chemin
func texte_points() -> String:
	if palier() >= Ligues.palier_max():
		return "%d points" % xp
	var progres := progres_palier()
	return "%d / %d points" % [progres[0], progres[1]]


## 🏅 Ce que rapporte un match normal, selon les adversaires
func calculer_xp(victoire: bool) -> int:
	if en_ligne:
		return XP_VICTOIRE_EN_LIGNE if victoire else XP_DEFAITE_EN_LIGNE
	if not victoire:
		return XP_DEFAITE
	var plus_fort := -1
	for b in mini(nombre_bots(), niveaux_bots.size()):
		if en_equipes() and b == 0:
			continue # 🤝 (le bot 1 est mon allié en 2 contre 2)
		plus_fort = maxi(plus_fort, niveaux_bots[b])
	if plus_fort < 0:
		return XP_VICTOIRE_HUMAIN
	return int(XP_VICTOIRE_BOT[mini(plus_fort, XP_VICTOIRE_BOT.size() - 1)])


## 🏆 Ajoute des points (au total et au classement de la semaine), donne les pièces d'une nouvelle
## ligue ; renvoie le nouveau palier si on vient d'en passer un, sinon 0
func gagner_xp(n: int) -> int:
	var avant := palier()
	xp += maxi(n, 0)
	pieces += Ligues.pieces_promotion(avant, palier())
	classement.ajouter(n)
	_sauver_reglages()
	return palier() if palier() > avant else 0


## 🏅 Rang d'un combattant : {nom ("" si aucun encore), couleur, victoires, suivant (victoires
## du prochain rang, 0 au dernier)}
func rang_de(id: String) -> Dictionary:
	var s: Dictionary = stats_persos.get(id, {})
	var v := int(s.get("victoires", 0))
	var r := {"nom": "", "couleur": Color(0.8, 0.8, 0.86), "victoires": v, "suivant": 0}
	for rang in RANGS:
		if v >= int(rang[0]):
			r["nom"] = String(rang[1])
			r["couleur"] = rang[2]
		elif int(r["suivant"]) == 0:
			r["suivant"] = int(rang[0])
	return r


## 🏅 La même phrase de progression partout (stats, résultats, tuiles) :
## « Argent · 12 / 25 victoires vers Or », « 1 / 3 victoires vers Bronze », « Diamant · 72 victoires »
func rang_texte(id: String) -> String:
	var r := rang_de(id)
	var v := int(r["victoires"])
	var suivant := int(r["suivant"])
	if suivant == 0:
		return "%s · %d victoires" % [String(r["nom"]), v]
	var nom_suivant := ""
	for rang in RANGS:
		if int(rang[0]) == suivant:
			nom_suivant = String(rang[1])
	if String(r["nom"]) == "":
		return "%d / %d victoires vers %s" % [v, suivant, nom_suivant]
	return "%s · %d / %d victoires vers %s" % [String(r["nom"]), v, suivant, nom_suivant]


## 🏅 Avancement vers le prochain rang, de 0 à 1 (1 au dernier rang)
func rang_fraction(id: String) -> float:
	var r := rang_de(id)
	var suivant := int(r["suivant"])
	if suivant == 0:
		return 1.0
	var plancher := 0
	for rang in RANGS:
		if int(rang[0]) < suivant:
			plancher = int(rang[0])
	return clampf(float(int(r["victoires"]) - plancher) / float(suivant - plancher), 0.0, 1.0)


# 📅 --- Défi de la semaine ------------------------------------------------------------------

const PIECES_DEFI_SEMAINE := 80
const TYPES_DEFIS_SEMAINE := ["arcade", "victoires", "expert", "sans_chute", "ko", "persos"]
var defi_semaine := {} ## 📅 {semaine, type, param, texte, progres, liste, fait}


## 📅 Numéro de la semaine (du lundi au dimanche) d'une date, en secondes locales depuis 1970
static func semaine_de(secondes: float) -> String:
	return "S%d" % int(floor((secondes / 86400.0 + 3.0) / 7.0)) # (le 1er janvier 1970 était un jeudi)


func semaine_actuelle() -> String:
	var d := Time.get_datetime_dict_from_system()
	d["hour"] = 12
	d["minute"] = 0
	d["second"] = 0
	return semaine_de(float(Time.get_unix_time_from_datetime_dict(d)))


## 📅 Le défi de cette semaine : le même du lundi au dimanche, un nouveau le lundi suivant
func defi_de_la_semaine() -> Dictionary:
	var cle := semaine_actuelle()
	var valide := defi_semaine.has_all(["semaine", "type", "param", "texte", "progres", "liste", "fait"])
	if not valide or String(defi_semaine["semaine"]) != cle:
		defi_semaine = tirer_defi_semaine(cle)
		_sauver_reglages()
	return defi_semaine


## 📅 Un défi plus dur que ceux du jour, toujours le même pour une semaine donnée
func tirer_defi_semaine(cle: String) -> Dictionary:
	var g := RandomNumberGenerator.new()
	g.seed = hash("semaine " + cle)
	var type: String = TYPES_DEFIS_SEMAINE[g.randi_range(0, TYPES_DEFIS_SEMAINE.size() - 1)]
	var param := 1
	var texte := ""
	match type:
		"arcade":
			texte = "Termine l'Arcade"
		"victoires":
			param = 7
			texte = "Gagne 7 matchs cette semaine"
		"expert":
			param = 3
			texte = "Gagne 3 matchs contre un bot Expert"
		"sans_chute":
			param = 3
			texte = "Gagne 3 matchs sans perdre une seule vie"
		"ko":
			param = 25
			texte = "Fais 25 KO cette semaine"
		"persos":
			param = 5
			texte = "Gagne avec 5 combattants différents"
	return {"semaine": cle, "type": type, "param": param, "texte": texte, "progres": 0, "liste": [], "fait": false}


## 📅 Après un vrai match (ou une Arcade terminée) : avance le défi de la semaine ; s'il vient
## d'être réussi, donne ses pièces, ses points et une étoile, et renvoie {reussi, texte, niveau}
func verifier_defi_semaine(id_perso: String, victoire: bool, ko_donnes: int, ko_recus: int, arcade_finie: bool) -> Dictionary:
	var d := defi_de_la_semaine()
	if bool(d["fait"]):
		return {"reussi": false}
	var progres := int(d["progres"])
	match String(d["type"]):
		"arcade":
			if arcade_finie:
				progres += 1
		"victoires":
			if victoire:
				progres += 1
		"expert":
			if victoire and bot_expert_present():
				progres += 1
		"sans_chute":
			if victoire and ko_recus == 0:
				progres += 1
		"ko":
			progres += ko_donnes
		"persos":
			if victoire:
				var liste: Array = d["liste"]
				if not liste.has(id_perso):
					liste.append(id_perso)
				d["liste"] = liste
				progres = liste.size()
	d["progres"] = mini(progres, int(d["param"]))
	if progres >= int(d["param"]):
		d["fait"] = true
		pieces += PIECES_DEFI_SEMAINE
		etoiles += 1
		var n := gagner_xp(XP_DEFI_SEMAINE) # (enregistre)
		return {"reussi": true, "texte": String(d["texte"]), "niveau": n}
	_sauver_reglages()
	return {"reussi": false}


# 🎖️ --- Défis par combattant ---------------------------------------------------------------
# Trois défis par combattant (bronze, argent, or), listés dans scripts/coeur/defis_perso.gd. Ils
# ne se renouvellent pas : une fois faits, ils le restent, et les trois donnent le badge doré de
# la tuile du combattant. Rien à voir avec les défis du jour ni avec celui de la semaine.

var defis_perso := {} ## 🎖️ id du combattant → {"p": [progrès ×3], "f": [fait ×3]}


## 🎖️ À la fin d'un vrai match (ou d'une Survie : seuls les KO et les dégâts comptent alors) :
## fait avancer les défis de ce combattant, donne les pièces de ceux qui viennent d'être réussis
## et les renvoie pour l'écran de résultats ([{titre, texte, pieces, medaille}, …])
func verifier_defis_perso(id_perso: String, victoire: bool, ko_donnes: int, ko_recus: int, degats: float, survie := false) -> Array[Dictionary]:
	var reussis := DefisPerso.verifier(defis_perso, id_perso, victoire, ko_donnes, ko_recus, degats, bot_expert_present(), survie)
	for d in reussis:
		pieces += int(d["pieces"])
	_sauver_reglages()
	return reussis


## 🏅 Les trois défis de ce combattant sont faits (badge doré sur sa tuile)
func defis_perso_complets(id: String) -> bool:
	return DefisPerso.complet(defis_perso, id)


# 🕹️ --- Mode Arcade -------------------------------------------------------------------------
# Sept combats d'affilée, de plus en plus durs, le Roi démon à la fin ; le chrono des combats
# tourne et les cinq meilleurs temps sont gardés. Perdre termine l'Arcade (les pièces des
# étapes réussies restent acquises). Tes réglages (mode, vies, bots…) sont mis de côté
# pendant l'Arcade et rendus à la fin.

## 🕹️ Par étape : [niveau des bots (indice dans NIVEAUX), nombre d'adversaires] ; la dernière = le boss
const ARCADE_ETAPES := [[0, 1], [1, 1], [1, 1], [2, 1], [2, 2], [3, 1], [4, 1]]
const ARCADE_BOSS := "roi_demon"
const ARCADE_TERRAIN_BOSS := "chateau_noir"
const ARCADE_VIES := 3
const PIECES_ETAPE_ARCADE := 15
const PIECES_ARCADE_FINIE := 100
const ARCADE_RECORDS_MAX := 5
const SCENE_COMBAT := "res://scenes/combat.tscn"
var arcade_actif := false
var arcade_etape := 0 ## 🕹️ étape en cours, à partir de 0
var arcade_temps := 0.0 ## 🕹️ secondes de combat cumulées (sans la pause ni le « Prêt ? »)
var arcade_adversaires: Array = [] ## 🕹️ par étape, les ids des adversaires
var arcade_terrains: Array[String] = []
var arcade_reglages := {} ## 🕹️ tes réglages d'avant l'Arcade, rendus à la fin
var arcade_records: Array = [] ## 🕹️ {perso, temps, date} : les meilleurs temps (enregistrés)
var arcade_finies := 0 ## 🕹️ Arcades terminées (enregistré)
var arcade_a_rouvrir := false ## 🕹️ le menu principal rouvre le panneau Arcade (fin ou abandon)


## 🕹️ Prépare une Arcade avec ce combattant et lance le premier combat
func arcade_commencer(perso: String) -> void:
	arcade_preparer(perso, randi())
	arcade_lancer_etape()


## 🕹️ Met tes réglages de côté, règle le match type Arcade et tire les étapes (sans rien lancer)
func arcade_preparer(perso: String, graine: int) -> void:
	if not arcade_actif:
		arcade_reglages = {"vies": vies, "mode_jeu": mode_jeu, "nombre_joueurs": nombre_joueurs, "joueur2_actif": joueur2_actif,
			"equipes": equipes, "joueur1": joueur1, "terrain": terrain, "niveaux_bots": niveaux_bots.duplicate(), "choix_bots": choix_bots.duplicate()}
	arcade_actif = true
	arcade_etape = 0
	arcade_temps = 0.0
	joueur1 = perso if est_debloque(perso) else GRATUITS[0]
	joueur2_actif = false
	equipes = false
	mode_jeu = 0
	vies = ARCADE_VIES
	en_ligne = false
	arcade_tirer(joueur1, graine)


## 🕹️ Tire les adversaires (tous différents tant que possible, jamais toi ni le boss avant la fin)
## et les terrains de chaque étape ; la graine rend le tirage rejouable par les tests
func arcade_tirer(perso: String, graine: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = graine
	var ids := personnages_disponibles()
	ids.erase(perso)
	var boss := ARCADE_BOSS if ids.has(ARCADE_BOSS) else ""
	if boss != "":
		ids.erase(boss)
	var sac: Array[String] = []
	arcade_adversaires = []
	for k in ARCADE_ETAPES.size():
		var etape: Array = []
		if k == ARCADE_ETAPES.size() - 1 and boss != "":
			etape.append(boss)
		for n in int(ARCADE_ETAPES[k][1]):
			if etape.size() >= int(ARCADE_ETAPES[k][1]):
				break
			if sac.is_empty():
				sac.assign(ids)
				if sac.is_empty():
					sac.append(perso) # (un seul combattant dans le jeu : contre lui-même)
			etape.append(sac.pop_at(g.randi_range(0, sac.size() - 1)))
		arcade_adversaires.append(etape)
	var terrains := terrains_disponibles()
	arcade_terrains = []
	var sac_terrains: Array[String] = []
	for k in ARCADE_ETAPES.size():
		if k == ARCADE_ETAPES.size() - 1 and terrains.has(ARCADE_TERRAIN_BOSS):
			arcade_terrains.append(ARCADE_TERRAIN_BOSS) # 🏰 le boss chez lui
			continue
		if sac_terrains.is_empty():
			sac_terrains.assign(terrains)
			sac_terrains.erase(ARCADE_TERRAIN_BOSS)
			if sac_terrains.is_empty():
				sac_terrains.append(terrain_jouable("terrain_de_base"))
		arcade_terrains.append(sac_terrains.pop_at(g.randi_range(0, sac_terrains.size() - 1)))


## 🕹️ Règle le match de l'étape en cours et le lance (écran de chargement, puis combat)
func arcade_lancer_etape() -> void:
	arcade_regler_etape()
	lancer(SCENE_COMBAT)


## 🕹️ Les adversaires, leur niveau et le terrain de l'étape en cours
func arcade_regler_etape() -> void:
	var e: Array = ARCADE_ETAPES[arcade_etape]
	var adversaires: Array = arcade_adversaires[arcade_etape]
	nombre_joueurs = 1 + adversaires.size()
	for b in niveaux_bots.size():
		niveaux_bots[b] = int(e[0])
	pnjs.assign(adversaires)
	for b in choix_bots.size():
		choix_bots[b] = String(adversaires[b]) if b < adversaires.size() else "?"
	terrain = arcade_terrains[arcade_etape]


func arcade_etape_suivante() -> void:
	arcade_etape = mini(arcade_etape + 1, ARCADE_ETAPES.size() - 1)
	arcade_lancer_etape()


## 🕹️ Fin d'un combat d'Arcade : pièces et points de l'étape (plus la prime si c'était le boss),
## record noté ; renvoie {pieces, xp, niveau (nouveau palier de ligue ou 0), fini, perdu, record (place 1 à 5 ou 0)}
func arcade_resultat(victoire: bool) -> Dictionary:
	var r := {"pieces": 0, "xp": 0, "niveau": 0, "fini": false, "perdu": not victoire, "record": 0}
	if not arcade_actif or not victoire:
		return r
	r["pieces"] = PIECES_ETAPE_ARCADE
	r["xp"] = XP_ETAPE_ARCADE
	if arcade_etape >= ARCADE_ETAPES.size() - 1:
		r["fini"] = true
		r["pieces"] = int(r["pieces"]) + PIECES_ARCADE_FINIE
		r["xp"] = int(r["xp"]) + XP_ARCADE_FINIE
		arcade_finies += 1
		r["record"] = arcade_noter_record(joueur1, arcade_temps)
	gagner_pieces(int(r["pieces"]))
	r["niveau"] = gagner_xp(int(r["xp"]))
	return r


## 🕹️ Garde ce temps s'il est parmi les cinq meilleurs ; renvoie sa place (1 = le meilleur), ou 0
func arcade_noter_record(perso: String, temps: float) -> int:
	var entree := {"perso": perso, "temps": snappedf(temps, 0.1), "date": Time.get_date_string_from_system()}
	arcade_records.append(entree)
	arcade_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["temps"]) < float(b["temps"]))
	var place := arcade_records.find(entree) + 1
	if arcade_records.size() > ARCADE_RECORDS_MAX:
		arcade_records.resize(ARCADE_RECORDS_MAX)
	_sauver_reglages()
	return place if place <= ARCADE_RECORDS_MAX else 0


## 🕹️ Fin de l'Arcade (terminée, perdue ou abandonnée) : tes réglages d'avant sont rendus
func arcade_terminer() -> void:
	if not arcade_actif:
		return
	arcade_actif = false
	for cle in ["vies", "mode_jeu", "nombre_joueurs", "joueur2_actif", "equipes", "joueur1", "terrain"]:
		set(cle, arcade_reglages[cle])
	niveaux_bots.assign(arcade_reglages["niveaux_bots"])
	choix_bots.assign(arcade_reglages["choix_bots"])
	arcade_reglages = {}
	_sauver_reglages()


## 🕹️ « Combat 3/7 »
func arcade_nom_etape(k := -1) -> String:
	var e := arcade_etape if k < 0 else k
	return "Combat %d/%d" % [e + 1, ARCADE_ETAPES.size()]


## 🕹️ « Zahir (Normal) sur Désert » ; à deux adversaires : « Zahir et Sélène (Normal) sur Désert »
func arcade_description_etape(k := -1) -> String:
	var e := arcade_etape if k < 0 else k
	if e < 0 or e >= arcade_adversaires.size():
		return ""
	var noms: Array[String] = []
	for id in arcade_adversaires[e]:
		noms.append(nom_affiche(String(id)))
	return "%s (%s) sur %s" % [" et ".join(noms), nom_du_niveau(int(ARCADE_ETAPES[e][0])), nom_terrain(arcade_terrains[e])]


## ⏱️ « 4 min 32 s » (« 48 s » sous la minute)
func temps_texte(secondes: float) -> String:
	var total := int(round(secondes))
	if total < 60:
		return "%d s" % total
	return "%d min %02d s" % [floori(total / 60.0), total % 60]


## 💾 Terrains dans l'ordre du menu : celui de NOMS_TERRAINS (les terrains d'origine
## d'abord, les nouveaux ensuite), puis ceux qui n'y sont pas, par ordre alphabétique
func terrains_disponibles() -> Array[String]:
	var ids := _scenes_du_dossier(DOSSIER_TERRAINS)
	var ordonnes: Array[String] = []
	for id in NOMS_TERRAINS:
		if ids.has(id):
			ordonnes.append(id)
	for id in ids:
		if not ordonnes.has(id):
			ordonnes.append(id)
	if sans_3d():
		return ordonnes.filter(func(id: String) -> bool: return est_terrain_2d(id))
	return ordonnes


## 🌐 Terrains 3D partout, navigateur compris. (Du 2 déc. à la 1.10, la version web n'offrait que
## les terrains 2D : des gels de 10 à 30 s à la compilation des shaders, mesurés dans un Edge sans
## carte graphique ; l'utilisateur, lui, jouait les terrains 3D dans son navigateur sans problème,
## comme son autre jeu Cuberra Isles.) La fonction reste : une seule ligne à changer pour recouper
## la 3D sur une plateforme qui souffrirait.
func sans_3d() -> bool:
	return false


const TERRAIN_2D_DEFAUT := "foret_lanternes" ## 🌐 même bord et mêmes plateformes que le terrain de base


## 🌐 Le terrain donné, ou un terrain 2D à sa place quand la 3D n'est pas possible
func terrain_jouable(id: String) -> String:
	return TERRAIN_2D_DEFAUT if sans_3d() and not est_terrain_2d(id) else id


func _scenes_du_dossier(dossier_chemin: String) -> Array[String]:
	var ids: Array[String] = []
	var dossier := DirAccess.open(dossier_chemin)
	if dossier == null:
		return ids
	dossier.list_dir_begin()
	var fichier := dossier.get_next()
	while fichier != "":
		if not dossier.current_is_dir():
			var nom := fichier.trim_suffix(".remap")
			if nom.ends_with(".tscn"):
				ids.append(nom.get_basename())
		fichier = dossier.get_next()
	dossier.list_dir_end()
	ids.sort()
	return ids


## 🏷️ Les noms qui ont un accent ou une minuscule au milieu (l'identifiant ne peut pas les porter)
const NOMS_PERSONNAGES := {"demon_du_feu": "Démon du feu", "mere_gertrude": "Mère Gertrude", "roi_demon": "Roi démon", "selene": "Sélène", "neree": "Nérée", "alizee": "Alizée"}


func nom_affiche(id: String) -> String:
	return String(NOMS_PERSONNAGES.get(id, id.capitalize()))


func nom_terrain(id: String) -> String:
	return NOMS_TERRAINS.get(id, id.capitalize())


func est_terrain_2d(id: String) -> bool:
	return TERRAINS_2D.has(id)


## 💾 Nom du niveau d'un bot (0 = premier bot, 1 = deuxième)
func nom_niveau(bot := 0) -> String:
	return nom_du_niveau(niveaux_bots[clampi(bot, 0, niveaux_bots.size() - 1)])


## 🤖 Compte un match joué contre un bot de ce niveau (appelé par le combat au départ)
func noter_niveau_joue(niveau_joue: int) -> void:
	var cle := str(niveau_joue)
	niveaux_joues[cle] = int(niveaux_joues.get(cle, 0)) + 1


## 🤖 Le niveau de bot contre lequel on a le plus joué (Normal si on n'a encore rien joué)
func niveau_prefere() -> int:
	var meilleur := 2
	var compte := -1
	for cle in niveaux_joues:
		if int(niveaux_joues[cle]) > compte:
			compte = int(niveaux_joues[cle])
			meilleur = int(cle)
	return clampi(meilleur, 0, NIVEAUX.size() - 1)


func nom_du_niveau(indice: int) -> String:
	return NIVEAUX[clampi(indice, 0, NIVEAUX.size() - 1)]


func scene_personnage(id: String) -> PackedScene:
	var chemin := DOSSIER_PERSONNAGES + id + ".tscn"
	if precharges.has(chemin):
		return precharges[chemin] # ⏳ déjà chargé en arrière-plan par le menu principal
	return load(chemin)


# ⏳ --- Combattants préchargés pour le sélecteur ----------------------------------------------

## ⏳ chemin -> ressource : le sélecteur et les combattants, chargés en arrière-plan pendant le
## menu principal, pour que « Jouer en local » s'ouvre sans gel (avant : 2 à 4 s d'écran figé, le
## temps de compiler menu.gd et de charger chaque combattant). Vidé au lancement d'un combat : les
## 21 combattants pèsent environ 230 Mo de textures
const SCENE_SELECTEUR := "res://scenes/menu.tscn"
var precharges := {}
var _a_precharger: Array[String] = []
var _precharge_en_cours := ""


## ⏳ Met en file le sélecteur puis tous les combattants (les bots peuvent prendre ceux qui ne sont
## pas débloqués) ; un seul chargement à la fois : deux en parallèle faisaient parfois lire la même
## ressource deux fois, voir chargement.gd
func prechauffer_personnages() -> void:
	if OS.has_feature("web"):
		return # 🌐 (dans le navigateur, pas de chargement en arrière-plan : le sélecteur charge lui-même)
	_a_precharger.clear()
	var chemins: Array[String] = [SCENE_SELECTEUR]
	for id in personnages_disponibles():
		chemins.append(DOSSIER_PERSONNAGES + id + ".tscn")
	for chemin in chemins:
		if not precharges.has(chemin) and chemin != _precharge_en_cours:
			_a_precharger.append(chemin)
	set_process(true)


## ⏳ Le sélecteur, déjà chargé si possible
func scene_selecteur() -> PackedScene:
	if precharges.has(SCENE_SELECTEUR):
		return precharges[SCENE_SELECTEUR]
	return load(SCENE_SELECTEUR)


func prechargement_fini() -> bool:
	return _a_precharger.is_empty() and _precharge_en_cours == ""


## ⏳ Libère les combattants préchargés (le chargement en vol est attendu, pour ne pas croiser
## ceux de l'écran de chargement)
func vider_cache_personnages() -> void:
	_a_precharger.clear()
	if _precharge_en_cours != "":
		ResourceLoader.load_threaded_get(_precharge_en_cours)
		_precharge_en_cours = ""
	precharges.clear()


func _process(_delta: float) -> void:
	if _precharge_en_cours != "":
		var etat := ResourceLoader.load_threaded_get_status(_precharge_en_cours)
		if etat == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if etat == ResourceLoader.THREAD_LOAD_LOADED:
			var ressource := ResourceLoader.load_threaded_get(_precharge_en_cours)
			if ressource != null:
				precharges[_precharge_en_cours] = ressource
		_precharge_en_cours = ""
	if _a_precharger.is_empty():
		set_process(false)
		return
	_precharge_en_cours = _a_precharger.pop_front()
	if ResourceLoader.load_threaded_request(_precharge_en_cours, "", false) != OK:
		_precharge_en_cours = ""


func scene_terrain(id: String) -> PackedScene:
	var chemin := DOSSIER_TERRAINS + id + ".tscn"
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin)


## 💾 Tire au hasard le combattant de chaque bot, différent des joueurs et des autres
## bots tant que c'est possible.
func choisir_pnjs() -> void:
	var ids := personnages_disponibles()
	if ids.is_empty():
		return
	var pris: Array[String] = [joueur1]
	if nombre_humains() >= 2:
		pris.append(joueur2)
	pnjs = []
	for b in nombre_bots():
		# 🎯 Un jeton posé sur un combattant : c'est lui, même s'il est déjà pris
		var fixe: String = choix_bots[b] if b < choix_bots.size() else "?"
		if fixe != "?" and ids.has(fixe):
			pnjs.append(fixe)
			pris.append(fixe)
			continue
		var choix := _tirer_du_sac(ids, pris)
		pnjs.append(choix)
		pris.append(choix)


## 💾 Musique d'un terrain : le fichier du dossier musique dont le nom, sans accents ni
## majuscules, ressemble le plus à l'identifiant du terrain (« île_rougeante.mp3 »,
## « terain_de_base.mp3 » ou « ile_inonde.mp3 » sont acceptés, une petite faute passe).
func musique_du_terrain(id: String) -> AudioStream:
	var dossier := DirAccess.open(DOSSIER_MUSIQUE)
	if dossier == null:
		return null
	var cible := _normaliser(id)
	var meilleur := ""
	var meilleur_score := 0.7
	dossier.list_dir_begin()
	var fichier := dossier.get_next()
	while fichier != "":
		var nom := fichier.trim_suffix(".import").trim_suffix(".remap")
		var extension := nom.get_extension().to_lower()
		if extension in ["mp3", "ogg", "wav"]:
			var normalise := _normaliser(nom.get_basename())
			var score := normalise.similarity(cible)
			if cible.begins_with(normalise) or normalise.begins_with(cible):
				score = maxf(score, 0.9) # 🎵 « chateau.wav » vaut pour chateau_noir
			for mot in MOTS_MUSIQUE.get(id, []):
				if normalise.contains(mot):
					score = maxf(score, 0.95) # 🎵 un mot-clé du terrain dans le nom du fichier
			if score > meilleur_score:
				meilleur_score = score
				meilleur = nom
		fichier = dossier.get_next()
	dossier.list_dir_end()
	if meilleur == "":
		# 🎵 Pas de fichier pour ce terrain : la musique d'un terrain voisin, s'il y en a une
		return musique_du_terrain(String(MUSIQUE_EMPRUNTEE[id])) if MUSIQUE_EMPRUNTEE.has(id) else null
	var flux: AudioStream = load(DOSSIER_MUSIQUE + meilleur)
	if flux is AudioStreamWAV:
		# 🎵 Un .wav ne boucle pas tout seul : on lui donne une boucle sur toute sa durée
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		flux.loop_end = int(flux.get_length() * flux.mix_rate)
	elif flux != null and "loop" in flux:
		flux.loop = true
	return flux


## ⌨️ Marque l'événement en cours comme traité, à la place de get_viewport().set_input_as_handled()
## dans les scènes : quand l'action vient de changer de scène (Entrée sur « Combattre un bot »,
## « Jouer », « Quitter »…), le nœud qui traite la touche n'est déjà plus dans l'arbre et son
## get_viewport() rend null. Dans l'éditeur c'était une simple erreur rouge ; dans la version
## finale (sans ces vérifications), c'était un plantage net : l'écran se figeait puis la fenêtre
## se fermait. Partie, lui, reste toujours dans l'arbre.
func evenement_traite() -> void:
	get_viewport().set_input_as_handled()


## 🧪 Pilote d'essai : REALMS_AUTOPILOTE = chemin d'un script (Node) hors du projet, ajouté sous
## Partie au lancement. Permet de rejouer un enchaînement du menu dans le vrai exécutable exporté
## (qui ignore --script), par exemple pour retrouver un plantage qui n'arrive qu'en version finale.
func _autopilote() -> void:
	if not OS.has_environment("REALMS_AUTOPILOTE"):
		return
	var chemin := OS.get_environment("REALMS_AUTOPILOTE")
	var script: Script = null
	if FileAccess.file_exists(chemin):
		# 🧪 (dans l'exécutable final, load() refuse un chemin hors de res:// : on lit le texte)
		var source := GDScript.new()
		source.source_code = FileAccess.get_file_as_string(chemin)
		if source.reload() == OK:
			script = source
	var trace := FileAccess.open("user://autopilote.txt", FileAccess.WRITE)
	if trace != null:
		trace.store_line("%s -> %s" % [chemin, "chargé" if script != null else "ILLISIBLE"])
		trace.close()
	if script == null:
		push_warning("🧪 Autopilote illisible : " + chemin)
		return
	var pilote := Node.new()
	pilote.name = "Autopilote"
	pilote.set_script(script)
	add_child(pilote)


## 🎓 Le combattant immobile du tutoriel (jamais le même que le tien)
func mannequin_du_tutoriel() -> String:
	return "sylvain" if joueur1 != "sylvain" else "petit_cube"


## ⏳ Passe par l'écran de chargement avant d'ouvrir la scène donnée (combat, tutoriel)
func lancer(chemin: String) -> void:
	scene_a_charger = chemin
	vider_cache_personnages() # ⏳ (le combat n'a besoin que des siens, chargés par l'écran de chargement)
	get_tree().paused = false # ⏳ (l'écran de résultats laisse l'arbre figé : rejouer en ligne restait bloqué)
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/chargement.tscn")


## 🎯 Le menu local ne sert que de sélecteur de combattant (un seul jeton, le tien, et sa couleur) :
## "" (non), "arcade" (l'Arcade démarre ensuite), "survie" (la Survie démarre ensuite), "en_ligne" (le choix part dans le salon),
## "attente" (le choix part dans le salon, puis le combat d'attente contre un bot démarre)
var selection_seule := ""


## 🎯 Ouvre le vrai sélecteur de combattant (l'écran des combattants du menu local) pour un seul choix
func ouvrir_selecteur(mode: String) -> void:
	selection_seule = mode
	get_tree().change_scene_to_packed(scene_selecteur()) # ⏳ (déjà chargé si le menu principal l'a préchargé)


## 🎵 Lance la musique des menus si elle existe (et si elle ne joue pas déjà)
func jouer_musique_menu() -> void:
	if lecteur_menu != null and lecteur_menu.playing:
		return
	var flux := musique_du_terrain(MUSIQUE_MENU)
	if flux == null:
		return
	if lecteur_menu == null:
		lecteur_menu = AudioStreamPlayer.new()
		lecteur_menu.name = "MusiqueMenu"
		lecteur_menu.bus = BUS_MUSIQUE
		lecteur_menu.volume_db = -3.0 # 🎵 la musique reste devant les bruitages
		lecteur_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(lecteur_menu)
	lecteur_menu.stream = flux
	lecteur_menu.play()


## 🎵 Coupe la musique des menus (au début d'un combat)
func arreter_musique_menu() -> void:
	if lecteur_menu != null:
		lecteur_menu.stop()


## 🎲 Tire un combattant du sac (sans remise), en évitant ceux déjà dans la partie
func _tirer_du_sac(ids: Array[String], pris: Array[String]) -> String:
	var essais := 0
	while essais < ids.size() * 2 + 2:
		if sac_hasard.is_empty():
			sac_hasard = ids.duplicate()
			sac_hasard.shuffle()
		var candidat: String = sac_hasard.pop_back()
		if ids.has(candidat) and (not pris.has(candidat) or pris.size() >= ids.size()):
			return candidat
		essais += 1
	return ids[randi() % ids.size()]


## ⏱️ Mode temps : le match dure duree_secondes(), et le vainqueur est celui qui a le
## meilleur score (KO donnés moins KO reçus)
func en_mode_temps() -> bool:
	return mode_jeu == 1


## 🎯 Entraînement : les bots sont des mannequins immobiles, personne ne perd, pas de fin
func en_entrainement() -> bool:
	return mode_jeu == 2


func duree_secondes() -> int:
	return DUREES[clampi(duree_match, 0, DUREES.size() - 1)]


# 🎮 --- Manette et touches ----------------------------------------------------------------

## 🎮 Boutons de manette d'une action du joueur 1 : ceux réglés par l'auteur, sinon ceux par défaut
func _specs_manette(action: String) -> Array:
	if commandes.has(action) and (commandes[action] as Dictionary).has("manette"):
		return [commandes[action]["manette"]]
	return MANETTE_DEFAUT.get(action, [])


## 🎮 Donne la manette à qui de droit : seul, le joueur 1 l'a en plus du clavier ; avec un
## joueur 2 humain, c'est lui qui l'a (actions p2_*) et le joueur 1 garde le clavier.
## Start reste « retour / pause » (ui_cancel) pour tout le monde.
func configurer_manettes() -> void:
	for action in MANETTE_DEFAUT:
		var action_p2 := "p2_" + String(action).trim_prefix("p1_")
		for a in [String(action), action_p2]:
			if InputMap.has_action(a):
				_retirer(a, "manette")
		var cible: String = action_p2 if joueur2_actif else String(action)
		if not InputMap.has_action(cible):
			continue
		for spec in _specs_manette(String(action)):
			InputMap.action_add_event(cible, _evenement_manette(spec))
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.device = -1
	if not InputMap.event_is_action(start, "ui_cancel"):
		InputMap.action_add_event("ui_cancel", start)


func _evenement_manette(spec: Array) -> InputEvent:
	if String(spec[0]) == "axe":
		var m := InputEventJoypadMotion.new()
		m.axis = int(spec[1]) as JoyAxis
		m.axis_value = float(spec[2])
		m.device = -1 # 🎮 n'importe quelle manette
		return m
	var b := InputEventJoypadButton.new()
	b.button_index = int(spec[1]) as JoyButton
	b.device = -1
	return b


## 🛡️ Garde du joueur 1 : la touche MARQUÉE « M », repérée par sa lettre et non par sa position
## (sur un clavier AZERTY, la position du M américain est la virgule). Posée par code à chaque
## lancement, car l'éditeur réécrit project.godot avec des positions de touches ; les actions
## de garde sont aussi créées ici si le fichier du projet ne les a pas.
func _poser_touches_par_lettre() -> void:
	if OS.has_feature("web"):
		# 🌐 Dans le navigateur, si le joueur a mis son navigateur en plein écran, Échap en sort
		# et n'arrive pas au jeu : Retour arrière (Backspace) fait aussi « retour » et « pause »
		var retour := InputEventKey.new()
		retour.physical_keycode = KEY_BACKSPACE
		if not InputMap.action_has_event("ui_cancel", retour):
			InputMap.action_add_event("ui_cancel", retour)
	if not InputMap.has_action("p1_garde"):
		InputMap.add_action("p1_garde", 0.2)
	_retirer("p1_garde", "clavier")
	var touche := InputEventKey.new()
	touche.keycode = KEY_M
	InputMap.action_add_event("p1_garde", touche)
	if not InputMap.has_action("p2_garde"):
		InputMap.add_action("p2_garde", 0.2)
		var touche_p2 := InputEventKey.new()
		touche_p2.physical_keycode = KEY_R
		InputMap.action_add_event("p2_garde", touche_p2)


## 🎮 Applique les touches enregistrées (clavier) par-dessus celles du projet, puis la manette
func _appliquer_commandes() -> void:
	for action in commandes:
		if not InputMap.has_action(String(action)):
			continue
		var reglage: Dictionary = commandes[action]
		if reglage.has("clavier"):
			var touche := InputEventKey.new()
			touche.physical_keycode = int(reglage["clavier"]) as Key
			_retirer(String(action), "clavier")
			InputMap.action_add_event(String(action), touche)
	configurer_manettes()


## 🎮 Retire d'une action ses événements d'un type (« clavier » ou « manette »)
func _retirer(action: String, type: String) -> void:
	for e in InputMap.action_get_events(action):
		var meme_type := (e is InputEventKey) if type == "clavier" else (e is InputEventJoypadButton or e is InputEventJoypadMotion)
		if meme_type:
			InputMap.action_erase_event(action, e)


## 🎮 Change la touche (type « clavier ») ou le bouton / l'axe (type « manette ») d'une
## action, et l'enregistre. Renvoie false si la touche sert déjà à une autre action du même joueur.
func regler_touche(action: String, type: String, event: InputEvent) -> bool:
	if type == "clavier" and event is InputEventKey and touche_deja_prise(action, event):
		return false
	if not commandes.has(action):
		commandes[action] = {}
	if type == "clavier" and event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		var touche := InputEventKey.new()
		touche.physical_keycode = code as Key
		commandes[action]["clavier"] = code
		_retirer(action, "clavier")
		InputMap.action_add_event(action, touche)
	elif type == "manette" and event is InputEventJoypadButton:
		commandes[action]["manette"] = ["bouton", event.button_index]
		configurer_manettes()
	elif type == "manette" and event is InputEventJoypadMotion:
		commandes[action]["manette"] = ["axe", event.axis, 1.0 if event.axis_value > 0.0 else -1.0]
		configurer_manettes()
	else:
		return false
	_sauver_reglages()
	return true


## ⌨️ La touche de cet événement est-elle déjà celle d'une autre action du même joueur (p1_ / p2_) ?
func touche_deja_prise(action: String, event: InputEventKey) -> bool:
	var prefixe := action.substr(0, 3)
	for autre in InputMap.get_actions():
		var nom := String(autre)
		if nom == action or not nom.begins_with(prefixe):
			continue
		for ev in InputMap.action_get_events(nom):
			if ev is InputEventKey:
				for code in [ev.physical_keycode, ev.keycode]:
					if code != 0 and (code == event.physical_keycode or code == event.keycode):
						return true
	return false


## 🎮 Comme event.is_action_pressed, mais une poussée du stick ne compte qu'une fois (chaque
## mouvement d'axe au-delà de la zone morte est un événement « pressé » pour Godot)
## 🔄 À la fermeture du jeu : si une nouvelle version attend, le script d'installation la copie
## par-dessus l'ancienne une fois le jeu fermé (sans le relancer)
func _exit_tree() -> void:
	if maj_prete != "":
		SCRIPT_MISE_A_JOUR.installer_a_la_fermeture(maj_prete)
		maj_prete = ""


## 📱 Les commandes tactiles sont affichées : les menus se touchent du doigt (voir commandes_tactiles.gd)
func tactile_actif() -> bool:
	return commandes_tactiles != null and commandes_tactiles.voulues()


## 📱 Un texte d'aide selon la façon de jouer : au clavier, ou au doigt (écran tactile)
func aide(clavier: String, au_doigt: String) -> String:
	return au_doigt if tactile_actif() else clavier


## 📱 Un champ de texte du jeu : le clavier du téléphone (ou du navigateur) s'ouvre dès qu'on le
## touche ; le clavier dessiné par le jeu a été retiré (il couvrait l'écran et le bouton Retour)
func preparer_champ(champ: Control) -> void:
	champ.set("virtual_keyboard_enabled", true)


## 📱 Barre de défilement verticale bien large (boutique, paramètres) : la barre de 8 px de
## Godot était presque impossible à attraper au doigt ; large dès que les commandes tactiles
## sont voulues, un peu plus large que d'origine à la souris aussi
func preparer_defilement(defilement: ScrollContainer) -> void:
	var largeur := 26.0 if tactile_actif() else 14.0
	var barre := defilement.get_v_scroll_bar()
	barre.custom_minimum_size.x = largeur
	var piste := StyleBoxFlat.new()
	piste.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	piste.set_corner_radius_all(int(largeur * 0.5))
	piste.set_content_margin_all(3.0)
	var poignee := StyleBoxFlat.new()
	poignee.bg_color = Color("f2c14e")
	poignee.set_corner_radius_all(int(largeur * 0.5) - 3)
	var poignee_pressee := poignee.duplicate()
	poignee_pressee.bg_color = Color("ffd978")
	barre.add_theme_stylebox_override("scroll", piste)
	barre.add_theme_stylebox_override("grabber", poignee)
	barre.add_theme_stylebox_override("grabber_highlight", poignee_pressee)
	barre.add_theme_stylebox_override("grabber_pressed", poignee_pressee)


func action_pressee(event: InputEvent, action: String) -> bool:
	if not event.is_action_pressed(action):
		return false
	if event is InputEventJoypadMotion:
		return Input.is_action_just_pressed(action)
	return true


## 🎮 Remet toutes les touches d'origine
func remettre_touches() -> void:
	commandes = {}
	InputMap.load_from_project_settings()
	_poser_touches_par_lettre()
	configurer_manettes()
	_sauver_reglages()


const NOMS_TOUCHES := {"Space": "Espace", "Left": "Gauche", "Right": "Droite", "Up": "Haut", "Down": "Bas", "Enter": "Entrée", "Shift": "Maj", "Escape": "Échap", "Backspace": "Retour arrière", "Delete": "Suppr", "Tab": "Tab", "CapsLock": "Verr. maj"}


## 🎮 Nom lisible de la touche (ou du bouton) d'une action, pour le menu
func nom_touche(action: String, type: String) -> String:
	if type == "manette":
		# 🎮 D'après le réglage plutôt que l'InputMap : la manette est peut-être prêtée au joueur 2
		var specs := _specs_manette(action)
		if specs.is_empty():
			return "—"
		return _nom_evenement_manette(_evenement_manette(specs[0]))
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			if e.physical_keycode != 0:
				# 🎮 Touche repérée par sa position : on affiche ce qui est écrit dessus sur ce clavier
				var local: int = DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode)
				return _nom_de_touche(OS.get_keycode_string((local if local != 0 else int(e.physical_keycode)) as Key)) # (0 : le système ne sait pas)
			return _nom_de_touche(OS.get_keycode_string(e.keycode)) # 🎮 touche repérée par sa lettre (la garde : M, en AZERTY comme en QWERTY)
	return "—"


## 🎮 Godot nomme les touches en anglais
func _nom_de_touche(anglais: String) -> String:
	return String(NOMS_TOUCHES.get(anglais, anglais))


func _nom_evenement_manette(e: InputEvent) -> String:
	if e is InputEventJoypadButton:
		return String(NOMS_BOUTONS.get(e.button_index, "Bouton %d" % e.button_index))
	if e is InputEventJoypadMotion:
		var noms := {0: ["Stick G gauche", "Stick G droite"], 1: ["Stick G haut", "Stick G bas"], 2: ["Stick D gauche", "Stick D droite"], 3: ["Stick D haut", "Stick D bas"], 4: ["LT", "LT"], 5: ["RT", "RT"]}
		var paire: Array = noms.get(e.axis, ["Axe %d -" % e.axis, "Axe %d +" % e.axis])
		return String(paire[1 if e.axis_value > 0.0 else 0])
	return "—"


func _normaliser(texte: String) -> String:
	var t := texte.to_lower()
	for paire in [["à", "a"], ["â", "a"], ["ä", "a"], ["é", "e"], ["è", "e"], ["ê", "e"], ["ë", "e"], ["î", "i"], ["ï", "i"], ["ô", "o"], ["ö", "o"], ["ù", "u"], ["û", "u"], ["ü", "u"], ["ç", "c"], [" ", "_"], ["-", "_"], ["'", "_"]]:
		t = t.replace(paire[0], paire[1])
	return t


# ❤️ --- Mode Survie --------------------------------------------------------------------------
# Un seul combat, sur un terrain au hasard : toi contre trois bots en même temps. Une seule vie
# pour toi, une seule pour chaque bot. Quand un bot tombe, un autre arrive trois secondes plus
# tard : il y en a toujours trois, et ça ne s'arrête que quand tu tombes. Chaque bot éliminé
# te retire 75 points de dégâts. Le score est le temps
# tenu (les bots éliminés sont comptés à côté) ; les cinq meilleurs temps sont gardés. Tes
# réglages (mode, vies, bots…) sont mis de côté pendant la Survie et rendus à la fin.
# Le remplacement des bots est dans scripts/combat/combat.gd (_survie_remplacer).

const SURVIE_BOTS := 3 ## ❤️ bots sur le terrain en même temps
const SURVIE_DELAI := 3.0 ## ❤️ secondes entre la chute d'un bot et l'arrivée du suivant
const SURVIE_SOIN := 75.0 ## 💚 points de dégâts que tu perds à chaque bot éliminé (jamais sous 0)
const SURVIE_NIVEAU := 1 ## ❤️ les bots sont « Facile »…
const SURVIE_NIVEAU_FORT := 2 ## ❤️ … et parfois « Normal »
const SURVIE_CHANCE_FORT := 1.0 / 6.0 ## ❤️ un bot sur six
const SURVIE_RESERVE := 6 ## ❤️ combattants tirés d'avance pour les remplaçants (chargés pendant le combat)
const SURVIE_PIECES_BOT := 2 ## 🪙 par bot éliminé (le temps tenu ne rapporte rien : seulement le record)
const SURVIE_GAIN_MAX := 40 ## 🪙 plafond d'une Survie (pièces, et autant de points de ligue)
const SURVIE_RECORDS_MAX := 5
var survie_actif := false
var survie_temps := 0.0 ## ❤️ secondes tenues dans la Survie en cours (sans la pause ni le « Prêt ? »)
var survie_elimines := 0 ## ❤️ bots éliminés dans la Survie en cours
var survie_reserve: Array[String] = [] ## ❤️ les combattants des remplaçants
var survie_hasard := RandomNumberGenerator.new()
var survie_reglages := {} ## ❤️ tes réglages d'avant la Survie, rendus à la fin
var survie_record := 0.0 ## ❤️ ton meilleur temps, en secondes (enregistré)
var survie_records: Array = [] ## ❤️ {perso, temps, bots, date} : les meilleurs temps (enregistrés)
var survie_a_rouvrir := false ## ❤️ le menu principal rouvre le panneau Survie (fin ou abandon)


## ❤️ Prépare une Survie avec ce combattant et lance le combat
func survie_commencer(perso: String) -> void:
	survie_preparer(perso, randi())
	lancer(SCENE_COMBAT)


## ❤️ Met tes réglages de côté, règle le match type Survie et tire le terrain, les trois premiers
## bots et la réserve (sans rien lancer) ; la graine rend les tirages rejouables par les tests
func survie_preparer(perso: String, graine: int) -> void:
	if not survie_actif:
		survie_reglages = {"vies": vies, "mode_jeu": mode_jeu, "nombre_joueurs": nombre_joueurs, "joueur2_actif": joueur2_actif,
			"equipes": equipes, "joueur1": joueur1, "terrain": terrain, "niveaux_bots": niveaux_bots.duplicate(), "choix_bots": choix_bots.duplicate()}
	survie_actif = true
	survie_temps = 0.0
	survie_elimines = 0
	survie_hasard.seed = graine
	joueur1 = perso if est_debloque(perso) else GRATUITS[0]
	joueur2_actif = false
	equipes = false
	mode_jeu = 0
	vies = 1
	nombre_joueurs = 1 + SURVIE_BOTS
	en_ligne = false
	var terrains := terrains_disponibles()
	terrain = terrains[survie_hasard.randi_range(0, terrains.size() - 1)] if not terrains.is_empty() else terrain_jouable("terrain_de_base")
	# ❤️ Trois bots tous différents, puis la réserve (différente aussi, tant qu'il y a assez de combattants)
	var sac := personnages_disponibles()
	sac.erase(joueur1)
	var tires: Array[String] = []
	while tires.size() < SURVIE_BOTS + SURVIE_RESERVE and not sac.is_empty():
		tires.append(sac.pop_at(survie_hasard.randi_range(0, sac.size() - 1)))
	while tires.size() < SURVIE_BOTS:
		tires.append(joueur1) # (presque aucun combattant dans le jeu : contre soi-même)
	pnjs.assign(tires.slice(0, SURVIE_BOTS))
	survie_reserve.assign(tires.slice(SURVIE_BOTS))
	for b in SURVIE_BOTS:
		niveaux_bots[b] = survie_tirer_niveau()
		choix_bots[b] = pnjs[b]


## ❤️ Le niveau d'un bot : Facile, et une fois sur six Normal
func survie_tirer_niveau() -> int:
	return SURVIE_NIVEAU_FORT if survie_hasard.randf() < SURVIE_CHANCE_FORT else SURVIE_NIVEAU


## ❤️ Le combattant d'un remplaçant : pris parmi « possibles » (ceux déjà chargés), en évitant ceux
## qui sont sur le terrain ; "" s'il n'y en a aucun
func survie_tirer_remplacant(possibles: Array[String], presents: Array[String]) -> String:
	var sac: Array[String] = []
	for id in possibles:
		if not presents.has(id):
			sac.append(id)
	if sac.is_empty():
		return ""
	return sac[survie_hasard.randi_range(0, sac.size() - 1)]


## 🪙 Ce que rapporte une Survie : deux pièces par bot éliminé, 40 au plus (le temps tenu ne rapporte rien)
func survie_gain(_temps: float, bots: int) -> int:
	return mini(maxi(bots, 0) * SURVIE_PIECES_BOT, SURVIE_GAIN_MAX)


## ❤️ Tu es tombé : pièces et points de ligue donnés, temps noté. Renvoie {pieces, xp, niveau
## (nouveau palier de ligue ou 0), temps, bots, record (place 1 à 5 ou 0), meilleur (nouveau record)}
func survie_resultat() -> Dictionary:
	var r := {"pieces": 0, "xp": 0, "niveau": 0, "temps": survie_temps, "bots": survie_elimines, "record": 0, "meilleur": false}
	if not survie_actif:
		return r
	r["pieces"] = survie_gain(survie_temps, survie_elimines)
	r["xp"] = r["pieces"]
	r["meilleur"] = survie_temps > survie_record + 0.05
	r["record"] = survie_noter_record(joueur1, survie_temps, survie_elimines)
	gagner_pieces(int(r["pieces"]))
	r["niveau"] = gagner_xp(int(r["xp"]))
	return r


## ❤️ Garde ce temps s'il est parmi les cinq meilleurs ; renvoie sa place (1 = le meilleur), ou 0
func survie_noter_record(perso: String, temps: float, bots: int) -> int:
	var entree := {"perso": perso, "temps": snappedf(temps, 0.1), "bots": bots, "date": Time.get_date_string_from_system()}
	survie_record = maxf(survie_record, float(entree["temps"]))
	# ❤️ Rangé du plus long au plus court ; à temps égal, le plus ancien reste devant
	var place := 1
	for r: Dictionary in survie_records:
		if float(r.get("temps", 0.0)) >= float(entree["temps"]):
			place += 1
	survie_records.insert(place - 1, entree)
	if survie_records.size() > SURVIE_RECORDS_MAX:
		survie_records.resize(SURVIE_RECORDS_MAX)
	_sauver_reglages()
	return place if place <= SURVIE_RECORDS_MAX else 0


## ❤️ Fin de la Survie (tombé ou abandon) : tes réglages d'avant sont rendus. Un abandon ne note rien.
func survie_terminer() -> void:
	if not survie_actif:
		return
	survie_actif = false
	for cle in ["vies", "mode_jeu", "nombre_joueurs", "joueur2_actif", "equipes", "joueur1", "terrain"]:
		set(cle, survie_reglages[cle])
	niveaux_bots.assign(survie_reglages["niveaux_bots"])
	choix_bots.assign(survie_reglages["choix_bots"])
	survie_reglages = {}
	survie_reserve = []
	_sauver_reglages()


## ❤️ Pendant une Survie, ce sont TES réglages d'avant qui sont gardés sur le disque (comme en Arcade)
func survie_ecrire_reglages(reglages: ConfigFile) -> void:
	reglages.set_value("jeu", "vies", survie_reglages["vies"])
	reglages.set_value("jeu", "mode_jeu", survie_reglages["mode_jeu"])
	reglages.set_value("partie", "nombre_joueurs", survie_reglages["nombre_joueurs"])
	reglages.set_value("partie", "joueur2_actif", survie_reglages["joueur2_actif"])
	reglages.set_value("partie", "equipes", survie_reglages["equipes"])
	reglages.set_value("partie", "joueur1", survie_reglages["joueur1"])
	for b in 3:
		reglages.set_value("partie", "niveau_bot_%d" % (b + 1), survie_reglages["niveaux_bots"][b])
		reglages.set_value("partie", "choix_bot_%d" % (b + 1), survie_reglages["choix_bots"][b])


## ⏱️ Le chrono de la Survie : « 0:48 », « 2:05 »
func survie_chrono(secondes: float) -> String:
	var total := floori(maxf(secondes, 0.0))
	return "%d:%02d" % [floori(total / 60.0), total % 60]


## ❤️ « 1 bot éliminé », « 7 bots éliminés »
func survie_texte_bots(n: int) -> String:
	return "%d bot%s éliminé%s" % [n, "s" if n > 1 else "", "s" if n > 1 else ""]
