# Assemble la planche de Tison : une animation par rangée, 5 colonnes égales, pieds au milieu de chaque colonne
import numpy as np, json, sys
from PIL import Image, ImageDraw
from scipy import ndimage
D="C:/Users/Essaf/AppData/Local/Temp/claude/s/719027594780/scratchpad/forgeron/"
SORTIE=sys.argv[1] if len(sys.argv)>1 else D+"planche.png"
E=0.5; COLS=8; ZOOMS={"C":1.30,"D":1.29,"E":1.36,"F":1.27,"G":1.45}
CW=320; MARGE=12
# (cellule, {options}) : dx/dy déplacent l'ancre (px source), "bas" = y des pieds dans la cellule source
RANGEES=[
 ("repos",["A3","A1","A2","A2","A1","A3"]),
 ("course",["B1","B2","B3","B4","B6","B8"]),
 ("saut",["C1","C3"]),
 ("chute",["C4","C5"]),
 ("atterrissage",["A8"]),
 ("bord",["C10","C11"]),
 ("ejection",["C8","C9"]),
 ("attaque",["D1","D2","D3","D4","D5","D6"]),
 ("attaque_haut",["E1","E2","E3","E4","E5","E6"]),
 ("attaque_bas",["E7","E8","E9","E10","E11","E12"]),
 ("attaque_cote",["D7","D8","D9","D10","D11","D12"]),
 ("special_neutre",["F1","F2","F3","F4","F5","F6"]),
 ("projectile_neutre",["I1","I2","I3","I4"]),
 ("special_bas",["F7","F8","F9","F10","F11","F12"]),
 ("special_cote",["G1","G2","G3","G4","G5","G6"]),
 ("special_haut",["G7","G8","G9","G10","G11","G12"]),
 ("ultime",["H1","H2","H3","H4","H5","H6","H7","H8"]),
 ("garde",["A4"]),
 ("victoire",["A5","A6","A7"]),
]
REGL=json.load(open(D+"reglages.json")) if __import__("os").path.exists(D+"reglages.json") else {}
def ceinture_x(a):
    a=a.astype(int)
    # le pantalon bleu canard : milieu de tous ses pixels
    m=(a[...,3]>200)&(a[...,1]-a[...,0]>18)&(a[...,2]-a[...,0]>18)&(a[...,1]<140)&(abs(a[...,1]-a[...,2])<25)
    if m.sum()<300: return None
    return float(np.where(m)[1].mean())
lignes=[]; y=0; bandes=[]; pieds=[]
for nom,cells in RANGEES:
    ims=[]
    for k,c in enumerate(cells):
        ecrase=c.endswith(":s"); c=c.split(":")[0]
        im=Image.open(D+"cells/"+c+".png").convert("RGBA")
        zc=ZOOMS.get(c[0],1.0)
        if zc!=1.0: im=im.resize((round(im.size[0]*zc),round(im.size[1]*zc)),Image.LANCZOS)
        if ecrase:  # respiration : le haut du corps descend d'un rien, les pieds ne bougent pas
            w,h=im.size; haut=im.crop((0,0,w,int(h*0.62))); bas=im.crop((0,int(h*0.62),w,h))
            haut=haut.resize((w,round(haut.size[1]*0.975)),Image.LANCZOS)
            n=Image.new("RGBA",(w,haut.size[1]+bas.size[1]),(0,0,0,0)); n.alpha_composite(haut,(0,0)); n.alpha_composite(bas,(0,haut.size[1])); im=n
        r=REGL.get("%s.%d"%(nom,k),{})
        if r.get("rogne"): im=im.crop(tuple(r["rogne"])); im=im.crop(im.getbbox())
        if r.get("fondu_droite"):
            b=np.asarray(im).copy(); n=r["fondu_droite"]; b[:,-n:,3]=(b[:,-n:,3]*np.linspace(1,0,n)[None,:]).astype(np.uint8); im=Image.fromarray(b,"RGBA")
        a=np.asarray(im)
        ax=r.get("x", ceinture_x(a) if not nom.startswith("projectile") else None)
        if ax is None: ax=a.shape[1]/2
        ay=r.get("y", a.shape[0])
        z=r.get("zoom",1.0)*E
        if r.get("rot"): 
            im=im.rotate(r["rot"],expand=True,resample=Image.BICUBIC); ax=im.size[0]/2; ay=im.size[1]
        pt=im.resize((max(1,round(im.size[0]*z)),max(1,round(im.size[1]*z))),Image.LANCZOS)
        ims.append((pt,round(ax*z),round(ay*z)))
    haut=max(ay for _,_,ay in ims); bas=max(p.size[1]-ay for p,_,ay in ims)
    lignes.append((nom,ims,haut,bas))
H=sum(h+b+2*MARGE for _,_,h,b in lignes)
pl=Image.new("RGBA",(COLS*CW,H),(0,0,0,0)); ap=Image.new("RGBA",(COLS*CW,H),(60,95,80,255))
dr=None
for nom,ims,haut,bas in lignes:
    y0=y; py=y+MARGE+haut
    for k,(p,ax,ay) in enumerate(ims):
        cx=k*CW+CW//2
        x=cx-ax
        if x<k*CW+1 or x+p.size[0]>(k+1)*CW-1: print("!! déborde",nom,k,x-k*CW,(k+1)*CW-x-p.size[0])
        pl.alpha_composite(p,(max(0,x),py-ay))
    y=py+bas+MARGE
    bandes.append([y0,y-1]); pieds.append(py)
ap.alpha_composite(pl); dr=ImageDraw.Draw(ap)
for (nom,ims,_,_),b,py in zip(lignes,bandes,pieds):
    dr.line([(0,py),(COLS*CW,py)],fill=(255,255,0,255))
    for k in range(len(ims)): dr.line([(k*CW+CW//2,b[0]),(k*CW+CW//2,b[1])],fill=(255,0,0,255))
    dr.text((4,b[0]+2),nom,fill=(255,255,255,255))
pl.save(SORTIE); ap.convert("RGB").save(D+"apercu.png")
print("taille",pl.size); print('"bandes":',json.dumps(bandes)); print('"pieds":',json.dumps(pieds))
