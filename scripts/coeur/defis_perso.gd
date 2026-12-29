extends RefCounted
## 🎖️ Défis par combattant : chaque combattant a trois défis à lui (bronze, argent, or), de plus
## en plus durs. Ils se mesurent avec ce que le jeu compte déjà à la fin d'un match : victoire,
## KO donnés, vies perdues, dégâts infligés, bot Expert en face. Rien d'autre.
## Ici : les données et les règles (tout est statique, sans état). La progression du joueur est
## dans Partie.defis_perso, vérifiée par Partie.verifier_defis_perso à la fin d'un match ; le
## panneau est scripts/menus/defis_perso.gd, le badge doré des tuiles est dans scripts/menus/menu.gd.

const NOMBRE := 3 ## 🎖️ défis par combattant
const PIECES := [5, 10, 15] ## 🪙 bronze, argent, or (une victoire locale en rapporte 10)
const MEDAILLES := ["Bronze", "Argent", "Or"]
const COULEURS := [Color("d08a4a"), Color("c9d3e0"), Color("f2c14e")]

## 🎖️ Comment chaque type de défi avance :
##  - « cumul » : s'ajoute de match en match (victoires, KO, dégâts, victoires sans chute, bots Expert battus)
##  - « record » : le meilleur match compte (KO ou dégâts en un seul match)
##  - « serie » : victoires d'affilée, une défaite remet à zéro
const TYPES_CUMUL := ["victoires", "ko", "degats", "sans_chute", "expert"]
const TYPES_RECORD := ["ko_match", "degats_match"]
## ❤️ Ce qu'une Survie fait avancer (il n'y a ni victoire ni défaite en Survie)
const TYPES_SURVIE := ["ko", "degats", "ko_match", "degats_match"]

## 🎖️ Par combattant : trois défis [titre, type, objectif], du plus simple au plus dur
const DEFIS := {
	"petit_cube": [["Premiers pas", "victoires", 3], ["Coup triple", "ko_match", 3], ["Cube de fer", "victoires", 12]],
	"sylvain": [["Écuyer", "ko", 10], ["Sans une égratignure", "sans_chute", 1], ["Chevalier accompli", "victoires", 12]],
	"neree": [["À flot", "victoires", 3], ["Marée montante", "degats_match", 200], ["Reine des abysses", "ko", 50]],
	"grondar": [["Premier éboulement", "ko", 10], ["Séisme", "ko_match", 3], ["Montagne debout", "sans_chute", 3]],
	"astra": [["Étincelle", "degats", 500], ["Insaisissable", "sans_chute", 1], ["Étoile filante", "serie", 3]],
	"mere_gertrude": [["Recette de base", "victoires", 3], ["Chaudron qui déborde", "degats_match", 200], ["Grand sabbat", "ko", 40]],
	"obstinate": [["Tête dure", "victoires", 3], ["Jamais deux sans trois", "serie", 3], ["Obstiné jusqu'au bout", "victoires", 15]],
	"nadir": [["Première pointe", "ko", 10], ["Anneau complet", "ko_match", 3], ["Mur de pointes", "expert", 1]],
	"demon_du_feu": [["Braises", "degats", 500], ["Brasier", "degats_match", 250], ["Pluie de météores", "ko", 50]],
	"zahir": [["Vent de sable", "victoires", 3], ["Lame tournoyante", "ko_match", 3], ["Seigneur des dunes", "serie", 4]],
	"selene": [["Envol", "victoires", 3], ["Hors d'atteinte", "sans_chute", 1], ["Nuée", "ko", 40]],
	"cernal": [["Première ruade", "ko", 10], ["Esprit de la forêt", "sans_chute", 2], ["Gardien des lanternes", "victoires", 12]],
	"vaillance": [["Armure rouillée", "ko", 10], ["Armure hantée", "ko_match", 3], ["Inébranlable", "expert", 2]],
	"ghost": [["Ombre", "victoires", 3], ["Spectre", "serie", 3], ["Trou noir", "ko", 50]],
	"griffe": [["Coup de griffe", "ko", 10], ["Neuf vies", "sans_chute", 1], ["Boucle infinie", "serie", 4]],
	"gaiko": [["Première lame", "victoires", 3], ["Quatre sabres", "ko_match", 3], ["Tempête de lames", "victoires", 15]],
	"nitro": [["Coup de tonnerre", "degats", 500], ["Éclair", "degats_match", 250], ["Orage", "expert", 1]],
	"flora": [["Bourgeon", "victoires", 3], ["Pleine floraison", "sans_chute", 1], ["Jardin éternel", "ko", 40]],
	"lyra": [["Première flèche", "ko", 10], ["Dans le mille", "degats_match", 200], ["Pluie de flèches", "serie", 3]],
	"frimia": [["Flocon", "victoires", 3], ["Sang-froid", "sans_chute", 1], ["Blizzard", "ko", 50]],
	"alizee": [["Moussaillon", "victoires", 3], ["À l'abordage", "ko_match", 3], ["Capitaine des nuages", "victoires", 12]],
	"tison": [["Premier fer", "ko", 10], ["Fer rouge", "degats_match", 250], ["Maître forgeron", "victoires", 12]],
	"roi_demon": [["Couronnement", "victoires", 3], ["Règne de terreur", "ko_match", 3], ["Roi sans rival", "expert", 3]],
}
## 🎖️ Un combattant ajouté plus tard, sans entrée ci-dessus, a ces trois-là
const DEFIS_DEFAUT := [["Débutant", "victoires", 3], ["Habitué", "ko", 25], ["Maître", "victoires", 10]]


## 🎖️ Les trois défis d'un combattant : [[titre, type, objectif], …]
static func liste(id: String) -> Array:
	var l: Variant = DEFIS.get(id, DEFIS_DEFAUT)
	return l if (l is Array and (l as Array).size() == NOMBRE) else DEFIS_DEFAUT


static func titre(id: String, k: int) -> String:
	return String(liste(id)[k][0])


static func objectif(id: String, k: int) -> int:
	return maxi(int(liste(id)[k][2]), 1)


## 🎖️ La consigne d'un défi, en une phrase
static func texte(id: String, k: int) -> String:
	var n := objectif(id, k)
	match String(liste(id)[k][1]):
		"victoires":
			return "Gagne %d matchs" % n
		"ko":
			return "Fais %d KO en tout" % n
		"degats":
			return "Inflige %d %% de dégâts en tout" % n
		"sans_chute":
			return "Gagne un match sans perdre une seule vie" if n == 1 else "Gagne %d matchs sans perdre une seule vie" % n
		"expert":
			return "Gagne un match contre un bot Expert" if n == 1 else "Gagne %d matchs contre un bot Expert" % n
		"ko_match":
			return "Fais %d KO en un seul match" % n
		"degats_match":
			return "Inflige %d %% de dégâts en un seul match" % n
		"serie":
			return "Gagne %d matchs d'affilée" % n
	return ""


## 🎖️ Ce que dit la jauge, selon le type : « 7 / 10 », « record : 3 / 4 », « série : 2 / 3 »
static func texte_progres(id: String, k: int, valeur: int) -> String:
	var type := String(liste(id)[k][1])
	var compte := "%d / %d" % [mini(valeur, objectif(id, k)), objectif(id, k)]
	if TYPES_RECORD.has(type):
		return "meilleur match : " + compte
	if type == "serie":
		return "série en cours : " + compte
	return compte


## 🎖️ L'état d'un combattant, toujours complet et propre : {"p": [progrès ×3], "f": [fait ×3]}
## (une sauvegarde abîmée, ancienne ou venue du JSON — des nombres à virgule — est remise d'aplomb)
static func etat(tous: Dictionary, id: String) -> Dictionary:
	var brut: Variant = tous.get(id, {})
	var e: Dictionary = brut if brut is Dictionary else {}
	var p: Variant = e.get("p", [])
	var f: Variant = e.get("f", [])
	var progres: Array = []
	var faits: Array = []
	for k in NOMBRE:
		var fait: bool = f is Array and k < (f as Array).size() and bool(f[k])
		var valeur := maxi(int(p[k]), 0) if (p is Array and k < (p as Array).size() and (p[k] is int or p[k] is float)) else 0
		faits.append(fait)
		progres.append(objectif(id, k) if fait else mini(valeur, objectif(id, k)))
	return {"p": progres, "f": faits}


static func nombre_faits(tous: Dictionary, id: String) -> int:
	return (etat(tous, id)["f"] as Array).count(true)


## 🏅 Les trois défis faits : le badge doré de la tuile
static func complet(tous: Dictionary, id: String) -> bool:
	return nombre_faits(tous, id) == NOMBRE


## 🎖️ Fraction (0 à 1) d'un défi
static func fraction(tous: Dictionary, id: String, k: int) -> float:
	var e := etat(tous, id)
	return 1.0 if bool(e["f"][k]) else clampf(float(e["p"][k]) / float(objectif(id, k)), 0.0, 1.0)


## 🎖️ Fin d'un match avec ce combattant : fait avancer ses défis dans « tous » (modifié sur
## place) et renvoie ceux qui viennent d'être réussis : [{titre, texte, pieces, medaille}, …].
## Les pièces ne sont pas données ici (voir Partie.verifier_defis_perso).
## « survie » : pas de victoire ni de défaite, seuls les KO et les dégâts comptent.
static func verifier(tous: Dictionary, id: String, victoire: bool, ko_donnes: int, ko_recus: int, degats: float, expert: bool, survie := false) -> Array[Dictionary]:
	var reussis: Array[Dictionary] = []
	if id == "":
		return reussis
	var e := etat(tous, id)
	var defis := liste(id)
	for k in NOMBRE:
		if bool(e["f"][k]):
			continue
		var type := String(defis[k][1])
		if survie and not TYPES_SURVIE.has(type):
			continue
		var valeur := int(e["p"][k])
		match type:
			"victoires":
				valeur += int(victoire)
			"ko":
				valeur += maxi(ko_donnes, 0)
			"degats":
				valeur += maxi(int(degats), 0)
			"sans_chute":
				valeur += int(victoire and ko_recus == 0)
			"expert":
				valeur += int(victoire and expert)
			"ko_match":
				valeur = maxi(valeur, ko_donnes)
			"degats_match":
				valeur = maxi(valeur, int(degats))
			"serie":
				valeur = valeur + 1 if victoire else 0
		var but := objectif(id, k)
		e["p"][k] = mini(valeur, but)
		if valeur >= but:
			e["f"][k] = true
			reussis.append({"titre": String(defis[k][0]), "texte": texte(id, k), "pieces": int(PIECES[k]), "medaille": k})
	tous[id] = e
	return reussis


## ☁️ Deux appareils : pour chaque défi on garde le plus avancé, et un défi fait d'un côté reste
## fait (sa récompense n'est jamais redemandée). Renvoie la réunion, sans toucher a ni b.
static func reunir(a: Dictionary, b: Dictionary) -> Dictionary:
	var resultat := {}
	var ids: Array = a.keys()
	for id: Variant in b.keys():
		if not ids.has(id):
			ids.append(id)
	for id: Variant in ids:
		var x := etat(a, String(id))
		var y := etat(b, String(id))
		var e := {"p": [], "f": []}
		for k in NOMBRE:
			(e["f"] as Array).append(bool(x["f"][k]) or bool(y["f"][k]))
			(e["p"] as Array).append(maxi(int(x["p"][k]), int(y["p"][k])))
		resultat[String(id)] = e
	return resultat


## 🎖️ Tous les combattants confondus : [défis faits, défis en tout]
static func bilan(tous: Dictionary, ids: Array) -> Array[int]:
	var faits := 0
	for id: Variant in ids:
		faits += nombre_faits(tous, String(id))
	return [faits, ids.size() * NOMBRE]
