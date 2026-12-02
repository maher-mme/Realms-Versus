extends SceneTree
## 🧪 Salon Firebase (vraie base) : deux instances sur cette machine, ROLE=hote et ROLE=invite.
## MODE=code : partie privée (l'hôte écrit son code dans un fichier du scratchpad, l'invité le lit).
## MODE=hasard : l'hôte héberge au hasard, l'invité fait « Partie au hasard ».
## MODE=bot : l'hôte se bat contre un bot en attendant, l'invité arrive pendant le combat.
## MODE=faux (invité seul) : code inconnu et code mal formé.
## Puis salon, match, pseudos au-dessus des joueurs, et base propre à la fin. Voir firebase.sh.

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"
const FICHIER_CODE := DOSSIER + "firebase_code.txt"

var role := "hote"
var mode := "code"
var tick := 0
var tick_phase := 0
var rates := 0
var partie: Node
var reseau: Node
var phase := "debut"
var second := false ## 🛋️ second match, relancé depuis le salon après le premier (mode code)
var combat: Node = null
var fini := false
var code := ""
var invite_lance := false
var bot_lance := false
var tick_code := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	tick_phase += 1
	if tick == 1:
		role = OS.get_environment("ROLE")
		if role == "":
			role = "hote"
		mode = OS.get_environment("MODE")
		if mode == "":
			mode = "code"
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
		partie.nombre_joueurs = 4 # 🤖 (mode bot : doit être rendu tel quel après le combat d'attente)
		partie.pseudo = "Alpha" if role == "hote" else "Bravo"
		partie.aide_en_ligne_vue = true
		reseau = partie.reseau
		reseau.connecte.connect(_sur_connecte)
		reseau.deconnecte.connect(_sur_deconnecte)
		reseau.code_pret.connect(_sur_code_pret)
		reseau.salon_etat.connect(func(m: String) -> void: print("   [%s] %s" % [role, m]))
		_verifier("%s : extension WebRTC chargée" % role, reseau.webrtc_disponible())
		if role == "hote":
			DirAccess.remove_absolute(FICHIER_CODE)
			var erreur: String = reseau.heberger_par_code(mode == "hasard")
			_verifier("hôte : hébergement par code lancé (%s)" % erreur, erreur == "")
		elif mode == "faux":
			_verifier("invité : un code trop court est refusé tout de suite", reseau.rejoindre_par_code("AB") != "")
			var erreur: String = reseau.rejoindre_par_code("ZZZZZ")
			_verifier("invité : recherche d'un code inconnu lancée (%s)" % erreur, erreur == "")
		phase = "rendez_vous"
		tick_phase = 0
		return false
	if fini:
		return false
	match phase:
		"rendez_vous":
			_rendez_vous()
			if tick_phase > 60 * 70:
				_verifier("%s : liaison établie en 70 s" % role, false)
				_finir()
		"retour_menu":
			_retour_menu()
			if tick_phase > 60 * 15:
				_verifier("hôte : retour au menu après l'arrivée du joueur", false)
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
		"retour_salon":
			# 🛋️ Fin du match en ligne : les deux reviennent au salon, liaison gardée, puis se remettent prêts
			if tick_phase == 120:
				var scene_menu := current_scene != null and current_scene.scene_file_path.ends_with("menu_principal.tscn")
				var panneau: Node = current_scene.get("panneau_en_ligne") if scene_menu else null
				var page_salon: bool = panneau != null and String(panneau.get("page")) == "salon" and panneau.visible
				_verifier("%s : retour au salon après le match (liaison gardée, pairs %s)" % [role, reseau.multiplayer.get_peers()], scene_menu and page_salon and not reseau.en_match and reseau.actif and not reseau.multiplayer.get_peers().is_empty())
				reseau.choisir("pret", true)
				second = true
				phase = "salon"
				tick_phase = 0
		"match":
			if role == "hote":
				_match_hote()
			else:
				_match_invite()
		"nettoyage":
			if tick_phase > 60 * 20:
				_verifier("hôte : vérification de la base", false)
				_finir()
	return false


## 🏷️ Le rendez-vous : l'hôte attend (ou se bat contre un bot), l'invité lit le code dans le fichier
func _rendez_vous() -> void:
	if role == "hote":
		if mode == "bot" and code != "" and not bot_lance and tick - tick_code > 30:
			bot_lance = true
			reseau.combat_en_attendant()
			_verifier("hôte : combat d'attente lancé (en_attente_bot)", reseau.en_attente_bot)
		if mode == "bot" and bot_lance and tick_phase % 120 == 0 and current_scene != null:
			print("   [hote] scène : %s" % current_scene.scene_file_path)
	elif mode == "faux":
		if tick_phase > 60 * 15:
			_verifier("invité : le code inconnu est refusé en 15 s", false)
			_finir()
	elif not invite_lance and FileAccess.file_exists(FICHIER_CODE):
		var lu := FileAccess.get_file_as_string(FICHIER_CODE).strip_edges()
		if lu.length() == 5:
			if tick_code == 0:
				tick_code = tick # (on laisse à l'hôte le temps de s'inscrire dans la liste d'attente)
			elif tick - tick_code > (240 if mode == "bot" else 90):
				invite_lance = true
				code = lu
				var erreur: String
				if mode == "hasard":
					erreur = reseau.rejoindre_au_hasard()
					_verifier("invité : partie au hasard lancée (%s)" % erreur, erreur == "")
				else:
					erreur = reseau.rejoindre_par_code(lu.to_lower())
					_verifier("invité : rejoint le code %s (%s)" % [lu, erreur], erreur == "")


## 🤖 Hôte en mode bot : après l'arrivée du joueur, on doit être revenu au menu, panneau sur le salon
func _retour_menu() -> void:
	var scene := current_scene
	if scene == null or not scene.scene_file_path.ends_with("menu_principal.tscn"):
		return
	var panneau: Node = scene.get("panneau_en_ligne")
	if panneau == null or String(panneau.get("page")) != "salon":
		return
	_verifier("hôte : de retour au menu principal, panneau sur le salon", true)
	_verifier("hôte : le combat d'attente est fini et le jeu n'est plus en pause", not reseau.en_attente_bot and not paused and Engine.time_scale == 1.0)
	_verifier("hôte : réglages rendus (4 joueurs)", partie.nombre_joueurs == 4)
	_verifier("hôte : mon combattant est déjà choisi dans le salon", String(reseau.salon["hote"]["perso"]) != "")
	phase = "salon"
	tick_phase = 0
	_choisir()


func _sur_code_pret(c: String) -> void:
	code = c
	tick_code = tick
	_verifier("%s : code de salon prêt « %s »" % [role, c], reseau.est_code_salon(c))
	if role == "invite":
		_verifier("invité : il n'aurait pas dû héberger (personne trouvé ?)", false)
		return
	var fichier := FileAccess.open(FICHIER_CODE, FileAccess.WRITE)
	fichier.store_string(c)
	fichier.close()


func _sur_connecte() -> void:
	_verifier("%s : liaison établie (pairs : %s)" % [role, reseau.multiplayer.get_peers()], true)
	tick_phase = 0
	if role == "hote" and mode == "bot":
		phase = "retour_menu" # 🤖 on choisit seulement une fois revenu au menu, comme un vrai joueur
		return
	phase = "salon"
	_choisir()


func _choisir() -> void:
	reseau.choisir("perso", "grondar" if role == "hote" else "neree")
	if role == "hote":
		reseau.choisir("terrain", "terrain_de_base")
		reseau.choisir("mode", 0)
	reseau.choisir("pret", true)


func _sur_deconnecte(raison: String) -> void:
	if mode == "faux":
		_verifier("invité : code inconnu refusé avec un message clair (« %s »)" % raison, raison.begins_with("Code inconnu"))
		_finir.call_deferred()
	elif role == "hote" and phase == "match" and not fini:
		_verifier("hôte : départ de l'invité détecté (« %s »)" % raison, true)
		phase = "nettoyage"
		tick_phase = 0
		_verifier_base()
	elif not fini and phase != "match":
		_verifier("%s : coupure inattendue (« %s »)" % [role, raison], false)
		_finir.call_deferred()


## 🧹 Après la partie, la base ne doit plus contenir ni le salon ni l'entrée d'attente
func _verifier_base() -> void:
	reseau._requete(HTTPClient.METHOD_GET, "/salons/%s.json" % code, null, func(ok: bool, _c: int, d: Variant) -> void:
		_verifier("hôte : le salon %s a été effacé de la base" % code, ok and d == null)
		reseau._requete(HTTPClient.METHOD_GET, "/attente/%s.json" % code, null, func(ok2: bool, _c2: int, d2: Variant) -> void:
			_verifier("hôte : plus d'entrée d'attente pour %s" % code, ok2 and d2 == null)
			_finir()
		)
	)


func _match_hote() -> void:
	if not second and mode == "code" and not reseau.en_match and reseau.actif:
		phase = "retour_salon" # 🛋️ l'invité a demandé le retour au salon
		tick_phase = 0
		return
	if combat == null or not is_instance_valid(combat):
		return
	if second:
		if tick_phase == 60:
			_verifier("hôte : second match relancé depuis le salon (%d combattants)" % combat.combattants.size(), combat.combattants.size() == 2)
		if tick_phase > 60 * 40:
			_verifier("hôte : l'invité n'est jamais parti du second match", false)
			_finir()
		return
	var p0: Node = combat.combattants[0]
	var p1: Node = combat.combattants[1]
	if tick_phase == 200:
		_verifier("hôte : le 2e combattant est piloté à distance", p1.distant and not p0.distant)
		_verifier("hôte : des touches reçues de l'invité (%d paquets)" % reseau.entrees_total, reseau.entrees_total > 60)
		_verifier("hôte : pseudos au-dessus des joueurs (%s, %s)" % [_pseudo(p0), _pseudo(p1)], _pseudo(p0) == "Alpha" and _pseudo(p1) == "Bravo")
		p0.position = Vector2(-60.0, -40.0)
		p1.position = Vector2(40.0, -40.0)
		p0.velocity = Vector2.ZERO
		p1.velocity = Vector2.ZERO
		p1.regard = -1
	if tick_phase == 420:
		_verifier("hôte : l'invité a frappé, dégâts de l'hôte = %.0f" % p0.degats, p0.degats > 0.0)
	if tick_phase > 60 * 40:
		_verifier("hôte : l'invité n'est jamais parti", false)
		_finir()


func _match_invite() -> void:
	if combat == null or not is_instance_valid(combat):
		return
	if second:
		if tick_phase == 60:
			_verifier("invité : second match relancé depuis le salon (miroirs)", combat.combattants[0].miroir)
			reseau.quitter("")
		if tick_phase == 80:
			_finir()
		return
	var p0: Node = combat.combattants[0]
	var p1: Node = combat.combattants[1]
	if tick_phase == 100:
		_verifier("invité : ses combattants sont des miroirs", p0.miroir and p1.miroir)
		_verifier("invité : pseudos au-dessus des joueurs (%s, %s)" % [_pseudo(p0), _pseudo(p1)], _pseudo(p0) == "Alpha" and _pseudo(p1) == "Bravo")
	if tick_phase == 260 or tick_phase == 300 or tick_phase == 340:
		Input.action_press("p1_attaque")
	if tick_phase == 263 or tick_phase == 303 or tick_phase == 343:
		Input.action_release("p1_attaque")
	if tick_phase == 400:
		_verifier("invité : états reçus de l'hôte (%d)" % reseau.etats_recus, reseau.etats_recus > 100)
		_verifier("invité : l'hôte a pris des dégâts (%.0f)" % p0.degats, p0.degats > 0.0)
	if tick_phase == 420:
		if mode == "code":
			reseau.retour_salon() # 🛋️ l'invité demande le retour au salon pour les deux
			phase = "retour_salon"
			tick_phase = 0
		else:
			reseau.quitter("")
	if tick_phase == 440:
		_finir()


func _pseudo(p: Node) -> String:
	var l: Node = p.get_node_or_null("Pseudo")
	return String(l.text) if l != null else ""


func _finir() -> void:
	if fini:
		return
	fini = true
	print("Firebase %s (%s) : %d test(s) rate(s)" % [role, mode, rates])
	quit()


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
