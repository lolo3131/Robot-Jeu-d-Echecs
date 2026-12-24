#!/usr/bin/env python3
"""Bouton tournant « logo ECHECS », version inverseur à levier MTS-102 (17/12/2026) : quart de tour = marche / arrêt.
Repère vu de dessus : axe en (0,0), z=0 = dessus du contreplaqué, +y = côté rangée de LED.
0° = arrêt (heaume droit) ; -90° (sens horaire) = marche.
Usage : python3 bouton_logo.py dossier_sortie"""
import sys, os, math, numpy as np, trimesh
from manifold3d import Manifold, CrossSection, Mesh
from shapely.geometry import Polygon, box, Point, LineString
from shapely.ops import unary_union
from shapely import affinity

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
BOIS = 5.0                      # épaisseur du contreplaqué
H_LOGO, E_LOGO = 60.0, 2.4
D_AXE = 7.7                     # perçage du bois : 8
E_PLAT = 2.4
Z_PLAT = -BOIS - E_PLAT         # face de la platine côté came
JEU_Z = 0.3
Z_CAME1 = Z_PLAT - JEU_Z        # -7,7
E_CAME = 3.0
Z_CAME0 = Z_CAME1 - E_CAME      # -10,7
Z_AXE0 = Z_CAME0 + 0.3          # la rondelle serre la came contre les méplats
PLAT_X, PLAT_Y = 2.8, 3.2       # méplats dissymétriques : came montable d'une seule façon
# inverseur MTS-102 (cotes usuelles, à confirmer sur la pièce) : couché, levier vers l'axe
P_PIV = 25.0                    # distance axe du bouton -> face du boîtier (réglable ±1,2 par les écrous)
L_LEV, A_LEV = 19.0, 12.0       # face du boîtier -> bout du levier ; demi-angle de bascule
CORPS = (13.2, 10.0, 8.0)       # largeur (plan de bascule), profondeur, hauteur
L_CAN, D_CAN = 8.8, 6.0         # canon fileté M6
Z_LEV = -12.5
R0 = 11.2
R_NEZ, R_ENC, PROF = 1.5, 1.7, 0.9
NEZ_LIBRE = (-(R0 + 0.4), 0.0)
T_LAME, X_LAME = 1.4, -12.6     # face intérieure de la lame
R_BUT, R_POST, DEMI_DOIGT = 14.4, 2.2, 2.2
ANG_BUT = math.degrees(math.asin((DEMI_DOIGT + R_POST) / R_BUT))
R_F, D_F, R_PION = 9.5, 54.5, 1.6      # fourche : 2 pions à 315° ± 54,5°
Z_PION = -14.5
Y_PAROI = (-P_PIV + 2.2, -P_PIV + 5.2)  # paroi du canon, entre les 2 écrous
def pol(r, a): a = math.radians(a); return (r * math.cos(a), r * math.sin(a))
def disque(c, r, n=96): return Point(c).buffer(r, quad_segs=n // 4)

def cs(g):
    from shapely.geometry.polygon import orient
    polys = []
    for p in getattr(g, "geoms", [g]):
        if p.is_empty or p.area < 1e-4: continue
        p = orient(p, 1.0)                       # extérieur trigo, trous horaires
        polys.append(np.array(p.exterior.coords)[:-1])
        polys += [np.array(i.coords)[:-1] for i in p.interiors]
    return CrossSection(polys)

def ext(g, z0, z1): return Manifold.extrude(cs(g), z1 - z0).translate([0, 0, z0])
def cyl(x, y, z0, z1, r0, r1=None): return Manifold.cylinder(z1 - z0, r0, r0 if r1 is None else r1, 96).translate([x, y, z0])

# ---------------- logo + axe
def logo2d():
    HEAUME = Polygon([(112,128),(128,66),(162,108),(200,50),(238,108),(272,66),(288,128),(300,236),(252,326),(200,352),(148,326),(100,236)])
    QB = unary_union([box(0,0,200,216), box(200,216,400,416)])
    BANDEAU = Polygon([(80,184),(320,184),(320,248),(80,248)])
    FENTES = unary_union([Polygon([(124,200.7),(190,212.3),(190,231.3),(128,219.7)]), Polygon([(276,200.7),(210,212.3),(210,231.3),(272,219.7)])])
    ARETE = Polygon([(190,60),(210,60),(214,290),(200,312),(186,290)])
    blanc = ((QB - BANDEAU) | FENTES) - ARETE
    blanc = blanc & HEAUME & HEAUME.buffer(-4, join_style="mitre")
    sil = HEAUME.buffer(4, join_style="round", quad_segs=16)
    minx, miny, maxx, maxy = sil.bounds
    k = H_LOGO / (maxy - miny)
    mm = lambda g: affinity.scale(affinity.translate(g, -200, -216), k, -k, origin=(0, 0))
    b = mm(blanc).buffer(0).buffer(-0.1).buffer(0.1)
    b = unary_union([p for p in getattr(b, "geoms", [b]) if p.area >= 1.0])
    return unary_union([mm(sil) - b, disque((0,0), D_AXE/2)])

def section_axe(jeu):
    r = D_AXE/2 + jeu
    return disque((0,0), r) & box(-r, -r, PLAT_X + jeu, PLAT_Y + jeu)

def logo_axe():
    m = ext(logo2d(), 0, E_LOGO)
    m += cyl(0, 0, Z_CAME1, 0.01, D_AXE/2)
    m += ext(section_axe(0), Z_AXE0, Z_CAME1 + 0.01)
    m -= cyl(0, 0, Z_AXE0 - 0.1, Z_AXE0 + 8.0, 1.35)       # avant-trou M3
    return m

# ---------------- came à fourche
def came2d():
    g = disque((0,0), R0, 720)
    for a in (180, 270):
        g = g - disque(pol(R0 - PROF + R_ENC, a), R_ENC)
    doigt = LineString([(0, 9.0), (0, 15.5 - DEMI_DOIGT)]).buffer(DEMI_DOIGT, quad_segs=16)
    return unary_union([g, doigt]) - section_axe(0.08)

PIONS = [pol(R_F, 315 + s * D_F) for s in (-1, 1)]

def came():
    m = ext(came2d(), Z_CAME0, Z_CAME1)
    for x, y in PIONS:
        m += cyl(x, y, Z_PION + 0.6, Z_CAME0 + 0.01, R_PION) + cyl(x, y, Z_PION, Z_PION + 0.61, R_PION - 0.6, R_PION)
    return m

# ---------------- platine
def platine():
    contour = unary_union([disque((0,0), 17.2), disque((-13,13), 4.5), disque((16,-11), 4.5),
                           box(-9.0, Y_PAROI[0], 9.0, -14), box(-16.6,-21.5,-9,-16),
                           disque((-15,3),3.5)]).convex_hull
    contour = contour & box(-30, Y_PAROI[0], 30, 18.5)           # bord droit +y = côté LED
    fente = unary_union([box(-16.0, -18.0, -12.0, 4.0),
                         LineString([(NEZ_LIBRE[0],-1.0),(NEZ_LIBRE[0],1.0)]).buffer(R_NEZ + 0.7)])
    g = contour - fente - disque((0,0), D_AXE/2 + 0.2)
    for p in [(-13,13), (16,-11)]: g = g - disque(p, 1.6)
    m = ext(g, Z_PLAT, -BOIS)
    for p in [(-13,13), (16,-11)]:
        m -= cyl(p[0], p[1], Z_PLAT - 0.01, Z_PLAT + 1.6, 3.2, 1.6)
    for a in (90 + ANG_BUT, -ANG_BUT):
        x, y = pol(R_BUT, a)
        m += cyl(x, y, Z_CAME0, Z_PLAT + 0.01, R_POST)
    # paroi qui porte le canon de l'inverseur + 2 jambes de force
    paroi = ext(box(-8.0, Y_PAROI[0], 8.0, Y_PAROI[1]), Z_LEV - 5.0, Z_PLAT + 0.01)
    trou = Manifold.cylinder(8.0, (D_CAN + 0.3)/2, (D_CAN + 0.3)/2, 96).rotate([-90,0,0]).translate([0, Y_PAROI[0] - 2, Z_LEV])
    for x0 in (-8.0, 5.8):
        y1 = Y_PAROI[1]
        tri = CrossSection([np.array([(y1 - 0.01, Z_PLAT + 0.01), (y1 + 4.5, Z_PLAT + 0.01), (y1 - 0.01, Z_PLAT - 6.0)])[::-1]])
        t = Manifold.extrude(tri, 2.2).rotate([90,0,90]).translate([x0, 0, 0])
        paroi += t
    m += paroi - trou
    lame = unary_union([box(X_LAME - T_LAME, -19.0, X_LAME, 2.0), disque((X_LAME - T_LAME/2, 2.0), T_LAME/2),
                        disque(NEZ_LIBRE, R_NEZ), box(X_LAME - 0.01, -1.0, NEZ_LIBRE[0], 1.0)])
    m += ext(lame, Z_CAME0, -BOIS)
    m += ext(box(-16.6, -21.0, -11.0, -18.0), Z_PLAT - 2.0, -BOIS)
    return m

def inverseur():
    """boîtier, canon et 2 écrous (le levier est simulé en 2D)"""
    w, p, h = CORPS
    m = ext(box(-w/2, -P_PIV - p, w/2, -P_PIV), Z_LEV - h/2, Z_LEV + h/2)
    cylY = lambda y0, y1, r: Manifold.cylinder(y1 - y0, r, r, 96).rotate([-90,0,0]).translate([0, y0, Z_LEV])
    m += cylY(-P_PIV - 0.01, -P_PIV + L_CAN, D_CAN/2)
    for y0, y1 in ((-P_PIV, Y_PAROI[0]), (Y_PAROI[1], Y_PAROI[1] + 2.0)):
        m += cylY(y0 + 0.02, y1 - 0.02, 4.6) - cylY(y0 - 1, y1 + 1, D_CAN/2)
    return m

def levier2d(a):
    piv = np.array([0, -P_PIV]); b = piv + L_LEV * np.array([math.sin(math.radians(a)), math.cos(math.radians(a))])
    return LineString([piv, b]).buffer(1.5)

def stl(m, chemin):
    me = m.to_mesh()
    t = trimesh.Trimesh(vertices=np.array(me.vert_properties)[:, :3], faces=np.array(me.tri_verts), process=True)
    t.export(chemin); return t

def poser(m, retourner):
    if retourner: m = m.rotate([180, 0, 0])
    b = m.bounding_box()
    return m.translate([-(b[0]+b[3])/2, -(b[1]+b[4])/2, -b[2]])

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    L, P, C, S = logo_axe(), platine(), came(), inverseur()
    bois = ext(box(-60,-60,60,60) - disque((0,0), 4.0), -BOIS, 0)
    lame_zone = ext(box(-16,-18,-9,4.0), Z_CAME0-1, Z_PLAT-0.01)
    fixe = P - lame_zone
    pire = [0, 0, 0]
    for th in np.arange(0, -90.01, -2.5):
        Cr = C.rotate([0,0,float(th)])
        v = ((Cr ^ fixe).volume(), (Cr ^ S).volume(), (L.rotate([0,0,float(th)]) ^ (bois + P)).volume())
        pire = [max(a, b) for a, b in zip(pire, v)]
    print("interférences max (mm3) came/platine, came/inverseur, logo/bois+platine :", [round(x,3) for x in pire])
    print("inverseur / platine (mm3) :", round((S ^ P).volume(),3))
    for th in (3.0, -93.0):
        print(f"au-delà de la butée ({th}°) : {(C.rotate([0,0,th]) ^ fixe).volume():.2f} mm3")
    for th in range(0,-91,-15):
        c2 = affinity.rotate(came2d(), th, origin=(0,0)); s = 0.0
        while c2.intersects(disque((NEZ_LIBRE[0]-s,0), R_NEZ)) and s < 4: s += 0.01
        print(f"  {th}° flèche de la lame {s:.2f} mm")
    pieces = {"logo_axe": poser(L, True), "platine": poser(P, True), "came": poser(came(), True)}
    pos = {"logo_axe": (55, 90), "platine": (120, 115), "came": (120, 60)}
    sc = trimesh.Scene()
    for n, m in pieces.items():
        t = stl(m, f"{OUT}/bascule_{n}.stl")
        nz = t.face_normals[:,2]; z = t.triangles_center[:,2]
        print(n, "étanche" if t.is_watertight else "NON ÉTANCHE", "corps", len(t.split(only_watertight=False)),
              "dim", np.round(t.extents,1), "surplomb>46° %.1f mm2" % t.area_faces[(nz<-0.72)&(z>0.15)].sum())
        T = np.eye(4); T[:2,3] = pos[n]
        sc.add_geometry(t, node_name=n, geom_name=n, transform=T)
    sc.export(f"{OUT}/plateau_bouton_bascule_A1mini.3mf")
    print("plateau :", np.round(sc.bounds,1).tolist())
