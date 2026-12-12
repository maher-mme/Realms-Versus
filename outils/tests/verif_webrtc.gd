extends SceneTree
## 🧪 Jeu en ligne « par Internet » (WebRTC) : deux instances sur cette machine, ROLE=hote et
## ROLE=invite (voir outils/tests/webrtc.sh). L'hôte prépare une invitation (écrite dans un fichier
## du scratchpad), l'invité la lit et écrit sa réponse, l'hôte la valide : la liaison WebRTC se fait,
## puis salon, match, touches de l'invité et miroirs comme avec le mode Wi-Fi.

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const FICHIER_INVITATION := DOSSIER + "webrtc_invitation.txt"
const FICHIER_REPONSE := DOSSIER + "webrtc_reponse.txt"

var role := "hote"
var tick := 0
var tick_phase := 0
var rates := 0
var partie: Node
var reseau: Node
var phase := "debut"
var combat: Node = null
var fini := false
var texte_applique := false
var cristal_vu_tick := -1 ## 💎 invité : tic où le miroir du cristal est apparu


func _physics_process(_delta: float) -> bool:
	tick += 1
	tick_phase += 1
	if tick == 1:
		role = OS.get_environment("ROLE")
		if role == "":
			role = "hote"
		var vide := Node.new()
		vide.name = "Depart"
		root.add_child(vide)
		current_scene = vide
		partie = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.frequence_objets = 0
		partie.effets_coups = false
		partie.vies = 3
		partie.mode_jeu = 0
		partie.terrain = "terrain_de_base"
		reseau = partie.reseau
		reseau.connecte.connect(_sur_connecte)
		reseau.deconnecte.connect(_sur_deconnecte)
		reseau.texte_pret.connect(_sur_texte_pret)
		reseau.webrtc_etat.connect(func(m: String) -> void: print("   [%s] %s" % [role, m]))
		_verifier("%s : extension WebRTC chargée" % role, reseau.webrtc_disponible())
		if role == "hote":
			DirAccess.remove_absolute(FICHIER_INVITATION)
			DirAccess.remove_absolute(FICHIER_REPONSE)
			var erreur: String = reseau.inviter_par_internet()
			_verifier("hôte : invitation en préparation (%s)" % erreur, erreur == "")
		phase = "echange"
		tick_phase = 0
		return false
	if fini:
		return false
	match phase:
		"echange":
			_echange()
			if tick_phase > 60 * 40:
				_verifier("%s : liaison WebRTC établie en 40 s" % role, false)
				_finir()
		"salon":
			if reseau.en_match:
				phase = "chargement"
				tick_phase = 0
			elif tick_phase > 60 * 15:
				_verifier("%s : démarrage du match depuis le salon" % role, false)
				_finir()
		"chargement":
			if reseau.combat != null and is_instance_valid(reseau.combat):
				combat = reseau.combat
				phase = "match"
				tick_phase = 0
				_verifier("%s : scène de combat liée au réseau (%d combattants)" % [role, combat.combattants.size()], combat.combattants.size() == 2)
			elif tick_phase > 60 * 20:
				_verifier("%s : chargement du combat" % role, false)
				_finir()
		"match":
			if role == "hote":
				_match_hote()
			else:
				_match_invite()
	return false


## 🌍 L'échange des deux textes passe par des fichiers (à la place de Discord)
func _echange() -> void:
	if role == "hote":
		if not texte_applique and FileAccess.file_exists(FICHIER_REPONSE):
			var texte := FileAccess.get_file_as_string(FICHIER_REPONSE)
			if texte.length() > 20:
				texte_applique = true
				var erreur: String = reseau.accepter_reponse(texte)
				_verifier("hôte : réponse de l'invité acceptée (%s)" % erreur, erreur == "")
	else:
		if not texte_applique and FileAccess.file_exists(FICHIER_INVITATION):
			var texte := FileAccess.get_file_as_string(FICHIER_INVITATION)
			if texte.length() > 20:
				texte_applique = true
				var erreur: String = reseau.repondre_par_internet(texte)
				_verifier("invité : invitation acceptée, %d signes (%s)" % [texte.length(), erreur], erreur == "")


func _sur_texte_pret(texte: String) -> void:
	var fichier := FileAccess.open(FICHIER_INVITATION if role == "hote" else FICHIER_REPONSE, FileAccess.WRITE)
	fichier.store_string(texte)
	fichier.close()
	_verifier("%s : texte prêt (%d signes, commence par %s)" % [role, texte.length(), texte.substr(0, 3)], texte.begins_with("RV1."))


func _sur_connecte() -> void:
	_verifier("%s : liaison WebRTC établie (pairs : %s)" % [role, reseau.multiplayer.get_peers()], true)
	phase = "salon"
	tick_phase = 0
	reseau.choisir("perso", "grondar" if role == "hote" else "neree")
	if role == "hote":
		reseau.choisir("terrain", "terrain_de_base")
		reseau.choisir("mode", 0)
	reseau.choisir("pret", true)


func _sur_deconnecte(raison: String) -> void:
	if role == "hote" and phase == "match" and not fini:
		_verifier("hôte : départ de l'invité détecté (« %s »)" % raison, true)
		_finir.call_deferred()
	elif not fini and phase != "match":
		_verifier("%s : coupure inattendue (« %s »)" % [role, raison], false)
		_finir.call_deferred()


func _match_hote() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var p0: Node = combat.combattants[0]
	var p1: Node = combat.combattants[1]
	if tick_phase == 200:
		_verifier("hôte : le 2e combattant est piloté à distance", p1.distant and not p0.distant)
		_verifier("hôte : des touches reçues de l'invité par WebRTC (%d paquets)" % reseau.entrees_total, reseau.entrees_total > 60)
		p0.position = Vector2(-60.0, -40.0)
		p1.position = Vector2(40.0, -40.0)
		p0.velocity = Vector2.ZERO
		p1.velocity = Vector2.ZERO
		p1.regard = -1
		combat.apparaitre_objet("cristal_ultime", 260.0, true)
	if tick_phase == 400: # ⏱️ (l'invité frappe jusqu'à ~140 tics après avoir vu le cristal, puis repart)
		_verifier("hôte : l'invité a frappé, dégâts de l'hôte = %.0f" % p0.degats, p0.degats > 0.0)
	if tick_phase > 60 * 40:
		_verifier("hôte : l'invité n'est jamais parti", false)
		_finir()


func _match_invite() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	var p0: Node = combat.combattants[0]
	if tick_phase == 100:
		_verifier("invité : ses combattants sont des miroirs", p0.miroir and combat.combattants[1].miroir)
	# 💎 Tout se cale sur l'arrivée du miroir du cristal (l'hôte le fait apparaître à son tic 200 :
	# son horloge n'est pas la nôtre, l'hôte headless charge plus lentement)
	if cristal_vu_tick < 0:
		if reseau.miroirs.size() >= 1:
			cristal_vu_tick = tick_phase
			_verifier("invité : le cristal a son miroir (tic %d)" % tick_phase, true)
		elif tick_phase > 60 * 40:
			_verifier("invité : le cristal n'a jamais eu de miroir", false)
			_finir()
		return
	var depuis := tick_phase - cristal_vu_tick
	if depuis == 60 or depuis == 100 or depuis == 140:
		Input.action_press("p1_attaque")
	if depuis == 63 or depuis == 103 or depuis == 143:
		Input.action_release("p1_attaque")
	if depuis == 200:
		_verifier("invité : états reçus de l'hôte par WebRTC (%d)" % reseau.etats_recus, reseau.etats_recus > 100)
		_verifier("invité : l'hôte a pris des dégâts (%.0f)" % p0.degats, p0.degats > 0.0)
		_capture("webrtc_invite.png")
	if depuis == 220:
		reseau.quitter("")
	if depuis == 240:
		_finir()


func _finir() -> void:
	if fini:
		return
	fini = true
	print("WebRTC %s : %d test(s) rate(s)" % [role, rates])
	quit()


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
