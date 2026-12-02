extends SceneTree
## 📏 Mesure chaque coup de chaque combattant sur un mannequin (Obstinate, immobile) : portée
## réelle (plus grande distance qui touche, par dichotomie), dégâts, durée du coup (jusqu'à
## reprendre la main) et délai avant la touche. Résultats à l'écran et dans
## user://mesure_coups.json. À lancer depuis le dossier du projet :
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://outils/tests/mesure_coups.gd
## (Les scripts du jeu ne sont chargés qu'une fois les autoloads en place : pas de preload ici.)

const COUPS := ["attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "special_cote", "special_haut", "special_bas"]
const ACTIONS := {
	"attaque": ["p1_attaque"], "attaque_haut": ["p1_attaque", "p1_haut"], "attaque_bas": ["p1_attaque", "p1_bas"],
	"attaque_cote": ["p1_attaque", "p1_droite"], "special_neutre": ["p1_special"], "special_cote": ["p1_special", "p1_droite"],
	"special_haut": ["p1_special", "p1_haut"], "special_bas": ["p1_special", "p1_bas"],
}
const MANNEQUIN := "obstinate"
const D_MIN := 30
const D_MAX := 420
const PAS := 10
const TICKS_MAX := 160

var pret := false
var ids: Array = []
var i_perso := 0
var i_coup := 0
var scene: Node = null
var j1: Node = null
var pnj: Node = null
## 📏 dichotomie en cours : bas touche (ou D_MIN), haut rate (ou D_MAX + PAS)
var bas := 0
var haut := 0
var distance := 0
var tick := 0
var tick_touche := -1
var dernier: Dictionary = {}
var resultats: Dictionary = {} ## id -> {coup -> {portee, degats, duree, delai}}
var mobilite: Dictionary = {}


func _preparer() -> void:
	var partie: Node = root.get_node("Partie")
	partie.sauvegarde_active = false
	partie.tutoriel_fait = true
	partie.nombre_joueurs = 2
	partie.joueur2_actif = false
	partie.equipes = false
	partie.frequence_objets = 0
	partie.mode_jeu = 2
	partie.mode_mannequin = 0
	partie.effets_coups = false
	partie.terrain = "terrain_de_base"
	ids = partie.personnages_disponibles()
	_charger()


func _charger() -> void:
	var partie: Node = root.get_node("Partie")
	if scene != null:
		root.remove_child(scene)
		scene.free()
	partie.joueur1 = ids[i_perso]
	partie.pnjs.assign([MANNEQUIN])
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for c in get_nodes_in_group("joueurs"):
		c.set_physics_process(true)
	j1 = scene.get_node("Monde2D/Joueur1")
	pnj = scene.get_node("Monde2D/Joueur2")
	scene.cristaux_restants = 0
	var corps: Rect2 = j1.rect_corps()
	mobilite[ids[i_perso]] = {
		"poids": j1.poids, "course": j1.vitesse_course, "saut_px": j1.vitesse_saut * j1.vitesse_saut / (2.0 * j1.gravite),
		"sauts_air": j1.sauts_en_air, "charge_ultime": j1.charge_ultime, "corps": [corps.size.x, corps.size.y],
		"ultime_degats": float(j1.ultime_config.get("degats", j1.ULTIME_DEGATS)), "ultime_type": String(j1.ultime_config.get("type", "autour")),
	}
	resultats[ids[i_perso]] = {}
	i_coup = 0
	_commencer_coup()


func _commencer_coup() -> void:
	# ⏭️ Un coup que le personnage n'a pas dessiné n'est pas mesuré
	while i_coup < COUPS.size() and not j1.sprite.sprite_frames.has_animation(COUPS[i_coup]):
		i_coup += 1
	if i_coup >= COUPS.size():
		i_perso += 1
		if i_perso >= ids.size():
			_bilan()
			quit()
			return
		_charger()
		return
	bas = 0
	haut = D_MAX + PAS
	distance = 120
	dernier = {}
	_placer()


func _placer() -> void:
	tick = 0
	tick_touche = -1
	fin_action = -1
	for a in ["p1_attaque", "p1_special", "p1_haut", "p1_bas", "p1_droite"]:
		Input.action_release(a)
	pnj.position = Vector2(100.0, -2.0)
	pnj.velocity = Vector2.ZERO
	pnj.etat = "repos"
	pnj.etourdi = 0.0
	pnj.invulnerable = 0.0
	pnj.degats = 0.0
	pnj.regard = -1
	j1.position = Vector2(100.0 - distance, -2.0)
	j1.velocity = Vector2.ZERO
	j1.etat = "repos"
	j1.etourdi = 0.0
	j1.enchainement = 0
	j1.regard = 1
	j1.special_haut_dispo = true
	if OS.has_environment("MESURE_DEBUG"):
		print("  essai %s a %d px" % [COUPS[i_coup], distance])
	for p in scene.get_node("Monde2D").get_children():
		if p is Area2D and p.get_script() != null and String(p.get_script().resource_path).ends_with("projectile.gd"):
			p.queue_free()


func _physics_process(_delta: float) -> bool:
	if not pret:
		pret = true
		_preparer()
		return false
	if scene == null:
		return false
	tick += 1
	var coup: String = COUPS[i_coup]
	if tick == 8:
		for a in ACTIONS[coup]:
			Input.action_press(a)
	if tick == 11:
		for a in ACTIONS[coup]:
			Input.action_release(a)
	if tick > 11 and tick_touche < 0 and pnj.degats > 0.0:
		tick_touche = tick - 8
	if tick > 11 and fin_action < 0 and not (j1.etat in j1.ACTIONS):
		fin_action = tick - 8 # ⏱️ le personnage a repris la main
	# ⏱️ Fin de l'essai : le personnage a repris la main au sol (et le projectile a eu le temps de voler)
	var repris: bool = tick > 14 and not (j1.etat in j1.ACTIONS) and j1.is_on_floor() and j1.etat != "ejecte"
	var fini: bool = tick >= TICKS_MAX or (repris and (tick_touche >= 0 or tick > 100 or not _projectile_en_vol()))
	if not fini:
		return false
	var touche: bool = pnj.degats > 0.0
	if OS.has_environment("MESURE_DEBUG"):
		print("  fin essai tick %d touche=%s etat=%s pos=%s" % [tick, touche, j1.etat, j1.position])
	if touche:
		dernier = {"portee": distance, "degats": pnj.degats, "duree": _duree(), "delai": tick_touche}
		bas = distance
	else:
		haut = distance
	# 📏 Dichotomie : prochaine distance entre bas et haut, au pas de PAS
	if haut - bas <= PAS or haut <= D_MIN: # (rate même tout près : pas de portée)
		var r: Dictionary = dernier if not dernier.is_empty() else {"portee": 0, "degats": 0.0, "duree": _duree(), "delai": -1}
		resultats[ids[i_perso]][coup] = r
		print("%-14s %-15s portee %3d  degats %5.1f  duree %3d t  delai %3d t" % [ids[i_perso], coup, r["portee"], r["degats"], r["duree"], r["delai"]])
		i_coup += 1
		_commencer_coup()
		return false
	distance = int(roundf((bas + haut) / 2.0 / PAS) * PAS)
	if distance <= bas:
		distance = bas + PAS
	if distance >= haut:
		distance = haut - PAS
	if distance < D_MIN:
		distance = D_MIN
	_placer()
	return false


var fin_action := -1
func _duree() -> int:
	# ⏱️ Durée du coup : de l'appui jusqu'à ce que l'état quitte les actions
	return fin_action if fin_action >= 0 else tick - 8


func _projectile_en_vol() -> bool:
	for p in scene.get_node("Monde2D").get_children():
		if p is Area2D and p.get_script() != null and String(p.get_script().resource_path).ends_with("projectile.gd"):
			return true
	return false


func _bilan() -> void:
	var fichier := FileAccess.open("user://mesure_coups.json", FileAccess.WRITE)
	fichier.store_string(JSON.stringify({"coups": resultats, "mobilite": mobilite}, "\t"))
	fichier.close()
	print("Mesures ecrites dans user://mesure_coups.json")
