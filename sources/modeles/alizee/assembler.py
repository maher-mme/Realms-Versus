# Assemble la planche d'Alizée : une animation par rangée, 5 colonnes égales, pieds au milieu de chaque colonne
import numpy as np, json, sys
from PIL import Image, ImageDraw
from scipy import ndimage
D="C:/Users/Essaf/AppData/Local/Temp/claude/s/719027594780/scratchpad/pirate/"
SORTIE=sys.argv[1] if len(sys.argv)>1 else D+"planche.png"
E=0.5; COLS=8; ZOOMS={"U":336/261,"V":336/265}
CW=300; MARGE=12
# (cellule, {options}) : dx/dy déplacent l'ancre (px source), "bas" = y des pieds dans la cellule source
RANGEES=[
 ("repos",["A1","A1:s","A2","A3","A2","A1:s"]),
 ("course",["T1","T2","T3","T4","T5","T6","S3","T8"]),
 ("saut",["B6","B8"]),
 ("chute",["C1","C2"]),
 ("atterrissage",["A8"]),
 ("bord",["C5","C6","C7"]),
 ("ejection",["C3","C4"]),
 ("attaque",["U1","U2","U3","U4","U5","U6"]),
 ("attaque_haut",["V1","V2","V3","V4","V5","V6"]),
 ("attaque_bas",["V7","V8","V9","V10","V11","V12"]),
 ("attaque_cote",["U7","U8","U9","U10","U11","U12"]),
 ("special_neutre",["F1","F2","F3","F4"]),
 ("projectile_neutre",["H5"]),
 ("special_bas",["G5","G6","G7","E8"]),
 ("special_cote",["F5","S7","S8","S8","F8"]),
 ("special_haut",["G1","G2","G3","G4"]),
 ("ultime",["W3","W4","H2","W5","W6","W7","W8","W7"]),
 ("projectile_ultime",["H6"]),
 ("projectile_navire",["H7"]),
 ("garde",["A4"]),
 ("victoire",["A5","A6","A7"]),
]
REGL=json.load(open(D+"reglages.json")) if __import__("os").path.exists(D+"reglages.json") else {}
def ceinture_x(a):
    a=a.astype(int)
    m=(a[...,3]>200)&(abs(a[...,0]-69)<35)&(abs(a[...,1]-144)<35)&(abs(a[...,2]-178)<35)
    lab,n=ndimage.label(m)
    if n==0: return None
    t=ndimage.sum(m,lab,range(1,n+1)); i=int(np.argmax(t))
    if t[i]<150: return None
    return ndimage.center_of_mass(m,lab,i+1)[1]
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
