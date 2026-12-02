# -*- coding: utf-8 -*-
# 🛠️ Zahir : deux endroits de la planche ont des rangées qui se chevauchent (direct du poing /
# uppercut, et tornade / ultime). On sépare les dessins par composantes connexes et on décale
# la rangée du dessous, pour obtenir une planche aux rangées nettes : « Zahir - planche.png ».
# usage : python repare_zahir.py [analyse]
import sys
from collections import deque
from PIL import Image

ANALYSE = len(sys.argv) > 1 and sys.argv[1] == "analyse"
SRC = r"C:\Users\Essaf\OneDrive\Documents\godothub\project\jeu_combat\personnage\Zahir\Zahir-planche.png"
DST = r"C:\Users\Essaf\OneDrive\Documents\godothub\project\jeu_combat\personnage\Zahir\Zahir - planche.png"
SEUIL = 128      # un pixel « plein » (comme le découpeur)
ALPHA_MIN = 30   # en dessous : brume résiduelle, effacée

im = Image.open(SRC).convert("RGBA")
w, h = im.size
px = im.load()
for y in range(h):
    for x in range(w):
        if px[x, y][3] < ALPHA_MIN:
            px[x, y] = (0, 0, 0, 0)


def composantes(y0, y1):
    """Composantes connexes (8 voisins) des pixels pleins de la zone y0..y1 → (etiquettes, boites)."""
    etiquette = {}
    boites = []
    for y in range(y0, y1 + 1):
        for x in range(w):
            if px[x, y][3] > SEUIL and (x, y) not in etiquette:
                n = len(boites)
                file = deque([(x, y)])
                etiquette[(x, y)] = n
                bx0, by0, bx1, by1, taille = x, y, x, y, 0
                while file:
                    cx, cy = file.popleft()
                    taille += 1
                    bx0, by0, bx1, by1 = min(bx0, cx), min(by0, cy), max(bx1, cx), max(by1, cy)
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and y0 <= ny <= y1 and (nx, ny) not in etiquette and px[nx, ny][3] > SEUIL:
                                etiquette[(nx, ny)] = n
                                file.append((nx, ny))
                boites.append([bx0, by0, bx1, by1, taille])
    return etiquette, boites


# 🛠️ zone, puis règle « cette composante appartient à la rangée du bas » (d'après sa boîte)
ZONES = [
    {"nom": "poing / uppercut", "y0": 458, "y1": 661, "decalage": 40, "bas": lambda b: (b[1] + b[3]) / 2 > 560},
    {"nom": "tornade / ultime", "y0": 1151, "y1": 1384, "decalage": 70, "bas": lambda b: b[1] > 1205},
]

plans = []
for z in ZONES:
    etiquette, boites = composantes(z["y0"], z["y1"])
    en_bas = [z["bas"](b) for b in boites]
    print("== %s : %d composantes" % (z["nom"], len(boites)))
    for i, b in enumerate(boites):
        if b[4] >= 150:
            print("   %s x %4d-%4d  y %4d-%4d  (%5d px)" % ("BAS " if en_bas[i] else "HAUT", b[0], b[2], b[1], b[3], b[4]))
    hauts = [b for i, b in enumerate(boites) if not en_bas[i] and b[4] >= 150]
    bass = [b for i, b in enumerate(boites) if en_bas[i] and b[4] >= 150]
    print("   rangée du haut : y %d-%d ; rangée du bas : y %d-%d" % (min(b[1] for b in hauts), max(b[3] for b in hauts), min(b[1] for b in bass), max(b[3] for b in bass)))
    plans.append((z, etiquette, en_bas))

if ANALYSE:
    sys.exit(0)

total = sum(z["decalage"] for z in ZONES)
sortie = Image.new("RGBA", (w, h + total), (0, 0, 0, 0))
out = sortie.load()
cumul = 0
y_precedent = 0
for z, etiquette, en_bas in plans:
    # ce qui est entre la zone précédente et celle-ci : simple décalage
    for y in range(y_precedent, z["y0"]):
        for x in range(w):
            if px[x, y][3]:
                out[x, y + cumul] = px[x, y]
    milieu_defaut = None
    for y in range(z["y0"], z["y1"] + 1):
        for x in range(w):
            p = px[x, y]
            if not p[3]:
                continue
            e = etiquette.get((x, y))
            if e is None:
                # 🛠️ bord doux d'un dessin : il suit le pixel plein le plus proche (rayon 4)
                trouve = None
                for r in range(1, 5):
                    for dx in range(-r, r + 1):
                        for dy in (-r, r):
                            v = etiquette.get((x + dx, y + dy))
                            if v is not None:
                                trouve = v
                                break
                        if trouve is not None:
                            break
                    if trouve is None:
                        for dy in range(-r + 1, r):
                            for dx in (-r, r):
                                v = etiquette.get((x + dx, y + dy))
                                if v is not None:
                                    trouve = v
                                    break
                            if trouve is not None:
                                break
                    if trouve is not None:
                        break
                if trouve is None:
                    continue # poussière isolée, sans dessin à côté : effacée
                e = trouve
            out[x, y + cumul + (z["decalage"] if en_bas[e] else 0)] = p
    cumul += z["decalage"]
    y_precedent = z["y1"] + 1
for y in range(y_precedent, h):
    for x in range(w):
        if px[x, y][3]:
            out[x, y + cumul] = px[x, y]
def separer(img, y0, y1, coupes, fondu, ecart):
    """Un effet (sable) relie plusieurs dessins : on coupe aux colonnes donnees, on fond les
    bords coupes pour que l'effet s'estompe au lieu de s'arreter net, et on ecarte les morceaux."""
    p2 = img.load()
    larg = img.size[0]
    bande = {}
    for y in range(y0 - 3, y1 + 4):
        for x in range(larg):
            if p2[x, y][3]:
                bande[(x, y)] = p2[x, y]
                p2[x, y] = (0, 0, 0, 0)
    for (x, y), c in bande.items():
        morceau = sum(1 for k in coupes if x >= k)
        a = c[3]
        for k in coupes:
            d = x - k
            if 0 <= d < fondu:
                a = int(a * d / fondu)
            elif -fondu <= d < 0:
                a = int(a * (-d - 1) / fondu)
        nx = x + morceau * ecart
        if a > 0 and nx < larg:
            p2[nx, y] = (c[0], c[1], c[2], a)


def colonne_fine(img, y0, y1, x0, x1):
    p2 = img.load()
    return min(range(x0, x1), key=lambda x: sum(1 for y in range(y0, y1 + 1) if p2[x, y][3] > SEUIL))


# le torrent de la ruee : coupe entre les trois bustes (x = 236, 384, 516 sur la planche reparee)
separer(sortie, 1109, 1181, [301, 450], 30, 16)
# les deux premiers dessins du special bas, relies par une gerbe de sable
fine = colonne_fine(sortie, 1023, 1096, 120, 200)
print("special bas : coupe a x =", fine)
separer(sortie, 1023, 1096, [fine], 14, 14)
sortie.save(DST)
print("ecrit :", DST, sortie.size)
