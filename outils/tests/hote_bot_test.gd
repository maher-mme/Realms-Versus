extends SceneTree
## 🧪 Hôte automatique pour vérifier l'ami-robot (outils/tests/ami_bot.gd) : héberge, se dit prêt,
## et une fois le match lancé vérifie que le 2e combattant est joué par l'IA et qu'il bouge.
##   Godot_console.exe --headless --path . --script res://outils/tests/hote_bot_test.gd

var tick := 0
var tick_match := 0
var rates := 0
var partie: Node
var reseau: Node
var combat: Node = null


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var vide := Node.new()
		root.add_child(vide)
		current_scene = vide
		partie = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.frequence_objets = 0
		partie.vies = 3
		partie.mode_jeu = 0
		partie.terrain = "terrain_de_base"
		reseau = partie.reseau
		reseau.connecte.connect(func() -> void:
			_verifier("hôte : l'ami-robot est connecté", true)
			reseau.choisir("perso", "petit_cube")
			reseau.choisir("pret", true)
		)
		var erreur: String = reseau.heberger()
		_verifier("hôte : port ouvert (%s)" % erreur, erreur == "")
		return false
	if tick > 60 * 40:
		_verifier("hôte : rien ne s'est passé en 40 s", false)
		_finir()
		return false
	if combat == null and reseau.combat != null and is_instance_valid(reseau.combat):
		combat = reseau.combat
		tick_match = 0
		_verifier("hôte : match lancé, invité = %s" % partie.joueur2, combat.combattants.size() == 2)
	if combat != null and is_instance_valid(combat):
		tick_match += 1
		if tick_match == 400:
			var p1: Node = combat.combattants[1]
			var p0: Node = combat.combattants[0]
			_verifier("hôte : le robot est joué par l'IA (ia=%s, niveau %d, cerveau=%s)" % [p1.ia, p1.niveau_ia, p1.cerveau != null], p1.ia and p1.cerveau != null and not p1.distant)
			_verifier("hôte : le robot a bougé ou frappé (x=%.0f, dégâts de l'hôte %.0f)" % [p1.position.x, p0.degats], absf(p1.position.x) < 600.0 and (p0.degats > 0.0 or p1.etat != "repos" or p1.velocity.length() > 1.0))
			_verifier("hôte : des états partent vers le robot (tic %d)" % reseau.tick, reseau.tick > 300)
			_finir()
	return false


func _finir() -> void:
	print("Hote robot : %d test(s) rate(s)" % rates)
	reseau.quitter("")
	quit()


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
