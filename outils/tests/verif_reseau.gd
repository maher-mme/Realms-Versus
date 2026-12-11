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
		_verifier("hôte : départ de l'invité détecté (« %s »)" % raison, true)
		_finir.call_deferred()


func _match_hote() -> void:
	if combat == null or not is_instance_valid(combat):
		return # (la scène a été libérée : fin du match)
	var p0: Node = combat.combattants[0]
	var p1: Node = combat.combattants[1]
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
	if tick_phase == 380:
		# ⏱️ (tôt : l'invité, en fenêtre, a 20 à 40 ticks d'avance sur l'hôte headless et part à 420)
		_verifier("hôte : l'invité a frappé, dégâts de l'hôte = %.0f" % p0.degats, p0.degats > 0.0)
	if tick_phase > 60 * 40:
		_verifier("hôte : l'invité n'est jamais parti", false)
		_finir()


func _match_invite() -> void:
	if combat == null or not is_instance_valid(combat):
		return # (la scène a été libérée : fin du match)
	var p0: Node = combat.combattants[0]
	if tick_phase == 100:
		_verifier("invité : ses combattants sont des miroirs", p0.miroir and combat.combattants[1].miroir)
	if tick_phase == 260 or tick_phase == 300 or tick_phase == 340:
		Input.action_press("p1_attaque")
	if tick_phase == 263 or tick_phase == 303 or tick_phase == 343:
		Input.action_release("p1_attaque")
	if tick_phase == 400:
		_verifier("invité : états reçus de l'hôte (%d)" % reseau.etats_recus, reseau.etats_recus > 100)
		_verifier("invité : l'hôte a pris des dégâts (%.0f)" % p0.degats, p0.degats > 0.0)
		_verifier("invité : position reçue de l'hôte (%s)" % p0.position, absf(p0.position.x + 60.0) < 250.0)
		_capture("reseau_invite.png")
	if tick_phase == 340:
		_verifier("invité : le cristal ramassé par l'hôte a toujours son miroir (%d)" % reseau.miroirs.size(), _miroir_cristal())
	if tick_phase == 410:
		_verifier("invité : le cristal détruit par l'hôte n'a plus de miroir (%d)" % reseau.miroirs.size(), not _miroir_cristal())
	if tick_phase == 420:
		reseau.quitter("")
	if tick_phase == 440:
		_finir()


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
