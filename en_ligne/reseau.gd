extends Node
## 🌐 Jeu en ligne sans serveur. Deux façons de se relier :
## - 🏷️ par un code de 5 signes (partie privée) ou au hasard (matching) : le rendez-vous passe par
##   une base Firebase gratuite (voir plus bas), puis la liaison est directe, de PC à PC (WebRTC
##   avec les relais STUN gratuits de Google, qui passent les box) ;
## - 🔑 par un code de 7 signes (l'adresse déguisée) sur le même Wi-Fi, ou avec Radmin VPN (ENet).
## L'hôte fait tourner le vrai combat. L'invité lui envoie ses touches à chaque tic de physique
## et reçoit en retour l'état de tout (combattants, objets, projectiles, chrono) plus les
## « effets » (sons, secousses, chiffres de dégâts, fin du match), qu'il rejoue sur des miroirs :
## les mêmes scènes, sans physique ni entrées, dont on écrit les champs reçus.
## Créé par Partie au lancement (Partie.reseau) : le chemin /root/Partie/Reseau est le même sur
## les deux machines, ce que les RPC exigent.

signal connecte
signal deconnecte(raison: String)
signal salon_change
signal demarrage
signal texte_pret(texte: String) ## 🌍 WebRTC sans salon (tests) : l'invitation (hôte) ou la réponse (invité) est prête
signal webrtc_etat(message: String) ## 🌍 WebRTC : où en est la liaison, en clair
signal code_pret(code: String) ## 🏷️ hôte : le code de 5 signes à donner est en place
signal salon_etat(message: String) ## 🏷️ salon Firebase : avancement en clair (recherche, attente, arrivée…)

const PORT := 7777
const SCENE_COMBAT := "res://scenes/combat.tscn"
const SCENE_MENU_PRINCIPAL := "res://scenes/menu_principal.tscn"
## 🎮 Les touches envoyées par l'invité, dans l'ordre du tableau (voir Personnage.lire_entrees)
const CLES_ENTREES := ["axe", "haut", "bas", "saut", "bas_appui", "attaque", "special", "ultime", "gauche_appui", "droite_appui", "garde"]
const UNE_FOIS := [3, 4, 5, 6, 7, 8, 9] ## indices des touches « juste pressées » : à ne jamais perdre
## 🔊 Sons que chaque côté joue de lui-même (compte à rebours, écran de fin, menus) : pas renvoyés
const SONS_LOCAUX := ["pret", "partez", "fin", "victoire", "defaite", "valider", "retour", "curseur"]

var actif := false ## une liaison existe (salon ou match)
var est_hote := false
var en_match := false ## un match en ligne est lancé (chargement compris)
var message := "" ## 🌐 raison de la dernière coupure, montrée par le menu principal
var salon := {}
var combat: Node = null ## la scène de combat en cours, des deux côtés
var tick := 0
var entrees_recues: Array = [] ## hôte : file des touches de l'invité
var dernieres_entrees: Array = []
var entrees_total := 0 ## hôte : paquets de touches reçus (pour les tests)
var etats_recus := 0 ## invité : états reçus (pour les tests)
var effets_en_attente: Array = []
const BULLE_EMOTE := preload("res://scripts/combat/bulle_emote.gd") ## 😄 la bulle d'émoji au-dessus d'un combattant
const ATTENTE_EMOTE := 3000 ## ⏱️ ms entre deux émojis d'un même joueur (pas de spam)
const EFFETS_LEGERS := ["son", "chiffre", "etincelles", "secousse", "arret"] ## 🔊 envoyés avec l'état (canal rapide)
var rids := {} ## hôte : nœud (objet, projectile) -> numéro envoyé à l'invité
var prochain_rid := 1
var miroirs := {} ## invité : numéro -> nœud miroir
var reglages_sauves := {} ## invité : ses propres réglages, rendus quand il quitte
# 🌍 Par Internet (WebRTC) : la liaison passe les box grâce aux relais STUN gratuits de Google ;
# il ne reste qu'à échanger deux textes (Discord, WhatsApp…) puisqu'il n'y a pas de serveur
const CONFIG_ICE := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]} # (un seul : la collecte finit plus vite)
const PREFIXE_TEXTE := "RV1" ## en tête des textes échangés
const DELAI_CANDIDATS := 1.5 ## s sans nouvelle adresse trouvée avant de figer le texte
const DELAI_MAX_CANDIDATS := 6.0 ## s au plus pour chercher ses adresses
const DELAI_CONNEXION := 25.0 ## s après l'échange avant d'abandonner
# 🏷️ Salon Firebase (point de rendez-vous gratuit, règles dans en_ligne/regles_firebase.txt) :
# l'hôte y dépose son invitation WebRTC sous un code de 5 signes, l'invité y dépose sa réponse ;
# le match lui-même passe directement d'un PC à l'autre. /attente liste les hôtes qui cherchent
# un joueur au hasard.
const URL_FIREBASE := "https://realms-versus-default-rtdb.europe-west1.firebasedatabase.app"
const ALPHABET_SALON := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" ## pas de 0, O, 1, I
const VERSION_JEU := "1.44" ## les deux joueurs doivent avoir la même (affichée aussi dans le menu et sur le site)
const DELAI_SONDAGE := 2.0 ## s entre deux regards sur la réponse
const DELAI_RAFRAICHIR := 240.0 ## s avant de renouveler l'invitation (les adresses vieillissent)
const DELAI_RESCAN := 8.0 ## s entre deux regards sur la liste d'attente (hôte au hasard)
const DELAI_PRESENCE := 20.0 ## s entre deux « je suis toujours là » dans la liste d'attente
const AGE_MAX_PRESENCE := 75.0 ## s sans ce signe : l'hôte est parti (jeu fermé, onglet fermé), on ne l'essaie plus
const DUREE_ECART := 90.0 ## s pendant lesquelles un hôte qui n'a pas marché n'est plus essayé
const DUREE_ECART_VERSION := 600.0 ## s : pareil pour un hôte qui n'a pas la même version du jeu
const AGE_RENOUVEAU_SALON := 3000.0 ## s : au hasard, nouveau salon avant que le mien soit « périmé » (AGE_MAX_SALON)
const AGE_MAX_ATTENTE := 600.0 ## s : un hôte en attente plus vieux est un fantôme (il renouvelle toutes les 4 min)
const DELAI_HTTP := 15.0
const AGE_MAX_SALON := 3600.0 ## s : un salon plus vieux est périmé (l'hôte a planté) : effacé par qui le trouve
const AGE_MENAGE := 7.0 * 24.0 * 3600.0 ## s : au-delà, les salons abandonnés sont balayés à l'ouverture
var webrtc := false ## la liaison en cours passe par WebRTC (sinon ENet : Wi-Fi / Radmin)
var connexion_rtc: WebRTCPeerConnection = null
var pair_rtc: WebRTCMultiplayerPeer = null
var sdp_local := {} ## {"t": "offer" ou "answer", "s": description}
var candidats_locaux: Array = [] ## [[media, index, nom]] : les adresses par lesquelles on peut me joindre
var description_distante_posee := false
var texte_emis := false
var chrono_candidats := 0.0
var dernier_candidat := 0.0
var chrono_connexion := -1.0 ## ≥ 0 : on attend que la liaison s'établisse
# 🏷️ Salon Firebase
var http: HTTPRequest = null
var file_http: Array = [] ## requêtes en attente : {methode, chemin, corps, rappel, generation}
var requete_en_cours: Dictionary = {}
var generation := 0 ## 🏷️ incrémenté à chaque quitter() : les réponses HTTP d'avant sont ignorées
var menage_fait := false ## 🧹 les vieux salons ont été balayés une fois cette session
var par_code := false ## la liaison en cours passe par le salon Firebase
var code_salon := "" ## le code de mon salon (hôte) ou de celui que je rejoins (invité)
var hasard := false ## hôte : partie au hasard, inscrit dans /attente
var mon_horodatage := 0.0 ## hôte au hasard : ma date dans /attente (le plus ancien reste hôte)
var chrono_sondage := 0.0
var chrono_rafraichir := 0.0
var chrono_rescan := 0.0
var chrono_presence := 0.0
var age_salon := 0.0 ## hôte : s depuis la création de mon salon
var codes_ecartes := {} ## 🎲 code -> instant (ms) jusqu'auquel on ne l'essaie plus (hôte parti, pris, autre version)
var version_croisee := "" ## 🎲 version d'un hôte écarté parce qu'il n'a pas la même que moi
var decalage_horloge := 0.0 ## 🕐 ms à ajouter à l'horloge de cette machine pour avoir celle de la base
var horloge_sure := false ## 🕐 le décalage a été mesuré
var pris_vu := false ## 🏷️ hôte : au dernier signe de présence, ma place était prise sans réponse
var candidats_hasard: Array = [] ## invité au hasard : codes encore à essayer
var suite_echec_liaison := Callable() ## invité au hasard : quoi faire si la liaison WebRTC échoue
var en_attente_bot := false ## 🤖 hôte : en plein combat contre un bot pendant l'attente
var reglages_attente := {} ## 🤖 réglages de Partie avant le combat d'attente, rendus après
var salon_a_rouvrir := false ## 🏷️ le menu principal doit rouvrir le panneau (retour du combat d'attente)
var place_prise := false ## 🏷️ invité : j'ai marqué le salon « pris » (à rendre si je repars avant la liaison)
var code_en_creation := "" ## 🏷️ hôte : code dont la création est en route (à effacer si on annule entre-temps)


func _ready() -> void:
	process_physics_priority = 100 # 🌐 après les combattants et les objets : l'état envoyé est celui de ce tic
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_sur_pair_connecte)
	multiplayer.peer_disconnected.connect(_sur_pair_parti)
	multiplayer.connected_to_server.connect(_sur_connecte_au_serveur)
	multiplayer.connection_failed.connect(func() -> void: quitter("Connexion impossible : vérifie l'adresse, et que ton ami a bien cliqué sur Héberger."))
	multiplayer.server_disconnected.connect(func() -> void: quitter("L'hôte a quitté la partie."))
	_reinitialiser_salon()
	http = HTTPRequest.new()
	http.name = "HTTP"
	http.timeout = DELAI_HTTP
	http.request_completed.connect(_sur_reponse_http)
	add_child(http)


# 🌐 --- Liaison -------------------------------------------------------------------------

## 🌐 Devient l'hôte : attend un ami sur le port. Renvoie "" ou le problème.
func heberger() -> String:
	var pair := ENetMultiplayerPeer.new()
	if pair.create_server(PORT, 1) != OK:
		return "Impossible d'ouvrir le port %d (un autre jeu l'utilise ?)" % PORT
	multiplayer.multiplayer_peer = pair
	actif = true
	est_hote = true
	webrtc = false
	message = ""
	_reinitialiser_salon()
	return ""


## 🌐 Rejoint l'hôte à cette adresse. Renvoie "" ou le problème ; la suite arrive par les signaux.
func rejoindre(adresse: String) -> String:
	var cible := adresse.strip_edges()
	if ressemble_a_un_code(cible):
		cible = adresse_depuis_code(cible) # 🔑 un code à la place de l'adresse
		if cible == "":
			return "Ce code ne correspond à rien : vérifie les signes"
	var pair := ENetMultiplayerPeer.new()
	if cible == "" or pair.create_client(cible, PORT) != OK:
		return "Adresse invalide"
	multiplayer.multiplayer_peer = pair
	actif = true
	est_hote = false
	webrtc = false
	message = ""
	_reinitialiser_salon()
	return ""


## 🌐 Coupe tout (volontairement ou non) : en plein match, retour au menu principal
func quitter(raison := "") -> void:
	var etait_en_match := en_match
	var etait_en_attente := en_attente_bot # 🤖 un combat d'attente sans salon n'a plus de sens
	_quitter_salon_firebase()
	if not reglages_sauves.is_empty():
		# 🌐 Chacun retrouve ses propres réglages (le match avait pris ceux du salon)
		for cle in reglages_sauves:
			Partie.set(cle, reglages_sauves[cle])
		reglages_sauves = {}
	_fermer_liaison()
	en_match = false
	Partie.en_ligne = false
	combat = null
	rids.clear()
	miroirs.clear()
	entrees_recues.clear()
	effets_en_attente.clear()
	message = raison
	deconnecte.emit(raison)
	if etait_en_match or etait_en_attente:
		get_tree().paused = false
		Engine.time_scale = 1.0
		Personnage.vitesse_temps = 1.0
		get_tree().change_scene_to_file.call_deferred(SCENE_MENU_PRINCIPAL)


## 🌐 Ferme la liaison (WebRTC ou ENet) sans rien dire à personne
func _fermer_liaison() -> void:
	if connexion_rtc != null:
		connexion_rtc.close()
		connexion_rtc = null
	pair_rtc = null
	webrtc = false
	chrono_connexion = -1.0
	suite_echec_liaison = Callable()
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	actif = false
	est_hote = false


func _sur_pair_connecte(_id: int) -> void:
	chrono_connexion = -1.0
	if est_hote:
		if par_code:
			_nettoyer_firebase() # 🏷️ le code a servi
		_revenir_du_combat_attente()
		connecte.emit()
		_envoyer_mon_salon()


func _sur_connecte_au_serveur() -> void:
	chrono_connexion = -1.0
	_revenir_du_combat_attente() # 🎲 (au hasard, je peux être parti chez un autre hôte pendant mon combat d'attente)
	connecte.emit()
	_envoyer_mon_salon()


## 🤖 Un joueur est arrivé pendant le combat d'attente : retour au menu, qui rouvre le salon
func _revenir_du_combat_attente() -> void:
	if not en_attente_bot:
		return
	fin_attente_bot()
	salon_a_rouvrir = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	Personnage.vitesse_temps = 1.0
	get_tree().change_scene_to_file(SCENE_MENU_PRINCIPAL)


# 🌍 --- Par Internet : WebRTC avec échange de textes ------------------------------------------

## 🌍 L'extension native WebRTC est-elle là ? (sans elle, Godot rend une coquille vide)
func webrtc_disponible() -> bool:
	# 🌐 Dans le navigateur, WebRTC est fourni par le navigateur lui-même (pas d'extension à charger)
	return OS.has_feature("web") or ClassDB.class_exists("WebRTCLibPeerConnection")


## 🌍 Hôte : prépare l'invitation (texte à envoyer à l'ami). Renvoie "" ou le problème ;
## le texte arrive par le signal texte_pret dès que les adresses sont trouvées.
func inviter_par_internet() -> String:
	if not webrtc_disponible():
		return "L'extension WebRTC n'est pas installée dans le jeu"
	var pair := WebRTCMultiplayerPeer.new()
	if pair.create_server() != OK:
		return "Impossible de préparer la liaison"
	multiplayer.multiplayer_peer = pair
	pair_rtc = pair
	webrtc = true
	actif = true
	est_hote = true
	message = ""
	_reinitialiser_salon()
	_preparer_connexion_rtc(2)
	if connexion_rtc.create_offer() != OK:
		_fermer_liaison()
		return "Impossible de créer l'invitation"
	webrtc_etat.emit("Préparation de l'invitation…")
	return ""


## 🌍 Invité : colle l'invitation reçue ; la réponse à renvoyer arrive par texte_pret
func repondre_par_internet(texte: String) -> String:
	if not webrtc_disponible():
		return "L'extension WebRTC n'est pas installée dans le jeu"
	var d := decoder_texte(texte)
	if d.is_empty() or String(d.get("t", "")) != "offer":
		return "Ce texte n'est pas une invitation (il doit commencer par %s)" % PREFIXE_TEXTE
	var pair := WebRTCMultiplayerPeer.new()
	if pair.create_client(2) != OK:
		return "Impossible de préparer la liaison"
	multiplayer.multiplayer_peer = pair
	pair_rtc = pair
	webrtc = true
	actif = true
	est_hote = false
	message = ""
	_reinitialiser_salon()
	_preparer_connexion_rtc(1)
	_appliquer_texte(d) # → l'autre côté répond : session_description_created("answer")
	webrtc_etat.emit("Préparation de ta réponse…")
	return ""


## 🌍 Hôte : colle la réponse de l'ami ; la liaison s'établit dans les secondes qui suivent
func accepter_reponse(texte: String) -> String:
	if connexion_rtc == null or not est_hote:
		return "Crée d'abord une invitation"
	var d := decoder_texte(texte)
	if d.is_empty() or String(d.get("t", "")) != "answer":
		return "Ce texte n'est pas une réponse (il doit commencer par %s)" % PREFIXE_TEXTE
	_appliquer_texte(d)
	chrono_connexion = 0.0
	webrtc_etat.emit("Connexion en cours…")
	return ""


func _preparer_connexion_rtc(id_autre: int) -> void:
	connexion_rtc = WebRTCPeerConnection.new()
	connexion_rtc.initialize(CONFIG_ICE) # (avant add_peer : les canaux se créent en état « nouveau »)
	connexion_rtc.session_description_created.connect(_sur_description_rtc)
	connexion_rtc.ice_candidate_created.connect(_sur_candidat_rtc)
	pair_rtc.add_peer(connexion_rtc, id_autre)
	sdp_local = {}
	candidats_locaux = []
	description_distante_posee = false
	texte_emis = false
	chrono_candidats = 0.0
	dernier_candidat = 0.0
	chrono_connexion = -1.0


func _sur_description_rtc(type: String, sdp: String) -> void:
	if connexion_rtc == null:
		return
	connexion_rtc.set_local_description(type, sdp)
	sdp_local = {"t": type, "s": sdp}
	chrono_candidats = 0.0
	dernier_candidat = 0.0
	webrtc_etat.emit("Recherche de tes adresses…")


func _sur_candidat_rtc(media: String, index: int, nom: String) -> void:
	candidats_locaux.append([media, index, nom])
	dernier_candidat = chrono_candidats


func _appliquer_texte(d: Dictionary) -> void:
	connexion_rtc.set_remote_description(String(d["t"]), String(d["s"]))
	description_distante_posee = true
	for c in d.get("c", []):
		connexion_rtc.add_ice_candidate(String(c[0]), int(c[1]), String(c[2]))


## 🌍 Chaque image : fige le texte quand les adresses sont trouvées, surveille la connexion,
## et fait vivre le salon Firebase (regards sur la réponse, renouvellement de l'invitation)
func _process(delta: float) -> void:
	_tic_salon(delta)
	if not webrtc or connexion_rtc == null:
		return
	if not sdp_local.is_empty() and not texte_emis:
		chrono_candidats += delta
		# 🌍 Fin de la collecte des adresses : Godot le dit (gathering_state), sinon on attend un calme
		# de 1,5 s après la dernière trouvée, et jamais plus de 6 s
		var complet := connexion_rtc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE
		var assez: bool = not candidats_locaux.is_empty() and (complet or chrono_candidats - dernier_candidat > DELAI_CANDIDATS)
		if assez or chrono_candidats > DELAI_MAX_CANDIDATS:
			texte_emis = true
			var texte := encoder_texte({"t": sdp_local["t"], "s": sdp_local["s"], "c": candidats_locaux})
			if not est_hote and not par_code:
				chrono_connexion = 0.0 # 🏷️ (par code : le chrono part quand la réponse est déposée)
			webrtc_etat.emit("Invitation prête." if est_hote else "Réponse prête, connexion en cours…")
			if par_code:
				_sur_texte_salon(texte) # 🏷️ déposé dans Firebase
			else:
				texte_pret.emit(texte) # (échange à la main, pour les tests)
	if chrono_connexion >= 0.0 and multiplayer.get_peers().is_empty():
		chrono_connexion += delta
		var etat := connexion_rtc.get_connection_state()
		if etat == WebRTCPeerConnection.STATE_FAILED or etat == WebRTCPeerConnection.STATE_CLOSED or chrono_connexion > DELAI_CONNEXION:
			if par_code and est_hote:
				_reprendre_attente("La connexion avec ce joueur a échoué, j'attends le suivant…")
			elif par_code and suite_echec_liaison.is_valid():
				# 🎲 Au hasard : cet hôte ne répond pas (parti ?), on essaie le suivant
				var suite := suite_echec_liaison
				_ecarter(code_salon, DUREE_ECART)
				place_prise = false
				_fermer_liaison()
				salon_etat.emit("Cet hôte ne répond pas, j'en cherche un autre…")
				suite.call()
			elif par_code:
				quitter("L'hôte ne répond pas (il est parti ?) ou vos box se bloquent. Demande-lui un nouveau code ; sinon « Autres façons » : Radmin VPN.")
			else:
				quitter("Vos deux connexions ne se trouvent pas (box trop stricte ou partage 4G). Essaie « Autres façons » : Radmin VPN.")


## 🌍 Texte compact à coller : RV1.<taille>.<base64 du JSON compressé>
static func encoder_texte(d: Dictionary) -> String:
	var brut := JSON.stringify(d).to_utf8_buffer()
	var comprime := brut.compress(FileAccess.COMPRESSION_DEFLATE)
	return "%s.%d.%s" % [PREFIXE_TEXTE, brut.size(), Marshalls.raw_to_base64(comprime)]


static func decoder_texte(texte: String) -> Dictionary:
	var morceaux := texte.strip_edges().split(".")
	if morceaux.size() != 3 or morceaux[0] != PREFIXE_TEXTE or not morceaux[1].is_valid_int():
		return {}
	var comprime := Marshalls.base64_to_raw(morceaux[2].strip_edges())
	if comprime.is_empty():
		return {}
	var brut := comprime.decompress(int(morceaux[1]), FileAccess.COMPRESSION_DEFLATE)
	var json: Variant = JSON.parse_string(brut.get_string_from_utf8())
	return json if json is Dictionary and json.has("t") and json.has("s") else {}


func _sur_pair_parti(_id: int) -> void:
	quitter("Ton ami a quitté la partie." if est_hote else "L'hôte a quitté la partie.")


## 🔑 Code de 7 signes qui contient une adresse IPv4 (32 bits + 3 bits de contrôle, en base 32 sans
## les lettres qu'on confond : pas de 0, O, 1, I). Plus court à dicter qu'une adresse, sans serveur,
## et il ne change que si l'adresse change. Affiché « 7KP-2Q9X ».
const ALPHABET_CODE := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"


static func code_depuis_adresse(ip: String) -> String:
	var morceaux := ip.strip_edges().split(".")
	if morceaux.size() != 4:
		return ""
	var valeur := 0
	var controle := 0
	for m in morceaux:
		if not m.is_valid_int() or int(m) < 0 or int(m) > 255:
			return ""
		valeur = valeur * 256 + int(m)
		controle += int(m)
	valeur = valeur * 8 + (controle % 8) # 35 bits : l'adresse puis 3 bits de contrôle
	var code := ""
	for _i in 7:
		code = ALPHABET_CODE[valeur % 32] + code
		valeur /= 32
	return code.substr(0, 3) + "-" + code.substr(3)


## 🔑 L'adresse cachée dans un code (tapé avec ou sans tiret, en minuscules ou pas) ; "" s'il est faux
static func adresse_depuis_code(code: String) -> String:
	var propre := code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if propre.length() != 7:
		return ""
	var valeur := 0
	for c in propre:
		var i := ALPHABET_CODE.find(c)
		if i < 0:
			return ""
		valeur = valeur * 32 + i
	var controle := valeur % 8
	valeur /= 8
	var octets: Array[int] = []
	var somme := 0
	for _i in 4:
		octets.push_front(valeur % 256)
		somme += valeur % 256
		valeur /= 256
	if somme % 8 != controle:
		return "" # une faute de frappe
	return "%d.%d.%d.%d" % octets


## 🔑 Un code ressemble à 7 signes de l'alphabet (avec ou sans tiret) ; sinon c'est une adresse
static func ressemble_a_un_code(texte: String) -> bool:
	var propre := texte.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if propre.length() != 7 or propre.count(".") > 0:
		return false
	for c in propre:
		if ALPHABET_CODE.find(c) < 0:
			return false
	return true


## 🌐 Adresses IPv4 de cette machine (Wi-Fi, câble, Radmin / ZeroTier…), sans la boucle locale
func mes_adresses() -> Array[String]:
	var liste: Array[String] = []
	for a in IP.get_local_addresses():
		var s := String(a)
		if s.count(".") == 3 and not s.begins_with("127.") and not s.begins_with("169.254."):
			liste.append(s)
	return liste


# 🛋️ --- Salon ---------------------------------------------------------------------------

func _reinitialiser_salon() -> void:
	# 🤖 « bot » : l'invité est un robot de test (outils/tests/ami_bot.gd) : l'hôte le pilote avec l'IA
	salon = {"hote": {"perso": "", "pret": false, "bot": false, "pseudo": "", "couleur": 0, "web": false}, "invite": {"perso": "", "pret": false, "bot": false, "pseudo": "", "couleur": 0, "web": false}, "terrain": Partie.terrain, "mode": clampi(Partie.mode_jeu, 0, 1)}
	salon[mon_camp()]["web"] = Partie.sans_3d() # 🌐 vrai seulement si ce joueur est sur une plateforme sans 3D (aucune depuis la 1.11)
	salon[mon_camp()]["pseudo"] = Partie.pseudo # 🏷️ affiché au-dessus de moi pendant le match
	salon[mon_camp()]["parrain"] = Partie.parrain # 🤝 qui m'a invité (pièces au premier match ensemble)


## 🏷️ Pseudo du joueur d'un camp : 0 l'hôte, 1 l'invité ("" pour un bot ou hors ligne)
func pseudo_de(indice: int) -> String:
	return String(salon["hote" if indice == 0 else "invite"].get("pseudo", ""))


## 🤝 Pseudo de l'ami qui a invité le joueur d'un camp ("" : personne)
func parrain_de(indice: int) -> String:
	return String(salon["hote" if indice == 0 else "invite"].get("parrain", ""))


## 🌐 L'un des deux joueurs joue dans un navigateur (terrains 2D seulement)
func un_joueur_web() -> bool:
	return bool(salon.get("hote", {}).get("web", false)) or bool(salon.get("invite", {}).get("web", false))


func mon_camp() -> String:
	return "hote" if est_hote else "invite"


func autre_camp() -> String:
	return "invite" if est_hote else "hote"


## 🛋️ Un choix local : « perso » et « pret » pour soi, « terrain » et « mode » pour l'hôte seulement
func choisir(cle: String, valeur: Variant) -> void:
	if cle in ["perso", "pret", "bot", "niveau", "pseudo", "couleur", "web", "parrain"]:
		salon[mon_camp()][cle] = valeur
	elif est_hote:
		salon[cle] = valeur
	else:
		return
	salon_change.emit()
	if actif and not multiplayer.get_peers().is_empty():
		rpc("_rpc_choix", cle, valeur)
	if est_hote:
		_verifier_demarrage()


func _envoyer_mon_salon() -> void:
	if multiplayer.get_peers().is_empty():
		return
	var moi: Dictionary = salon[mon_camp()]
	rpc("_rpc_choix", "perso", moi["perso"])
	rpc("_rpc_choix", "pret", moi["pret"])
	rpc("_rpc_choix", "bot", moi.get("bot", false))
	rpc("_rpc_choix", "couleur", moi.get("couleur", 0)) # 🎨 ma couleur de combattant
	rpc("_rpc_choix", "web", moi.get("web", false)) # 🌐 suis-je dans un navigateur ?
	rpc("_rpc_choix", "pseudo", moi.get("pseudo", ""))
	rpc("_rpc_choix", "parrain", moi.get("parrain", ""))
	if est_hote:
		rpc("_rpc_choix", "terrain", salon["terrain"])
		rpc("_rpc_choix", "mode", salon["mode"])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_choix(cle: String, valeur: Variant) -> void:
	var de_l_hote := multiplayer.get_remote_sender_id() == 1
	if cle in ["perso", "pret", "bot", "niveau", "pseudo", "couleur", "web", "parrain"]:
		salon["hote" if de_l_hote else "invite"][cle] = valeur
		if est_hote and cle == "web" and bool(valeur) and not Partie.est_terrain_2d(String(salon["terrain"])):
			choisir("terrain", Partie.TERRAIN_2D_DEFAUT) # 🌐 l'ami est dans un navigateur : terrain 2D
	elif de_l_hote:
		salon[cle] = valeur
	salon_change.emit()
	if est_hote:
		_verifier_demarrage()


func _verifier_demarrage() -> void:
	if salon["hote"]["pret"] and salon["invite"]["pret"] and salon["hote"]["perso"] != "" and salon["invite"]["perso"] != "":
		_lancer_match()


## 🛋️ L'hôte lance le match chez les deux, avec ses réglages
func _lancer_match() -> void:
	var terrain_match: String = salon["terrain"]
	if un_joueur_web() and not Partie.est_terrain_2d(terrain_match):
		terrain_match = Partie.TERRAIN_2D_DEFAUT # 🌐 (sécurité : jamais de 3D si l'un des deux est dans un navigateur)
	var r := {"j1": salon["hote"]["perso"], "j2": salon["invite"]["perso"], "terrain": terrain_match, "mode": salon["mode"],
		"c1": int(salon["hote"].get("couleur", 0)), "c2": int(salon["invite"].get("couleur", 0)), # 🎨 couleurs choisies dans le salon
		"vies": Partie.vies, "objets": Partie.frequence_objets, "duree": Partie.duree_match, "mort_subite": Partie.mort_subite}
	rpc("_rpc_demarrer", r)


## 🔁 Après un match : l'hôte relance le même
func relancer() -> void:
	if est_hote and actif:
		_lancer_match()


## 🛋️ Fin d'un match en ligne : les deux joueurs reviennent au salon (la liaison reste ouverte),
## chacun se remet « prêt » pour relancer, ou quitte depuis le salon
func retour_salon() -> void:
	if not en_match:
		return
	if not multiplayer.get_peers().is_empty():
		rpc("_rpc_retour_salon")
	_rpc_retour_salon()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_retour_salon() -> void:
	if not en_match:
		return
	en_match = false
	Partie.en_ligne = false
	combat = null
	rids.clear()
	miroirs.clear()
	entrees_recues.clear()
	effets_en_attente.clear()
	salon_a_rouvrir = true # 🏷️ le menu principal rouvre le panneau sur le salon
	get_tree().paused = false
	Engine.time_scale = 1.0
	Personnage.vitesse_temps = 1.0
	get_tree().change_scene_to_file.call_deferred(SCENE_MENU_PRINCIPAL)


@rpc("authority", "call_local", "reliable")
func _rpc_demarrer(r: Dictionary) -> void:
	if reglages_sauves.is_empty():
		# 🌐 Les réglages de chacun, rendus par quitter() : le match prend ceux du salon
		reglages_sauves = {"vies": Partie.vies, "frequence_objets": Partie.frequence_objets, "duree_match": Partie.duree_match, "mort_subite": Partie.mort_subite, "mode_jeu": Partie.mode_jeu, "terrain": Partie.terrain, "nombre_joueurs": Partie.nombre_joueurs, "joueur2_actif": Partie.joueur2_actif, "equipes": Partie.equipes, "joueur1": Partie.joueur1, "joueur2": Partie.joueur2, "couleur_joueur1": Partie.couleur_joueur1, "couleur_joueur2": Partie.couleur_joueur2}
	Partie.joueur1 = String(r["j1"])
	Partie.joueur2 = String(r["j2"])
	Partie.couleur_joueur1 = int(r.get("c1", 0)) # 🎨 les mêmes couleurs des deux côtés
	Partie.couleur_joueur2 = int(r.get("c2", 0))
	Partie.terrain = String(r["terrain"])
	Partie.mode_jeu = int(r["mode"])
	Partie.vies = int(r["vies"])
	Partie.frequence_objets = int(r["objets"])
	Partie.duree_match = int(r["duree"])
	Partie.mort_subite = bool(r["mort_subite"])
	Partie.nombre_joueurs = 2
	Partie.equipes = false
	Partie.joueur2_actif = false
	Partie.en_ligne = true
	en_match = true
	combat = null
	tick = 0
	rids.clear()
	miroirs.clear()
	entrees_recues.clear()
	dernieres_entrees.clear()
	effets_en_attente.clear()
	salon["hote"]["pret"] = false
	salon["invite"]["pret"] = false
	demarrage.emit()
	Partie.lancer(SCENE_COMBAT)


# ⚔️ --- Pendant le match ----------------------------------------------------------------

## ⚔️ Appelé par combat.gd une fois les combattants créés : l'hôte pilote le 2e avec les touches
## reçues, l'invité transforme tous les siens en miroirs
func lier_combat(scene: Node) -> void:
	combat = scene
	tick = 0
	var persos: Array = scene.combattants
	if est_hote:
		if persos.size() > 1:
			if bool(salon["invite"].get("bot", false)):
				# 🤖 Invité-robot : c'est l'IA de l'hôte qui le joue (voir outils/tests/ami_bot.gd)
				var p: Node = persos[1]
				p.ia = true
				p.niveau_ia = int(salon["invite"].get("niveau", 2))
				var cerveau: Node = load("res://scripts/combat/ia_simple.gd").new()
				cerveau.name = "IA"
				p.cerveau = cerveau
				p.add_child(cerveau)
			else:
				persos[1].distant = true
	else:
		for p in persos:
			p.devenir_miroir()


func hote_en_match() -> bool:
	return en_match and est_hote and combat != null


func invite_en_match() -> bool:
	return en_match and not est_hote


## 🌐 Indice (dans combat.combattants) du combattant de ce joueur : 0 pour l'hôte, 1 pour l'invité
func indice_local() -> int:
	return 0 if est_hote else 1


func indice_de(p: Node) -> int:
	if combat == null or not is_instance_valid(combat):
		return -1
	return combat.combattants.find(p)


func perso(i: int) -> Node:
	if combat == null or not is_instance_valid(combat) or i < 0 or i >= combat.combattants.size():
		return null
	return combat.combattants[i]


func _physics_process(_delta: float) -> void:
	if not en_match or combat == null or not is_instance_valid(combat) or not combat.is_inside_tree():
		return
	if multiplayer.get_peers().is_empty():
		return
	tick += 1
	if est_hote:
		if tick % 2 == 0:
			_envoyer_etat() # 📡 30 états par seconde suffisent (deux fois moins de données sur mobile)
	else:
		_envoyer_entrees()
		for p in combat.combattants:
			p.lisser_miroir(_delta) # 🪞 mouvement lissé entre deux états reçus


# 🎮 Touches de l'invité → hôte

func _envoyer_entrees() -> void:
	var e := Personnage.lire_entrees(1)
	var tab := []
	for cle in CLES_ENTREES:
		tab.append(e[cle])
	rpc_id(1, "_rpc_entrees", tab)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_entrees(tab: Array) -> void:
	if multiplayer.get_remote_sender_id() == 1 or tab.size() != CLES_ENTREES.size():
		return
	entrees_recues.append(tab)
	entrees_total += 1


## 🎮 Hôte : les touches de l'invité pour ce tic (une par tic ; en retard, les appuis sont
## fusionnés pour n'en perdre aucun ; sans nouvelle, les touches tenues restent tenues)
func entrees_distantes() -> Dictionary:
	var tab: Array
	if entrees_recues.is_empty():
		tab = dernieres_entrees.duplicate() if not dernieres_entrees.is_empty() else _entrees_vides()
		for k in UNE_FOIS:
			tab[k] = false
	else:
		while entrees_recues.size() > 2:
			var vieux: Array = entrees_recues.pop_front()
			for k in UNE_FOIS:
				entrees_recues[0][k] = entrees_recues[0][k] or vieux[k]
		tab = entrees_recues.pop_front()
		dernieres_entrees = tab
	var d := {}
	for i in CLES_ENTREES.size():
		d[CLES_ENTREES[i]] = tab[i]
	return d


func _entrees_vides() -> Array:
	var tab := []
	for cle in CLES_ENTREES:
		if cle == "axe":
			tab.append(0.0)
		else:
			tab.append(false)
	return tab


# 📡 État hôte → invité

func _envoyer_etat() -> void:
	var p_tab := []
	for p in combat.combattants:
		p_tab.append(p.etat_reseau())
	var o_tab := []
	for n in rids.keys():
		if is_instance_valid(n) and n.is_inside_tree():
			o_tab.append([rids[n]] + n.etat_reseau())
	var temps: float = float(combat.hud.temps_restant) if combat.hud.get("temps_restant") != null else 0.0
	# 🔊 Les effets légers (sons, chiffres, étincelles, secousses) partent avec l'état, sur le
	# canal rapide : sur le canal fiable, un paquet perdu retardait tout ce qui suivait, et le
	# « gling » du gel arrivait 3 s après le gel. Un effet léger perdu ne manque à personne ;
	# les autres (textes, fin du match…) restent sur le canal fiable.
	var legers := []
	var lourds := []
	for e in effets_en_attente:
		if String(e[0]) in EFFETS_LEGERS:
			legers.append(e)
		else:
			lourds.append(e)
	effets_en_attente = []
	rpc("_rpc_etat", tick, p_tab, o_tab, temps, legers)
	if not lourds.is_empty():
		rpc("_rpc_effets", lourds)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_etat(_t: int, p_tab: Array, o_tab: Array, temps: float, legers: Array = []) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	etats_recus += 1
	for e in legers:
		_appliquer_effet(String(e[0]), e[1])
	var persos: Array = combat.combattants
	for i in mini(persos.size(), p_tab.size()):
		persos[i].appliquer_etat_reseau(p_tab[i])
	for ligne in o_tab:
		var rid: int = ligne[0]
		if miroirs.has(rid) and is_instance_valid(miroirs[rid]):
			miroirs[rid].appliquer_etat_reseau(ligne.slice(1))
	if combat.hud.get("chrono") != null:
		combat.hud.temps_restant = temps


## 📡 Hôte : un objet ou un projectile vient d'être créé ; l'invité en fabrique le miroir.
## La config ne doit contenir que des valeurs simples : les nœuds (cible des racines) deviennent
## des indices de combattant.
func enregistrer(noeud: Node, genre: String, config: Dictionary) -> void:
	if not hote_en_match():
		return
	var rid := prochain_rid
	prochain_rid += 1
	rids[noeud] = rid
	noeud.tree_exited.connect(_supprimer.bind(noeud, rid))
	rpc("_rpc_creer", rid, genre, _nettoyer(config))


func _supprimer(noeud: Node, rid: int) -> void:
	# 🎒 Un objet ramassé ou lâché change de parent (retiré de l'arbre puis remis sous le
	# combattant ou le monde) : tree_exited part quand même. On ne supprime le miroir de
	# l'invité qu'à la fin de l'image, si l'objet n'est vraiment plus dans l'arbre, sinon
	# le cristal disparaissait chez l'invité dès qu'on le prenait.
	# 👻 On passe l'identifiant d'instance, pas le nœud : un projectile détruit (queue_free)
	# est déjà libéré quand l'appel différé s'exécute, et un argument typé Node libéré
	# faisait échouer l'appel entier : le miroir restait affiché chez l'invité pour toujours
	_supprimer_vraiment.call_deferred(noeud.get_instance_id(), rid)


func _supprimer_vraiment(id_noeud: int, rid: int) -> void:
	var noeud: Object = instance_from_id(id_noeud)
	if noeud is Node and noeud.is_inside_tree() and not noeud.is_queued_for_deletion():
		return # 🎒 juste changé de parent
	for n in rids.keys():
		if not is_instance_valid(n) or n == noeud:
			rids.erase(n)
	if en_match and est_hote and actif and not multiplayer.get_peers().is_empty():
		rpc("_rpc_supprimer", rid)


func _nettoyer(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}
		for cle in v:
			var propre: Variant = _nettoyer(v[cle])
			if propre != null:
				d[cle] = propre
		return d
	if v is Array:
		var tab := []
		for x in v:
			tab.append(_nettoyer(x))
		return tab
	if v is Object:
		var i := indice_de(v)
		if i >= 0:
			return {"__perso": i}
		return null
	return v


func _restaurer(v: Variant) -> Variant:
	if v is Dictionary:
		if v.has("__perso"):
			return perso(int(v["__perso"]))
		var d := {}
		for cle in v:
			d[cle] = _restaurer(v[cle])
		return d
	if v is Array:
		var tab := []
		for x in v:
			tab.append(_restaurer(x))
		return tab
	return v


@rpc("authority", "call_remote", "reliable")
func _rpc_creer(rid: int, genre: String, config: Dictionary) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var noeud: Node = null
	match genre:
		"objet":
			noeud = combat.SCRIPT_OBJET.new()
			noeud.name = "ObjetMiroir"
			noeud.type = String(config["type"])
			noeud.position = Vector2(float(config["x"]), float(config["y"]))
			noeud.miroir = true
			combat.monde.add_child(noeud)
		"projectile":
			var proprio: Node = perso(int(config["proprio"]))
			if proprio != null:
				var p: Dictionary = _restaurer(config["p"])
				p["muet"] = true
				noeud = proprio.creer_projectile_miroir(p, String(config["anim"]))
	if noeud != null:
		miroirs[rid] = noeud


@rpc("authority", "call_remote", "reliable")
func _rpc_supprimer(rid: int) -> void:
	if miroirs.has(rid):
		if is_instance_valid(miroirs[rid]):
			miroirs[rid].queue_free()
		miroirs.erase(rid)


# ✨ Effets (sons, secousses, chiffres, fin) hôte → invité

## ✨ Hôte : note un effet à rejouer chez l'invité (les arguments doivent être de simples valeurs)
func effet(nom: String, args: Array) -> void:
	if hote_en_match():
		effets_en_attente.append([nom, args])


@rpc("authority", "call_remote", "reliable")
func _rpc_effets(liste: Array) -> void:
	if combat == null or not is_instance_valid(combat):
		return
	for e in liste:
		_appliquer_effet(String(e[0]), e[1])


func _appliquer_effet(nom: String, args: Array) -> void:
	match nom:
		"son":
			Sons.jouer(String(args[0]), float(args[1]))
		"chiffre":
			var p := perso(int(args[0]))
			if p != null:
				p._chiffre_degats(float(args[1]), bool(args[2]))
		"texte":
			var p := perso(int(args[0]))
			if p != null:
				p._texte_flottant(String(args[1]), args[2])
		"etincelles":
			var p := perso(int(args[0]))
			if p != null:
				p._etincelles(args[1], int(args[2]))
		"secousse":
			var p := perso(0)
			if p != null:
				p._secouer(float(args[0]))
		"arret":
			var p := perso(0)
			if p != null:
				p._arret_image(float(args[0]))
		"grace":
			var p := perso(int(args[0]))
			if p != null:
				p._coup_de_grace(perso(int(args[1])))
		"eclaboussure":
			var p := perso(int(args[0]))
			if p != null:
				p._eclaboussure()
		"eclair":
			combat.hud.eclair(args[0])
		"particules":
			combat.SCRIPT_OBJET.particules_a(combat.monde, args[0], args[1], int(args[2]), float(args[3]))
		"fin":
			combat.hud._terminer(perso(int(args[0])), perso(int(args[1])))
		"emote":
			_montrer_emote(int(args[0]), int(args[1]))


# 😄 --- Émojis en ligne : touches 1 à 4, ou le bouton tactile ------------------------------------

var derniere_emote := -100000 ## ⏱️ (ms) mon dernier émoji envoyé
var derniere_emote_invite := -100000 ## ⏱️ (ms, chez l'hôte) le dernier émoji reçu de l'invité


## 😄 Un émoji est possible : match en ligne en cours, pas trop vite après le précédent
func emote_possible() -> bool:
	return en_match and combat != null and is_instance_valid(combat) and not multiplayer.get_peers().is_empty() \
		and Time.get_ticks_msec() - derniere_emote >= ATTENTE_EMOTE


## 😄 Envoie l'émoji n (1 à 4) : il s'affiche tout de suite chez moi, et chez l'autre joueur
func envoyer_emote(n: int) -> void:
	if n < 1 or n > BULLE_EMOTE.NOMBRE or not emote_possible():
		return
	derniere_emote = Time.get_ticks_msec()
	_montrer_emote(indice_local(), n)
	if est_hote:
		effet("emote", [0, n])
	else:
		rpc_id(1, "_rpc_emote", n)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_emote(n: int) -> void:
	if not est_hote or multiplayer.get_remote_sender_id() == 1 or n < 1 or n > BULLE_EMOTE.NOMBRE:
		return
	if Time.get_ticks_msec() - derniere_emote_invite < ATTENTE_EMOTE - 500:
		return # 🛑 (l'invité en envoie trop vite : on ignore)
	derniere_emote_invite = Time.get_ticks_msec()
	_montrer_emote(1, n)


## 😄 La bulle au-dessus du combattant i (elle le suit pendant 2 s)
func _montrer_emote(i: int, n: int) -> void:
	var p := perso(i)
	if p == null or not p.is_inside_tree():
		return
	var ancienne: Node = p.get_meta("bulle_emote") if p.has_meta("bulle_emote") else null
	if ancienne != null and is_instance_valid(ancienne):
		ancienne.queue_free()
	var hauteur_corps := 95.0
	var forme: Variant = p.get("forme")
	if forme is CollisionShape2D and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	var b: Node2D = BULLE_EMOTE.new()
	b.numero = n
	b.couleur = Color("e0362e") if int(p.get("joueur")) == 1 else Color("3f8cff")
	b.cible = p
	p.get_parent().add_child(b)
	b.global_position = p.global_position + Vector2(0.0, -hauteur_corps - 88.0) # 📐 (au-dessus du pseudo)
	p.set_meta("bulle_emote", b)
	Sons.jouer("gling", -8.0)


func _input(event: InputEvent) -> void:
	if not en_match or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var touche: int = event.physical_keycode
	var n := 0
	if touche >= KEY_1 and touche <= KEY_4:
		n = touche - KEY_1 + 1
	elif touche >= KEY_KP_1 and touche <= KEY_KP_4:
		n = touche - KEY_KP_1 + 1
	if n > 0:
		envoyer_emote(n)


# 🏷️ --- Salon Firebase : partie privée par code, partie au hasard, bot en attendant ---------------

## 🏷️ Un code de salon : 5 signes de ALPHABET_SALON (majuscules ou minuscules)
static func est_code_salon(texte: String) -> bool:
	var propre := texte.strip_edges().to_upper()
	if propre.length() != 5:
		return false
	for c in propre:
		if ALPHABET_SALON.find(c) < 0:
			return false
	return true


static func _tirer_code() -> String:
	var code := ""
	for _i in 5:
		code += ALPHABET_SALON[randi() % ALPHABET_SALON.length()]
	return code


## 🏷️ Hôte : prépare l'invitation WebRTC, la dépose dans Firebase sous un code neuf (signal
## code_pret), puis surveille la réponse. « au_hasard » : partie publique, dans la liste d'attente.
## Renvoie "" ou le problème.
func heberger_par_code(au_hasard: bool) -> String:
	var erreur := inviter_par_internet()
	if erreur != "":
		return erreur
	_menage()
	par_code = true
	hasard = au_hasard
	code_salon = ""
	mon_horodatage = 0.0
	chrono_sondage = 0.0
	chrono_rafraichir = 0.0
	chrono_rescan = 0.0
	if not au_hasard:
		salon_etat.emit("Préparation de ton code…")
	elif version_croisee != "":
		salon_etat.emit("Un joueur attend avec une autre version du jeu (%s, toi %s) : mettez-la à jour tous les deux. En attendant, tu es dans la liste." % [version_croisee, VERSION_JEU])
		version_croisee = ""
	else:
		salon_etat.emit("Personne ne cherche pour l'instant : tu es dans la liste, le prochain joueur te rejoindra.")
	return ""


## 🏷️ Invité : rejoint le salon de ce code. Renvoie "" ou le problème ; la suite arrive par les
## signaux (salon_etat, connecte, deconnecte). « suite_echec » : appelé à la place de quitter() si
## ce salon n'est pas joignable (la partie au hasard essaie alors le suivant).
func rejoindre_par_code(code: String, suite_echec := Callable()) -> String:
	var propre := code.strip_edges().to_upper()
	if not est_code_salon(propre):
		return "Un code fait 5 lettres ou chiffres (ex. KR7PX)"
	if not webrtc_disponible():
		return "L'extension WebRTC n'est pas installée dans le jeu"
	par_code = true
	est_hote = false
	code_salon = propre
	salon_etat.emit("Recherche de la partie %s…" % propre)
	_requete(HTTPClient.METHOD_GET, "/salons/%s.json" % propre, null, func(ok: bool, http_code: int, d: Variant) -> void:
		var probleme := ""
		if not ok:
			probleme = "Firebase injoignable (%s)" % _texte_http(http_code)
		elif not (d is Dictionary):
			probleme = "Code inconnu : vérifie les 5 signes (ou la partie a déjà commencé)"
			_requete(HTTPClient.METHOD_DELETE, "/attente/%s.json" % propre, null, Callable()) # 🧹 (fantôme éventuel)
		elif Time.get_unix_time_from_system() * 1000.0 - float(d.get("cree", 0)) > AGE_MAX_SALON * 1000.0:
			# 🧹 L'hôte a planté sans effacer son salon : on le fait pour lui
			_requete(HTTPClient.METHOD_DELETE, "/salons/%s.json" % propre, null, Callable())
			_requete(HTTPClient.METHOD_DELETE, "/attente/%s.json" % propre, null, Callable())
			probleme = "Ce code est périmé : demande un nouveau code à ton ami"
		elif d.get("pris", false) == true:
			probleme = "Quelqu'un a déjà rejoint cette partie"
		elif String(d.get("version", "")) != VERSION_JEU:
			if suite_echec.is_valid():
				version_croisee = String(d.get("version", "?"))
				_ecarter(propre, DUREE_ECART_VERSION)
			probleme = "Vous n'avez pas la même version du jeu (%s chez l'hôte, %s chez toi) : mettez-la à jour tous les deux" % [String(d.get("version", "?")), VERSION_JEU]
		if probleme != "":
			_echec_salon(probleme, suite_echec)
			return
		var invitation := String(d.get("invitation", ""))
		_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % propre, {"pris": true}, func(ok2: bool, code2: int, _d2: Variant) -> void:
			if not ok2:
				_echec_salon("Quelqu'un a déjà rejoint cette partie" if code2 == 401 else "Impossible de rejoindre (Firebase : %s)" % _texte_http(code2), suite_echec)
				return
			place_prise = true # 🏷️ c'est moi qui occupe la place : je la rendrai si je repars
			var erreur := repondre_par_internet(invitation)
			if erreur != "":
				place_prise = false
				_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % propre, {"pris": false}, Callable())
				_echec_salon(erreur, suite_echec)
				return
			par_code = true
			code_salon = propre
			suite_echec_liaison = suite_echec
			salon_etat.emit("Partie trouvée ! Préparation de ta réponse…")
		)
	)
	return ""


## 🎲 Partie au hasard : rejoint l'hôte qui attend depuis le plus longtemps ; s'il n'y a personne,
## héberge en s'inscrivant dans la liste d'attente. Renvoie "" ou le problème.
func rejoindre_au_hasard() -> String:
	if not webrtc_disponible():
		return "L'extension WebRTC n'est pas installée dans le jeu"
	par_code = true
	est_hote = false
	code_salon = ""
	salon_etat.emit("Recherche d'un joueur…")
	_lire_attente(func(codes: Array, _dates: Dictionary) -> void:
		candidats_hasard = codes
		_essayer_hasard_suivant()
	)
	return ""


## 🎲 Les codes de /attente du plus ancien au plus récent (et leurs dates), sans le mien ni les
## fantômes, qui sont effacés au passage
func _lire_attente(suite: Callable, fatal := true) -> void:
	_requete(HTTPClient.METHOD_GET, "/attente.json", null, func(ok: bool, http_code: int, d: Variant) -> void:
		if not ok:
			if fatal:
				quitter("Firebase injoignable (%s). Essaie « Autres façons »." % _texte_http(http_code))
			return # 🎲 (un simple rescan raté : on réessaiera au prochain)
		var codes: Array = []
		var dates := {}
		var maintenant := _heure_base()
		if d is Dictionary:
			for c in d:
				var date := float(d[c])
				if maintenant - date > AGE_MAX_PRESENCE * 1000.0:
					# 👻 Parti sans prévenir. On ne l'efface que si notre horloge est sûre et qu'il est vraiment vieux
					if horloge_sure and maintenant - date > AGE_MAX_ATTENTE * 1000.0:
						_requete(HTTPClient.METHOD_DELETE, "/attente/%s.json" % c, null, Callable())
				elif String(c) != code_salon and not _est_ecarte(String(c)):
					codes.append(String(c))
					dates[String(c)] = date
			codes.sort_custom(func(a: String, b: String) -> bool: return dates[a] < dates[b])
		suite.call(codes, dates)
	)


func _essayer_hasard_suivant() -> void:
	if candidats_hasard.is_empty():
		# 🎲 Personne : je deviens l'hôte, dans la liste d'attente
		var erreur_hote := heberger_par_code(true)
		if erreur_hote != "":
			quitter(erreur_hote)
		return
	var code: String = candidats_hasard.pop_front()
	var erreur := rejoindre_par_code(code, _essayer_hasard_suivant)
	if erreur != "":
		quitter(erreur)


## 🎲 Ne plus essayer cet hôte pendant un moment
func _ecarter(code: String, duree: float) -> void:
	if code != "":
		codes_ecartes[code] = maxi(int(codes_ecartes.get(code, 0)), Time.get_ticks_msec() + int(duree * 1000.0))


func _est_ecarte(code: String) -> bool:
	return int(codes_ecartes.get(code, 0)) > Time.get_ticks_msec()


## 🕐 L'heure de la base (ms Unix) : celle de cette machine, corrigée dès qu'on connaît l'écart
func _heure_base() -> float:
	return Time.get_unix_time_from_system() * 1000.0 + decalage_horloge


func _echec_salon(raison: String, suite: Callable) -> void:
	if suite.is_valid():
		_ecarter(code_salon, DUREE_ECART) # 🎲 (sinon on le réessaierait sans fin au lieu de voir les autres)
		code_salon = ""
		suite.call()
	else:
		quitter(raison)


func _sur_texte_salon(texte: String) -> void:
	if est_hote:
		if code_salon == "":
			_creer_salon(texte, 0)
		else:
			_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % code_salon, {"invitation": texte}, Callable()) # 🔄 renouvelée
	else:
		_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % code_salon, {"reponse": texte}, func(ok: bool, code: int, _d: Variant) -> void:
			if ok:
				chrono_connexion = 0.0
				salon_etat.emit("Réponse envoyée, connexion en cours…")
			else:
				quitter("Impossible de répondre à l'hôte (Firebase : %s)" % _texte_http(code))
		)


## 🏷️ Hôte : dépose l'invitation sous un code neuf ; si ce code existe déjà (refus), on en tire un autre
func _creer_salon(invitation: String, essai: int) -> void:
	var code := _tirer_code()
	var corps := {"invitation": invitation, "cree": {".sv": "timestamp"}, "version": VERSION_JEU, "pris": false, "hasard": hasard}
	code_en_creation = code
	_requete(HTTPClient.METHOD_PUT, "/salons/%s.json" % code, corps, func(ok: bool, http_code: int, _d: Variant) -> void:
		code_en_creation = ""
		if ok:
			code_salon = code
			chrono_sondage = 0.0
			chrono_rafraichir = 0.0
			chrono_presence = 0.0
			age_salon = 0.0
			pris_vu = false
			code_pret.emit(code)
			if hasard:
				_inscrire_attente()
			else:
				salon_etat.emit("Ton code est prêt : dis-le à ton ami.")
		elif http_code == 401 and essai < 5:
			_creer_salon(invitation, essai + 1)
		else:
			quitter("Firebase injoignable (%s). Essaie « Autres façons »." % _texte_http(http_code))
	)


## 🎲 Hôte au hasard : s'inscrit (ou se réinscrit, date neuve) dans la liste d'attente
func _inscrire_attente() -> void:
	if code_salon == "":
		return
	var code := code_salon
	_requete(HTTPClient.METHOD_PUT, "/attente/%s.json" % code, {".sv": "timestamp"}, func(ok: bool, _c: int, _d: Variant) -> void:
		if ok and code == code_salon:
			_requete(HTTPClient.METHOD_GET, "/attente/%s.json" % code, null, func(ok2: bool, _c2: int, d2: Variant) -> void:
				if ok2 and (d2 is float or d2 is int):
					mon_horodatage = float(d2)
					# 🕐 La base vient d'écrire son heure : voilà l'écart avec l'horloge de cette machine
					decalage_horloge = mon_horodatage - Time.get_unix_time_from_system() * 1000.0
					horloge_sure = true
			)
	)


## 🏷️ Hôte : regarde la réponse toutes les 2 s, renouvelle l'invitation toutes les 4 min ; au hasard,
## regarde aussi la liste d'attente : s'il y trouve un hôte plus ancien, il le rejoint (sinon deux
## joueurs qui cherchent en même temps s'attendraient l'un l'autre)
func _tic_salon(delta: float) -> void:
	if not par_code or not est_hote or code_salon == "" or not multiplayer.get_peers().is_empty():
		return
	if chrono_connexion >= 0.0:
		return # (une réponse est en cours d'essai)
	var libre := requete_en_cours.is_empty() and file_http.is_empty()
	chrono_sondage += delta
	if chrono_sondage >= DELAI_SONDAGE and libre:
		chrono_sondage = 0.0
		_requete(HTTPClient.METHOD_GET, "/salons/%s/reponse.json" % code_salon, null, _sur_reponse_salon)
	age_salon += delta
	if hasard and age_salon >= AGE_RENOUVEAU_SALON:
		# 🔄 Au bout d'une heure, un salon est effacé par qui le trouve : on en refait un avant
		_nettoyer_firebase()
		_rafraichir_invitation()
		return
	chrono_presence += delta
	if chrono_presence >= DELAI_PRESENCE:
		chrono_presence = 0.0
		if hasard:
			_inscrire_attente() # 🎲 « je suis toujours là »
		_requete(HTTPClient.METHOD_GET, "/salons/%s/pris.json" % code_salon, null, _sur_place_prise)
	chrono_rafraichir += delta
	if chrono_rafraichir >= DELAI_RAFRAICHIR:
		chrono_rafraichir = 0.0
		_rafraichir_invitation()
	if hasard and mon_horodatage > 0.0:
		chrono_rescan += delta
		if chrono_rescan >= DELAI_RESCAN and libre:
			chrono_rescan = 0.0
			_lire_attente(_sur_rescan, false)


## 🏷️ Hôte : ma place est prise depuis deux signes de présence, mais aucune réponse n'est venue
## (le joueur a planté ou fermé son jeu entre-temps) : je la libère, sinon plus personne n'entrerait
func _sur_place_prise(ok: bool, _code: int, d: Variant) -> void:
	if not ok or not est_hote or chrono_connexion >= 0.0 or not multiplayer.get_peers().is_empty():
		pris_vu = false
		return
	if d == true and pris_vu:
		_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % code_salon, {"pris": false}, Callable())
		pris_vu = false
	else:
		pris_vu = d == true


## 🎲 Hôte au hasard : de deux hôtes qui se voient, celui dont le code vient en premier dans
## l'alphabet reste, l'autre va chez lui (les dates, elles, changent à chaque signe de présence)
func _sur_rescan(codes: Array, _dates: Dictionary) -> void:
	if not (par_code and est_hote and hasard) or code_salon == "" or not multiplayer.get_peers().is_empty():
		return
	var avant_moi: Array = []
	for c in codes:
		if String(c) < code_salon:
			avant_moi.append(c)
	if avant_moi.is_empty():
		return
	candidats_hasard = avant_moi
	salon_etat.emit("Un autre joueur cherche aussi : je le rejoins…")
	_nettoyer_firebase()
	_fermer_liaison()
	_essayer_hasard_suivant()


func _sur_reponse_salon(ok: bool, _code: int, d: Variant) -> void:
	if not ok or not (d is String) or String(d) == "" or chrono_connexion >= 0.0:
		return
	if accepter_reponse(String(d)) == "":
		salon_etat.emit("Un joueur arrive, connexion en cours…")


## 🔄 Nouvelle liaison WebRTC et nouvelle invitation (adresses fraîches), même code
func _rafraichir_invitation() -> void:
	if pair_rtc == null:
		return
	if connexion_rtc != null:
		connexion_rtc.close()
	if pair_rtc.has_peer(2):
		pair_rtc.remove_peer(2)
	_preparer_connexion_rtc(2)
	if connexion_rtc.create_offer() != OK:
		quitter("Impossible de renouveler l'invitation")


## 🏷️ Hôte par code : un joueur n'a pas réussi à se relier, on libère la place et on attend le suivant
func _reprendre_attente(message_etat: String) -> void:
	salon_etat.emit(message_etat)
	_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % code_salon, {"pris": false, "reponse": null}, Callable())
	_rafraichir_invitation()


## 🏷️ Pseudos uniques : /pseudos/<clé> = le pseudo tel qu'écrit. La clé est en minuscules sans accents
## (« Sélène » et « selene » sont le même pseudo). Les règles refusent d'écraser une clé existante.
const ALPHABET_PSEUDO := "abcdefghijklmnopqrstuvwxyz0123456789_"
const ACCENTS := "àâäáãåéèêëíìîïóòôöõúùûüçñýÿœæ"
const SANS_ACCENTS := "aaaaaaeeeeiiiiooooouuuucnyyoa"


static func cle_pseudo(nom: String) -> String:
	var cle := ""
	for c in nom.strip_edges().to_lower():
		var i := ACCENTS.find(c)
		var lettre: String = SANS_ACCENTS[i] if i >= 0 else c
		cle += lettre if ALPHABET_PSEUDO.find(lettre) >= 0 else "_"
	return cle


## 🏷️ Réserve ce pseudo dans la base ; rappel(ok: bool, probleme: String)
func reserver_pseudo(nom: String, rappel: Callable) -> void:
	var propre := nom.strip_edges()
	var cle := cle_pseudo(propre)
	if propre.to_utf16_buffer().size() > 24:
		rappel.call(false, "12 signes maximum (un émoji compte double)") # (la base compte en UTF-16)
		return
	if cle.length() < 2:
		rappel.call(false, "Un pseudo fait au moins 2 signes")
		return
	_requete(HTTPClient.METHOD_GET, "/pseudos/%s.json" % cle, null, func(ok: bool, code: int, d: Variant) -> void:
		if not ok:
			rappel.call(false, "Impossible de vérifier le pseudo (%s)" % _texte_http(code))
		elif d != null and String(d) != propre:
			rappel.call(false, "Ce pseudo est déjà pris, choisis-en un autre")
		elif d != null:
			rappel.call(true, "") # (déjà à moi, même écriture)
		else:
			_requete(HTTPClient.METHOD_PUT, "/pseudos/%s.json" % cle, propre, func(ok2: bool, code2: int, _d2: Variant) -> void:
				if ok2:
					rappel.call(true, "")
				elif code2 == 401:
					rappel.call(false, "Ce pseudo vient d'être pris, choisis-en un autre")
				else:
					rappel.call(false, "Impossible d'enregistrer le pseudo (%s)" % _texte_http(code2))
			)
	)


## 🧹 Balaye les salons abandonnés depuis plus d'une semaine (une fois par session). La base refuse
## cette lecture si les règles ne sont pas celles de regles_firebase.txt : alors on n'insiste pas.
func _menage() -> void:
	if menage_fait:
		return
	menage_fait = true
	var limite := Time.get_unix_time_from_system() * 1000.0 - (AGE_MENAGE + 300.0) * 1000.0 # (5 min de marge : horloge du PC)
	_requete(HTTPClient.METHOD_GET, '/salons.json?orderBy="cree"&endAt=%d' % int(limite), null, func(ok: bool, _c: int, d: Variant) -> void:
		if ok and d is Dictionary:
			for c in d:
				_requete(HTTPClient.METHOD_DELETE, "/salons/%s.json" % c, null, Callable())
				_requete(HTTPClient.METHOD_DELETE, "/attente/%s.json" % c, null, Callable())
	)


func _nettoyer_firebase() -> void:
	if code_salon == "":
		return
	var code := code_salon
	code_salon = ""
	mon_horodatage = 0.0
	_requete(HTTPClient.METHOD_DELETE, "/salons/%s.json" % code, null, Callable())
	_requete(HTTPClient.METHOD_DELETE, "/attente/%s.json" % code, null, Callable())


## 🏷️ Oublie le salon Firebase (hôte : effacé ; invité : place libérée) et les réponses HTTP en route
func _quitter_salon_firebase() -> void:
	fin_attente_bot()
	generation += 1
	file_http.clear()
	if http != null and not requete_en_cours.is_empty():
		http.cancel_request()
	requete_en_cours = {}
	if par_code and code_salon != "":
		if est_hote:
			_nettoyer_firebase()
		elif place_prise and multiplayer.get_peers().is_empty():
			_requete(HTTPClient.METHOD_PATCH, "/salons/%s.json" % code_salon, {"pris": false}, Callable())
	place_prise = false
	if code_en_creation != "":
		# 🧹 Un salon dont la création était en route quand on a annulé : on l'efface aussi
		_requete(HTTPClient.METHOD_DELETE, "/salons/%s.json" % code_en_creation, null, Callable())
		code_en_creation = ""
	par_code = false
	code_salon = ""
	hasard = false
	mon_horodatage = 0.0
	candidats_hasard.clear()


# 🤖 Combat contre un bot en attendant un joueur (hôte par code)

## 🤖 Un combat d'attente a un sens pour l'hôte (son code est prêt) et pour qui cherche au hasard
## (en train d'essayer les hôtes qui attendent, ou déjà hôte lui-même dans la liste)
func attente_bot_possible() -> bool:
	return par_code and ((est_hote and code_salon != "") or hasard)


func combat_en_attendant() -> void:
	if not attente_bot_possible() or en_attente_bot:
		return
	reglages_attente = {"mode_jeu": Partie.mode_jeu, "nombre_joueurs": Partie.nombre_joueurs, "joueur2_actif": Partie.joueur2_actif, "equipes": Partie.equipes, "choix_bots": Partie.choix_bots.duplicate(), "niveaux_bots": Partie.niveaux_bots.duplicate()}
	en_attente_bot = true
	Partie.niveaux_bots[0] = Partie.niveau_prefere() # 🤖 le niveau contre lequel on joue le plus
	Partie.mode_jeu = 0
	Partie.nombre_joueurs = 2
	Partie.joueur2_actif = false
	Partie.equipes = false
	Partie.en_ligne = false
	Partie.choix_bots.assign(["?", "?", "?"])
	Partie.choisir_pnjs()
	Partie.lancer(SCENE_COMBAT)


# 🤖 Partie publique sans personne depuis ATTENTE_AVANT_BOT : un bot prend la place du joueur attendu,
# avec un pseudo pris dans une liste (de vrais pseudos, pas des lettres au hasard). Ce combat compte
# comme un combat contre un bot ; les réglages de Partie sont rendus au retour au menu.

const ATTENTE_AVANT_BOT := 300.0 ## ⏳ s de recherche publique avant de proposer le bot
const PSEUDOS_BOTS: Array[String] = ["Kiwi92", "StarBlade", "LunaFox", "Tomtom57", "NinjaCroquette", "Zekro", "PixelPanda", "Matheo_GG", "ShadowLynx", "Nova77", "CapitaineFrite", "LudoPro", "Yanis13", "Mistral", "LeaDrift", "BlueKoala", "Raph_Zz", "Nyx", "Kenzo", "TitanMou", "SweetMango", "DarkPingu", "ArthurLeRoi", "Volt", "Sami44", "CroissantFury", "Iris", "MaxTurbo", "EnzoPlays", "Lila", "Ryukai", "Pastek", "Choco_Lion", "Noa_31", "TempeteBleue", "Gaspard", "MiniYeti", "Kael", "Sushi_Rush", "Orage06"]

var pseudo_bot := "" ## 🤖 pseudo du bot qui joue à la place d'un joueur ("" : aucun)
var reglages_bot := {}


## 🤖 « Jouer contre un bot » : la recherche s'arrête, le combat contre le bot commence
func jouer_bot_a_la_place() -> void:
	quitter("") # 🔍 (comme Échap sur la recherche : salon Firebase effacé, liaison coupée)
	var pris: Array[String] = PSEUDOS_BOTS.filter(func(n: String) -> bool: return n.to_lower() != Partie.pseudo.to_lower())
	pseudo_bot = pris.pick_random()
	reglages_bot = {"mode_jeu": Partie.mode_jeu, "nombre_joueurs": Partie.nombre_joueurs, "joueur2_actif": Partie.joueur2_actif, "equipes": Partie.equipes, "choix_bots": Partie.choix_bots.duplicate(), "niveaux_bots": Partie.niveaux_bots.duplicate()}
	Partie.niveaux_bots[0] = Partie.niveau_prefere() # 🤖 le niveau contre lequel on joue le plus
	Partie.mode_jeu = 0
	Partie.nombre_joueurs = 2
	Partie.joueur2_actif = false
	Partie.equipes = false
	Partie.en_ligne = false
	Partie.choix_bots.assign(["?", "?", "?"])
	Partie.choisir_pnjs()
	if not get_tree().scene_changed.is_connected(_apres_scene_bot):
		get_tree().scene_changed.connect(_apres_scene_bot)
	Partie.lancer(SCENE_COMBAT)


## 🤖 Le combat (et ses revanches) passe par l'écran de chargement ; toute autre scène = fini
func _apres_scene_bot() -> void:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path in [SCENE_COMBAT, "res://scenes/chargement.tscn"]:
		return
	fin_bot_a_la_place()


func fin_bot_a_la_place() -> void:
	if get_tree().scene_changed.is_connected(_apres_scene_bot):
		get_tree().scene_changed.disconnect(_apres_scene_bot)
	pseudo_bot = ""
	if reglages_bot.is_empty():
		return
	Partie.mode_jeu = int(reglages_bot["mode_jeu"])
	Partie.nombre_joueurs = int(reglages_bot["nombre_joueurs"])
	Partie.joueur2_actif = bool(reglages_bot["joueur2_actif"])
	Partie.equipes = bool(reglages_bot["equipes"])
	Partie.choix_bots.assign(reglages_bot["choix_bots"])
	Partie.niveaux_bots.assign(reglages_bot["niveaux_bots"])
	reglages_bot = {}


## 🤖 Fin du combat d'attente (joueur arrivé, ou retour au menu) : Partie retrouve ses réglages
func fin_attente_bot() -> void:
	if not en_attente_bot:
		return
	en_attente_bot = false
	if not reglages_attente.is_empty():
		Partie.mode_jeu = int(reglages_attente["mode_jeu"])
		Partie.nombre_joueurs = int(reglages_attente["nombre_joueurs"])
		Partie.joueur2_actif = bool(reglages_attente["joueur2_actif"])
		Partie.equipes = bool(reglages_attente["equipes"])
		Partie.choix_bots.assign(reglages_attente["choix_bots"])
		Partie.niveaux_bots.assign(reglages_attente["niveaux_bots"])
	reglages_attente = {}


# 📡 File de requêtes HTTP vers Firebase (une à la fois) ; le rappel reçoit (ok, code_http, donnees)

func _requete(methode: int, chemin: String, corps: Variant, rappel: Callable) -> void:
	file_http.append({"methode": methode, "chemin": chemin, "corps": corps, "rappel": rappel, "generation": generation})
	_lancer_requete_suivante()


func _lancer_requete_suivante() -> void:
	if http == null or not requete_en_cours.is_empty() or file_http.is_empty():
		return
	requete_en_cours = file_http.pop_front()
	var corps: Variant = requete_en_cours["corps"]
	var texte := "" if corps == null else JSON.stringify(corps)
	var erreur := http.request(URL_FIREBASE + String(requete_en_cours["chemin"]), PackedStringArray(["Content-Type: application/json"]), int(requete_en_cours["methode"]), texte)
	if erreur != OK:
		var r := requete_en_cours
		requete_en_cours = {}
		_rappeler(r, false, 0, null)
		_lancer_requete_suivante()


func _sur_reponse_http(resultat: int, code: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	var r := requete_en_cours
	requete_en_cours = {}
	if r.is_empty():
		return
	var ok := resultat == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	var donnees: Variant = null
	if resultat == HTTPRequest.RESULT_SUCCESS:
		donnees = JSON.parse_string(corps.get_string_from_utf8())
	_rappeler(r, ok, code if resultat == HTTPRequest.RESULT_SUCCESS else 0, donnees)
	_lancer_requete_suivante()


func _rappeler(r: Dictionary, ok: bool, code: int, donnees: Variant) -> void:
	if int(r["generation"]) != generation:
		return # (annulé entre-temps)
	var rappel: Callable = r["rappel"]
	if rappel.is_valid():
		rappel.call(ok, code, donnees)


func _texte_http(code: int) -> String:
	if code == 0:
		return "pas de connexion Internet"
	if code == 401:
		return "accès refusé, les règles de la base ont peut-être changé"
	return "erreur %d" % code
