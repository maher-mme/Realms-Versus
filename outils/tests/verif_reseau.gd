extends SceneTree
## 🧪 Jeu en ligne : deux instances du jeu sur la même machine, ROLE=hote et ROLE=invite dans
## l'environnement (voir outils/tests/reseau.sh). L'hôte héberge ; l'invité rejoint 127.0.0.1 ;
## chacun choisit un combattant et se dit prêt ; le match démarre chez les deux ; l'invité
## attaque l'hôte et doit voir ses dégâts monter dans son miroir ; un cristal créé chez l'hôte
## doit avoir son miroir chez l'invité. Rien n'est enregistré.

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var role := "hote"
var tick := 0
var tick_phase := 0
var rates := 0
var partie: Node
var reseau: Node
var phase := "debut"
var combat: Node = null
var fini := false
var cristal_vu_tick := -1 ## 💎 invité : tic où le miroir du cristal est apparu
var tick_fin := -1 ## 🏁 invité : tic où les vérifications finales ont été faites
var bulle_vue := false ## 😄 l'émoji de l'autre joueur a été vu au moins une fois (la bulle ne vit que 2 s : un contrôle à un tic fixe la rate si les deux instances se décalent)


func _physics_process(_delta: float) -> bool:
	tick += 1
	tick_phase += 1
	if tick == 1:
		role = OS.get_environment("ROLE")
		if role == "":
			role = "hote"
		# (change_scene a besoin d'une scène courante)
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
		if role == "hote":
			var erreur: String = reseau.heberger()
			_verifier("hôte : port ouvert (%s)" % erreur, erreur == "")
		else:
			var erreur: String = reseau.rejoindre("127.0.0.1")
			_verifier("invité : connexion lancée (%s)" % erreur, erreur == "")
		phase = "connexion"
		tick_phase = 0
		return false
	if fini:
		return false
	match phase:
		"connexion":
			if tick_phase > 60 * 20:
				_verifier("%s : connecté au bout de 20 s" % role, false)
				_finir()
		"salon":
			if reseau.en_match:
				phase = "chargement"
				tick_phase = 0
			elif tick_phase > 60 * 15:
				_verifier("%s : démarrage du match depuis le salon" % role, false)
				_finir()
		"chargement":
			if tick_phase % 60 == 0:
				_raconter_chargement()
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


func _sur_connecte() -> void:
	_verifier("%s : connecté" % role, true)
	phase = "salon"
	tick_phase = 0
	reseau.choisir("perso", "petit_cube" if role == "hote" else "neree")
	if role == "hote":
		reseau.choisir("terrain", "terrain_de_base")
		reseau.choisir("mode", 0)
	reseau.choisir("pret", true)


func _sur_deconnecte(raison: String) -> void:
	if role == "hote" and phase == "match" and not fini:
		# ⚔️ Vérifié au départ de l'invité : il frappe jusqu'à sa fin, quel que soit le décalage entre les deux instances
		if combat != null and is_instance_valid(combat):
			var p0: Node = combat.combattants[0]
			_verifier("hôte : l'invité a frappé, dégâts de l'hôte = %.0f" % p0.degats, p0.degats > 0.0)
		_verifier("hôte : départ de l'invité détecté (« %s »)" % raison, true)
		_finir.call_deferred()


func _match_hote() -> void:
	if combat == null or not is_instance_valid(combat):
		return # (la scène a été libérée : fin du match)
	var p0: Node = combat.combattants[0]
	var p1: Node = combat.combattants[1]
	if tick_phase <= 200 and _a_une_bulle(p1):
		bulle_vue = true
	if tick_phase == 200:
		_verifier("hôte : le 2e combattant est piloté à distance", p1.distant and not p0.distant)
		_verifier("hôte : des touches reçues de l'invité (%d paquets)" % reseau.entrees_total, reseau.entrees_total > 60)
		# ⚔️ Face à face, l'invité à droite tourné vers l'hôte
		p0.position = Vector2(-60.0, -40.0)
		p1.position = Vector2(40.0, -40.0)
		p0.velocity = Vector2.ZERO
		p1.velocity = Vector2.ZERO
		p1.regard = -1
		combat.apparaitre_objet("cristal_ultime", 260.0, true)
		# 😄 L'émoji de l'invité (envoyé à son tic 150) est arrivé au-dessus de son combattant ; on répond
		_verifier("hôte : l'émoji de l'invité s'affiche", bulle_vue)
		reseau.envoyer_emote(2)
		_verifier("hôte : son propre émoji s'affiche", _a_une_bulle(p0))
		_verifier("hôte : le cristal est enregistré pour l'invité (%d)" % reseau.rids.size(), reseau.rids.size() >= 1)
	if tick_phase == 300:
		# 🎒 L'hôte ramasse le cristal (changement de parent) : l'invité doit garder son miroir
		for n in combat.get_node("Monde2D").get_children():
			if n.get("type") == "cristal_ultime" and n.has_method("ramasser"):
				n.ramasser(p0)
				p0.objet_tenu = n
	if tick_phase == 330:
		_verifier("hôte : le cristal ramassé reste enregistré (%d)" % reseau.rids.size(), reseau.rids.size() >= 1)
	if tick_phase == 345:
		# 👻 Le cristal est consommé (queue_free) : son miroir doit disparaître chez l'invité
		if is_instance_valid(p0.objet_tenu):
			p0.objet_tenu.queue_free()
			p0.objet_tenu = null
	if tick_phase > 60 * 40:
		_verifier("hôte : l'invité n'est jamais parti", false)
		_finir()


func _match_invite() -> void:
	if combat == null or not is_instance_valid(combat):
		return # (la scène a été libérée : fin du match)
	var p0: Node = combat.combattants[0]
	if tick_phase == 100:
		_verifier("invité : ses combattants sont des miroirs", p0.miroir and combat.combattants[1].miroir)
	if tick_phase == 150:
		reseau.envoyer_emote(1)
		_verifier("invité : son émoji s'affiche chez lui", _a_une_bulle(combat.combattants[1]))
		_verifier("invité : pas de deuxième émoji tout de suite", not reseau.emote_possible())
	if tick_phase > 150 and _a_une_bulle(p0):
		bulle_vue = true
	# 👊 Frappe toutes les 40 tics jusqu'à la fin : l'hôte ne place les combattants face à face qu'à SON tic 200
	if tick_fin < 0 and tick_phase >= 260 and tick_phase % 40 == 20:
		Input.action_press("p1_attaque")
	if tick_phase >= 263 and tick_phase % 40 == 23:
		Input.action_release("p1_attaque")
	# 💎 Le cristal suit le rythme de l'hôte, pas le nôtre (l'hôte headless charge plus lentement) :
	# on attend de voir son miroir, puis de le voir partir, et c'est ça qui déclenche la fin
	if tick_fin < 0:
		if cristal_vu_tick < 0 and _miroir_cristal():
			cristal_vu_tick = tick_phase
			_verifier("invité : le miroir du cristal est apparu (tic %d)" % tick_phase, true)
		elif cristal_vu_tick >= 0 and not _miroir_cristal():
			var vecu := tick_phase - cristal_vu_tick
			# 🎒 Ramassé par l'hôte à 300, consommé à 345 : s'il a vécu moins de 90 tics, c'est le ramassage qui l'a tué
			_verifier("invité : le cristal ramassé par l'hôte a gardé son miroir (vécu %d tics)" % vecu, vecu >= 90)
			_verifier("invité : le cristal détruit par l'hôte n'a plus de miroir (%d)" % reseau.miroirs.size(), true)
			tick_fin = tick_phase
		elif tick_phase > 60 * 40:
			_verifier("invité : le miroir du cristal n'est jamais %s" % ("parti" if cristal_vu_tick >= 0 else "apparu"), false)
			tick_fin = tick_phase
		if tick_fin >= 0:
			_verifier("invité : l'émoji de l'hôte est arrivé", bulle_vue)
			_verifier("invité : états reçus de l'hôte (%d)" % reseau.etats_recus, reseau.etats_recus > 100)
			_verifier("invité : l'hôte a pris des dégâts (%.0f)" % p0.degats, p0.degats > 0.0)
			_verifier("invité : position reçue de l'hôte (%s)" % p0.position, absf(p0.position.x + 60.0) < 250.0)
			_capture("reseau_invite.png")
	elif tick_phase == tick_fin + 10:
		reseau.quitter("")
	elif tick_phase == tick_fin + 30:
		_finir()


## 😄 Une bulle d'émoji vivante au-dessus de ce combattant ?
func _a_une_bulle(p: Node) -> bool:
	if not p.has_meta("bulle_emote"):
		return false
	var b: Variant = p.get_meta("bulle_emote")
	return is_instance_valid(b) and not (b as Node).is_queued_for_deletion()


## 💎 L'invité a-t-il encore un miroir de cristal dans l'arbre ?
func _miroir_cristal() -> bool:
	for m in reseau.miroirs.values():
		if is_instance_valid(m) and m.is_inside_tree() and m.get("type") == "cristal_ultime":
			return true
	return false


func _finir() -> void:
	if fini:
		return
	fini = true
	print("Reseau %s : %d test(s) rate(s)" % [role, rates])
	quit()


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1


## ⏳ Où en est l'écran de chargement (pour comprendre un chargement trop long)
func _raconter_chargement() -> void:
	var sc: Node = current_scene
	var nom := "aucune" if sc == null else sc.scene_file_path.get_file()
	var detail := ""
	if sc != null and sc.scene_file_path.ends_with("chargement.tscn"):
		detail = " temps=%.1f lance=%s chauffe=%s sons=%s prechargees=%d/%d" % [sc.temps, sc.lance, sc.chauffe_faite, root.get_node("Sons").pret, root.get_node("Partie").prechargees.size(), sc.chemins.size()]
		for c in sc.chemins:
			var av: Array = []
			detail += " | %s:%d" % [c.get_file(), ResourceLoader.load_threaded_get_status(c, av)]
	print("   [%s] chargement tic %d : %s%s" % [role, tick_phase, nom, detail])
