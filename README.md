# Realms Versus

Un jeu de combat à éjections, gratuit, fait avec Godot 4 : envoie tes adversaires hors du terrain, plus ils encaissent de dégâts, plus ils volent loin. Seul contre des bots, à deux sur le même PC, ou en ligne avec un simple code.

![Match à quatre sur le Terrain de base](docs/images/match_terrain_de_base.jpg)

## Télécharger

- **Windows** : télécharge le zip depuis [le site du jeu](https://maher-mme.github.io/Realms-Versus/), dézippe-le où tu veux et lance `RealmsVersus.exe`. Si Windows affiche « Windows a protégé votre ordinateur », clique sur *Informations complémentaires* puis *Exécuter quand même* (le jeu n'est pas signé, c'est normal pour un jeu indépendant).
- **Navigateur** : rien à installer, joue directement sur [le site du jeu](https://maher-mme.github.io/Realms-Versus/) (le premier chargement prend un moment).
- **Android** : télécharge l'apk depuis [le site du jeu](https://maher-mme.github.io/Realms-Versus/), ouvre-le sur le téléphone et accepte l'installation (Android demande une confirmation pour une application hors Play Store). Commandes tactiles à l'écran, ou une manette Bluetooth.

## Le jeu

- **21 combattants**, chacun avec ses coups, ses spéciaux, son ultime et huit couleurs au choix. Quatre sont offerts, les autres se débloquent avec les pièces gagnées en jouant.
- **20 terrains** : huit îles volantes en 3D et douze décors en 2D (volcan, abysses, ruelle néon, jardin des cerisiers, marais hanté…), dessinés par le code sauf le fond du Cœur de silicium, une image générée avec Recraft, avec leurs pièges et leurs événements.
- **Jusqu'à 4 joueurs** : chacun pour soi ou 2 contre 2, contre des bots de cinq niveaux (du débutant à l'expert), ou avec un deuxième joueur à la manette.
- **Quatre modes** : Vies (le dernier debout gagne), Temps (le plus de KO avant la fin, mort subite à égalité), Entraînement face à un mannequin, et l'**Arcade** : sept combats d'affilée de plus en plus durs, le Roi démon pour finir, le chrono tourne et les cinq meilleurs temps restent affichés.
- **Des objets** qui tombent du ciel : bouclier de cristal, plume de vent, ancre, bombe de colle, bloc de glace, sablier, aimant… réglables ou désactivables.
- **Une boutique, des défis du jour et un défi de la semaine** : chaque match rapporte des pièces, trois défis renouvelés chaque jour en rapportent davantage, et un défi plus dur chaque semaine rapporte 80 pièces, des points de ligue et une étoile.
- **Des ligues** : chaque match rapporte des points pour grimper huit ligues (Brindille, Marée, Dunes, Givre, Braise, Néon, Éclipse, Couronne), avec un classement en ligne chaque semaine et des pièces pour le podium.
- **Un rang par combattant** selon tes victoires avec lui (Bronze, Argent, Or, Diamant), affiché sur sa tuile.

| | | |
|---|---|---|
| ![Cœur du volcan](docs/images/match_volcan.jpg) | ![Toundra des aurores](docs/images/match_aurore.jpg) | ![Ruelle néon](docs/images/match_ruelle_neon.jpg) |

## Jouer en ligne

Pas de compte, pas de serveur à louer : un code de cinq signes suffit.

1. **Héberge** une partie : le jeu te donne un code, par exemple `KR7PX`.
2. **Dis le code** à ton ami, qui le tape dans « Rejoindre ».
3. En attendant, affronte un bot : dès que ton ami arrive, le salon s'ouvre. Chacun y choisit son combattant et sa couleur, l'hôte choisit le terrain et le mode.
4. **Partie au hasard** : rejoins n'importe quel joueur qui attend quelqu'un.

Le match passe directement d'un ordinateur à l'autre ; le code ne sert qu'à vous trouver. Sur le même Wi-Fi, « Autres façons » marche aussi sans Internet.

## Commandes

Toutes les touches se changent dans *Paramètres → Commandes*.

| Action | Clavier (joueur 1) | Clavier (joueur 2) | Manette |
|---|---|---|---|
| Se déplacer | Flèches | A, D (W, S pour haut, bas) | Stick gauche ou croix |
| Sauter | Espace | F | A |
| Attaque | J | G | X |
| Spécial | K | H | B |
| Ultime (quand la jauge est pleine) | L | T | Y |
| Garde | M | R | LB ou RB |
| Pause | Échap | | Start |

Une direction tenue change le coup : Haut + attaque, Bas + spécial, etc. Une manette Bluetooth doit être connectée avant de lancer le jeu pour le joueur 2.

Sur un écran tactile (téléphone, tablette), un joystick est en bas à gauche (il se place aussi là où tu poses le pouce ; une poussée vers le haut = un saut), le bouclier juste à côté, et à droite les boutons attaque (impact), spécial (étoile) et ultime (cristal), plus la pause en haut à droite. Dans les menus, pas de joystick : touche directement une ligne, une pancarte ou une tuile pour choisir, et le bouton Retour en bas à gauche remplace Échap. Dès qu'un champ de texte est touché (code de sauvegarde, pseudo, signalement), le clavier du téléphone ou du navigateur s'ouvre. *Paramètres → Commandes tactiles* permet de forcer ou de cacher tout ça.

## Lancer depuis le code source

Le projet s'ouvre avec [Godot 4.8](https://godotengine.org/download). Ouvre le dossier dans l'éditeur et lance la scène principale, ou en ligne de commande :

```
Godot_v4.8-stable_win64_console.exe --path .
```

**Sauvegarde en ligne** : la progression (pièces, combattants achetés, stats, défis, pseudo) est copiée dans la base Firebase du jeu sous un code de 16 signes, créé tout seul (Paramètres → Sauvegarde en ligne). Tape ce code sur un autre appareil (navigateur, PC, tablette) pour jouer partout sur la même sauvegarde. **Signaler un problème** (Paramètres) envoie un message au créateur, lisible seulement dans la console Firebase (`signalements/`).

Le mode en ligne sur Windows utilise l'extension [webrtc-native](https://github.com/godotengine/webrtc-native) (dossier `addons/`). La version navigateur s'exporte avec le préréglage « Web » (voir `docs/LISEZMOI.txt`), le site est dans `docs/`.

### Organisation du projet

| Dossier | Contenu |
|---|---|
| `scripts/coeur/` | la partie (`partie.gd`, chargé au démarrage), les sons, la sauvegarde en ligne, les mises à jour, les ligues, les commandes tactiles |
| `scripts/combat/` | le combat, les combattants, le HUD, la caméra, les bots, les objets, les projectiles, le tutoriel |
| `scripts/menus/` | le menu principal et ses panneaux (boutique, stats, ligues, paramètres, nouveautés, crédits, inviter un ami…) |
| `scripts/decor/` | les îles volantes, le fond du menu, les animaux et les torches |
| `scripts/arenes_2d/` | les terrains dessinés en 2D |
| `en_ligne/` | le jeu en ligne (salons, WebRTC, Firebase, classement) |
| `personnages/<id>/` | les animations de chaque combattant (découpées depuis leur planche) |
| `scenes/` | les scènes : menus, combat, `arenes/`, `personnages/` |
| `musique/`, `sons/`, `polices/`, `interface/`, `maillages/`, `shaders/`, `materiaux/` | les ressources |
| `outils/` | la publication (`PUBLIER.txt`), `creation/` (découpe des planches, arènes, affiche), `admin/` (signalements), `tests/` |
| `sources/` | fichiers de travail ignorés par Godot (modèles des combattants, affiche en grand) |
| `docs/` | le site (GitHub Pages) |

## Crédits

- Création, code, dessins des terrains, découpe des personnages : [Obstinate](https://scratch.mit.edu/users/-Obstinate-), avec l'aide de Claude (Anthropic).
- Combattants en dessin animé : images générées avec ChatGPT, puis découpées et animées pour le jeu. Combattants carrés : Cuberra Isles, l'autre jeu d'[Obstinate](https://scratch.mit.edu/users/-Obstinate-).
- Fond du terrain « Le Cœur de silicium » : image générée avec Recraft.
- Musiques du menu, du Cœur de silicium et du Jardin des cerisiers : [roalteck](https://scratch.mit.edu/users/roalteck).
- Musiques des terrains ([Pixabay](https://pixabay.com/service/license-summary/)) : Osynthw (Terrain de base), Lux-aeterna (Arbre Monde), GeoffHarvey (L'île inondée), hitslab (Désert), TheMountain (L'île rougeante), marlowemusic (Neige) ; Grotte et Château noir : Pixabay.
- Bruitages : [Pixabay](https://pixabay.com/) (libres d'utilisation) et sons fabriqués par le code du jeu.
- Mode en ligne : extension webrtc-native (licence MIT), point de rendez-vous Firebase.
- Police des symboles (flèches, ◀ ▶) : [DejaVu Sans](https://dejavu-fonts.github.io/) (licence libre Bitstream Vera, voir polices/LICENCE_DejaVu.txt).
- Moteur : [Godot Engine](https://godotengine.org/) (licence MIT).
