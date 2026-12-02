extends Node
## 🔊 Effets sonores (autoload « Sons ») : chaque son est joué par Sons.jouer("nom") et passe
## par le bus « Effets » (réglage « Volume des effets » dans les paramètres).
## Deux sources, dans l'ordre :
##  1. un fichier sons/<nom>.wav (ou .ogg, .mp3) déposé par l'auteur du jeu : il remplace
##     le son fabriqué du même nom (la liste des noms est dans sons/noms_des_sons.txt) ;
##  2. sinon, un son fabriqué par code au lancement (sinus glissants, bruit filtré,
##     enveloppes), dans un fil à part pour ne pas figer le jeu.
##
## Sons disponibles (voir RECETTES) : saut, atterrissage, swing, special, coup_leger,
## coup_fort, ejection, ko, eau, gling (gel), splash (bombe gluante), eclat_glace,
## ramasser, lancer, poser, bouclier, bloque, plume, ancre, zap, sablier, potion,
## projectile, objet_tombe, ultime_pret, ultime, pret, partez, fin, victoire, defaite,
## curseur, valider, retour, pause.

const TAUX := 22050 ## 🔊 échantillons par seconde (suffisant pour des bruitages)
const NB_LECTEURS := 12
const BUS := "Effets"
## 🔊 Dossier des bruitages de l'auteur : sons/<nom>.wav, .ogg ou .mp3 (nom en minuscules)
const DOSSIER_FICHIERS := "res://sons/"
## 🔊 Réglage de volume des fichiers de l'auteur : sons/volumes.cfg, section [volumes],
## une ligne « nom = décibels » par son (négatif = plus doux) ; « tous » vaut pour tous
const FICHIER_VOLUMES := "res://sons/volumes.cfg"
## 🔊 Les fichiers de l'auteur sont souvent plus forts que les sons fabriqués : ils
## jouent au volume de base du son qu'ils remplacent (VOLUMES), moins ceci
const VOLUME_FICHIERS := -9.0
## 🔊 Autres noms acceptés pour les fichiers (noms des objets, mots courants) -> nom du son
const ALIAS := {
	# 🔊 Pour l'auteur, « attaque basique » = le coup léger reçu, « attaque spéciale » = le coup fort
	"attaque_basique": "coup_leger", "attaque": "coup_leger", "attaque_speciale": "coup_fort", "attaque_spe": "coup_fort",
	"coup": "coup_leger", "petit_coup": "coup_leger", "gros_coup": "coup_fort", "impact": "coup_fort",
	"mort": "ko", "vie_perdue": "ko", "plouf": "eau", "lac": "eau",
	"bombe": "splash", "bombe_slime": "splash", "bombe_gluante": "splash", "colle": "splash",
	"pierre_glace": "gling", "glace": "gling", "gel": "gling", "gele": "gling",
	"bouclier_cristal": "bouclier", "bloquer": "bloque", "plume_vent": "plume", "vent": "plume",
	"lanterne": "zap", "lanterne_anguille": "zap", "eclair": "zap", "potion_slime": "potion", "soin": "potion",
	"objet": "objet_tombe", "ramassage": "ramasser", "jet": "lancer",
	"ultime_prete": "ultime_pret", "jauge_pleine": "ultime_pret",
	"menu": "curseur", "selection": "curseur", "ok": "valider", "annuler": "retour",
	"gagne": "victoire", "perdu": "defaite", "depart": "partez", "go": "partez",
	"feu": "projectile_demon_du_feu", "boule_de_feu": "projectile_demon_du_feu", "flamme": "projectile_demon_du_feu", "fireball": "projectile_demon_du_feu",
	# 🔊 Mots anglais courants des sites de bruitages (et quelques fautes de frappe vues)
	"jump": "saut", "land": "atterrissage", "landing": "atterrissage", "thud": "atterrissage", "thud_impact": "atterrissage",
	"punch": "coup_leger", "punsh": "coup_leger", "hit": "coup_leger", "light_hit": "coup_leger",
	"heavy_punch": "coup_fort", "punsh_lourd": "coup_fort", "punch_lourd": "coup_fort", "heavy_hit": "coup_fort", "big_hit": "coup_fort",
	"whoosh": "swing", "woosh": "swing", "magic_whoosh": "special", "magique_woosh": "special", "magic": "special", "magie": "special",
	"fly": "ejection", "fly_away": "ejection", "power_up": "ultime", "powerup": "ultime", "chime": "ultime_pret", "jauge": "ultime_pret", "charge": "ultime_pret",
	"ice_freeze": "gling", "freeze": "gling", "ice": "gling", "ice_shatter": "eclat_glace", "shatter": "eclat_glace",
	"gong": "fin", "gong_end": "fin", "end": "fin", "win": "victoire", "victory": "victoire", "lose": "defaite", "loss": "defaite", "game_over": "defaite",
	"start": "partez", "strart": "partez", "ready": "pret", "countdown": "pret",
	"select": "valider", "confirm": "valider", "hover": "curseur", "move": "curseur", "cursor": "curseur", "tick": "curseur", "back": "retour", "cancel": "retour",
	"elimination": "ko", "elemination": "ko", "death": "ko", "explosion": "ko", "water": "eau", 
	"pickup": "ramasser", "pick_up": "ramasser", "throw": "lancer", "drop": "objet_tombe", "place": "poser",
	"shield": "bouclier", "glass_break": "bloque", "break": "bloque", "wind": "plume", "gust": "plume", "anchor": "ancre", "clank": "ancre",
	"hourglass": "sablier", "slow": "sablier", "slow_motion": "sablier", "drink": "potion", "heal": "potion", "electric": "zap", "electric_zap": "zap", "shock": "zap",
	"electrique": "zap", "electrique_zap": "zap", "bouclier_casser": "bloque", "bouclier_casse": "bloque", "bouclier_brise": "bloque", "casser": "bloque",
}
## 🔊 Sons propres à un personnage, sans version fabriquée : « projectile_<id> » (sinon
## le son « projectile » commun). Les ids : petit_cube, sylvain, mere_gertrude, nadir,
## demon_du_feu, roi_demon, obstinate
const PREFIXES_LIBRES := ["projectile_"]
## 🔊 Volume de base de chaque son, en décibels (0 = tel quel)
const VOLUMES := {
	"saut": -10.0, "atterrissage": -12.0, "swing": -14.0, "special": -10.0,
	"coup_leger": -6.0, "coup_fort": -3.0, "ejection": -6.0, "ko": 0.0, "eau": -8.0,
	"gling": -4.0, "splash": -4.0, "eclat_glace": -8.0, "ramasser": -8.0, "lancer": -10.0,
	"poser": -10.0, "bouclier": -6.0, "bloque": -4.0, "plume": -8.0, "ancre": -4.0,
	"zap": -6.0, "sablier": -6.0, "potion": -8.0, "projectile": -9.0, "objet_tombe": -12.0,
	"ultime_pret": -9.0, "ultime": 0.0, "pret": -10.0, "partez": -8.0, "fin": -2.0,
	"victoire": -6.0, "defaite": -8.0, "curseur": -22.0, "valider": -16.0, "retour": -16.0,
	"pause": -14.0,
}

var sons := {} ## nom -> AudioStream : fichiers de l'auteur d'abord, sons fabriqués ensuite
var fichiers := {} ## 🔊 nom -> AudioStream chargé depuis sons/
var volumes_fichiers := {} ## 🔊 nom -> décibels en plus, d'après sons/volumes.cfg
var pret := false ## 🔊 true quand tous les sons sont fabriqués
var lecteurs: Array[AudioStreamPlayer] = []
var prochain := 0
var fil: Thread = null
var generateur := RandomNumberGenerator.new() ## 🔊 bruit reproductible


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # 🔊 les menus en pause ont aussi leurs sons
	for i in NB_LECTEURS:
		var lecteur := AudioStreamPlayer.new()
		lecteur.name = "Lecteur%d" % (i + 1)
		lecteur.bus = BUS
		add_child(lecteur)
		lecteurs.append(lecteur)
	_charger_fichiers()
	sons = fichiers.duplicate()
	if OS.has_feature("web"):
		_fabriquer_tout() # 🌐 pas de fil d'exécution dans le navigateur : on fabrique tout de suite
	else:
		fil = Thread.new()
		fil.start(_fabriquer_tout)


## 🔊 Les bruitages déposés dans sons/ : le nom du fichier (sans extension, en minuscules)
## doit être l'un des noms de VOLUMES. Rien d'obligatoire : ce qui manque est fabriqué.
func _charger_fichiers() -> void:
	var dossier := DirAccess.open(DOSSIER_FICHIERS)
	if dossier == null:
		return
	var inconnus: Array[String] = []
	dossier.list_dir_begin()
	var fichier := dossier.get_next()
	while fichier != "":
		var nom := fichier.trim_suffix(".import").trim_suffix(".remap")
		if nom.get_extension().to_lower() in ["wav", "ogg", "mp3"]:
			var cle := _normaliser(nom.get_basename())
			cle = String(ALIAS.get(cle, cle))
			if not VOLUMES.has(cle) and not _nom_libre(cle):
				inconnus.append(nom)
			elif not fichiers.has(cle):
				var flux: AudioStream = load(DOSSIER_FICHIERS + nom)
				if flux != null:
					fichiers[cle] = flux
		fichier = dossier.get_next()
	dossier.list_dir_end()
	if not fichiers.is_empty():
		print("🔊 Bruitages chargés depuis sons/ : ", ", ".join(fichiers.keys()))
	if not inconnus.is_empty():
		push_warning("🔊 Fichiers de sons/ ignorés (nom inconnu, voir sons/noms_des_sons.txt) : " + ", ".join(inconnus))
	# 🔊 Réglages de volume de l'auteur
	var reglages := ConfigFile.new()
	if reglages.load(FICHIER_VOLUMES) == OK and reglages.has_section("volumes"):
		for cle in reglages.get_section_keys("volumes"):
			volumes_fichiers[_normaliser(cle)] = float(reglages.get_value("volumes", cle, 0.0))


func _nom_libre(cle: String) -> bool:
	for prefixe in PREFIXES_LIBRES:
		if cle.begins_with(prefixe) and cle.length() > prefixe.length():
			return true
	return false


## 🔊 Joue « nom » s'il existe (fichier propre à un personnage), sinon « repli »
func jouer_ou(nom: String, repli: String, volume_db := 0.0, variation := 0.06) -> void:
	jouer(nom if sons.has(nom) else repli, volume_db, variation)


## 🔊 « Bombe Slime.mp3 » -> « bombe_slime » : minuscules, sans accents, espaces et tirets en _
func _normaliser(texte: String) -> String:
	var t := texte.to_lower().strip_edges()
	for paire in [["à", "a"], ["â", "a"], ["é", "e"], ["è", "e"], ["ê", "e"], ["ë", "e"], ["î", "i"], ["ï", "i"], ["ô", "o"], ["ù", "u"], ["û", "u"], ["ç", "c"], [" ", "_"], ["-", "_"], ["'", "_"]]:
		t = t.replace(paire[0], paire[1])
	return t


func _exit_tree() -> void:
	if fil != null and fil.is_started():
		fil.wait_to_finish()
		fil = null


## 🔊 Joue un son par son nom, avec une petite variation de hauteur pour ne pas lasser.
## Ignoré si le son n'existe pas (ou n'est pas encore fabriqué).
func jouer(nom: String, volume_db := 0.0, variation := 0.06) -> void:
	if not sons.has(nom):
		return
	# 🌐 En ligne, l'hôte fait rejouer chez l'invité les sons du combat (pas ceux des écrans)
	if Partie.reseau != null and Partie.reseau.hote_en_match() and not nom in Partie.reseau.SONS_LOCAUX:
		Partie.reseau.effet("son", [nom, volume_db])
	var lecteur: AudioStreamPlayer = null
	for i in NB_LECTEURS:
		var candidat: AudioStreamPlayer = lecteurs[(prochain + i) % NB_LECTEURS]
		if not candidat.playing:
			lecteur = candidat
			prochain = (prochain + i + 1) % NB_LECTEURS
			break
	if lecteur == null:
		# 🔊 Tout le monde joue : on coupe le plus ancien
		lecteur = lecteurs[prochain]
		prochain = (prochain + 1) % NB_LECTEURS
	lecteur.stream = sons[nom]
	# 🔊 Volume de base du son, ou de sa famille (« projectile_x » -> « projectile »)
	lecteur.volume_db = float(VOLUMES.get(nom, VOLUMES.get(nom.get_slice("_", 0), 0.0))) + volume_db
	if fichiers.has(nom):
		# 🔊 Fichier de l'auteur : un peu plus doux, plus ses réglages de sons/volumes.cfg
		lecteur.volume_db += VOLUME_FICHIERS + float(volumes_fichiers.get("tous", 0.0)) + float(volumes_fichiers.get(nom, 0.0))
	# 🔊 Un vrai enregistrement garde sa hauteur ; les sons fabriqués varient un peu
	lecteur.pitch_scale = 1.0 if fichiers.has(nom) else 1.0 + randf_range(-variation, variation)
	lecteur.play()


# 🔊 --- Fabrication -------------------------------------------------------------------

func _fabriquer_tout() -> void:
	generateur.seed = 20261105
	var resultat := {}
	for nom in VOLUMES:
		resultat[nom] = _vers_wav(_fabriquer(nom))
	_recevoir.call_deferred(resultat)


func _recevoir(resultat: Dictionary) -> void:
	for nom in resultat:
		if not fichiers.has(nom):
			sons[nom] = resultat[nom]
	pret = true
	if fil != null:
		fil.wait_to_finish()
		fil = null


## 🔊 La recette de chaque son
func _fabriquer(nom: String) -> PackedFloat32Array:
	match nom:
		"saut":
			return _env(_ton(0.18, 320.0, 760.0, 0.3), 0.005, 0.07)
		"atterrissage":
			return _melange([[_env(_passe_bas(_bruit(0.12), 500.0, 200.0), 0.002, 0.04), 0.7], [_env(_ton(0.12, 130.0, 60.0), 0.002, 0.05), 0.8]])
		"swing":
			return _env(_passe_haut(_passe_bas(_bruit(0.14), 1200.0, 3500.0), 500.0), 0.03, 0.05)
		"special":
			return _melange([[_env(_passe_bas(_bruit(0.28), 600.0, 3200.0), 0.05, 0.1), 0.8], [_env(_ton(0.28, 240.0, 620.0, 0.2), 0.03, 0.1), 0.35]])
		"coup_leger":
			return _melange([[_env(_passe_bas(_bruit(0.15), 1800.0, 300.0), 0.002, 0.05), 0.9], [_env(_ton(0.15, 220.0, 80.0), 0.002, 0.06), 0.8]])
		"coup_fort":
			return _distordre(_melange([[_env(_passe_bas(_bruit(0.32), 2600.0, 200.0), 0.002, 0.09), 1.0], [_env(_ton(0.32, 160.0, 40.0, 0.3), 0.002, 0.12), 1.0]]), 2.5)
		"ejection":
			return _env(_passe_haut(_passe_bas(_bruit(0.5), 3200.0, 700.0), 250.0), 0.06, 0.18)
		"ko":
			return _distordre(_melange([
				[_env(_ton(0.9, 110.0, 32.0, 0.3), 0.003, 0.35), 1.0],
				[_env(_passe_bas(_bruit(0.9), 400.0, 120.0), 0.003, 0.3), 0.8],
				[_env(_passe_haut(_bruit(0.06), 2500.0), 0.001, 0.02), 0.6],
			]), 3.0)
		"eau":
			return _melange([[_env(_passe_bas(_bruit(0.4), 2600.0, 500.0), 0.01, 0.12), 0.8], [_env(_ton(0.3, 420.0, 110.0), 0.01, 0.1), 0.5]])
		"gling":
			# 🧊 Petite note d'attaque puis une cloche cristalline qui résonne
			var cloche := _melange([
				[_env(_ton(0.7, 1980.0, 1980.0), 0.002, 0.22), 0.6],
				[_env(_ton(0.7, 1980.0 * 2.76, 1980.0 * 2.76), 0.002, 0.12), 0.25],
				[_env(_ton(0.7, 1980.0 * 5.4, 1980.0 * 5.4), 0.002, 0.05), 0.12],
			])
			return _melange([[_env(_ton(0.08, 1320.0, 1480.0), 0.002, 0.03), 0.6], [_decaler(cloche, 0.06), 1.0], [_env(_passe_haut(_bruit(0.03), 5000.0), 0.001, 0.01), 0.3]])
		"splash":
			# 🟢 Flaque gluante : claquement mouillé, « blob » grave et quelques gouttes
			var gouttes := _melange([
				[_decaler(_env(_ton(0.05, 1200.0, 900.0), 0.002, 0.02), 0.16), 0.4],
				[_decaler(_env(_ton(0.05, 1500.0, 1100.0), 0.002, 0.02), 0.26), 0.3],
				[_decaler(_env(_ton(0.05, 1000.0, 760.0), 0.002, 0.02), 0.34), 0.35],
			])
			return _melange([[_env(_passe_bas(_bruit(0.5), 1400.0, 250.0), 0.004, 0.14), 0.9], [_env(_ton(0.3, 380.0, 90.0, 0.2), 0.004, 0.1), 0.7], [gouttes, 1.0]])
		"eclat_glace":
			return _melange([[_env(_passe_haut(_bruit(0.3), 3000.0), 0.002, 0.08), 0.7], [_env(_ton(0.25, 2600.0, 1900.0), 0.002, 0.07), 0.3]])
		"ramasser":
			return _concat([_env(_ton(0.09, 660.0, 660.0, 0.4), 0.003, 0.05), _env(_ton(0.14, 990.0, 990.0, 0.4), 0.003, 0.07)])
		"lancer":
			return _env(_passe_bas(_bruit(0.25), 2200.0, 500.0), 0.02, 0.08)
		"poser":
			return _melange([[_env(_ton(0.15, 180.0, 120.0), 0.002, 0.05), 0.7], [_env(_ton(0.12, 1250.0, 1250.0), 0.001, 0.03), 0.3], [_env(_bruit(0.04), 0.001, 0.015), 0.4]])
		"bouclier":
			# 💎 Accord cristallin qui s'installe puis scintille
			return _tremolo(_melange([
				[_env(_ton(0.6, 880.0, 880.0), 0.05, 0.25), 0.5],
				[_env(_ton(0.6, 1108.0, 1108.0), 0.05, 0.25), 0.4],
				[_env(_ton(0.6, 1318.0, 1318.0), 0.05, 0.25), 0.4],
				[_env(_ton(0.6, 2636.0, 2636.0), 0.05, 0.15), 0.15],
			]), 12.0, 0.3)
		"bloque":
			return _melange([[_env(_passe_haut(_bruit(0.4), 2200.0), 0.002, 0.07), 0.8], [_env(_ton(0.4, 3100.0, 2900.0), 0.002, 0.12), 0.35], [_env(_ton(0.2, 150.0, 70.0), 0.002, 0.07), 0.6]])
		"plume":
			return _env(_passe_bas(_bruit(0.7), 500.0, 1200.0), 0.25, 0.2)
		"ancre":
			return _melange([[_env(_ton(0.5, 95.0, 70.0, 0.3), 0.002, 0.18), 0.9], [_env(_ton(0.5, 1150.0, 1120.0), 0.001, 0.12), 0.35], [_env(_ton(0.5, 1740.0, 1700.0), 0.001, 0.08), 0.2], [_env(_bruit(0.05), 0.001, 0.02), 0.5]])
		"zap":
			return _tremolo(_env(_melange([[_passe_haut(_bruit(0.22), 1500.0), 0.8], [_ton(0.22, 90.0, 70.0, 0.9), 0.5]]), 0.003, 0.08), 55.0, 0.9)
		"sablier":
			return _env(_ton(0.8, 640.0, 150.0, 0.2, 6.0, 0.03), 0.02, 0.35)
		"potion":
			return _concat([_env(_ton(0.1, 523.0, 523.0, 0.2), 0.005, 0.06), _env(_ton(0.1, 659.0, 659.0, 0.2), 0.005, 0.06), _env(_ton(0.25, 784.0, 784.0, 0.2), 0.005, 0.12)])
		"projectile":
			return _melange([[_env(_passe_bas(_bruit(0.25), 1900.0, 400.0), 0.01, 0.09), 0.8], [_env(_ton(0.25, 520.0, 200.0), 0.01, 0.08), 0.4]])
		"objet_tombe":
			return _env(_ton(0.5, 1500.0, 600.0, 0.0, 9.0, 0.02), 0.05, 0.2)
		"ultime_pret":
			return _concat([_env(_ton(0.12, 880.0, 880.0, 0.3), 0.005, 0.08), _env(_ton(0.4, 1320.0, 1320.0, 0.3), 0.005, 0.18)])
		"ultime":
			return _distordre(_melange([
				[_env(_passe_bas(_bruit(1.0), 4000.0, 150.0), 0.01, 0.3), 1.0],
				[_env(_ton(1.0, 240.0, 45.0, 0.4), 0.01, 0.35), 1.0],
				[_env(_ton(1.0, 1760.0, 1700.0), 0.005, 0.25), 0.25],
			]), 2.5)
		"pret":
			return _env(_ton(0.25, 660.0, 660.0, 0.35), 0.005, 0.12)
		"partez":
			return _env(_ton(0.45, 990.0, 990.0, 0.35), 0.005, 0.2)
		"fin":
			# 🔔 Gong : partiels graves qui durent, frappe bruyante au départ
			return _melange([
				[_env(_ton(0.9, 220.0, 220.0), 0.005, 0.4), 0.7],
				[_env(_ton(0.9, 330.0, 330.0), 0.005, 0.3), 0.4],
				[_env(_ton(0.9, 440.0, 440.0), 0.005, 0.25), 0.3],
				[_env(_passe_bas(_bruit(0.1), 3000.0, 800.0), 0.002, 0.03), 0.6],
			])
		"victoire":
			var notes: Array = []
			for f in [523.0, 659.0, 784.0]:
				notes.append(_env(_melange([[_ton(0.15, f, f, 0.25), 0.8], [_ton(0.15, f * 2.0, f * 2.0), 0.2]]), 0.005, 0.08))
			notes.append(_env(_melange([[_ton(0.7, 1047.0, 1047.0, 0.25), 0.8], [_ton(0.7, 2094.0, 2094.0), 0.2]]), 0.005, 0.3))
			return _concat(notes)
		"defaite":
			var notes: Array = []
			for f in [392.0, 349.0, 311.0]:
				notes.append(_env(_ton(0.25, f, f, 0.2), 0.01, 0.12))
			notes.append(_env(_ton(0.6, 262.0, 262.0, 0.2), 0.01, 0.3))
			return _concat(notes)
		"curseur":
			return _env(_passe_bas(_ton(0.05, 520.0, 520.0), 1200.0), 0.003, 0.018)
		"valider":
			return _concat([_env(_ton(0.07, 880.0, 880.0, 0.3), 0.003, 0.04), _env(_ton(0.12, 1320.0, 1320.0, 0.3), 0.003, 0.06)])
		"retour":
			return _concat([_env(_ton(0.07, 660.0, 660.0, 0.3), 0.003, 0.04), _env(_ton(0.12, 440.0, 440.0, 0.3), 0.003, 0.06)])
		"pause":
			return _concat([_env(_ton(0.08, 440.0, 440.0, 0.3), 0.003, 0.05), _env(_ton(0.14, 330.0, 330.0, 0.3), 0.003, 0.07)])
	return _silence(0.05)


# 🔊 --- Briques de synthèse (tableaux d'échantillons entre -1 et 1) -------------------

func _n(duree: float) -> int:
	return maxi(1, int(duree * TAUX))


func _silence(duree: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(_n(duree))
	return a


## 🔊 Sinus qui glisse de f0 à f1 (glissement exponentiel) ; forme > 0 le rapproche d'un
## carré (plus d'harmoniques) ; vibrato_hz / vibrato ajoutent un tremblement de hauteur
func _ton(duree: float, f0: float, f1: float, forme := 0.0, vibrato_hz := 0.0, vibrato := 0.0) -> PackedFloat32Array:
	var n := _n(duree)
	var a := PackedFloat32Array()
	a.resize(n)
	var phase := 0.0
	var rapport := f1 / f0
	for i in n:
		var t := float(i) / float(n)
		var f := f0 * pow(rapport, t)
		if vibrato_hz > 0.0:
			f *= 1.0 + vibrato * sin(TAU * vibrato_hz * float(i) / TAUX)
		phase += TAU * f / TAUX
		var v := sin(phase)
		if forme > 0.0:
			v = lerpf(v, signf(v) * 0.8, forme)
		a[i] = v
	return a


func _bruit(duree: float) -> PackedFloat32Array:
	var n := _n(duree)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		a[i] = generateur.randf_range(-1.0, 1.0)
	return a


## 🔊 Filtre passe-bas à un pôle dont la coupure glisse de c0 à c1 (Hz)
func _passe_bas(a: PackedFloat32Array, c0: float, c1: float = -1.0) -> PackedFloat32Array:
	if c1 < 0.0:
		c1 = c0
	var n := a.size()
	var r := PackedFloat32Array()
	r.resize(n)
	var y := 0.0
	var rapport := c1 / c0
	for i in n:
		var c := c0 * pow(rapport, float(i) / float(n))
		var k := 1.0 - exp(-TAU * c / TAUX)
		y += k * (a[i] - y)
		r[i] = y
	return r


func _passe_haut(a: PackedFloat32Array, coupure: float) -> PackedFloat32Array:
	var bas := _passe_bas(a, coupure)
	var r := PackedFloat32Array()
	r.resize(a.size())
	for i in a.size():
		r[i] = a[i] - bas[i]
	return r


## 🔊 Enveloppe : montée linéaire pendant « attaque » s, puis descente exponentielle de
## constante « decroissance » s (le son est coupé proprement à la fin)
func _env(a: PackedFloat32Array, attaque: float, decroissance: float) -> PackedFloat32Array:
	var n := a.size()
	var r := PackedFloat32Array()
	r.resize(n)
	var n_attaque := maxi(1, int(attaque * TAUX))
	var fin := 1.0 / maxf(1.0, float(n) * 0.04) # 🔊 petit fondu final contre les clics
	for i in n:
		var t := float(i) / TAUX
		var g := minf(1.0, float(i) / float(n_attaque))
		if i >= n_attaque:
			g *= exp(-(t - attaque) / decroissance)
		g *= minf(1.0, float(n - 1 - i) * fin)
		r[i] = a[i] * g
	return r


## 🔊 Somme de [tableau, gain] ; la longueur est celle du plus long
func _melange(parts: Array) -> PackedFloat32Array:
	var n := 0
	for p in parts:
		n = maxi(n, (p[0] as PackedFloat32Array).size())
	var r := PackedFloat32Array()
	r.resize(n)
	for p in parts:
		var a: PackedFloat32Array = p[0]
		var g: float = p[1]
		for i in a.size():
			r[i] += a[i] * g
	return r


func _concat(parts: Array) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for p in parts:
		r.append_array(p)
	return r


## 🔊 Décale le son de « debut » secondes (silence devant)
func _decaler(a: PackedFloat32Array, debut: float) -> PackedFloat32Array:
	var r := _silence(debut)
	r.append_array(a)
	return r


## 🔊 Saturation douce : écrase les crêtes, le son devient plus gras
func _distordre(a: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(a.size())
	var norme := tanh(gain)
	for i in a.size():
		r[i] = tanh(a[i] * gain) / norme
	return r


## 🔊 Tremblement de volume (hz, profondeur de 0 à 1)
func _tremolo(a: PackedFloat32Array, hz: float, profondeur: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(a.size())
	for i in a.size():
		r[i] = a[i] * (1.0 - profondeur * 0.5 * (1.0 + sin(TAU * hz * float(i) / TAUX)))
	return r


## 🔊 Tableau de flottants -> flux WAV 16 bits mono, normalisé à -1 dB
func _vers_wav(echantillons: PackedFloat32Array) -> AudioStreamWAV:
	var crete := 0.0
	for v in echantillons:
		crete = maxf(crete, absf(v))
	var gain := 0.89 / crete if crete > 0.0 else 1.0
	var octets := PackedByteArray()
	octets.resize(echantillons.size() * 2)
	for i in echantillons.size():
		octets.encode_s16(i * 2, int(clampf(echantillons[i] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAUX
	wav.stereo = false
	wav.data = octets
	return wav
