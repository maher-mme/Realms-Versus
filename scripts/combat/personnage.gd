class_name Personnage
extends CharacterBody2D
## ⚔️ Combattant 2D posé sur l'arène 3D, contrôlé au clavier ou par une IA (ia = true).
## Joueur 1 : flèches, Espace saut, J attaque, K spécial, L ultime, M garde (ou la manette).
## Joueur 2 : WASD, F saut, G attaque, H spécial, T ultime, R garde, ou la manette quand il
## a pris la deuxième pancarte du menu (voir Partie.configurer_manettes).
## Une direction tenue choisit la variante : Haut + attaque = attaque haut, Bas + spécial = spécial bas...
## Bas sur une plateforme = passer à travers.
##
## ⚔️ Animations utilisées si le personnage les possède : repos, marche, course, saut, chute,
## atterrissage, attaque, attaque_haut, attaque_bas, special_neutre, special_cote,
## special_haut, special_bas, ejection, bord. Une attaque sans animation est ignorée.
## Une animation <nom>_gauche remplace <nom> quand le personnage regarde à gauche.
## Un spécial lance un projectile si « projectiles » décrit sa trajectoire ; il utilise
## l'animation projectile_<neutre|cote|haut|bas> si elle existe, sinon un dessin par code.
##
## ⚔️ Dégâts façon Smash : chaque coup ajoute des pourcents, et plus le pourcentage est
## haut, plus l'éjection est forte. Sortir de la zone de jeu coûte une vie.

signal elimine(personnage: Personnage)

@export var joueur := 1
## ⚔️ true = contrôlé par scripts/combat/ia_simple.gd au lieu du clavier
@export var ia := false
## 🤖 Niveau du bot (indice dans Partie.NIVEAUX), posé par la scène de combat avant l'ajout
@export var niveau_ia := 2
## 🤖 Numéro du bot (1, 2, 3), le même que sa pancarte dans le menu ; 0 pour un humain
var numero_bot := 0
## 🤝 Équipe (1 ou 2) en mode 2 contre 2, 0 sinon : les coéquipiers ne se blessent pas
var equipe := 0
## ⚔️ Couleur dominante du personnage, pour les menus (remplie par l'outil de découpe)
@export var couleur := Color.WHITE
## ⚔️ Vitesse de déplacement (une seule : pas de course séparée)
@export var vitesse_course := 380.0
@export var acceleration_sol := 4000.0
@export var acceleration_air := 1800.0
@export var vitesse_saut := 820.0
@export var gravite := 2200.0
@export var chute_max := 1400.0
## ⚔️ Sauts possibles en l'air après avoir quitté le sol
@export var sauts_en_air := 1
## ⚔️ Hauteur minimale de la montée du spécial haut, en mètres du terrain (le plateau de
## l'île fait 24 m de large, les plateformes sont à 4 m) ; utilisable une seule fois
## tant qu'on n'a pas retouché le sol, comme le double saut
@export var hauteur_special_haut := 8.0
## 🪝 Grappin (Alizée) : pixels ajoutés à la distance et à la profondeur d'où l'on attrape le rebord de l'île
@export var allonge_bord := 0.0
@export var vies := 3
## ⚔️ Le spécial côté fait foncer le personnage en avant (traits de vitesse sur le dessin)
@export var ruee_special_cote := true
## 🔥 Effet dessiné autour du personnage pendant la ruée ("" : rien, "feu" : flammes, dans sa couleur n)
@export var effet_ruee := ""
## ⚔️ Projectiles des spéciaux, par direction (neutre, cote, haut, bas) :
## {"frame": image de l'animation où il part, "vitesse": [x, y], "gravite", "degats",
##  "angle", "force", "duree", "decalage": [x, y] depuis les pieds}
@export var projectiles := {}
## ⚔️ Coups propres au personnage, qui remplacent ceux de COUPS (rempli par l'outil de
## découpe) : {"special_neutre": {"degats", "angle", "force", "zone": [x, y, largeur, hauteur],
## "actif": [première, dernière image]}}
@export var coups := {}
## 💥 Attaque ultime propre au personnage (remplie par l'outil de découpe) :
## {"type": "autour" ou "devant", "rayon" (autour) ou "zone": [x, y, largeur, hauteur]
## (devant, depuis les pieds, tourné vers la droite), "degats", "angle", "force",
## "frame" (image de l'animation « ultime » où le coup tombe), "couleur" (de l'onde),
## et pour un ultime prolongé : "duree" (secondes pendant lesquelles l'animation reste
## figée sur l'image du coup et le coup se répète), "cadence" (secondes entre deux coups),
## "degats_tic" / "angle_tic" / "force_tic" (les coups intermédiaires, petits : ils
## poussent l'adversaire sans le libérer ; le dernier coup est le vrai, avec "degats")}
@export var ultime_config := {}
## ⚖️ Poids : au-dessus de 1 le combattant est lourd (éjecté moins loin), en dessous il est
## léger (éjecté plus loin). Réglé par l'outil de découpe (« proprietes »).
@export var poids := 1.0
## 🏷️ Nom affiché quand il diffère de l'identifiant mis en forme (un accent : « Sélène »)
@export var nom_propre := ""
## 📐 Inclinaison du dessin pendant une éjection, en degrés : les cubes de Cuberra penchent dans
## le sens du vol (0 pour les corps articulés, qui gardent leur pose). Réglée par l'outil de découpe.
@export var inclinaison_ejection := 0.0
## 📝 Une ligne pour l'écran de sélection : style du combattant, ses coups, son ultime
@export var fiche := ""
## 💥 Vitesse de remplissage de la jauge d'ultime (1 = normale ; plus bas pour un ultime
## très puissant, plus haut pour un ultime modeste), réglée par l'outil de découpe
@export var charge_ultime := 1.0
## ⚔️ En dehors de cette zone, le combattant perd une vie et réapparaît
@export var zone_de_jeu := Rect2(-1100.0, -1300.0, 2200.0, 2100.0)

## ⚔️ États pendant lesquels on ne contrôle plus le personnage (une animation se joue)
const ACTIONS := ["attaque", "attaque_haut", "attaque_bas", "attaque_cote", "special_neutre", "special_cote", "special_haut", "special_bas", "atterrissage", "ultime"]
## 💥 Attaque ultime : la jauge sous les vies est de l'énergie gagnée avec les coups donnés
## (× 0,5) et reçus (× 0,3). Elle se verse dans un cristal d'ultime (voir scripts/combat/objet.gd)
## tant qu'on le tient ; celui qui finit de remplir le cristal a son ultime prêt (ultime_pret)
## et la touche Ultime le déclenche.
## Chaque personnage pourra avoir sa propre animation « ultime » (planche « <Nom> - ultime.png »)
const ULTIME_MAX := 100.0
const ULTIME_RAYON := 300.0
const ULTIME_DEGATS := 25.0
const ULTIME_DUREE := 0.9 ## durée de l'onde dessinée ; la frappe tombe à 0,25 s
## ⚔️ Données des coups : dégâts en %, angle d'éjection en degrés, force, zone touchée
## (en pixels, personnage tourné vers la droite, origine aux pieds) et frames de
## l'animation pendant lesquelles le coup touche.
const COUPS := {
	"attaque": {"degats": 7.0, "angle": 30.0, "force": 1.0, "zone": Rect2(15, -75, 75, 60), "actif": [1, 3]},
	"attaque_haut": {"degats": 8.0, "angle": 80.0, "force": 1.0, "zone": Rect2(-40, -150, 80, 90), "actif": [1, 3]},
	"attaque_bas": {"degats": 6.0, "angle": 45.0, "force": 0.9, "zone": Rect2(-20, -40, 90, 50), "actif": [1, 3]},
	# ⚔️ Attaque de côté (attaque + une direction) : seulement pour qui a dessiné l'animation
	"attaque_cote": {"degats": 8.0, "angle": 35.0, "force": 1.1, "zone": Rect2(10, -80, 110, 70), "actif": [1, 4]},
	# ⚔️ Spécial neutre sans projectile = tourbillon autour du corps (épée qui tourne de
	# Nadir et Sylvain) ; un personnage qui lance un projectile neutre ne l'utilise pas
	"special_neutre": {"degats": 10.0, "angle": 55.0, "force": 1.2, "zone": Rect2(-90, -120, 180, 120), "actif": [1, 5]},
	"special_cote": {"degats": 11.0, "angle": 35.0, "force": 1.3, "zone": Rect2(10, -80, 80, 70), "actif": [1, 4]},
	# ⚔️ Spécial haut : la montée en flèche frappe dès le départ (image 0) et la zone descend jusqu'au
	# corps, sinon elle passait au-dessus d'un adversaire au sol avant même d'être active
	"special_haut": {"degats": 9.0, "angle": 85.0, "force": 1.2, "zone": Rect2(-50, -170, 100, 150), "actif": [0, 4]},
	"special_bas": {"degats": 13.0, "angle": 55.0, "force": 1.4, "zone": Rect2(-60, -60, 120, 70), "actif": [2, 4]},
}
const SCRIPT_PROJECTILE := preload("res://scripts/combat/projectile.gd")
const SCRIPT_IA := preload("res://scripts/combat/ia_simple.gd")
const SCRIPT_EFFETS := preload("res://scripts/combat/effets_personnage.gd")
## 🎨 Les huit couleurs de chaque combattant, façon Smash : un décalage de teinte (de 0 à 1,
## tour complet) appliqué à tout son dessin. La première est la couleur d'origine. On la
## choisit sur sa pancarte dans le menu ; deux exemplaires identiques sont séparés d'office.
const SHADER_VARIANTE := preload("res://shaders/variante.gdshader")
const DECALAGES_VARIANTES := [0.0, 0.45, 0.78, 0.22, 0.6, 0.1, 0.33, 0.9]
## 🧪 Texte flottant quand un effet d'objet commence
const NOMS_EFFETS := {"bouclier": "Bouclier !", "plume": "Plume de vent !", "ancre": "Ancre !", "colle": "Collé !", "gele": "Gelé !", "lent": "Ralenti !", "geant": "Géant !", "attire": "Aspiré !"}

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var forme: CollisionShape2D = $Forme

var id_personnage := ""
var etat := "repos"
var frame := 0 ## frames physiques écoulées dans l'état courant (60 par seconde)
var regard := 1 ## 1 = vers la droite, -1 = vers la gauche
var degats := 0.0
var sauts_restants := 0
var special_haut_dispo := true
var en_air_avant := false
var traverse := 0.0 ## temps restant pendant lequel on traverse les plateformes
var projectile_lance := false ## le spécial en cours a déjà lancé son projectile
var a_touche := false ## le coup en cours a déjà touché quelqu'un
var etourdi := 0.0 ## temps restant sans contrôle après un coup reçu
var invulnerable := 0.0 ## temps restant d'invulnérabilité après une réapparition
var retourne_ejection := false
var penche := 0.0 ## 📐 inclinaison actuelle du dessin (radians), voir _pencher
var pixels_par_unite := 48.0 ## 📏 pixels par mètre du terrain (posé par combat.gd : 32 × échelle)
var variante := 0 ## 👥 numéro d'exemplaire de ce combattant dans le match (0 = le premier)
var distant := false ## 🌐 hôte : ce combattant est l'invité, ses touches arrivent par le réseau
var miroir := false ## 🌐 invité : copie affichée, écrite par les états reçus (ni physique ni entrées)
var est_elimine := false
var cerveau: Node = null
var fumee: CPUParticles2D = null ## 💨 traînée de fumée pendant une éjection violente
var ultime := 0.0 ## 💥 jauge d'énergie, de 0 à ULTIME_MAX : elle se verse dans un cristal d'ultime
var ultime_pret := false ## 💎 true quand on a fini de remplir un cristal : la touche Ultime déclenche l'attaque
var onde_temps := -1.0 ## 💥 temps depuis le déclenchement de l'ultime (< 0 : aucune onde)
var ultime_frappe := false
var generation_ultime := 0 ## 🎯 change à chaque remise à zéro : les projectiles d'ultime encore en attente sont annulés
var ultime_tenue := 0.0 ## 💥 temps restant d'un ultime prolongé (0 : aucun en cours)
var ultime_prochain_tic := 0.0 ## 💥 temps avant le prochain coup d'un ultime prolongé
## 📊 Statistiques du match (écran de résultats, mode temps)
var degats_infliges := 0.0
var degats_encaisses := 0.0
var plus_gros_coup := 0.0 ## 📊 le coup le plus fort que j'ai donné
var chutes := 0 ## 📊 KO sans personne pour me frapper (tombé tout seul)
var ko_donnes := 0
var ko_recus := 0
## ⚔️ Enchaînement : trois attaques de base qui touchent d'affilée ; la troisième est un coup
## final plus fort (× 1,6, force 1,6) qui envoie loin. Il faut rester dans le délai entre deux.
const ENCHAINEMENT_DELAI := 0.7
var enchainement := 0 ## coups de base qui ont touché d'affilée
var enchainement_temps := 99.0 ## temps depuis le dernier coup de base
var recharges_special := {} ## 🔁 direction -> secondes avant de pouvoir relancer ce spécial à projectile (clé « recharge »)
var coup_final := false ## l'attaque en cours est le troisième coup
## 💎 Coups que le bouclier de cristal peut encore annuler
var bouclier_coups := 0
## 🍄 Échelle normale du sprite (la potion de géant l'agrandit, puis la rend)
var echelle_base := Vector2.ONE
## 🥊 Écrasement passager du sprite (coup donné, coup reçu), multiplié à son échelle
var ecrasement := Vector2.ONE
var _tween_ecrasement: Tween = null
## 👻 La pose précédente, pour laisser une image fantôme quand l'animation d'un coup avance
var _pose_prec := {}
## 🧲 Vers qui l'aimant m'attire (effet « attire »)
var attire_vers: Node2D = null
## 🎬 Vitesse du temps de fond (1, ou 0,3 pendant le ralenti du coup de grâce) : l'arrêt sur
## image revient à cette valeur, pas à 1
static var vitesse_temps := 1.0
var dernier_attaquant: Node = null ## 📊 qui m'a touché en dernier (pour lui compter mon KO)
var dernier_coup_temps := 99.0
## 🌬️ Poussée extérieure (vent, vague) appliquée chaque tick par les événements du terrain
var poussee := Vector2.ZERO
## 🛡️ Garde (touche tenue au sol) : les coups ne font qu'un quart de leurs dégâts et n'éjectent
## pas, mais elle s'use (endurance de 1 à 0 en GARDE_DUREE secondes de maintien, ou sous les
## coups) et se brise à zéro : on reste étourdi un moment. Elle se recharge quand on ne garde pas.
const GARDE_DUREE := 2.5
const GARDE_REGEN := 4.0
const GARDE_REDUCTION := 0.25
var endurance_garde := 1.0
## 🎯 Mannequin d'entraînement : ni clavier ni IA ; selon le réglage du menu pause il reste
## immobile, tient sa garde, ou riposte d'un coup après avoir été frappé
var mannequin := false
var riposte_faite := true
## ⚔️ Repères du terrain, remplis par la scène de combat
var bord_terrain := 384.0 ## demi-largeur du plateau, en pixels
var trous: Array[Vector2] = [] ## 🏛️ vides entre les îlots, Vector2(x gauche, x droit) en pixels (terrain en îlots seulement)
var zone_eau := Rect2() ## lac, en pixels (vide s'il n'y en a pas)
var zones_glace: Array[Rect2] = [] ## ❄️ parties verglacées du plateau, en pixels
## ❄️ Part de l'accélération qui reste sur la glace : on glisse et on freine mal
const GLISSE := 0.12
var point_reapparition := Vector2(0.0, -350.0)
var dans_eau := false
var trou_noir := 0.0 ## 🕳️ secondes restantes du trou noir de l'aimant d'ombre (dessiné autour de moi)
var temps_nage := 0.0 ## 🌊 secondes passées dans l'eau sans en sortir
var noyade := false ## 🌊 au-delà de DUREE_NAGE : il coule sans dégâts, avec de la mousse, jusqu'au KO (comme Smash)
const DUREE_NAGE := 10.0 ## 🌊 secondes de nage avant de couler (sauf sur l'île inondée)
var dans_eau_avant := false
var objet_tenu: Node2D = null ## objet ramassé, tenu dans la main
## 🧗 Accroche au bord de l'île : temps passé accroché, et délai pendant lequel on ne
## peut pas se raccrocher après avoir lâché
var bord_temps := 0.0
var bord_refus := 0.0
## 🧪 Effets des objets en cours : nom → secondes restantes. bouclier (absorbe un coup),
## plume (3 sauts en plus), ancre (lourd : éjection divisée par deux, plus lent),
## colle (ne bouge plus), gele (figé), lent (ralenti). Dessinés par effets_personnage.gd.
var effets := {}
## ⚔️ Entrées du tick en cours, remplies par le clavier ou par l'IA
var entrees := {
	"axe": 0.0, "haut": false, "bas": false, "saut": false, "bas_appui": false,
	"attaque": false, "special": false, "ultime": false, "gauche_appui": false, "droite_appui": false,
	"garde": false,
}


func _ready() -> void:
	# ⚔️ Les combattants sont sur la couche 3 et ne se heurtent qu'au décor (sol 1, plateformes 2) :
	# on se traverse, personne ne peut se tenir sur la tête d'un autre, et les objets qui
	# tombent passent au travers pour atterrir au sol
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 10.0 # 🏰 reste collé aux pentes (escaliers) en descendant
	sprite.animation_finished.connect(_fin_animation)
	sprite.frame_changed.connect(_sur_image_changee)
	sprite.play("repos")
	echelle_base = sprite.scale
	if not sprite.has_meta("offset_droite"):
		sprite.set_meta("offset_droite", sprite.offset) # 🔁 référence « regard à droite », aussi pour les miroirs en ligne
	var fx: Node2D = SCRIPT_EFFETS.new()
	fx.name = "Effets"
	add_child(fx)
	_creer_fumee()
	if ia:
		cerveau = SCRIPT_IA.new()
		cerveau.name = "IA"
		add_child(cerveau)


func nom_affiche() -> String:
	if nom_propre != "":
		return nom_propre
	return Partie.nom_affiche(id_personnage) if id_personnage != "" else String(name)


## 🏷️ En ligne : le pseudo du joueur au-dessus de sa tête (il suit le combattant sans se retourner)
func poser_pseudo(texte: String) -> void:
	if texte == "" or has_node("Pseudo"):
		return
	var hauteur_corps := 95.0
	if forme != null and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	var l := Label.new()
	l.name = "Pseudo"
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(180.0, 0.0)
	l.position = Vector2(-90.0, -hauteur_corps - 80.0) # 🏷️ (au-dessus de la flèche ; l'origine du combattant est à ses pieds)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 4
	add_child(l)


## 🎨 Couleur n du combattant (choisie dans le menu, ou imposée pour séparer deux exemplaires
## identiques) : on décale la teinte de son dessin et de sa couleur (projectiles, effets)
func poser_variante(n: int) -> void:
	variante = wrapi(n, 0, DECALAGES_VARIANTES.size())
	sprite.material = materiau_variante(variante)
	couleur = couleur_variante(couleur, variante)


## 🎨 Le matériau qui teinte un sprite dans la couleur n (null pour la couleur d'origine) ;
## sert aussi aux aperçus du menu
static func materiau_variante(n: int) -> ShaderMaterial:
	var decalage: float = DECALAGES_VARIANTES[wrapi(n, 0, DECALAGES_VARIANTES.size())]
	if is_zero_approx(decalage):
		return null
	var materiau := ShaderMaterial.new()
	materiau.shader = SHADER_VARIANTE
	materiau.set_shader_parameter("decalage_teinte", decalage)
	return materiau


## 🎨 Une couleur de base décalée comme le sprite l'est dans la couleur n
static func couleur_variante(base: Color, n: int) -> Color:
	var decalage: float = DECALAGES_VARIANTES[wrapi(n, 0, DECALAGES_VARIANTES.size())]
	return Color.from_hsv(fposmod(base.h + decalage, 1.0), base.s, base.v, base.a)


## 🖼️ Copie du sprite d'un combattant pour les portraits et aperçus : remise droite (regard
## à droite, décalage d'origine), teinte et vitesse normales.
static func copie_sprite(p: Personnage) -> AnimatedSprite2D:
	var s: AnimatedSprite2D = p.sprite.duplicate()
	s.offset = p.sprite.get_meta("offset_droite", p.sprite.offset)
	s.flip_h = false
	s.modulate = Color.WHITE
	s.speed_scale = 1.0
	s.rotation = 0.0 # 📐 (pas penchée, même en pleine éjection)
	s.position = Vector2.ZERO
	s.remove_meta("offset_droite")
	return s


## 🔁 Retourne un sprite non centré sans le déplacer : Godot miroite l'image dans son
## cadre, donc si l'ancre (les pieds) n'est pas au milieu du cadre, le dessin partirait
## de côté. On déplace l'offset pour que les pieds restent à l'origine.
static func retourner_sprite(s: AnimatedSprite2D, vers_la_gauche: bool) -> void:
	if not s.has_meta("offset_droite"):
		s.set_meta("offset_droite", s.offset)
	var offset_droite: Vector2 = s.get_meta("offset_droite")
	s.flip_h = vers_la_gauche
	if vers_la_gauche and s.sprite_frames != null and s.sprite_frames.has_animation(s.animation):
		var texture := s.sprite_frames.get_frame_texture(s.animation, 0)
		var largeur: float = float(texture.get_width()) if texture != null else 0.0
		s.offset = Vector2(-(largeur + offset_droite.x), offset_droite.y)
	else:
		s.offset = offset_droite


## 🤝 Même équipe que l'autre combattant (jamais vrai hors du mode équipes)
func est_allie(autre: Node) -> bool:
	return equipe != 0 and autre is Personnage and autre != self and autre.equipe == equipe


func _physics_process(delta: float) -> void:
	if est_elimine or miroir:
		return
	frame += 1
	if mannequin:
		_commandes_mannequin()
	elif ia and cerveau != null:
		cerveau.decider(entrees, delta)
	elif distant:
		# 🌐 Les touches de l'invité, reçues par le réseau
		var e: Dictionary = Partie.reseau.entrees_distantes()
		for cle in e:
			entrees[cle] = e[cle]
	else:
		_lire_clavier()
	if etat != "garde":
		endurance_garde = minf(1.0, endurance_garde + delta / GARDE_REGEN) # 🛡️ la garde se recharge
	_tic_effets(delta)
	_tic_ultime(delta)
	bord_refus -= delta
	dernier_coup_temps += delta
	enchainement_temps += delta
	for cle in recharges_special:
		recharges_special[cle] -= delta
	if etat == "bord":
		_au_bord(delta)
		_pencher(delta)
		return
	var axe: float = entrees["axe"]
	if a_effet("colle"):
		# 🟢 Collé par la bombe de slime : on ne bouge plus et on ne saute plus, mais on frappe encore
		axe = 0.0
		entrees["axe"] = 0.0
		entrees["saut"] = false
		entrees["bas_appui"] = false
	var au_sol := is_on_floor()
	dans_eau = zone_eau.has_area() and zone_eau.has_point(position + Vector2(0.0, -24.0))
	if dans_eau and not dans_eau_avant:
		_eclaboussure()
	trou_noir = maxf(trou_noir - delta, 0.0)
	if dans_eau:
		temps_nage += delta
	elif au_sol:
		temps_nage = 0.0 # 🌊 (ressortir d'un bond puis retomber ne remet pas le compteur : il faut toucher terre)
		noyade = false
	if au_sol or dans_eau:
		sauts_restants = sauts_en_air + (3 if a_effet("plume") else 0)
		special_haut_dispo = true
	if not au_sol and not dans_eau:
		velocity.y = minf(velocity.y + gravite * delta, chute_max)

	if traverse > 0.0:
		traverse -= delta
		if traverse <= 0.0:
			set_collision_mask_value(2, true)

	if invulnerable > 0.0:
		invulnerable -= delta
		sprite.modulate.a = 0.4 if fmod(invulnerable, 0.2) < 0.1 else 1.0
		if invulnerable <= 0.0:
			sprite.modulate.a = 1.0

	if au_sol and en_air_avant and not dans_eau and not etat in ACTIONS and etat != "ejecte":
		Sons.jouer("atterrissage")
		if _existe("atterrissage"):
			changer_etat("atterrissage")

	if etat == "ejecte":
		_pendant_ejection(au_sol, delta)
	elif a_effet("gele"):
		# 🧊 Figé par la pierre de glace : aucun contrôle
		velocity.x = move_toward(velocity.x, 0.0, acceleration_sol * delta)
	elif etat == "garde":
		_pendant_garde(delta)
	elif etat in ACTIONS:
		_pendant_action(axe, au_sol, delta)
		_verifier_coup()
	elif dans_eau and (noyade or (temps_nage >= DUREE_NAGE and Partie.terrain != "ile_inondee")):
		_couler(delta)
	elif dans_eau:
		_nager(axe, delta)
	else:
		_libre(axe, au_sol, delta)

	_verifier_bord()
	if a_effet("attire") and is_instance_valid(attire_vers) and not bool(attire_vers.get("est_elimine")) and etat != "ejecte":
		# 🧲 Aspiré vers celui qui a utilisé l'aimant
		var vers: Vector2 = attire_vers.global_position - global_position
		if vers.length() > 60.0:
			velocity.x = signf(vers.x) * 520.0
			if vers.y < -60.0:
				velocity.y = minf(velocity.y, -200.0)
	velocity += poussee * delta # 🌬️ vent ou vague d'un événement du terrain
	move_and_slide()
	en_air_avant = not is_on_floor()
	_pencher(delta)
	# ⚔️ Teinte bleutée sous l'eau, givrée si gelé, violette si ralenti
	var teinte := Color.WHITE
	if dans_eau:
		teinte = Color(0.62, 0.84, 1.0)
	elif a_effet("gele"):
		teinte = Color(0.7, 0.88, 1.0)
	elif a_effet("lent"):
		teinte = Color(0.85, 0.72, 1.0)
	sprite.modulate = Color(teinte.r, teinte.g, teinte.b, sprite.modulate.a)
	dans_eau_avant = dans_eau
	# 💨 Traînée de fumée tant qu'on vole vite après un coup
	var fume := etat == "ejecte" and velocity.length() > 450.0
	fumee.emitting = fume
	if fume:
		fumee.direction = -velocity.normalized()
	if etat == "ejecte":
		retourner_sprite(sprite, retourne_ejection)
	else:
		retourner_sprite(sprite, regard < 0 and not String(sprite.animation).ends_with("_gauche"))
	_verifier_zone()


## 🎯 Les commandes du mannequin selon Partie.mode_mannequin
func _commandes_mannequin() -> void:
	for cle in ["saut", "bas_appui", "attaque", "special", "ultime", "gauche_appui", "droite_appui", "haut", "bas"]:
		entrees[cle] = false
	entrees["axe"] = 0.0
	entrees["garde"] = Partie.mode_mannequin == 1 and is_on_floor()
	if Partie.mode_mannequin == 2 and not riposte_faite and etat == "repos" and dernier_attaquant is Personnage and is_instance_valid(dernier_attaquant):
		# 🎯 Riposte : un coup vers celui qui vient de le frapper, une fois qu'il a repris ses esprits
		riposte_faite = true
		regard = 1 if dernier_attaquant.global_position.x >= global_position.x else -1
		entrees["attaque"] = true


func _lire_clavier() -> void:
	var e := lire_entrees(joueur)
	for cle in e:
		entrees[cle] = e[cle]


## 🎮 Les touches du joueur numéro j (actions p1_* ou p2_*), dans un dictionnaire neuf.
## (L'invité en ligne lit les siennes ainsi et les envoie à l'hôte, voir en_ligne/reseau.gd.)
static func lire_entrees(j: int) -> Dictionary:
	var a := "p%d_" % j
	return {
		"axe": Input.get_axis(a + "gauche", a + "droite"),
		"haut": Input.is_action_pressed(a + "haut"),
		"bas": Input.is_action_pressed(a + "bas"),
		"saut": Input.is_action_just_pressed(a + "saut"),
		"bas_appui": Input.is_action_just_pressed(a + "bas"),
		"attaque": Input.is_action_just_pressed(a + "attaque"),
		"special": Input.is_action_just_pressed(a + "special"),
		"ultime": Input.is_action_just_pressed(a + "ultime"),
		"gauche_appui": Input.is_action_just_pressed(a + "gauche"),
		"droite_appui": Input.is_action_just_pressed(a + "droite"),
		"garde": InputMap.has_action(a + "garde") and Input.is_action_pressed(a + "garde"),
	}


# 🌐 --- Jeu en ligne ---------------------------------------------------------------------

## 🌐 Invité : ce combattant devient une copie affichée, écrite par les états reçus de l'hôte
var cible_miroir := Vector2.INF ## 🪞 invité : dernière position reçue de l'hôte, vers laquelle on glisse


## 🪞 Invité, à chaque tic : le miroir avance avec sa dernière vitesse connue puis glisse vers la
## position reçue, pour que les à-coups du réseau ne se voient pas
func lisser_miroir(delta: float) -> void:
	if not miroir or cible_miroir == Vector2.INF:
		return
	cible_miroir += velocity * delta * 0.5 # (prédiction douce entre deux états)
	position = position.lerp(cible_miroir, 0.5)


func devenir_miroir() -> void:
	miroir = true
	set_physics_process(false)
	sprite.pause() # 🖼️ l'image est posée à chaque état reçu
	if cerveau != null:
		cerveau.queue_free()
		cerveau = null


## 🌐 Hôte : tout ce que l'invité doit savoir pour afficher ce combattant (voir appliquer_etat_reseau)
func etat_reseau() -> Array:
	return [position, velocity, etat, frame, regard, degats, vies, ultime, ultime_pret, invulnerable, etourdi,
		String(sprite.animation), sprite.frame, sprite.flip_h, sprite.offset, sprite.modulate, sprite.rotation, sprite.position, sprite.scale, forme.scale,
		effets.keys(), endurance_garde, bouclier_coups, ultime_tenue, onde_temps, est_elimine, visible,
		degats_infliges, degats_encaisses, plus_gros_coup, chutes, ko_donnes, ko_recus, dans_eau, enchainement, coup_final, noyade, trou_noir]


## 🌐 Invité : écrit l'état reçu dans le miroir (dans l'ordre de etat_reseau)
func appliquer_etat_reseau(t: Array) -> void:
	if t.size() < 36:
		return
	# 🪞 La position vraie devient la cible du lissage ; on ne saute que si on est loin (KO, réapparition)
	cible_miroir = t[0]
	if cible_miroir == Vector2.INF or position.distance_to(cible_miroir) > 160.0:
		position = cible_miroir
	velocity = t[1]
	etat = t[2]
	frame = t[3]
	regard = t[4]
	degats = t[5]
	vies = t[6]
	ultime = t[7]
	ultime_pret = t[8]
	invulnerable = t[9]
	etourdi = t[10]
	var anim := String(t[11])
	if String(sprite.animation) != anim and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim):
		sprite.animation = anim
	sprite.frame = t[12]
	sprite.flip_h = t[13]
	sprite.offset = t[14]
	sprite.modulate = t[15]
	sprite.rotation = t[16]
	sprite.position = t[17]
	sprite.scale = t[18]
	forme.scale = t[19]
	var cles: Array = t[20]
	for k in effets.keys():
		if not k in cles:
			effets.erase(k)
	for k in cles:
		if not effets.has(k):
			effets[k] = 1.0
	endurance_garde = t[21]
	bouclier_coups = t[22]
	ultime_tenue = t[23]
	onde_temps = t[24]
	est_elimine = t[25]
	visible = t[26]
	degats_infliges = t[27]
	degats_encaisses = t[28]
	plus_gros_coup = t[29]
	chutes = t[30]
	ko_donnes = t[31]
	ko_recus = t[32]
	dans_eau = t[33]
	if t.size() > 36:
		noyade = t[36]
	if t.size() > 37:
		trou_noir = t[37]
	enchainement = t[34]
	coup_final = t[35]
	if fumee != null:
		fumee.emitting = etat == "ejecte" and velocity.length() > 450.0
		if fumee.emitting:
			fumee.direction = -velocity.normalized() # 💨 (derrière lui, comme chez l'hôte)


## 🌐 Invité : le miroir d'un projectile créé chez l'hôte (même fabrication, sans physique ni contact)
func creer_projectile_miroir(p: Dictionary, animation_defaut: String) -> Area2D:
	var elimine_avant := est_elimine
	est_elimine = false
	var projectile := _creer_projectile(p, animation_defaut)
	est_elimine = elimine_avant
	if projectile != null:
		projectile.devenir_miroir()
	return projectile


func _libre(axe: float, au_sol: bool, delta: float) -> void:
	if axe != 0.0:
		regard = 1 if axe > 0.0 else -1
	var accel := acceleration_sol * facteur_sol() if au_sol else acceleration_air
	velocity.x = move_toward(velocity.x, axe * vitesse_course * facteur_vitesse(), accel * delta)

	if entrees["saut"]:
		if au_sol:
			_sauter()
		elif sauts_restants > 0:
			sauts_restants -= 1
			_sauter()
	elif au_sol and entrees["bas_appui"] and _sur_plateforme():
		set_collision_mask_value(2, false)
		traverse = 0.3
	elif au_sol and velocity.y >= 0.0 and entrees["garde"] and endurance_garde > 0.15:
		_commencer_garde()
	else:
		_gerer_attaques(axe, au_sol)

	if etat in ACTIONS or etat == "garde":
		return
	if au_sol and velocity.y >= 0.0:
		# ⚔️ (velocity.y < 0 : on vient de sauter, le sol n'est plus d'actualité même si
		# is_on_floor le dit encore ce tick-ci ; sinon « repos » clignotait au départ du saut)
		changer_etat("marche" if axe != 0.0 else "repos")
	elif not au_sol and etat != "saut" and etat != "chute":
		changer_etat("chute")


## 🧗 En tombant tout près du rebord de l'île, un peu en dessous du plateau, on s'y
## accroche : les sauts et le spécial haut sont rendus, et on peut remonter tranquillement.
func _verifier_bord() -> void:
	if bord_refus > 0.0 or is_on_floor() or dans_eau or etat == "ejecte" or etat in ACTIONS:
		return
	if a_effet("gele"):
		return
	var cote := 1 if position.x > 0.0 else -1
	var distance := absf(position.x) - bord_terrain # > 0 : en dehors de l'île
	if distance < -6.0 or distance > 70.0 + allonge_bord:
		return
	if position.y < 10.0 or position.y > 130.0 + allonge_bord: # les pieds un peu sous le niveau du plateau
		return
	etat = "bord"
	frame = 0
	bord_temps = 0.0
	position = Vector2(cote * (bord_terrain + 40.0), 70.0)
	velocity = Vector2.ZERO
	regard = -cote # face à l'île
	sauts_restants = sauts_en_air
	special_haut_dispo = true
	invulnerable = maxf(invulnerable, 0.5)
	if not _jouer("bord"):
		_jouer("chute")
	retourner_sprite(sprite, regard < 0 and not String(sprite.animation).ends_with("_gauche"))


## 🧗 Accroché au bord : Haut, Espace ou la direction vers l'île font remonter d'un bond
## sur le plateau ; Bas ou la direction opposée lâchent prise.
func _au_bord(delta: float) -> void:
	velocity = Vector2.ZERO
	bord_temps += delta
	var cote := 1 if position.x > 0.0 else -1
	var axe: float = entrees["axe"]
	if invulnerable > 0.0:
		invulnerable -= delta
		sprite.modulate.a = 0.4 if fmod(invulnerable, 0.2) < 0.1 else 1.0
		if invulnerable <= 0.0:
			sprite.modulate.a = 1.0
	if bord_temps < 0.12 or a_effet("gele"):
		return # 🧊 gelé au bord : on ne remonte pas
	var vers_ile := axe * -cote > 0.0
	var vers_vide := axe * cote > 0.0
	if entrees["saut"] or entrees["haut"] or vers_ile:
		# 🧗 Remonte sur le plateau d'un petit bond
		position = Vector2(cote * (bord_terrain - 48.0), -4.0)
		velocity = Vector2(-cote * 120.0, -360.0)
		bord_refus = 0.3
		etat = "saut"
		frame = 0
		sprite.play("saut")
	elif entrees["bas"] or vers_vide:
		# 🧗 Lâche prise
		bord_refus = 0.5
		velocity.y = 60.0
		etat = "repos"
		changer_etat("chute")


## ⚔️ Dans le lac : on se déplace librement, plus lentement, avec Haut et Bas pour monter
## et descendre. Espace donne une brasse vers le haut ; seulement une fois à la surface,
## Espace fait un vrai saut hors de l'eau. Les attaques restent possibles.
func _nager(axe: float, delta: float) -> void:
	if axe != 0.0:
		regard = 1 if axe > 0.0 else -1
	var vertical := 0.0
	var a_la_surface := position.y - 24.0 < zone_eau.position.y + 10.0
	if entrees["haut"] and not a_la_surface:
		vertical -= 1.0 # 🌊 (à la surface, Haut ne fait plus que flotter : seul le saut fait sortir)
	if entrees["bas"]:
		vertical += 1.0
	velocity.x = move_toward(velocity.x, axe * vitesse_course * 0.55 * facteur_vitesse(), 1600.0 * delta)
	# ⚔️ Sans commande, on coule tout doucement
	velocity.y = move_toward(velocity.y, vertical * 260.0 + 35.0, 1400.0 * delta)
	if a_la_surface and velocity.y < 0.0 and not entrees["saut"]:
		velocity.y = 0.0
	if entrees["saut"]:
		velocity.y = -vitesse_saut * 0.85 if a_la_surface else -400.0
	_gerer_attaques(axe, false)
	if etat in ACTIONS:
		return
	if _existe("nage"):
		changer_etat("nage")
	else:
		changer_etat("chute")


## 🌊 Trop longtemps dans l'eau : il coule, l'image du coup reçu mais sans dégâts, de la mousse
## (effets_personnage.gd), et le KO arrive quand il sort de la zone de jeu par le bas
func _couler(delta: float) -> void:
	if not noyade:
		noyade = true
		Sons.jouer("splash")
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	velocity.y = move_toward(velocity.y, 200.0, 600.0 * delta)
	if etat != "noyade":
		etat = "noyade"
		frame = 0
		_jouer_ejection(regard)
	if position.y > zone_eau.position.y + 320.0 or position.y > zone_eau.end.y - 20.0:
		position.y = zone_de_jeu.end.y + 40.0 # 🌊 assez profond : c'est fini, comme sortir par le bas


# 🛡️ --- Garde ---------------------------------------------------------------------------

## 🛡️ Se mettre en garde : on s'arrête, avec l'animation « garde » si elle est dessinée (sinon
## le repos) et la bulle dessinée par effets_personnage.gd
func _commencer_garde() -> void:
	etat = "garde"
	frame = 0
	velocity.x *= 0.3
	if not _jouer("garde"):
		# 🛡️ Pas de pose de garde dessinée : on se ramasse, figé sur la pose d'atterrissage
		if _jouer("atterrissage"):
			sprite.pause()
			sprite.frame = 0
		else:
			_jouer("repos")
	Sons.jouer("bouclier", -10.0)


func _pendant_garde(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, acceleration_sol * facteur_sol() * delta)
	if not mannequin:
		endurance_garde -= delta / GARDE_DUREE # 🎯 (le mannequin d'entraînement garde sans s'user)
	if endurance_garde <= 0.0:
		_briser_garde()
	elif not entrees["garde"] or not is_on_floor():
		changer_etat("repos" if is_on_floor() else "chute")


## 🛡️ Coup reçu en garde : un quart des dégâts, un petit recul, et la garde s'use d'autant
func _encaisser_en_garde(valeur: float, direction: int, attaquant: Node) -> void:
	var amorti := valeur * GARDE_REDUCTION
	degats += amorti
	degats_encaisses += amorti # 📊 (compté pour le tableau de fin, comme chez l'attaquant)
	endurance_garde -= valeur / 40.0
	if attaquant is Personnage:
		attaquant.degats_infliges += amorti
		attaquant.gagner_ultime(valeur * 0.25)
		dernier_attaquant = attaquant
		dernier_coup_temps = 0.0
	velocity.x = direction * 170.0
	_chiffre_degats(amorti, true)
	_etincelles(Color(couleur.lightened(0.5), 0.8), 8)
	Sons.jouer("bouclier")
	_secouer(valeur * 0.3)
	if endurance_garde <= 0.0:
		_briser_garde()


## 🛡️ Garde brisée : un petit bond en arrière et un bon moment d'étourdissement
func _briser_garde() -> void:
	endurance_garde = 0.0
	etourdi = 1.6
	velocity = Vector2(-regard * 120.0, -260.0)
	etat = "ejecte"
	frame = 0
	_jouer_ejection(-regard)
	_texte_flottant("Garde brisée !", Color(1.0, 0.55, 0.4))
	_etincelles(Color(couleur.lightened(0.4), 0.9), 20)
	Sons.jouer_ou("garde_brisee", "bloque")
	_secouer(12.0)


func _gerer_attaques(axe: float, au_sol: bool) -> void:
	if entrees["ultime"] and ultime_pret:
		_lancer_ultime()
		return
	if entrees["attaque"]:
		if entrees["haut"]:
			changer_etat("attaque_haut")
		elif entrees["bas"]:
			changer_etat("attaque_bas")
		elif axe != 0.0 and _existe("attaque_cote"):
			changer_etat("attaque_cote")
		elif objet_tenu != null and objet_tenu.usage() != "charge":
			# ⚔️ Le bouton d'attaque utilise l'objet qu'on tient (sauf le cristal, qui se charge tout seul)
			var objet := objet_tenu
			objet_tenu = null
			objet.utiliser(self)
		else:
			var objet: Node = null
			if objet_tenu == null:
				objet = _objet_a_portee()
			if objet != null:
				objet.ramasser(self)
				objet_tenu = objet
				Sons.jouer("ramasser")
			else:
				# ⚔️ Troisième coup de base d'affilée qui a touché : le coup final (avec l'animation
				# de côté si elle est dessinée)
				var final := enchainement >= 2 and enchainement_temps < ENCHAINEMENT_DELAI
				if final:
					enchainement = 0
					if not changer_etat("attaque_cote"):
						changer_etat("attaque")
						# 🎬 Sans attaque de côté dessinée, le coup final prend la pose du spécial
						# côté (seulement l'image : les dégâts restent ceux de l'attaque, × 1,6)
						_jouer("special_cote")
					coup_final = true
				else:
					changer_etat("attaque")
	elif entrees["special"]:
		if entrees["haut"]:
			# ⚔️ Une seule montée par passage en l'air, d'au moins hauteur_special_haut mètres
			if special_haut_dispo and changer_etat("special_haut"):
				special_haut_dispo = false
				var pixels_par_metre := pixels_par_unite # 📏 posé par combat.gd (le bord n'est pas toujours à 12 m)
				if not a_effet("colle"): # 🟢 collé : le coup part, pas la montée
					velocity.y = -sqrt(2.0 * gravite * hauteur_special_haut * pixels_par_metre)
		elif entrees["bas"]:
			if changer_etat("special_bas") and not au_sol and not a_effet("colle"):
				velocity.y = chute_max
		elif axe != 0.0:
			if float(recharges_special.get("cote", 0.0)) <= 0.0:
				changer_etat("special_cote")
		elif float(recharges_special.get("neutre", 0.0)) <= 0.0:
			# 🔁 (un spécial très court, comme celui de Ghost, tirait en rafale si on martelait le bouton)
			changer_etat("special_neutre")


## 💥 Déclenche l'ultime : le personnage se fige un instant, invulnérable, et une onde de
## choc part de lui (dessinée par effets_personnage.gd) ; la frappe tombe un peu après.
func _lancer_ultime() -> void:
	ultime = 0.0
	ultime_pret = false
	etat = "ultime"
	frame = 0
	a_touche = false
	projectile_lance = false
	ultime_frappe = false
	ultime_tenue = 0.0
	onde_temps = 0.0
	velocity = Vector2.ZERO
	invulnerable = maxf(invulnerable, 0.9 + float(ultime_config.get("duree", 0.0)))
	# 💥 L'animation « ultime » dessinée par l'utilisateur si elle existe, sinon le spécial
	if not _jouer("ultime") and not _jouer("special_neutre"):
		_jouer("attaque")
	_texte_flottant("ULTIME !", Color(1.0, 0.85, 0.3))
	Sons.jouer("ultime")


func _tic_ultime(delta: float) -> void:
	if onde_temps < 0.0:
		return
	onde_temps += delta
	if not ultime_frappe:
		# 💥 Le coup tombe à l'image prévue de l'animation « ultime » du personnage, sinon à 0,25 s
		var image := int(ultime_config.get("frame", -1))
		var pret := false
		if etat == "ultime" and image >= 0 and String(sprite.animation).begins_with("ultime"):
			pret = sprite.frame >= image
		else:
			pret = onde_temps >= 0.25
		if pret or onde_temps >= 0.7:
			ultime_frappe = true
			var duree := float(ultime_config.get("duree", 0.0))
			_frapper_ultime(duree <= 0.0, true)
			if duree > 0.0 and etat == "ultime":
				# 💥 Ultime prolongé : l'animation se fige sur l'image du coup, et le coup se
				# répète à chaque « cadence » jusqu'au dernier, le vrai
				ultime_tenue = duree
				ultime_prochain_tic = float(ultime_config.get("cadence", 0.25))
				sprite.pause()
	elif ultime_tenue > 0.0:
		if etat != "ultime":
			ultime_tenue = 0.0 # 💥 interrompu (tombé dans le vide…) : l'animation en cours a repris
		else:
			ultime_tenue -= delta
			ultime_prochain_tic -= delta
			velocity.x = 0.0
			if ultime_tenue <= 0.0:
				_frapper_ultime(true, true)
				onde_temps = 0.0 # 💥 l'onde repart pour le coup final
				sprite.play() # l'animation reprend, se termine et rend la main
			elif ultime_prochain_tic <= 0.0:
				ultime_prochain_tic += float(ultime_config.get("cadence", 0.25))
				_frapper_ultime(false, false)
	if onde_temps > ULTIME_DUREE and ultime_tenue <= 0.0:
		onde_temps = -1.0


## 💥 Les adversaires touchés sont projetés loin : « autour » frappe dans un rayon, chacun
## du côté où il se trouve ; « devant » frappe dans une zone devant soi, vers l'avant ;
## « projectiles » lance les projectiles décrits, chacun après son petit délai.
## final = false : coup intermédiaire d'un ultime prolongé (petit, il pousse seulement)
func _frapper_ultime(final := true, avec_eclair := true) -> void:
	var type: String = ultime_config.get("type", "autour")
	if type == "bulle":
		# 🫧 Une grosse bulle lente part devant soi : elle capture le premier adversaire touché,
		# l'emporte vers le haut puis éclate et le projette
		var bulle: Dictionary = ultime_config.get("bulle", {})
		var p: Dictionary = bulle.duplicate()
		p["porteur"] = true
		p["image"] = 0
		_creer_projectile(p, "projectile_ultime")
		var hud_b: Node = _hud()
		if hud_b != null and hud_b.has_method("eclair"):
			hud_b.eclair(Color(Color(String(ultime_config.get("couleur", "ffd94d"))).lightened(0.4), 0.45))
		return
	if type == "racines":
		# 🌿 Des racines jaillissent sous chaque adversaire : il est retenu (effet « collé »), puis
		# les racines s'ouvrent et le projettent en l'air. Variante « au_sol » (le séisme de
		# Grondar) : seulement ceux qui touchent le sol, sans retenue, et l'écran tremble
		var racines: Dictionary = ultime_config.get("racines", {})
		var n := 0
		if float(racines.get("secousse", 0.0)) > 0.0:
			_secouer(float(racines["secousse"]))
		var proche: Node = null # 🌺 « plus_proche » : la fleur géante de Flora n'avale que l'adversaire le plus proche
		if bool(racines.get("plus_proche", false)):
			var distance := INF
			for autre in get_tree().get_nodes_in_group("joueurs"):
				if autre != self and autre is Personnage and not autre.est_elimine and not est_allie(autre) and position.distance_to(autre.position) < distance:
					distance = position.distance_to(autre.position)
					proche = autre
		for autre in get_tree().get_nodes_in_group("joueurs"):
			if autre == self or not (autre is Personnage) or autre.est_elimine or est_allie(autre):
				continue
			if proche != null and autre != proche:
				continue
			if bool(racines.get("au_sol", false)) and not autre.is_on_floor():
				continue # 🪨 en l'air, à l'abri du séisme
			if float(racines.get("colle", 2.2)) > 0.0:
				autre.appliquer_effet("colle", float(racines.get("colle", 2.2)))
			if racines.has("effet"):
				# ❄️ « effet » : [nom, durée] posé sur chaque cible (le blizzard de Frimia gèle)
				autre.appliquer_effet(String(racines["effet"][0]), float(racines["effet"][1]))
			# 🌿 (tout est réglé avant l'entrée dans l'arbre : un projectile fixe ne doit pas frapper au contact)
			var pied: Vector2 = autre.position
			if not autre.is_on_floor():
				# 🌿 En l'air : la racine pousse du sol juste en dessous (s'il y en a un à moins de 600 px)
				var requete := PhysicsRayQueryParameters2D.create(autre.global_position + Vector2(0.0, -10.0), autre.global_position + Vector2(0.0, 600.0), 3)
				var sol := get_world_2d().direct_space_state.intersect_ray(requete)
				if bool(racines.get("partout", false)):
					pass # ⚡ la foudre de Nitro tombe sur lui en plein vol, même au-dessus du vide
				elif sol.is_empty():
					continue
				else:
					pied = sol["position"]
			var p: Dictionary = racines.duplicate()
			p["image"] = 0
			p["muet"] = n > 0
			p["fixe"] = true
			p["cible"] = autre
			p["position"] = pied
			_creer_projectile(p, "projectile_ultime")
			n += 1
		var hud_r: Node = _hud()
		if hud_r != null and hud_r.has_method("eclair"):
			hud_r.eclair(Color(Color(String(ultime_config.get("couleur", "ffd94d"))).lightened(0.4), 0.45))
		return
	if type == "orbite":
		# 🛡️ Barrière : des pièces tournent autour de soi quelques secondes et frappent tout
		# adversaire qu'elles croisent ; on garde le contrôle pendant ce temps
		var orbite: Dictionary = ultime_config.get("orbite", {})
		var combien := int(orbite.get("nombre", 5))
		for i in combien:
			var piece: Dictionary = orbite.duplicate()
			piece["orbite_phase"] = TAU * float(i) / float(maxi(combien, 1))
			piece["image"] = i # 🖼️ chacune montre un des dessins (gantelet, heaume, bouclier…)
			piece["muet"] = i > 0
			_creer_projectile(piece, "projectile_ultime")
		var hud_o: Node = _hud()
		if hud_o != null and hud_o.has_method("eclair"):
			hud_o.eclair(Color(Color(String(ultime_config.get("couleur", "ffd94d"))).lightened(0.4), 0.45))
		return
	if type == "essaim":
		# 🦋 Nuée : de petits projectiles guidés partent en éventail au-dessus de soi, l'un après
		# l'autre, puis foncent chacun sur l'adversaire le plus proche et le piquent
		var essaim: Dictionary = ultime_config.get("essaim", {})
		var nombre := int(essaim.get("nombre", 10))
		var allure := float(essaim.get("vitesse", 420.0))
		for i in nombre:
			var p: Dictionary = essaim.duplicate()
			var a := deg_to_rad(lerpf(-20.0, -160.0, float(i) / float(maxi(nombre - 1, 1))))
			p["vitesse"] = [cos(a) * allure, sin(a) * allure]
			p["muet"] = i % 3 != 0 # 🔊 un son sur trois, sinon ça crépite
			var attente := float(essaim.get("intervalle", 0.12)) * i
			if attente <= 0.0:
				_creer_projectile(p, "projectile_ultime")
			else:
				get_tree().create_timer(attente, false).timeout.connect(_creer_projectile_differe.bind(p, generation_ultime))
		var hud_e: Node = _hud()
		if hud_e != null and hud_e.has_method("eclair"):
			hud_e.eclair(Color(Color(String(ultime_config.get("couleur", "ffd94d"))).lightened(0.4), 0.45))
		return
	if type == "projectiles":
		for p in ultime_config.get("projectiles", []):
			var delai := float(p.get("delai", 0.0))
			if delai <= 0.0:
				_creer_projectile(p, "projectile_ultime")
			else:
				get_tree().create_timer(delai, false).timeout.connect(_creer_projectile_differe.bind(p, generation_ultime))
		var hud_p: Node = _hud()
		if hud_p != null and hud_p.has_method("eclair"):
			hud_p.eclair(Color(Color(String(ultime_config.get("couleur", "ffd94d"))).lightened(0.4), 0.5))
		return
	var puissance := float(ultime_config.get("degats", ULTIME_DEGATS))
	var angle := float(ultime_config.get("angle", 50.0))
	var force := float(ultime_config.get("force", 1.8))
	if not final:
		puissance = float(ultime_config.get("degats_tic", puissance * 0.15))
		angle = float(ultime_config.get("angle_tic", 12.0))
		force = float(ultime_config.get("force_tic", 0.35))
	var rayon := float(ultime_config.get("rayon", ULTIME_RAYON))
	var zone := Rect2()
	if type == "devant":
		var z: Array = ultime_config.get("zone", [10, -300, 320, 300])
		zone = Rect2(float(z[0]), float(z[1]), float(z[2]), float(z[3]))
		if regard < 0:
			zone = Rect2(-zone.end.x, zone.position.y, zone.size.x, zone.size.y)
		zone.position += global_position
	var centre := global_position + Vector2(0.0, -45.0)
	for autre in get_tree().get_nodes_in_group("joueurs"):
		if autre == self or not (autre is Personnage) or autre.est_elimine or est_allie(autre):
			continue
		var touche: bool
		if type == "devant":
			touche = zone.intersects(autre.rect_corps())
		else:
			touche = autre.global_position.distance_to(centre) <= rayon
		if not touche:
			continue
		var direction := 1 if autre.global_position.x >= global_position.x else -1
		if type == "devant":
			direction = regard
		elif not final and bool(ultime_config.get("attire", false)):
			direction = -direction # 🕳️ ultime qui aspire : les petits coups ramènent vers soi, le dernier projette
		autre.subir_coup(puissance, direction, angle, force, self)
	if not avec_eclair:
		return
	var hud: Node = _hud()
	if hud != null and hud.has_method("eclair"):
		var teinte := Color(String(ultime_config.get("couleur", "ffd94d")))
		hud.eclair(Color(teinte.lightened(0.4), 0.6))


## 💥 La jauge d'énergie monte quand on donne ou reçoit des coups (plafonnée)
func gagner_ultime(valeur: float) -> void:
	ultime = minf(ULTIME_MAX, ultime + valeur * charge_ultime)


## 💎 Un cristal d'ultime vient d'être rempli par ce personnage : son ultime est prêt
func preparer_ultime() -> void:
	ultime_pret = true
	ultime = ULTIME_MAX
	_texte_flottant("Ultime prêt !", Color(1.0, 0.85, 0.3))
	Sons.jouer("ultime_pret")


## ⚔️ Objet posé assez près pour être ramassé (le plus proche s'il y en a plusieurs).
func _objet_a_portee() -> Node2D:
	var meilleur: Node2D = null
	var distance := INF
	for o in get_tree().get_nodes_in_group("objets"):
		if not o.est_libre():
			continue
		if o.type == "cristal_ultime" and ultime_pret:
			continue # 💎 inutile en main quand l'ultime est déjà prêt : on le laisse aux autres
		var ecart: Vector2 = o.global_position - global_position
		if absf(ecart.x) < 52.0 and absf(ecart.y) < 72.0 and ecart.length() < distance:
			distance = ecart.length()
			meilleur = o
	return meilleur


## ⚔️ Soin reçu (potion) : retire des pourcents, avec un texte qui flotte et des étincelles.
func soigner(valeur: float) -> void:
	var avant := degats
	degats = maxf(0.0, degats - valeur)
	_texte_flottant("-%d %%" % int(avant - degats), Color(0.45, 1.0, 0.65))
	_etincelles(Color(0.5, 0.9, 1.0, 0.9), 16)
	Sons.jouer("potion")


## 🧪 Un effet d'objet commence (voir Objet) : il dure « duree » secondes au plus
func appliquer_effet(nom: String, duree: float) -> void:
	if invulnerable > 0.0 and nom in ["colle", "gele", "lent", "attire"]:
		return # 🧪 pas de mauvais sort sur quelqu'un qui vient de réapparaître
	effets[nom] = duree
	match nom:
		"plume":
			sauts_restants = sauts_en_air + 3
			Sons.jouer("plume")
		"gele":
			# 🧊 L'animation se fige aussi ; une garde en cours est rompue
			if etat == "garde":
				changer_etat("repos")
			sprite.speed_scale = 0.0
			velocity.x = 0.0
			Sons.jouer("gling") # 🔊 « gling » du gel
		"lent":
			if not a_effet("gele"):
				sprite.speed_scale = 0.6
		"bouclier":
			bouclier_coups = 2 # 💎 deux coups annulés
			Sons.jouer("bouclier")
		"ancre":
			Sons.jouer("ancre")
		"geant":
			# 🍄 Plus grand (sprite et zone du corps), coups × 1,4, dur à éjecter, un peu plus lent
			sprite.scale = echelle_base * 1.35 * ecrasement
			forme.scale = Vector2(1.35, 1.35)
			Sons.jouer_ou("geant", "potion")
	if NOMS_EFFETS.has(nom):
		_texte_flottant(NOMS_EFFETS[nom], Color(1.0, 0.95, 0.6))


func a_effet(nom: String) -> bool:
	return effets.has(nom)


## ❄️ Sur la glace (plateforme glissante ou partie verglacée du plateau), l'accélération et
## le freinage au sol sont très réduits : on glisse.
func facteur_sol() -> float:
	return GLISSE if sur_glace() else 1.0


func sur_glace() -> bool:
	if not is_on_floor():
		return false
	for i in get_slide_collision_count():
		var autre := get_slide_collision(i).get_collider()
		if autre != null and autre.is_in_group("glissant"):
			return true
	for zone in zones_glace:
		if zone.has_point(position):
			return true
	return false


## 🧪 Vitesse de déplacement selon les effets : ralenti par le sablier, alourdi par l'ancre
func facteur_vitesse() -> float:
	var f := 1.0
	if a_effet("lent"):
		f *= 0.5
	if a_effet("ancre"):
		f *= 0.7
	if a_effet("geant"):
		f *= 0.85
	return f


func _tic_effets(delta: float) -> void:
	for nom in effets.keys():
		effets[nom] -= delta
		if effets[nom] <= 0.0:
			_retirer_effet(nom)


func _retirer_effet(nom: String) -> void:
	effets.erase(nom)
	if nom == "gele" or nom == "lent":
		sprite.speed_scale = 0.0 if a_effet("gele") else (0.6 if a_effet("lent") else 1.0)
	elif nom == "plume":
		sauts_restants = mini(sauts_restants, sauts_en_air)
	elif nom == "geant":
		sprite.scale = echelle_base
		forme.scale = Vector2.ONE
	elif nom == "attire":
		attire_vers = null


func _etincelles(teinte: Color, nombre: int) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("etincelles", [Partie.reseau.indice_de(self), teinte, nombre])
	var etincelles := CPUParticles2D.new()
	etincelles.position = Vector2(0.0, -34.0)
	etincelles.emitting = true
	etincelles.one_shot = true
	etincelles.explosiveness = 0.9
	etincelles.amount = nombre
	etincelles.lifetime = 0.8
	etincelles.direction = Vector2(0.0, -1.0)
	etincelles.spread = 70.0
	etincelles.initial_velocity_min = 60.0
	etincelles.initial_velocity_max = 140.0
	etincelles.gravity = Vector2(0.0, -40.0)
	etincelles.scale_amount_min = 3.0
	etincelles.scale_amount_max = 5.0
	etincelles.color = teinte
	add_child(etincelles)
	get_tree().create_timer(1.2).timeout.connect(etincelles.queue_free)


## 💨 Petits nuages gris qui restent derrière le corps éjecté, grossissent puis s'effacent
func _creer_fumee() -> void:
	fumee = CPUParticles2D.new()
	fumee.name = "Fumee"
	fumee.emitting = false
	fumee.amount = 28
	fumee.lifetime = 0.55
	fumee.local_coords = false
	fumee.position = Vector2(0.0, -40.0)
	fumee.spread = 25.0
	fumee.initial_velocity_min = 30.0
	fumee.initial_velocity_max = 80.0
	fumee.scale_amount_min = 7.0
	fumee.scale_amount_max = 11.0
	var taille := Curve.new()
	taille.add_point(Vector2(0.0, 0.6))
	taille.add_point(Vector2(0.3, 1.0))
	taille.add_point(Vector2(1.0, 0.1))
	fumee.scale_amount_curve = taille
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.95, 0.95, 0.95, 0.75))
	degrade.set_color(1, Color(0.8, 0.8, 0.85, 0.0))
	fumee.color_ramp = degrade
	fumee.z_index = -1
	add_child(fumee)


func _texte_flottant(texte: String, teinte: Color) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("texte", [Partie.reseau.indice_de(self), texte, teinte])
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_font_size_override("font_size", 26)
	etiquette.add_theme_color_override("font_color", teinte)
	etiquette.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	etiquette.add_theme_constant_override("outline_size", 6)
	etiquette.position = global_position + Vector2(-30.0, -110.0)
	etiquette.z_index = 5
	get_parent().add_child(etiquette)
	var tween := etiquette.create_tween() # (lié à l'étiquette : meurt avec elle)
	tween.tween_property(etiquette, "position:y", etiquette.position.y - 45.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiquette, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tween.tween_callback(etiquette.queue_free)


## ⚔️ Gerbe d'eau quand on plonge : quelques gouttes bleu clair qui retombent.
func _eclaboussure() -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("eclaboussure", [Partie.reseau.indice_de(self)])
	Sons.jouer("eau")
	var gouttes := CPUParticles2D.new()
	gouttes.name = "Eclaboussure"
	gouttes.position = Vector2(position.x, zone_eau.position.y)
	gouttes.emitting = true
	gouttes.one_shot = true
	gouttes.explosiveness = 1.0
	gouttes.amount = 22
	gouttes.lifetime = 0.7
	gouttes.direction = Vector2(0.0, -1.0)
	gouttes.spread = 55.0
	gouttes.initial_velocity_min = 220.0
	gouttes.initial_velocity_max = 420.0
	gouttes.gravity = Vector2(0.0, 900.0)
	gouttes.scale_amount_min = 4.0
	gouttes.scale_amount_max = 7.0
	gouttes.color = Color(0.6, 0.85, 1.0, 0.9)
	get_parent().add_child(gouttes)
	get_tree().create_timer(1.2).timeout.connect(gouttes.queue_free)


func _pendant_action(axe: float, au_sol: bool, delta: float) -> void:
	if etat == "ultime":
		velocity.x = move_toward(velocity.x, 0.0, acceleration_sol * delta) # 💥 figé pendant l'ultime, même en l'air
	elif etat == "special_cote" and ruee_special_cote and frame < 24 and not a_effet("colle"):
		# ⚔️ Ruée vers l'avant pendant les 24 premières frames, puis freinage (pas si collé)
		velocity.x = regard * 650.0
	elif au_sol:
		velocity.x = move_toward(velocity.x, 0.0, acceleration_sol * facteur_sol() * delta)
	else:
		velocity.x = move_toward(velocity.x, axe * vitesse_course, acceleration_air * 0.5 * delta)
	_verifier_projectile()


## ⚔️ Lance le projectile du spécial en cours quand son animation atteint la bonne image.
func _verifier_projectile() -> void:
	if projectile_lance or not etat.begins_with("special_"):
		return
	var cle := etat.trim_prefix("special_")
	if not projectiles.has(cle):
		return
	var p: Dictionary = projectiles[cle]
	if sprite.frame < int(p.get("frame", 2)):
		return
	projectile_lance = true
	if p.has("recharge"):
		recharges_special[cle] = float(p["recharge"]) # 🔁 délai avant le prochain tir de ce spécial
	# 🔥 « nombre » projectiles d'un coup, répartis sur « eventail » degrés (un seul par défaut)
	var nombre := int(p.get("nombre", 1))
	if nombre <= 1:
		_creer_projectile(p, "projectile_" + cle)
		return
	var eventail := deg_to_rad(float(p.get("eventail", 20.0)))
	var v: Array = p.get("vitesse", [800.0, 0.0])
	var base := Vector2(float(v[0]), float(v[1]))
	for k in nombre:
		var copie := p.duplicate()
		var angle := lerpf(-eventail * 0.5, eventail * 0.5, float(k) / float(nombre - 1))
		var tourne := base.rotated(angle)
		copie["vitesse"] = [tourne.x, tourne.y]
		copie["muet"] = k > 0 # 🔊 un seul son
		_creer_projectile(copie, "projectile_" + cle)


## 🏹 Crée un projectile d'après sa description (voir « projectiles » et l'ultime). Si
## l'animation n'est pas dessinée, il se dessine par code (scripts/combat/projectile.gd, clé « dessin »).
## 💥 Projectile d'ultime lancé après un délai (nuée, pluie de flèches) : rien si l'ultime a été
## annulé entre-temps (remise à zéro de l'entraînement)
func _creer_projectile_differe(p: Dictionary, generation: int) -> void:
	if generation == generation_ultime:
		_creer_projectile(p, "projectile_ultime")


## 🎯 Arrête net un ultime en cours : plus de coup à venir, ni immédiat ni différé
func annuler_ultime() -> void:
	generation_ultime += 1
	onde_temps = -1.0
	ultime_tenue = 0.0
	ultime_frappe = true


func _creer_projectile(p: Dictionary, animation_defaut: String) -> Area2D:
	if est_elimine:
		return null
	if not bool(p.get("muet", false)):
		Sons.jouer_ou("projectile_" + id_personnage, "projectile") # 🔊 son propre au personnage s'il existe
	var projectile: Area2D = SCRIPT_PROJECTILE.new()
	var v: Array = p.get("vitesse", [800.0, 0.0])
	var d: Array = p.get("decalage", [50.0, -30.0])
	projectile.animation = p.get("anim", animation_defaut)
	projectile.dessin = p.get("dessin", "orbe")
	projectile.couleur = couleur
	projectile.vitesse = Vector2(float(v[0]) * regard, float(v[1]))
	projectile.gravite = float(p.get("gravite", 0.0))
	projectile.degats = float(p.get("degats", 5.0))
	projectile.angle = float(p.get("angle", 25.0))
	projectile.force = float(p.get("force", 0.8))
	projectile.duree = float(p.get("duree", 1.5))
	projectile.taille = float(p.get("taille", 1.0))
	projectile.traverse = bool(p.get("traverse", false))
	projectile.guidage = float(p.get("guidage", 0.0)) # 🦋 vire vers l'adversaire le plus proche
	projectile.touche_decor = bool(p.get("decor", true)) # 🦋 false : ne s'écrase pas sur le sol
	projectile.orbite_rayon = float(p.get("orbite_rayon", 0.0)) # 🛡️ tourne autour de son propriétaire
	projectile.orbite_vitesse = float(p.get("orbite_tours", 0.0)) * TAU
	projectile.orbite_phase = float(p.get("orbite_phase", 0.0))
	projectile.delai_retouche = float(p.get("retouche", 0.0))
	projectile.image_fixe = int(p.get("image", -1))
	projectile.cadres = sprite.sprite_frames
	projectile.materiau = sprite.material # 🎨 projectile en sprite teinté comme son lanceur
	projectile.decalage_teinte = DECALAGES_VARIANTES[variante] # 🎨 et celui dessiné par code aussi
	# 🏹 Le décalage « vers la droite » du sprite, pas celui du moment : quand le personnage
	# regarde à gauche, son offset est déjà retourné, et le projectile partait 700 px derrière
	projectile.decalage = sprite.get_meta("offset_droite", sprite.offset)
	# 🔍 « echelle » réduit ou agrandit le dessin du projectile (et sa zone de contact) par rapport au
	# personnage : utile quand la planche du projectile est dessinée plus grosse que dans l'animation
	projectile.echelle = sprite.scale * float(p.get("echelle", 1.0))
	projectile.proprietaire = self
	projectile.position = position + Vector2(float(d[0]) * regard, float(d[1]))
	# 🌿 Projectile fixe (racines) : planté à une position donnée, sous une cible, avec son délai d'éclosion
	projectile.fixe = bool(p.get("fixe", false))
	projectile.porteur = bool(p.get("porteur", false)) # 🫧 bulle qui capture
	if projectile.porteur:
		projectile.montee = float(p.get("montee", 240.0))
		projectile.capture_duree = float(p.get("capture", 2.4))
	if projectile.fixe:
		projectile.cible = p.get("cible", null)
		projectile.suit = bool(p.get("suit", false)) # ⚡ ne lâche pas sa cible
		projectile.eclosion = float(p.get("eclosion", 1.0))
		projectile.duree = projectile.eclosion + 0.8
		if p.has("position"):
			projectile.position = p["position"]
	get_parent().add_child(projectile)
	Partie.reseau.enregistrer(projectile, "projectile", {"proprio": Partie.reseau.indice_de(self), "p": p, "anim": animation_defaut}) # 🌐 (rien hors ligne)
	return projectile


func _pendant_ejection(au_sol: bool, delta: float) -> void:
	etourdi -= delta
	if dans_eau:
		velocity = velocity.move_toward(Vector2.ZERO, 1400.0 * delta) # 🌊 l'eau amortit le vol
	if au_sol:
		velocity.x = move_toward(velocity.x, 0.0, acceleration_sol * 0.5 * facteur_sol() * delta)
	if etourdi <= 0.0:
		changer_etat("repos" if au_sol else "chute")


## 📐 Pendant une éjection, le dessin penche dans le sens du vol (autour du milieu du corps, pas
## des pieds), d'autant plus qu'on va vite ; il se redresse en douceur dès qu'on reprend la main
func _pencher(delta: float) -> void:
	var cible := 0.0
	if etat == "ejecte" and inclinaison_ejection != 0.0:
		cible = deg_to_rad(inclinaison_ejection) * signf(velocity.x) * clampf(velocity.length() / 500.0, 0.0, 1.0)
	if is_zero_approx(cible) and is_zero_approx(penche):
		return
	penche = lerpf(penche, cible, minf(1.0, 12.0 * delta))
	if is_zero_approx(cible) and absf(penche) < 0.002:
		penche = 0.0
	var centre: Vector2 = forme.position * forme.scale
	sprite.rotation = penche
	sprite.position = centre - centre.rotated(penche)


## ⚔️ Données du coup d'un état : celles de COUPS, corrigées par « coups » du personnage.
func _coup(nom: String) -> Dictionary:
	if not coups.has(nom):
		return COUPS.get(nom, {})
	var coup: Dictionary = COUPS.get(nom, {}).duplicate()
	coup.merge(coups[nom], true)
	var zone: Variant = coup.get("zone")
	if zone is Array:
		coup["zone"] = Rect2(zone[0], zone[1], zone[2], zone[3])
	return coup


## ⚔️ Pendant les frames actives d'un coup, touche le premier adversaire dans la zone.
func _verifier_coup() -> void:
	if a_touche:
		return
	# ⚔️ Un spécial qui lance un projectile ne frappe pas en plus au corps à corps
	if etat.begins_with("special_") and projectiles.has(etat.trim_prefix("special_")):
		return
	var coup := _coup(etat)
	if coup.is_empty():
		return
	if coup_final:
		# ⚔️ Le coup final de l'enchaînement : plus fort, et il envoie loin
		coup = coup.duplicate()
		coup["degats"] = float(coup["degats"]) * 1.6
		coup["force"] = 1.6
		coup["angle"] = 42.0
	if a_effet("geant"):
		coup = coup.duplicate()
		coup["degats"] = float(coup["degats"]) * 1.4 # 🍄 un géant cogne plus fort
	if sprite.frame < coup["actif"][0] or sprite.frame > coup["actif"][1]:
		return
	var zone: Rect2 = coup["zone"]
	if regard < 0:
		zone = Rect2(-zone.end.x, zone.position.y, zone.size.x, zone.size.y)
	zone.position += global_position
	for autre in get_tree().get_nodes_in_group("joueurs"):
		if autre == self or not (autre is Personnage) or autre.est_elimine or est_allie(autre):
			continue
		if autre.invulnerable > 0.0:
			continue # ⚔️ (un invulnérable ne « mange » pas le coup destiné à celui qui est derrière)
		if zone.intersects(autre.rect_corps()):
			if coup.has("effet") and autre.etat != "garde":
				# 🌼 « effet » : [nom, durée] posé par le coup (le pollen de Flora ralentit)
				autre.appliquer_effet(String(coup["effet"][0]), float(coup["effet"][1]))
			# 🌪️ « autour » : chacun est repoussé du côté où il se trouve (la bourrasque de Lyra)
			var sens := regard
			if bool(coup.get("autour", false)):
				sens = 1 if autre.position.x >= position.x else -1
			autre.subir_coup(coup["degats"], sens, coup["angle"], coup["force"], self)
			a_touche = true
			if coup_final:
				_etincelles(Color(couleur.lightened(0.5), 0.95), 18)
				_secouer(8.0)
			elif etat == "attaque":
				enchainement += 1 # ⚔️ un coup de base de plus dans l'enchaînement
			return


## ⚔️ Zone du corps dans le monde, d'après la forme de collision.
func rect_corps() -> Rect2:
	var taille := Vector2(56.0, 66.0)
	if forme.shape is RectangleShape2D:
		taille = forme.shape.size * forme.scale # 🍄 (plus grand en géant)
	return Rect2(global_position + forme.position - taille * 0.5, taille)


## ⚔️ Reçoit un coup : ajoute les dégâts et éjecte dans la direction donnée (1 = vers la droite).
func subir_coup(valeur: float, direction: int, angle: float, force: float, attaquant: Node) -> void:
	if invulnerable > 0.0 or est_elimine:
		return
	if attaquant != null and est_allie(attaquant):
		return # 🤝 pas de dégâts entre coéquipiers
	if a_effet("bouclier"):
		# 💎 Le bouclier de cristal annule ce coup ; il tient deux coups, puis se brise
		bouclier_coups -= 1
		_texte_flottant("Bloqué !", Color(0.6, 0.95, 1.0))
		_etincelles(Color(0.6, 0.95, 1.0, 0.9), 22)
		if bouclier_coups <= 0:
			_retirer_effet("bouclier")
			Sons.jouer("bloque")
		else:
			Sons.jouer("bouclier")
		return
	if a_effet("gele"):
		_retirer_effet("gele") # 🧊 un coup brise la glace (avant la garde : gelé, on ne se protège pas)
	elif etat == "garde":
		_encaisser_en_garde(valeur, direction, attaquant)
		return
	if objet_tenu != null:
		# ⚔️ Un coup fait lâcher ce qu'on tient
		var objet := objet_tenu
		objet_tenu = null
		objet.lacher()
	degats += valeur
	degats_encaisses += valeur
	enchainement = 0 # ⚔️ pris : mon enchaînement en cours est cassé
	riposte_faite = false # 🎯 (mannequin : il ripostera une fois remis)
	# 📊 Qui m'a touché, et combien il a infligé
	if attaquant is Personnage:
		attaquant.degats_infliges += valeur
		attaquant.plus_gros_coup = maxf(attaquant.plus_gros_coup, valeur)
		dernier_attaquant = attaquant
		dernier_coup_temps = 0.0
	# 💥 Les coups donnent de l'énergie aux deux côtés : elle servira à charger un cristal d'ultime
	gagner_ultime(valeur * 0.3)
	if attaquant is Personnage:
		attaquant.gagner_ultime(valeur * 0.5)
	var vitesse := (260.0 + degats * 7.0) * force / maxf(poids, 0.1) # ⚖️ un lourd part moins loin
	if a_effet("ancre"):
		vitesse *= 0.5 # ⚓ alourdi par l'ancre
	if a_effet("geant"):
		vitesse /= 1.6 # 🍄 un géant est bien plus dur à éjecter
	# 🔊 Petit ou gros coup selon les dégâts, et un souffle en plus quand ça part loin
	Sons.jouer("coup_fort" if valeur >= 9.0 or force >= 1.4 else "coup_leger")
	if vitesse > 850.0:
		Sons.jouer("ejection")
	var rad := deg_to_rad(angle)
	velocity = Vector2(cos(rad) * direction, -sin(rad)) * vitesse
	etourdi = 0.25 + vitesse / 2500.0
	regard = -direction # on fait face à celui qui frappe
	set_collision_mask_value(2, true)
	traverse = 0.0
	etat = "ejecte"
	frame = 0
	_jouer_ejection(direction)
	_ecraser(Vector2(0.9, 1.08) if valeur >= 9.0 else Vector2(0.94, 1.05)) # 🥊 le corps encaisse
	# 💥 Sensations : le chiffre des dégâts, un arrêt sur image et une secousse de caméra
	_chiffre_degats(valeur)
	if _coup_de_grace_probable(vitesse, direction, rad, attaquant):
		_coup_de_grace(attaquant)
	else:
		_arret_image(valeur)
	_secouer(valeur + (10.0 if vitesse > 850.0 else 0.0))


## 🎬 Ce coup a toutes les chances d'être le coup de grâce : c'est ma dernière vie, je suis le
## dernier adversaire debout de celui qui frappe, et le coup m'envoie bien au-delà de l'île
func _coup_de_grace_probable(vitesse: float, direction: int, rad: float, attaquant: Node) -> bool:
	if vies != 1 or vitesse < 700.0:
		return false
	for autre in get_tree().get_nodes_in_group("joueurs"):
		if autre == self or not (autre is Personnage) or autre.est_elimine:
			continue
		if attaquant is Personnage and (autre == attaquant or attaquant.est_allie(autre)):
			continue
		return false # il reste quelqu'un d'autre à battre
	# 🎬 Portée du vol avant de retomber au niveau du sol (sans frottement)
	var portee: float = vitesse * vitesse * sin(2.0 * rad) / gravite if rad > 0.0 else vitesse * 0.3
	var arrivee: float = position.x + direction * (portee + 120.0)
	return absf(arrivee) > bord_terrain + 260.0


## 🎬 Coup de grâce : le temps ralentit presque une seconde, la caméra fait un gros plan sur
## les deux combattants, éclair blanc et secousse (voir camera_combat.gd)
func _coup_de_grace(attaquant: Node) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("grace", [Partie.reseau.indice_de(self), Partie.reseau.indice_de(attaquant)])
	Personnage.vitesse_temps = 0.3
	Engine.time_scale = 0.3
	get_tree().create_timer(0.9, true, false, true).timeout.connect(func() -> void:
		Personnage.vitesse_temps = 1.0
		Engine.time_scale = 1.0
	)
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.has_method("gros_plan_sur"):
		camera.gros_plan_sur(attaquant, self, 1.0)
	if get_tree().current_scene != null:
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
		if hud != null and hud.has_method("eclair"):
			hud.eclair(Color(1.0, 1.0, 1.0, 0.4))
	Sons.jouer_ou("coup_de_grace", "ejection")


# 💥 --- Sensations de coup (réglage « effets_coups » des paramètres) ---------------------------

## 💥 Le chiffre des dégâts du coup saute au-dessus de la tête : petit et jaune pour une
## pichenette, gros et rouge pour un gros coup (bleu pâle quand la garde a amorti)
func _chiffre_degats(valeur: float, amorti := false) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("chiffre", [Partie.reseau.indice_de(self), valeur, amorti])
	if not Partie.effets_coups or get_parent() == null:
		return
	var etiquette := Label.new()
	etiquette.text = str(int(round(valeur))) if valeur >= 1.0 else "%.1f" % valeur
	var force := clampf(valeur / 20.0, 0.0, 1.0)
	etiquette.add_theme_font_size_override("font_size", int(22.0 + 22.0 * force))
	var teinte := Color(1.0, 0.95, 0.5).lerp(Color(1.0, 0.3, 0.2), force)
	if amorti:
		teinte = Color(0.7, 0.85, 1.0)
	etiquette.add_theme_color_override("font_color", teinte)
	etiquette.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.08))
	etiquette.add_theme_constant_override("outline_size", 7)
	var hauteur_corps := 95.0
	if forme != null and forme.shape is RectangleShape2D:
		hauteur_corps = forme.shape.size.y
	etiquette.position = global_position + Vector2(randf_range(-26.0, 6.0), -hauteur_corps - 26.0)
	etiquette.z_index = 6
	etiquette.scale = Vector2(1.5, 1.5)
	get_parent().add_child(etiquette)
	var tween := etiquette.create_tween() # (lié à l'étiquette : meurt avec elle)
	tween.tween_property(etiquette, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiquette, "position:y", etiquette.position.y - 40.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiquette, "modulate:a", 0.0, 0.3).set_delay(0.35)
	tween.tween_callback(etiquette.queue_free)


## 💥 Arrêt sur image : le temps du jeu se fige quelques centièmes de seconde sur l'impact
## (plus long pour un gros coup) ; une minuterie en temps réel le relance
func _arret_image(valeur: float) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("arret", [valeur])
	if not Partie.effets_coups or Engine.time_scale < 1.0:
		return
	var duree := clampf(0.035 + valeur * 0.004, 0.04, 0.1)
	Engine.time_scale = 0.05
	get_tree().create_timer(duree, true, false, true).timeout.connect(func() -> void: Engine.time_scale = Personnage.vitesse_temps)


## 🥊 Écrase un instant le sprite (v = facteur sur x et y), puis le ramène en douceur à sa taille
func _ecraser(v: Vector2, duree := 0.16) -> void:
	if not Partie.effets_coups:
		return
	if _tween_ecrasement != null:
		_tween_ecrasement.kill()
	_poser_ecrasement(v)
	_tween_ecrasement = create_tween()
	_tween_ecrasement.tween_method(_poser_ecrasement, v, Vector2.ONE, duree).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _poser_ecrasement(v: Vector2) -> void:
	ecrasement = v
	sprite.scale = echelle_base * (1.35 if a_effet("geant") else 1.0) * v


## 👻 Quand l'animation d'un coup passe à l'image suivante, l'image d'avant reste une fraction de
## seconde et s'efface : le mouvement paraît continu au lieu de sauter d'une pose à l'autre
func _sur_image_changee() -> void:
	var anim := String(sprite.animation)
	var avant := _pose_prec
	_pose_prec = {"anim": anim, "image": sprite.frame, "xf": sprite.global_transform, "flip": sprite.flip_h, "offset": sprite.offset}
	if not Partie.effets_coups or avant.is_empty() or String(avant["anim"]) != anim:
		return
	if not (anim.begins_with("attaque") or anim.begins_with("special") or anim.begins_with("ultime")):
		return
	var tex := sprite.sprite_frames.get_frame_texture(anim, int(avant["image"]))
	if tex == null:
		return
	var fantome := Sprite2D.new()
	fantome.texture = tex
	fantome.centered = sprite.centered
	fantome.offset = avant["offset"]
	fantome.flip_h = avant["flip"]
	fantome.top_level = true
	fantome.show_behind_parent = true
	fantome.texture_filter = sprite.texture_filter
	fantome.material = sprite.material
	add_child(fantome)
	fantome.global_transform = avant["xf"]
	fantome.modulate = Color(sprite.modulate.r, sprite.modulate.g, sprite.modulate.b, 0.5 * sprite.modulate.a)
	var tween := fantome.create_tween() # (lié au fantôme : meurt avec lui)
	tween.tween_property(fantome, "modulate:a", 0.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(fantome.queue_free)


## 📳 Secousse de la caméra de combat (voir camera_combat.gd)
func _secouer(force: float) -> void:
	if Partie.reseau.hote_en_match():
		Partie.reseau.effet("secousse", [force])
	if not Partie.effets_coups:
		return
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.has_method("secouer"):
		camera.secouer(force)


func _jouer_ejection(direction: int) -> void:
	# ⚔️ L'animation « ejection » montre un coup reçu par la gauche (envol vers la droite)
	if direction < 0 and _existe("ejection_gauche"):
		sprite.play("ejection_gauche")
		retourne_ejection = false
	elif _existe("ejection"):
		sprite.play("ejection")
		retourne_ejection = direction < 0
	else:
		_jouer("chute")
		retourne_ejection = regard < 0


## ⚔️ Change d'état et lance l'animation correspondante.
## Renvoie false si le personnage n'a pas cette animation : l'état ne change pas.
func changer_etat(nom: String) -> bool:
	if nom == etat:
		return true
	if not _jouer(nom):
		return false
	coup_final = false
	etat = nom
	frame = 0
	a_touche = false
	projectile_lance = false
	# 🔊 Le souffle du coup qui part (le choc, lui, est joué par celui qui le reçoit)
	if nom.begins_with("attaque"):
		Sons.jouer("swing")
		_ecraser(Vector2(1.07, 0.95)) # 🥊 le corps s'élance dans le coup
	elif nom.begins_with("special"):
		Sons.jouer("special")
		_ecraser(Vector2(1.06, 0.96))
	return true


func _jouer(nom: String) -> bool:
	if regard < 0 and _existe(nom + "_gauche"):
		sprite.play(nom + "_gauche")
		return true
	if _existe(nom):
		sprite.play(nom)
		return true
	# ⚔️ Remplacements quand le personnage n'a pas dessiné cette animation
	match nom:
		"marche":
			if _existe("course"):
				sprite.play("course")
				return true
		"course":
			if _existe("marche"):
				sprite.play("marche")
				return true
		"chute":
			if _existe("saut"):
				# ⚔️ Pas d'animation de chute : on garde la dernière pose du saut. Si le saut
				# est encore en train de se jouer, on le laisse finir (ses images défilent,
				# puis il s'arrête de lui-même sur la dernière)
				if String(sprite.animation) != "saut" or not sprite.is_playing():
					sprite.play("saut")
					sprite.frame = sprite.sprite_frames.get_frame_count("saut") - 1
				return true
	return false


func _existe(nom: String) -> bool:
	if sprite.sprite_frames == null:
		push_error("%s n'a pas de SpriteFrames : relance l'outil de découpe puis recharge le projet." % name)
		return false
	return sprite.sprite_frames.has_animation(nom)


func _sauter() -> void:
	velocity.y = -vitesse_saut * (0.8 if a_effet("lent") else 1.0)
	etat = "saut"
	frame = 0
	sprite.play("saut")
	Sons.jouer("saut")


func _sur_plateforme() -> bool:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var corps := collision.get_collider()
		if corps != null and corps.is_in_group("plateforme"):
			return true
	return false


func _fin_animation() -> void:
	if etat == "attaque" or coup_final:
		if a_touche:
			enchainement_temps = 0.0 # ⚔️ le délai pour enchaîner part de la fin du coup
		else:
			enchainement = 0 # ⚔️ un coup dans le vide casse l'enchaînement
	if etat == "saut" or etat in ACTIONS:
		changer_etat("repos" if is_on_floor() else "chute")


func _verifier_zone() -> void:
	if zone_de_jeu.has_point(position):
		return
	temps_nage = 0.0 # 🌊 (après un KO, on repart avec son souffle)
	noyade = false
	# 💥 Un ultime lancé juste avant de sortir ne doit pas frapper depuis le point de réapparition
	onde_temps = -1.0
	ultime_tenue = 0.0
	ultime_frappe = true
	if not Partie.en_entrainement() and not Partie.reseau.en_attente_bot:
		vies -= 1 # 🎯 (vies sans fin à l'entraînement et dans le combat d'attente : il finit quand un joueur arrive)
	Sons.jouer("ko")
	# 💥 Un KO secoue fort l'écran, avec un éclair blanc
	_secouer(28.0)
	if Partie.effets_coups and get_tree().current_scene != null:
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
		if hud != null and hud.has_method("eclair"):
			hud.eclair(Color(1.0, 1.0, 1.0, 0.5))
	# 📊 Un KO de plus pour moi, et pour celui qui m'a touché dans les 6 dernières secondes
	ko_recus += 1
	if dernier_attaquant is Personnage and is_instance_valid(dernier_attaquant) and dernier_coup_temps < 6.0:
		dernier_attaquant.ko_donnes += 1
	else:
		chutes += 1 # 📊 tombé tout seul
	dernier_attaquant = null
	velocity = Vector2.ZERO
	etourdi = 0.0
	penche = 0.0 # 📐 on repart droit
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	for nom in effets.keys():
		_retirer_effet(nom)
	if objet_tenu != null:
		if objet_tenu.type == "cristal_ultime":
			# 💎 Le cristal n'est pas perdu : il retombe au-dessus du milieu de l'île, avec sa charge
			objet_tenu.relacher_au_dessus(Vector2(0.0, -420.0))
		else:
			objet_tenu.queue_free()
		objet_tenu = null
	if vies <= 0:
		est_elimine = true
		visible = false
		collision_layer = 0 # 👻 plus de corps : les projectiles et objets ne s'y arrêtent plus
		elimine.emit(self) # les dégâts restent lisibles pour l'écran de résultats
		return
	degats = 0.0
	position = point_reapparition
	invulnerable = 2.0
	etat = "repos"
	changer_etat("chute")


func _action(nom: String) -> String:
	return "p%d_%s" % [joueur, nom]


## 📊 Le HUD de la scène en cours (ou rien, dans les tests sans scène)
func _hud() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	return scene.get_node_or_null("HUD")
