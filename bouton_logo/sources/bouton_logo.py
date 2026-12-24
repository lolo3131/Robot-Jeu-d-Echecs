#!/usr/bin/env python3
"""Bouton tournant « logo ECHECS » (17/12/2026) : quart de tour = marche / arrêt.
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
E_CAME = 5.0
Z_CAME0 = Z_CAME1 - E_CAME      # -12,7
Z_AXE0 = Z_CAME0 + 0.3          # la rondelle serre la came contre les méplats
PLAT_X, PLAT_Y = 2.8, 3.2       # méplats dissymétriques : came montable d'une seule façon
# micro-rupteur 12,8 x 6,5 x 5,8 ; face du bouton à y=-D, levier articulé côté +x
D, PIVOT_X, L_LEV, E_LEV = 12.0, 9.0, 12.5, 0.4
MS_X = (PIVOT_X + 0.8 - 12.8, PIVOT_X + 0.8)
MS_Y = (-D - 6.5, -D)
G_REPOS, G_DECL, G_FOND = 3.0, 2.0, 1.0     # écart bout du levier / boîtier (estimations)
TROUS = [(MS_X[1] - 3.15, MS_Y[0] + 1.5), (MS_X[1] - 9.65, MS_Y[0] + 1.5)]
R0 = 8.6
R_NEZ, R_ENC, PROF = 1.5, 1.7, 0.9
NEZ_LIBRE = (-9.0, 0.0)
T_LAME, X_LAME = 1.3, -10.0     # face intérieure de la lame
R_BUT, R_POST, DEMI_DOIGT = 13.4, 2.2, 2.2
ANG_BUT = math.degrees(math.asin((DEMI_DOIGT + R_POST) / R_BUT))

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

# ---------------- came
def came2d(R1):
    pts = []
    for a in np.arange(0, 360, 0.5):
        d = abs((a + 180) % 360 - 180)                   # écart au centre du bossage (angle 0)
        if d <= 32: r = R1
        elif d >= 57: r = R0
        else: r = R0 + (R1 - R0) * (1 + math.cos(math.pi * (d - 32) / 25)) / 2
        pts.append(pol(r, a))
    g = Polygon(pts)
    for a in (180, 270):
        g = g - disque(pol(R0 - PROF + R_ENC, a), R_ENC)
    doigt = LineString([(0, 7.0), (0, 14.0 - DEMI_DOIGT)]).buffer(DEMI_DOIGT, quad_segs=16)
    return unary_union([g, doigt]) - section_axe(0.08)

def came(R1, repere=False):
    m = ext(came2d(R1), Z_CAME0, Z_CAME1)
    if repere: m -= cyl(0, 11.0, Z_CAME0 - 0.1, Z_CAME0 + 0.8, 1.0)
    return m

# ---------------- platine
def platine():
    contour = unary_union([disque((0,0), 16.2), disque((-13,13), 4.5), disque((15,-9), 4.5),
                           box(MS_X[0]-1.6, MS_Y[0]-1.0, MS_X[1]+1.6, -10), box(-13.5,-21.5,-6,-16),
                           disque((-12.5,3),3.5)]).convex_hull
    contour = contour & box(-30, -30, 30, 17.0)           # bord droit = côté LED
    fente = unary_union([box(-13.2, -18.0, -9.4, 4.0),
                         LineString([(-9.0,-1.0),(-9.0,1.0)]).buffer(R_NEZ + 0.7)])
    g = contour - fente - disque((0,0), D_AXE/2 + 0.2)
    for p in [(-13,13), (15,-9)]: g = g - disque(p, 1.6)
    for p in TROUS: g = g - disque(p, 0.85, 32)
    m = ext(g, Z_PLAT, -BOIS)
    for p in [(-13,13), (15,-9)]:                          # fraisures vis à bois Ø3
        m -= cyl(p[0], p[1], Z_PLAT - 0.01, Z_PLAT + 1.6, 3.2, 1.6)
    # butées (pied conique)
    for a in (90 + ANG_BUT, -ANG_BUT):
        x, y = pol(R_BUT, a)
        m += cyl(x, y, Z_CAME0, Z_PLAT + 0.01, R_POST)
    # calages aux bouts du micro-rupteur
    for x0 in (MS_X[0] - 1.45, MS_X[1] + 0.15):
        m += ext(box(x0, MS_Y[0] + 0.3, x0 + 1.3, MS_Y[1] - 1.0), Z_PLAT - 1.8, Z_PLAT + 0.01)
    # lame-ressort d'encliquetage, posée sur le plateau d'impression (flexion dans le plan)
    lame = unary_union([box(X_LAME - T_LAME, -19.0, X_LAME, 2.0), disque((X_LAME - T_LAME/2, 2.0), T_LAME/2),
                        disque(NEZ_LIBRE, R_NEZ), box(X_LAME - 0.01, -1.0, NEZ_LIBRE[0], 1.0)])
    m += ext(lame, Z_CAME0, -BOIS)
    m += ext(box(-13.2, -21.0, -8.0, -18.0), Z_PLAT - 2.0, -BOIS)       # ancrage
    return m

def rupteur():
    m = ext(box(MS_X[0], MS_Y[0], MS_X[1], MS_Y[1]), Z_PLAT - 5.8, Z_PLAT)
    for d in (1.6, 6.4, 11.2):
        x = MS_X[1] - d
        m += ext(box(x-0.3, MS_Y[0]-3.5, x+0.3, MS_Y[0]), Z_PLAT - 4.5, Z_PLAT - 1.3)
    return m

# ---------------- contrôles cinématiques 2D
def levier2d(g):
    s = math.asin(g / L_LEV); u = np.array([-math.cos(s), math.sin(s)]); n = np.array([math.sin(s), math.cos(s)])
    P = np.array([PIVOT_X, -D])
    return Polygon([P, P + L_LEV*u, P + L_LEV*u + E_LEV*n, P + E_LEV*n])

def ecart_levier(c):
    g = G_REPOS
    while g > -0.5 and c.intersects(levier2d(g)): g -= 0.02
    return g

def fleche_lame(c):
    s = 0.0
    while c.intersects(disque((NEZ_LIBRE[0] - s, 0), R_NEZ)) and s < 4: s += 0.01
    return s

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
    R1S = {"came": 10.5, "came_plus": 10.8}
    L, P, S = logo_axe(), platine(), rupteur()
    bois = ext(box(-60,-60,60,60) - disque((0,0), 4.0), -BOIS, 0)
    for nom, R1 in R1S.items():
        C = came(R1, nom == "came_plus")
        print(f"\n== {nom} R1={R1}  butées à ±{ANG_BUT:.1f}° du doigt")
        pire = [0, 0, 0]
        for th in np.arange(0, -90.01, -2.5):
            Cr = C.rotate([0,0,float(th)])
            v = ((Cr ^ P).volume(), (Cr ^ S).volume(), (L.rotate([0,0,float(th)]) ^ (bois + P)).volume())
            if int(th) != th or th % 15 == 0:
                c2 = affinity.rotate(came2d(R1), th, origin=(0,0))
                if th % 15 == 0:
                    g, s = ecart_levier(c2), fleche_lame(c2)
                    print(f"  {th:6.1f}°  levier {g:4.2f} ({'FERMÉ' if g <= G_DECL else 'ouvert'})  lame {s:4.2f} mm")
            # la lame interfère volontairement avec la came : on l'exclut du contrôle
            lame_zone = ext(box(-13,-18,-7,3.0), Z_CAME0-1, Z_PLAT-0.01)
            v0 = (Cr ^ (P - lame_zone)).volume()
            pire = [max(pire[0], v0), max(pire[1], v[1]), max(pire[2], v[2])]
        print("  interférences max (mm3) came/platine, came/rupteur, logo/bois+platine :", [round(x,3) for x in pire])
        for th in (3.0, -93.0):
            print(f"  au-delà de la butée ({th}°) : chevauchement {(C.rotate([0,0,th]) ^ (P - ext(box(-13,-18,-7,3), Z_CAME0-1, Z_PLAT-0.01))).volume():.2f} mm3")
        fin = [g for g in np.arange(0,-91,-1) if ecart_levier(affinity.rotate(came2d(R1), float(g), origin=(0,0))) <= G_DECL]
        print("  contact fermé à partir de", fin[0] if fin else None, "° ; fond de course du levier :", G_FOND,
              "; écart mini atteint", round(min(ecart_levier(affinity.rotate(came2d(R1), float(a), origin=(0,0))) for a in range(0,-91,-3)),2))
    pieces = {"logo_axe": poser(L, True), "platine": poser(P, True),
              "came": poser(came(10.5), False), "came_plus_0.3": poser(came(10.8, True), True)}
    pos = {"logo_axe": (55, 90), "platine": (115, 115), "came": (115, 60), "came_plus_0.3": (145, 60)}
    sc = trimesh.Scene()
    for n, m in pieces.items():
        t = stl(m, f"{OUT}/bouton_{n}.stl")
        print(n, "étanche" if t.is_watertight else "NON ÉTANCHE", "corps", len(t.split(only_watertight=False)),
              "dim", np.round(t.extents,1), "vol %.2f cm3" % (t.volume/1000))
        T = np.eye(4); T[:2,3] = pos[n]
        sc.add_geometry(t, node_name=n, geom_name=n, transform=T)
    sc.export(f"{OUT}/plateau_bouton_logo_A1mini.3mf")
    print("plateau :", np.round(sc.bounds,1).tolist())
