extends SceneTree
## 🧪 L'ultime prolongé d'Obstinate : l'animation reste figée sur le rayon pendant
## « duree » secondes, l'adversaire prend plusieurs petits coups puis un gros, et
## Obstinate rend la main à la fin. Vérifie aussi que l'ultime d'un autre personnage
## reste instantané.

var tick := 0
var phase := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
var rates := 0
var max_degats := 0.0
var hausses := 0
var degats_avant := 0.0
var tenu_vu := false
var fige_vu := false
var duree_etat := 0


func _physics_process(_delta: float) -> bool:
	tick += 1
	match phase:
		0:
			var partie: Node = root.get_node("Partie")
			partie.sauvegarde_active = false
			partie.tutoriel_fait = true
			partie.nombre_joueurs = 2
			partie.equipes = false
			partie.frequence_objets = 0
			partie.joueur1 = "obstinate"
			partie.pnjs.assign(["petit_cube"])
			partie.terrain = "terrain_de_base"
			scene = load("res://scenes/combat.tscn").instantiate()
			root.add_child(scene)
			current_scene = scene
			for c in get_nodes_in_group("joueurs"):
				c.set_physics_process(true)
			j1 = scene.get_node("Monde2D/Joueur1")
			pnj = scene.get_node("Monde2D/Joueur2")
			pnj.cerveau.queue_free()
			pnj.cerveau = null
			pnj.ia = false
			phase = 1
			tick = 0
		1:
			if tick == 5:
				j1.position = Vector2(-350.0, -40.0)
				j1.regard = 1
				pnj.position = Vector2(-180.0, -40.0)
				pnj.velocity = Vector2.ZERO
			if tick == 20:
				print("config ultime : ", j1.ultime_config)
				j1._lancer_ultime()
				degats_avant = pnj.degats
			if tick > 20:
				if pnj.degats > degats_avant:
					hausses += 1
					print("t=%d coup : degats pnj %.1f -> %.1f (x pnj %.0f, vx %.0f)" % [tick, degats_avant, pnj.degats, pnj.position.x, pnj.velocity.x])
				degats_avant = pnj.degats
				max_degats = maxf(max_degats, pnj.degats)
				if j1.etat == "ultime":
					duree_etat += 1
				if j1.ultime_tenue > 0.0:
					tenu_vu = true
					if j1.sprite.frame == int(j1.ultime_config.get("frame", 3)) and not j1.sprite.is_playing():
						fige_vu = true
				if tick % 15 == 0:
					print("t=%d etat=%s tenue=%.2f image=%d joue=%s onde=%.2f pnj etat=%s degats=%.1f" % [tick, j1.etat, j1.ultime_tenue, j1.sprite.frame, j1.sprite.is_playing(), j1.onde_temps, pnj.etat, pnj.degats])
			if tick == 20 + 60 * 3 + 30:
				_verifier("l'ultime a été tenu (ultime_tenue > 0)", tenu_vu)
				_verifier("l'animation est restée figée sur l'image du rayon pendant le rayon", fige_vu)
				_verifier("état « ultime » pendant au moins 2 s (%d frames)" % duree_etat, duree_etat >= 120)
				_verifier("état « ultime » terminé après 3,5 s (état actuel : %s)" % j1.etat, j1.etat != "ultime")
				_verifier("plus de rayon à la fin (ultime_tenue = %.2f)" % j1.ultime_tenue, j1.ultime_tenue <= 0.0)
				_verifier("au moins 4 coups reçus (%d)" % hausses, hausses >= 4)
				_verifier("dégâts cumulés > 20 (%.1f)" % max_degats, max_degats > 20.0)
				# 🧪 Un autre personnage : ultime instantané, pas de rayon tenu
				j1.position = Vector2(-350.0, -40.0)
				pnj.position = Vector2(-220.0, -40.0)
				pnj.velocity = Vector2.ZERO
				pnj.etat = "repos"
				pnj.regard = -1
				phase = 2
				tick = 0
		2:
			if tick == 5:
				pnj.ultime = pnj.ULTIME_MAX
				pnj._lancer_ultime()
			if tick > 5 and pnj.ultime_tenue > 0.0:
				_verifier("petit_cube n'a pas de rayon tenu", false)
			if tick == 90:
				_verifier("petit_cube a fini son ultime après 1,5 s (état : %s)" % pnj.etat, pnj.etat != "ultime")
				print("Ultime prolongé : %d test(s) raté(s)" % rates)
				return true
	return false


func _verifier(nom: String, ok: bool) -> void:
	print(("OK   " if ok else "RATE ") + nom)
	if not ok:
		rates += 1
