"""Pieces d'echecs Art deco, famille « Arches » : version 10 validee le 17/12/2026 (montants du fut du cavalier renforces).
Socle 24 mm, puits d'aimant 10,2 x 9 mm, PLA, sans support.
Usage : python3 pieces_echecs_art_deco.py [dossier]   (numpy, manifold3d 4, scikit-image)
"""
import sys, os
import numpy as np, manifold3d as m3
from manifold3d import Manifold as M, CrossSection as CS
from skimage import measure

BASE_R=12.0; HR=5.1; HD=9.0; RT=6.2; Z0=10.2     # socle 24 ; puits 10,2 (10 + jeu) x 9
H0=30.0          # dessus du plateau qui porte la tete du cavalier
RP=8.4           # rayon de ce plateau

def cs(pts):
    p=np.asarray(pts,float); x,y=p[:,0],p[:,1]
    if np.dot(x,np.roll(y,-1))-np.dot(y,np.roll(x,-1))<0: p=p[::-1].copy()
    return CS(p)
def rev(pts,seg=96): return cs(pts).revolve(seg)
def union(l): return M.batch_boolean(l,m3.OpType.Add)
def plate(c,t):   # profil (x,z) -> plaque verticale d'epaisseur t centree sur le plan xz
    return c.extrude(t).rotate([90,0,0]).translate([0,t/2,0])
def arc(cx,cz,r,a0,a1,n=24): 
    a=np.radians(np.linspace(a0,a1,n)); return [(cx+r*np.cos(t),cz+r*np.sin(t)) for t in a]
def lancet(w,z0,z1):     # fenetre en lancette, sommet et base en ogive (angles en degres x hauteur)
    h=min((z1-z0)*.3,w*0.9)
    s=np.linspace(0,1,10)
    right=[(w/2*np.sin(np.pi/2*u), z0+h*u) for u in s]+[(w/2*np.cos(np.pi/2*u*0.999), z1-h+h*u) for u in s]
    left=[(-x,z) for x,z in reversed(right[1:-1])]
    return right+left
def windows(n,wdeg,z0,z1,off=0,rmax=16,zscale=1.0):
    # decoupe en coordonnees cylindriques : la largeur est angulaire, les montants restent reguliers
    wmm=np.radians(wdeg)*6.0
    pts=[(x/6.0,z) for x,z in lancet(wmm,z0,z1)]   # x en radians
    c=cs([(x*10,z) for x,z in pts])
    pr=c.extrude(rmax-0.5,n_divisions=6).refine_to_length(1.0)
    def w(v):
        th=v[0]/10.0; z=v[1]; r=0.5+v[2]
        return (r*np.cos(th), r*np.sin(th), z)
    one=pr.warp(w)
    if one.volume()<0: raise ValueError('inverse')
    return [one.rotate([0,0,off+360*k/n]) for k in range(n)]
def cut(a,l): return a-union(l) if l else a
def puits():
    plancher=rev([(HR,0),(BASE_R-0.8,0),(BASE_R,0.8),(BASE_R,1.6),(BASE_R-0.6,2.2),(HR,2.2)])
    tube=rev([(HR,0),(RT,0),(RT,HD),(RT-0.4,Z0),(0,Z0),(0,HD),(HR,HD)])
    return plancher+tube
def lisse(p,n=6):   # Catmull-Rom
    p=np.asarray(p,float); q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); out=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1],q[i],q[i+1],q[i+2]
        for t in np.linspace(0,1,n,endpoint=False): out.append(tuple(0.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    return out+[tuple(p[-1])]
def shell(out,t=1.0): return rev(out+[(max(r-t,0.01),z) for r,z in reversed(out)])
def curve(r0,r1,z0,z1,p=2.0,n=18):    # fut concave
    return [(r1+(r0-r1)*(1-u)**p, z0+(z1-z0)*u) for u in np.linspace(0,1,n)]
def socle_B():   # coupole a arches
    out=[(11.4,2.0),(11.2,3.6),(10.5,5.6),(9.3,7.6),(8.0,9.2),(7.4,Z0+0.6)]
    inn=[(r-1.1,z) for r,z in reversed(out)]
    shell=rev(out+inn)
    shell=cut(shell,windows(10,25,3.0,9.0,off=18))
    ring=rev([(5.6,9.2),(7.0,9.2),(8.0,10.2),(8.0,11.0),(7.4,11.6),(5.6,11.6)])
    return puits()+shell+ring

def fut(r0,r1,z1,n=8,wd=25,t=1.3):
    s=shell(curve(r0,r1,Z0+0.8,z1),t)
    return cut(s,windows(n,wd,Z0+2.4,z1-4.0))
def fut_fort(r0,r1,z1,zf,n=8,montant=2.4,t=1.6):
    # fentes dont la largeur suit le rayon : chaque montant garde "montant" mm de large sur toute la hauteur
    prof=curve(r0,r1,Z0+0.8,z1,n=40); s=shell(prof,t)
    R=lambda z: float(np.interp(z,[p[1] for p in prof],[p[0] for p in prof]))
    z0=Z0+2.4; zz=np.linspace(z0,zf,48)
    larg=np.array([2*np.pi*R(z)/n-montant for z in zz])
    ogive=lambda d,l: np.sin(np.pi/2*np.clip(d/max(0.9*l,0.5),0.03,1))       # bouts en ogive
    demi=np.array([l/2/R(z)*ogive(z-z0,l)*ogive(zf-z,l) for z,l in zip(zz,larg)])   # en radians
    c=cs([(a*10,z) for a,z in zip(demi,zz)]+[(-a*10,z) for a,z in zip(demi[::-1],zz[::-1])])
    def w(v):
        th=v[0]/10.0; r=0.5+v[2]
        return (r*np.cos(th), r*np.sin(th), v[1])
    un=c.extrude(15.5,n_divisions=6).refine_to_length(0.8).warp(w)
    assert un.volume()>0
    return cut(s,[un.rotate([0,0,360*k/n]) for k in range(n)])
def coque(out,t=1.2):      # epaisseur reelle, sommet ferme
    full=list(out)+[(-r,z) for r,z in reversed(out)]
    o=cs(full); zs=[p[1] for p in out]
    half=cs([(0,min(zs)-1),(40,min(zs)-1),(40,max(zs)+1),(0,max(zs)+1)])
    return ((o-o.offset(-t,m3.JoinType.Round))^half).revolve(96)
def collet(z,r,rt,h=1.2,plein=False,ri=None):    # bague a dessous conique 45 degres, accrochee au tronc
    ri=0 if plein else (rt-0.9 if ri is None else ri)
    return rev([(ri,z-(r-rt)),(rt,z-(r-rt)),(r,z),(r,z+h-0.4),(r-0.4,z+h),(ri,z+h)])
def spline(P,n=60):
    p=np.asarray(lisse(P,20),float); i=np.linspace(0,len(p)-1,n).round().astype(int); return p[i]
def ell(X,c,r):        # ellipsoide
    k=np.sqrt(sum(((X[i]-c[i])/r[i])**2 for i in range(3))); return (k-1)*min(r)
def cap(X,a,b,ra,rb,sy=1.0):   # capsule conique, aplatie en y si sy<1
    a=np.array(a,float); b=np.array(b,float); ab=b-a
    P=[X[0]-a[0],(X[1]-a[1])/sy,X[2]-a[2]]; ab2=ab.copy(); ab2[1]/=sy
    h=np.clip(sum(P[i]*ab2[i] for i in range(3))/np.dot(ab2,ab2),0,1)
    d=np.sqrt(sum((P[i]-h*ab2[i])**2 for i in range(3)))
    return (d-(ra+(rb-ra)*h))*min(1.0,sy)
def smin(a,b,k):
    h=np.clip(0.5+0.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def polyline2(x,z,P,W):   # distance 2D (plan xz) a une courbe de demi-largeur variable
    best=np.full(x.shape,1e9,np.float32)
    for (a,b,wa,wb) in zip(P[:-1],P[1:],W[:-1],W[1:]):
        ab=b-a; h=np.clip(((x-a[0])*ab[0]+(z-a[1])*ab[1])/np.dot(ab,ab),0,1)
        d=np.hypot(x-a[0]-h*ab[0],z-a[1]-h*ab[1])-(wa+(wb-wa)*h); best=np.minimum(best,d)
    return best
def smax(a,b,k=0.28):
    return -smin(-a,-b,k)
def polygone(x,z,P):      # distance signee a un polygone dans le plan xz
    d=np.full(x.shape,1e9); dedans=np.zeros(x.shape,bool)
    for a,b in zip(P,np.roll(P,-1,0)):
        ab=b-a
        if np.dot(ab,ab)<1e-9: continue
        t=np.clip(((x-a[0])*ab[0]+(z-a[1])*ab[1])/np.dot(ab,ab),0,1)
        d=np.minimum(d,np.hypot(x-a[0]-t*ab[0],z-a[1]-t*ab[1]))
        if ab[1]!=0:
            dedans^=((a[1]>z)!=(b[1]>z))&(x<a[0]+(z-a[1])*ab[0]/ab[1])
    return np.where(dedans,-d,d).astype(np.float32)
def socle_cav():
    z0=H0-6.0; a=5.45; c=3.0                                   # plafond : 0,9 mm, pont de 6 mm
    vide=rev([(0,z0),(2.5,z0),(a,z0+a-2.5),(c,z0+2*a-2.5-c),(0,z0+2*a-2.5-c)],96)
    b=socle_B()+fut_fort(7.4,4.4,27.0,23.0,t=1.5)+collet(H0-1.4,RP,4.4,h=1.4,plein=True)
    return cut(b,[vide]+windows(8,27,H0-5.0,H0-2.0,off=22.5))
def tete_cav(res=0.12,T=0.83,S=1.2,XP=-8.4):
    xs=np.arange(-13,11.5,res,np.float32); ys=np.arange(-6,6+res,res,np.float32); zs=np.arange(H0-0.8,H0+29,res,np.float32)
    X=np.meshgrid(xs,ys,zs,indexing='ij'); x,y,z=X; h=H0
    P=lambda l:[(a,h+b) for a,b in l]
    # encolure : part du bord arriere, se cambre, rejoint la nuque
    sp=spline(P([(-3.0,-0.3),(-4.4,4.5),(-5.3,10),(-4.3,15),(-1.9,17.6),(0.6,18.0)]),44)
    u=np.linspace(0,1,len(sp)); rx=np.interp(u,[0,.2,.45,.75,1],[5.4,4.5,3.8,3.7,3.6]); ry=np.interp(u,[0,.2,.45,.75,1],[5.6,4.6,3.7,3.4,3.6])
    d=np.full(x.shape,1e9,np.float32)
    for (cx,cz),a,b in zip(sp,rx,ry): d=smin(d,ell(X,(cx,0,cz),(a,b,a)).astype(np.float32),0.6)
    d=smin(d,ell(X,(0.6,0,h+17.4),(5.2,4.5,4.8)),1.4)                   # crane
    for s in (-1,1): d=smin(d,ell(X,(1.6,s*1.5,h+14.4),(4.2,2.9,4.5)),1.2)   # joues
    d=smin(d,cap(X,(2.0,0,h+17.8),(4.5,0,h+6.2),3.9,2.7,0.95),1.4)      # chanfrein
    d=smin(d,ell(X,(4.6,0,h+4.5),(3.3,3.4,3.2)),1.1)                    # bout du nez
    d=smin(d,ell(X,(3.9,0,h+1.4),(2.9,2.9,2.1)),1.3)                    # menton pose sur le bord avant
    renfort=0.6*np.clip((2.2-np.abs(y))/0.6,0,1)*np.clip((x-1.5)/1.0,0,1)*np.clip((z-h-6.0)/1.0,0,1)
    museau=0.7*np.clip((4.3-np.sqrt((x-5.2)**2+y**2+(z-h-4.0)**2))/1.0,0,1)          # rien ne debouche
    corps=np.maximum(d,-(d+T+np.maximum(renfort,museau)))
    def trait(pts,w):
        p=spline(P(pts),24); W=np.interp(np.linspace(0,1,len(p)),[0,.3,.7,1],[0.25,w,w,0.25]); return polyline2(x,z,p,W)
    for aj in (trait([(-5.6,2.8),(-6.8,6.5),(-7.2,11.0),(-6.0,15.2),(-3.5,17.7)],1.02),
               trait([(-2.2,3.2),(-3.3,6.8),(-3.6,10.8),(-2.8,13.9),(-1.3,15.6)],1.02)):
        corps=smax(corps,-aj)
    for s in (-1,1):
        losange=(np.abs(y-s*2.0)/1.0+np.abs(z-h-5.0)/1.6-1.0)*0.85       # naseau : losange grave
        corps=smax(corps,-np.maximum(np.maximum(losange,-d-0.8),5.0-x),0.06)
    # yeux : un losange ajoure de chaque cote (2,4 x 6,5 mm), etire vers le bas, sans pont
    dz=z-h-18.2
    yeux=(np.abs(x-3.0)/1.0+np.where(dz>0,dz/1.6,-dz/3.9)-1.0)*0.85
    corps=smax(corps,-np.maximum(yeux,1.5-np.abs(y)),0.08)
    # une seule rainure art deco sur le chanfrein : aiguille a gradins, d'entre les yeux aux naseaux
    j0=int(np.argmin(np.abs(ys))); pm=d[:,j0,:]<0
    za=zs[pm.any(0)]; xa=xs[len(xs)-1-pm[::-1].argmax(0)[pm.any(0)]]   # contour avant de la tete
    xf=np.interp(zs,za,xa).astype(np.float32)[None,None,:]
    zhaut,zbas=h+20.6,h+7.2
    t=np.clip((zhaut-z)/(zhaut-zbas),0,1)                              # 0 en haut, 1 en bas
    large=np.interp(t,[0,.24,.55,1],[0.15,1.3,0.75,0.22]).astype(np.float32)
    zone=np.maximum(np.maximum(z-zhaut,zbas-z),xf-2.4-x)
    for w,prof in ((large,0.42),(large*0.42,0.83)):                    # deux gradins
        creux=np.maximum(np.maximum(np.abs(y)-w,-d-prof),zone)
        corps=smax(corps,-creux,0.07)
    trace=polyline2(x,z,np.array(P([(8.8,3.3),(5.8,2.8),(4.0,4.0)])),[0,0,0])
    bouche=np.maximum(trace-0.55*(1+d/0.6),-d-0.6)                     # rainure en V, sans pont
    corps=smax(corps,-bouche,0.08)
    j0=int(np.argmin(np.abs(ys))); plein=d[:,j0,:]<0
    zc=zs[plein.any(0)]; xc=xs[plein.argmax(0)[plein.any(0)]]          # contour arriere de l'encolure
    cont=lambda zz: float(np.interp(zz,zc,xc))
    zz=np.linspace(h+1.0,h+21.4,240); t=zz-h
    lisse01=lambda a,b,v: (lambda q: q*q*(3-2*q))(np.clip((v-a)/(b-a),0,1))
    env=lisse01(1.0,4.5,t)*(1-lisse01(18.0,21.4,t))
    ph=2*np.pi*(t-2.0)/6.4
    off=env*(1.3+0.75*np.sin(ph+0.45*np.sin(ph)))                      # ondulation legerement deferlante
    # contour du dos au sous-voxel puis lisse, pour des vagues sans dentelures
    pm=d[:,j0,:]; ok=(pm<0).any(0); i0=(pm<0).argmax(0); k=np.arange(len(zs))
    a_,b_=pm[np.maximum(i0-1,0),k],pm[i0,k]
    xsub=xs[i0]-res*np.clip(b_/np.where(b_-a_==0,-1,b_-a_),0,1)
    dos=np.interp(zz,zs[ok],xsub[ok]); n=21
    dos=np.convolve(np.pad(dos,n//2,mode='edge'),np.hanning(n)/np.hanning(n).sum(),'valid')
    poly=np.concatenate([np.c_[dos-off,zz],np.c_[dos+1.5,zz][::-1]])
    lame=smax(polygone(x[:,0,:],z[:,0,:],poly)[:,None,:],np.abs(y)-1.05,0.5)
    corps=np.minimum(corps,np.maximum(lame,-(d+T*0.8)))
    for s in (-1,1):                                                    # oreilles
        corps=smin(corps,np.maximum(cap(X,(-0.1,s*2.0,h+20.0),(0.8,s*2.8,h+24.4),1.7,0.6,0.9),-(d+T*0.8)),0.5)
    corps=np.maximum(np.maximum(corps,h-0.15/S-z),(np.hypot((x-XP)*S+XP,y*S)-11.95)/S)
    rm=np.hypot((x-XP)*S+XP,y*S)                                       # dessous a 45 degres hors du plateau
    corps=np.maximum(corps,(h-0.15+np.clip(rm-(RP-0.2),0,None)-(h+(z-h)*S))/S*0.7)
    v=np.pad(corps.astype(np.float32),1,constant_values=5.0)
    V,F,_,_=measure.marching_cubes(v,0.0,spacing=(res,res,res))
    V=V+np.array([xs[0]-res,ys[0]-res,zs[0]-res])
    V=(V-np.array([XP,0,h]))*S+np.array([XP,0,h])                       # agrandissement
    def mk(F): return M(m3.Mesh(vert_properties=np.asarray(V,np.float32),tri_verts=np.asarray(F,np.uint32)))
    m=mk(F)
    if m.volume()<0: m=mk(F[:,::-1])
    assert m.volume()>0, m.status()
    parts=sorted(m.decompose(),key=lambda p:-p.volume())
    print('eclats retires (mm3):',[round(p.volume(),3) for p in parts[1:]])
    assert all(abs(p.volume())<1.0 for p in parts[1:])
    return parts[0].simplify(0.03)
def B(p):
    b=socle_B()
    if p=='Cavalier': return socle_cav()+tete_cav()
    if p=='Pion':
        R,zc=7.2,29.27; c=R*0.7071
        ball=coque([(3.4,zc-c-(c-3.4))]+arc(0,zc,R,-45,90,48),1.2); ball=cut(ball,windows(8,27,zc-3.96,zc+4.86))
        return b+fut(7.4,3.8,22.5,wd=26)+collet(21.6,6.6,3.8)+ball+M.sphere(1.62,32).translate([0,0,zc+R+0.81])
    if p=='Tour':
        top=shell([(4.6,28),(10.6,34),(10.6,44)],1.3)
        notch=[M.cube([26,3.6,7],True).translate([0,0,44]).rotate([0,0,60*i]) for i in range(3)]
        top=cut(top,notch+windows(6,27,34.6,40.0,off=30))
        return b+fut(6.8,4.4,29.5,8,24)+collet(27.6,6.2,4.4)+top
    if p=='Fou':
        h=coque(lisse([(3.4,34.5),(6.4,37.5),(8.3,42),(8.0,46.5),(6.1,50.8),(3.2,54.2),(1.2,56)])+[(0,56.4)],1.2)
        grandes=windows(8,26,39,50,off=22); basses=windows(8,26,37.6,42.2,off=22)
        h=cut(h,[grandes[i] for i in (2,3,4,5)]+[basses[i] for i in (0,1,6,7)])   # cote fente : petites fenetres basses
        h=h-M.cube([22,4.2,14],True).rotate([38,0,0]).translate([10.4,0,50.2])
        return b+fut_fort(7.4,4.4,34,27.8)+collet(33.6,6.8,4.4,ri=2.7)+h+M.sphere(2.4,32).translate([0,0,57.6])
    if p=='Dame':
        top=shell(lisse([(3.4,45),(4.6,48.4),(7.2,53),(11.0,60.5)]),1.25)
        teeth=[M.cylinder(14,0.2,4.4,4).rotate([0,0,45]).scale([2.4,0.95,1]).translate([10.4,0,53.6]).rotate([0,0,22.5+45*i]) for i in range(8)]
        top=cut(top,teeth+windows(8,22,48.5,55.5))
        return b+fut_fort(7.6,4.4,42,35.8)+collet(41.6,7.0,4.4,ri=2.7)+collet(44.6,5.6,3.6,plein=True)+top+rev([(0,45),(2.1,45),(2.1,61),(0,61)],32)+M.sphere(2.8,48).translate([0,0,62.6])
    if p=='Roi':
        top=shell(lisse([(3.6,52),(5.4,55.6),(8.4,60),(10.5,64),(10.5,66)]),1.25); top=cut(top,windows(8,25,55.6,64))
        dome=shell([(9.6,64.2),(2.0,71.0)],1.2); dome=cut(dome,windows(8,31,64.9,70.1,off=22.5))
        poteau=rev([(0,52),(1.6,52),(1.6,70.2),(0,70.2)],48)
        cross=plate(cs([(-1.6,69.8),(1.6,69.8),(1.6,72),(4.6,75),(4.6,76.2),(1.6,76.2),(1.6,79.4),(-1.6,79.4),(-1.6,76.2),(-4.6,76.2),(-4.6,75),(-1.6,72)]),2.6)
        tete=union([top,dome,poteau,cross]).translate([0,0,-7.0])
        return b+fut_fort(7.6,4.4,42,35.8)+collet(41.6,7.0,4.4,ri=2.7)+collet(44.6,5.6,3.6,plein=True)+tete

def mesh(m):
    g=m.to_mesh(); return np.asarray(g.vert_properties)[:,:3].astype(float), np.asarray(g.tri_verts).astype(int)
def controle(m):
    v,f=mesh(m)
    h=v[:,2].max(); step=0.2; prev=None; iles=[]; pire=0
    for z in np.arange(0.1,h,step):
        c=m.slice(float(z))
        if prev is not None:
            sup=prev.offset(0.3,m3.JoinType.Round)
            for part in c.decompose():
                if part.area()<0.05 or 8.9<z<9.4: continue
                if (part^prev.offset(0.05,m3.JoinType.Round)).area()<1e-3: bb=part.bounds(); iles.append((round(float(z),1),round(part.area(),2),round((bb[0]+bb[2])/2,1),round((bb[1]+bb[3])/2,1)))
            pire=max(pire,0 if 8.9<z<9.4 else (c-sup).area())
        prev=c
    return dict(g=m.volume()/1000*1.24,h=h,d=2*np.hypot(v[:,0],v[:,1]).max(),corps=len(m.decompose()),
                puits=(m^M.cylinder(HD-0.01,HR-0.01,HR-0.01,96)).volume(),iles=iles,pire=pire)

PIECES=['Pion','Tour','Cavalier','Fou','Dame','Roi']

def ecrire_stl(m,chemin):
    v,f=mesh(m); t=v.astype(np.float32)[f]
    n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); n/=np.maximum(np.linalg.norm(n,axis=1),1e-12)[:,None]
    rec=np.zeros(len(t),dtype=[('n','<f4',3),('v','<f4',(3,3)),('a','<u2')])
    rec['n']=n; rec['v']=t
    with open(chemin,'wb') as fh:
        fh.write(b'piece echecs art deco'.ljust(80,b' ')); fh.write(np.uint32(len(t)).tobytes()); fh.write(rec.tobytes())

if __name__=='__main__':
    dossier=sys.argv[1] if len(sys.argv)>1 else 'stl'; os.makedirs(dossier,exist_ok=True)
    for nom in PIECES:
        m=B(nom); r=controle(m)
        assert r['corps']==1 and not r['iles'] and r['puits']<1e-3, (nom,r)
        ecrire_stl(m,os.path.join(dossier,nom+'.stl'))
        print(f"{nom:9s} {r['g']:.2f} g  h={r['h']:.1f}  diametre={r['d']:.2f}",flush=True)
