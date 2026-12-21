extends RefCounted
## 🏆 Les ligues : huit ligues nommées d'après les royaumes du jeu, chacune en trois divisions
## (III, II puis I). Elles remplacent les anciens niveaux : un palier de ligue = un ancien niveau,
## calculé sur les mêmes points (Partie.xp), donc personne ne perd sa progression.
## Ici, seulement les règles et les noms ; l'écran est dans scripts/menus/panneau_ligues.gd et le
## classement de la semaine dans en_ligne/classement.gd.

const DIVISIONS := 3
const CHIFFRES := ["I", "II", "III"]
## 🏆 [nom, couleur principale], de la première à la dernière ligue. Pas de Bronze, Argent, Or ni
## Diamant : ce sont déjà les rangs de chaque combattant (Partie.RANGS).
const LIGUES := [
	["Brindille", Color("8fbf5a")],
	["Marée", Color("3fa7d6")],
	["Dunes", Color("e0a84f")],
	["Givre", Color("a9e4f5")],
	["Braise", Color("f0643c")],
	["Néon", Color("e04fd0")],
	["Éclipse", Color("7a63e8")],
	["Couronne", Color("ffd35a")],
]
const PIECES_PROMOTION := 20 ## 🪙 en arrivant dans une nouvelle ligue (pas à chaque division)
## 🪙 Récompenses du classement de la semaine, du premier au troisième
const PIECES_PODIUM := [60, 40, 20]
const JOUEURS_MIN_PODIUM := 3 ## 🏆 en dessous, pas de récompense (premier tout seul, ça ne compte pas)


## 🏆 Le dernier palier : première division de la dernière ligue
static func palier_max() -> int:
	return LIGUES.size() * DIVISIONS


## 🏆 La ligue d'un palier (1 = Brindille III), de 0 à 7
static func indice(palier: int) -> int:
	return int(float(clampi(palier, 1, palier_max()) - 1) / float(DIVISIONS))


## 🏆 La division d'un palier : 3, 2 puis 1
static func division(palier: int) -> int:
	return DIVISIONS - (clampi(palier, 1, palier_max()) - 1) % DIVISIONS


## 🏆 « Marée II »
static func nom(palier: int) -> String:
	return "%s %s" % [String(LIGUES[indice(palier)][0]), String(CHIFFRES[division(palier) - 1])]


static func couleur(palier: int) -> Color:
	return LIGUES[indice(palier)][1]


## 🪙 Les pièces gagnées en passant d'un palier à un autre : seulement pour les ligues nouvelles
static func pieces_promotion(avant: int, apres: int) -> int:
	return maxi(indice(apres) - indice(avant), 0) * PIECES_PROMOTION
