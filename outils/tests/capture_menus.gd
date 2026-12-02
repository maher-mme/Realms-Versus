extends SceneTree
## 🖼️ Captures des menus : le menu principal, le panneau « Jouer en ligne » (accueil, code, pseudo,
## diaporama, autres façons, recherche) et l'écran du nombre de joueurs. Avec fenêtre uniquement :
##   Godot_console.exe --path . --resolution 1280x720 --script res://outils/tests/capture_menus.gd

const DOSSIER := "C:/Users/Essaf/AppData/Local/Temp/claude/7de21704ece82087/482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed/scratchpad/"

var tick := 0
var scene: Node = null


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick == 1:
		var partie: Node = root.get_node("Partie")
		partie.sauvegarde_active = false
		partie.tutoriel_fait = true
		partie.pieces = 35
		partie.pseudo = "Obstinate"
		partie.tout_debloque = true # 🧪 (tous les combattants pour les captures)
		partie.aide_en_ligne_vue = true
		scene = load("res://scenes/menu_principal.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 30:
		_capture("menu_principal.png")
		scene._ouvrir_en_ligne()
	if tick == 45:
		_capture("menu_en_ligne.png")
		var panneau: Node = scene.panneau_en_ligne
		panneau._montrer_page("code")
		panneau.etiquette_code.text = "K R 7 P X"
		panneau.etat_code.text = "Ton code est prêt : dis-le à ton ami."
	if tick == 52:
		_capture("menu_code.png")
		scene.panneau_en_ligne._montrer_page("pseudo")
	if tick == 58:
		_capture("menu_pseudo.png")
		scene.panneau_en_ligne._ouvrir_aide()
	if tick == 64:
		_capture("menu_aide1.png")
		scene.panneau_en_ligne._aide_vers(1)
	if tick == 70:
		_capture("menu_aide2.png")
		scene.panneau_en_ligne._aide_vers(1)
	if tick == 76:
		_capture("menu_aide3.png")
		scene.panneau_en_ligne._aide_vers(1)
	if tick == 82:
		_capture("menu_aide4.png")
		scene.panneau_en_ligne._montrer_page("autres")
	if tick == 88:
		_capture("menu_autres.png")
		var panneau: Node = scene.panneau_en_ligne
		panneau._montrer_page("recherche")
		panneau.etat_recherche.text = "Personne ne cherche pour l'instant : tu es dans la liste, le prochain joueur te rejoindra."
		panneau.cadre_bot_recherche.visible = true
	if tick == 94:
		_capture("menu_recherche.png")
		root.remove_child(scene)
		scene.free()
		scene = load("res://scenes/menu.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
	if tick == 96:
		scene._afficher_page(1)
		scene._selectionner_joueurs(2)
	if tick == 110:
		_capture("menu_joueurs.png")
		root.remove_child(scene)
		scene.free()
		quit()
		return true
	return false


func _capture(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png(DOSSIER + nom)
	print("capture : ", nom)
