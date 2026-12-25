# Détoure les planches Recraft (fond magenta) et range chaque dessin dans cells/<planche><n>.png
import numpy as np, sys
from PIL import Image
from scipy import ndimage
D="C:/Users/Essaf/AppData/Local/Temp/claude/s/719027594780/scratchpad/forgeron/"
def detourer(im):
    a=np.asarray(im.convert("RGB")).astype(np.float32)
    bg=np.median(a[:6,:6].reshape(-1,3),axis=0)
    key=np.minimum(a[...,0],a[...,2])-a[...,1]
    kb=min(bg[0],bg[2])-bg[1]
    lo,hi=0.30*kb,0.80*kb
    alpha=np.clip((hi-key)/(hi-lo),0,1)
    al=np.maximum(alpha,1e-3)[...,None]
    col=(a-(1-al)*bg)/al
    col=np.clip(col,0,255)
    # anti-débordement : aux bords, le reste de magenta est ramené vers le gris
    semi=(alpha<0.98)
    k2=np.minimum(col[...,0],col[...,2])-col[...,1]
    exc=np.clip(k2,0,None)*semi
    col[...,0]-=exc; col[...,2]-=exc
    # lueurs et flammes rosies par le fond : ramenées vers l'orange
    rose=(np.minimum(col[...,0],col[...,2])-col[...,1])>30
    col[...,2]=np.where(rose,np.minimum(col[...,2],col[...,1]+10),col[...,2])  # (feu : on retire le bleu, pas le rouge)
    out=np.dstack([col,alpha*255]).astype(np.uint8)
    return out
for nom in sys.argv[1:]:
    im=Image.open(D+nom+".jpg")
    o=detourer(im)
    Image.fromarray(o,"RGBA").save(D+"src/"+nom+".png")
    H,W=o.shape[:2]
    m=o[...,3]>40
    lab,n=ndimage.label(m,structure=np.ones((3,3)))
    objs=ndimage.find_objects(lab)
    sizes=ndimage.sum(m,lab,range(1,n+1))
    coms=ndimage.center_of_mass(m,lab,range(1,n+1))
    cells={}
    for i in range(n):
        if sizes[i]<25: continue
        cy,cx=coms[i]
        NR=3 if nom in 'CDEFG' else 2
        c=int(cy//(H/NR))*4+int(cx//(W/4))
        cells.setdefault(c,[]).append(i+1)
    for c,ids in sorted(cells.items()):
        mm=np.isin(lab,ids)
        ys,xs=np.where(mm)
        y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
        sub=o[y0:y1,x0:x1].copy()
        sub[...,3]=np.where(mm[y0:y1,x0:x1],sub[...,3],0)
        Image.fromarray(sub,"RGBA").save(D+"cells/%s%d.png"%(nom,c+1))
        print(nom,c+1,(int(x0),int(y0),int(x1-x0),int(y1-y0)),len(ids))
