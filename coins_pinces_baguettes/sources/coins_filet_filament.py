#!/usr/bin/env python3
"""Échiquier ECHECS : 4 coins du liseré en filament, v4 (22/12/2026), repris du dessus des coins du boîtier.
Équerre hors du carré des cases (cases en x<0, y<0). Deux tunnels ronds raccordés en coude, Ø 1,95 pour le filament de 1,75.
Contour en quart d'ellipse (grand axe sur la diagonale), arêtes du dessus en quart de rond, coquille de 5 rainures
en pointe de diamant qui débouchent sur le bord. Impression : dessus en HAUT, sans support, PETG, couches 0,12.
Usage : python3 coins_filet_filament.py  (dépendances : manifold3d, numpy)"""
import numpy as np, manifold3d as m
H, RT = 2.1, 0.75                    # hauteur, rayon des arêtes du dessus
DB, AX, D = 1.95, 0.875, 1.75
L, FIN, LB = 4.0, 1.0, 3.2            # branche : longueur, fond d'alésage, largeur
EA, EB = 4.6, 3.6                     # demi-axes de l'ellipse : diagonale, travers

def rect(x0,x1,y0,y1): return m.CrossSection([[(x0,y0),(x1,y0),(x1,y1),(x0,y1)]])
J = m.JoinType.Round
ell = m.CrossSection.circle(1.0,256).scale([EA,EB]).rotate(45.0)
# le contour déborde côté cases et au bout des branches : ces faces restent droites, seules les arêtes vues sont rondes
cs = ell + rect(-L-2,0,-2,LB) + rect(-2,LB,-L-2,0)
cs = cs.offset(1.0,J,2.0,96).offset(-1.0,J,2.0,96)
RE = 0.9                              # arête verticale extérieure de chaque entrée, arrondie (le rond Ø 1,95 reste entier)
coinr = rect(-L-3, -L+RE, LB-RE, LB+2) - m.CrossSection.circle(RE, 96).translate([-L+RE, LB-RE])
cs = cs - coinr - coinr.mirror([1,-1])
p = m.Manifold.extrude(cs, H-RT)
for k in range(1,19):
    a = np.pi/2*k/18
    p += m.Manifold.extrude(cs.offset(-RT*(1-np.cos(a)), J, 2.0, 96), H-RT+RT*np.sin(a))
bout = rect(-L,9,-L,9)
p = p ^ m.Manifold.extrude(bout, H)
# léger chanfrein au bout des branches (0,2 : le toit au-dessus du fil reste entier)
tri = m.CrossSection([[(-L,H-0.2),(-L+0.2,H),(-L-1,H+1),(-L-1,H-0.2)]])
ch = m.Manifold.extrude(tri, 14).rotate([90,0,0]).translate([0,8,0])
p -= ch + ch.mirror([1,-1,0])

def rainure(ang, r0, r1, wmax=0.32, wsortie=0.22, d0=0.1, dmax=0.65, k=32):
    """pointe au moyeu, large à 55 %, fond plat ; creux de plus en plus profond vers l'extérieur, mesuré sous la surface arrondie"""
    rb = r1-0.4                              # bord réel de la pièce dans cette direction
    u = np.array([np.cos(ang), np.sin(ang)]); v = np.array([-u[1], u[0]]); sec = []
    for i in range(k):
        t = i/(k-1); c = (r0+(r1-r0)*t)*u
        w = 0.05+(wmax-0.05)*t/0.55 if t <= 0.55 else wmax-(wmax-wsortie)*(t-0.55)/0.45
        r = r0+(r1-r0)*t; dr = np.clip(rb-r, 0, RT)
        zs = H-RT+RT*np.sqrt(1-(1-dr/RT)**2)   # hauteur de la surface à ce rayon
        h = H - zs + d0+(dmax-d0)*min(1.0, (r-r0)/(rb-r0))
        sec.append([(*(c+v*w), H+0.6), (*(c-v*w), H+0.6), (*(c+v*w), H-h), (*(c-v*w), H-h)])
    r = [m.Manifold.hull_points(sec[i]+sec[i+1]) for i in range(k-1)]
    return m.Manifold.batch_boolean(r, m.OpType.Add)

# r1 : bord de la pièce dans la direction, + 0,4 pour déboucher
def bord(a):
    r = 2.0
    while (cs ^ m.CrossSection.circle(0.02,8).translate(list(r*np.array([np.cos(a),np.sin(a)])))).area() > 1e-5 and r < 9: r += 0.05
    return r
raies = m.Manifold.batch_boolean([rainure(np.radians(a), 1.9, bord(np.radians(a))+0.4) for a in (15,30,45,60,75)], m.OpType.Add)
p -= raies
def cyl(d, x0, x1):
    return m.Manifold.cylinder(x1-x0, d/2, d/2, 96).rotate([0,90,0]).translate([x0,AX,AX])
def miroir(s): return s.mirror([1,-1,0])
# les deux tunnels se rejoignent en coupe d'onglet (plan x = y) : plus de fond ni de cloison dans l'angle
FOND = AX+DB/2+1
onglet = m.Manifold.extrude(m.CrossSection([[(-L-3,-L-3),(FOND+1,FOND+1),(-L-3,FOND+1)]]), 6).translate([0,0,-2])   # côté x <= y
def coude(s): a = s ^ onglet; return a + miroir(a)
p -= coude(cyl(DB, -L-1, FOND))
bas = m.Manifold.cube([L+1+FOND, AX+0.01, AX+1]).translate([-L-1,-0.01,-1])   # sous l'axe : lamelle détachée
p -= coude(bas)
boite = m.Manifold.cube([9,9,H+1]).translate([-9,-9,0])
p -= boite

f = cyl(D, -L, 0)
assert p.status()==m.Error.NoError and len(p.decompose())==1 and p.genus()==0, (p.status(), [s.volume() for s in p.decompose()], p.genus())
g2 = coude(cyl(DB+0.3, -L-1, FOND))
assert (raies^g2).volume()<1e-6 and True, 'toit entaillé'
assert (p^f).volume()<1e-6 and (p^miroir(f)).volume()<1e-6 and (p^boite).volume()<1e-6
ecart = (p - miroir(p)).volume()

imp = p                                  # dessus en haut : arrondis et rainures nets, alésage en petite voûte
tout = m.Manifold.batch_boolean([imp.translate([15*i,15*j,0]) for i in range(2) for j in range(2)], m.OpType.Add)
def stl(s,nom):
    g = s.to_mesh(); v = np.asarray(g.vert_properties)[:,:3]; t = np.asarray(g.tri_verts)
    d = np.zeros(len(t), dtype=[('n','<f4',3),('v','<f4',(3,3)),('a','<u2')])
    d['v'] = v[t]
    n = np.cross(v[t][:,1]-v[t][:,0], v[t][:,2]-v[t][:,0])
    d['n'] = n/np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-12)
    open(nom,'wb').write(b'\0'*80 + np.uint32(len(t)).tobytes() + d.tobytes())
stl(tout,'coins ronds liseré filament x4.stl')
bb = p.bounding_box()
print("volume", round(p.volume(),1), "emprise", [round(bb[i+3]-bb[i],2) for i in range(3)], "écart symétrie", round(ecart,4), "corps plateau", len(tout.decompose()))
