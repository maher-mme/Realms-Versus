# -*- coding: utf-8 -*-
# 🔍 Analyse d'une planche IA : transparence, rangées, blocs par rangée, et images annotées
# usage : python analyse_planche.py <planche.png> <prefixe> [seuil_alpha] [vide_min_entre_blocs]
import sys
from PIL import Image, ImageDraw

chemin, prefixe = sys.argv[1], sys.argv[2]
seuil = int(sys.argv[3]) if len(sys.argv) > 3 else 30
vide_min = int(sys.argv[4]) if len(sys.argv) > 4 else 6
S = r"C:\Users\Essaf\AppData\Local\Temp\claude\7de21704ece82087\482e65c0-1f1b-4d79-bd98-b9d7a0dd98ed\scratchpad" + "\\"

im = Image.open(chemin).convert("RGBA")
w, h = im.size
a = im.split()[3]
px = a.load()
hist = a.histogram()
tot = w * h
print("taille", im.size, "| alpha 0 : %.1f%%  1-29 : %.1f%%  30-200 : %.1f%%  201-255 : %.1f%%" % (
    100 * hist[0] / tot, 100 * sum(hist[1:30]) / tot, 100 * sum(hist[30:201]) / tot, 100 * sum(hist[201:]) / tot))

# 🔍 rangées : lignes où presque rien n'est opaque
comptes = [sum(1 for x in range(w) if px[x, y] > seuil) for y in range(h)]
bandes = []
deb = None
for y in range(h):
    plein = comptes[y] > 2
    if plein and deb is None:
        deb = y
    if not plein and deb is not None:
        bandes.append((deb, y - 1))
        deb = None
if deb is not None:
    bandes.append((deb, h - 1))
bandes = [b for b in bandes if b[1] - b[0] >= 12]
print("bandes (%d) :" % len(bandes), bandes)

fond = Image.new("RGBA", im.size, (120, 120, 120, 255))
fond.alpha_composite(im)
d = ImageDraw.Draw(fond)
for bi, (y0, y1) in enumerate(bandes):
    cols = [any(px[x, y] > seuil for y in range(y0, y1 + 1, 2)) for x in range(w)]
    segs = []
    deb = None
    vide = 0
    for x in range(w):
        if cols[x]:
            if deb is None:
                deb = x
            vide = 0
        elif deb is not None:
            vide += 1
            if vide >= vide_min:
                segs.append((deb, x - vide))
                deb = None
                vide = 0
    if deb is not None:
        segs.append((deb, w - 1))
    segs = [s for s in segs if s[1] - s[0] >= 6]
    print("bande %2d y=%4d-%4d (h %3d) : %2d blocs -> %s" % (bi + 1, y0, y1, y1 - y0 + 1, len(segs), segs))
    for i, (x0, x1) in enumerate(segs):
        d.rectangle([x0, y0, x1, y1], outline=(255, 230, 0, 255))
        d.text((x0 + 2, y0 + 2), str(i), fill=(255, 255, 0, 255))
    d.text((2, max(0, y0 - 10)), "B%d" % (bi + 1), fill=(0, 255, 255, 255))
fond.save(S + prefixe + "_blocs.png")
# 🔍 trois zooms x2
n = len(bandes)
coupes = [0, n // 3, 2 * n // 3, n]
for k in range(3):
    if coupes[k] >= coupes[k + 1]:
        continue
    y0 = max(0, bandes[coupes[k]][0] - 10)
    y1 = min(h, bandes[coupes[k + 1] - 1][1] + 10)
    c = fond.crop((0, y0, w, y1))
    c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
    c.save(S + prefixe + "_zoom_%d.png" % (k + 1))
print("images :", prefixe + "_blocs.png, _zoom_1..3.png")
