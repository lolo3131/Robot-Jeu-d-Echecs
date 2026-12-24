#!/usr/bin/env python3
"""Bouton « logo ECHECS » 34 mm, 2 pièces imprimées démontables (rotor serré sur l'axe, sans lamelles), inverseur MTS-102 (17/12/2026, 3e version).
Repère vu de dessus : axe (0,0), z=0 = dessus du contreplaqué ; +y = loin du joueur, +x = vers l'échiquier.
Arrêt 0° : menton vers le joueur. Marche +90° (antihoraire) : menton vers l'échiquier. Inverseur couché vers -x.
Usage : python3 bouton_v3.py dossier_sortie  (utilise logo/logo_final.stl et bouton_bascule.py)"""
import sys, os, math, numpy as np, trimesh
from manifold3d import Manifold, CrossSection
from shapely.geometry import box, LineString, Polygon, Point
from shapely.ops import unary_union
from shapely import affinity
import bouton_bascule as b
b.H_LOGO, b.D_AXE = 30.0, 2.5
from bouton_bascule import cs, ext, cyl, disque, stl, poser

BOIS, E_LOGO, R_AXE, PLAT = 5.0, 2.0, 1.25, 0.8      # variante : rayon de l'axe et méplat
R_FOUR = 2.8                                          # fourreau de l'axe dans le rotor
D_FOND = 9.2                                          # face extérieure du rotor, sous le bois
DEPASSE = 6.0                                         # bout d'axe qui dépasse du rotor (point de colle)
def Z(d): return -BOIS - d                            # d = profondeur sous le contreplaqué
R_PIV, L_LEV, A_LEV, CORPS, L_CAN = 25.0, 19.0, 12.0, (13.2, 10.0, 8.0), 8.8
D_LEV = 4.0                                           # axe du levier sous le bois (boîtier 8 couché)
R_F, D_F, R_PION = 9.5, 54.5, 1.6
R_STOP, W_STOP = 17.7, 3.5
A_STOP = 45 + math.degrees(math.asin((3.0 + W_STOP/2) / R_STOP))
D_HAUT, D_SERRE, JEU, W_FENTE = 0.15, (1.2, 3.0), 0.075, 0.8   # haut du fourreau, zone de serrage, jeu, fente

def pol(r, a): a = math.radians(a); return (r*math.cos(a), r*math.sin(a))
def P(r, phi): return pol(r, 270 + phi)               # repère inverseur (vers -y), milieu de course
def cone(c, d0, d1, r0, r1):                          # rayon r0 à la profondeur d0, r1 à d1 (d1 < d0)
    return Manifold.cylinder(d0 - d1, r0, r1, 96).translate([c[0], c[1], Z(d0)])

def section(jeu, plat=True):
    r = R_AXE + jeu
    g = disque((0,0), r)
    return g & box(-3, -3, 3, PLAT + jeu) if plat else g

AXE_FICHIER = (106.05, 134.64)      # pivot sur le nez : 6,7 sous les yeux, ~1,65 vers la partie noire
ECH = 1.0
def logo2d_final():
    m = trimesh.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "logo", "logo_final.stl"))
    boucles = [Polygon(np.array(l)[:, :2]) for l in m.section(plane_origin=[0,0,1.0], plane_normal=[0,0,1]).discrete]
    boucles.sort(key=lambda p: -p.area)
    g = boucles[0]
    for t in boucles[1:]: g = g.difference(t)
    g = affinity.translate(g, -AXE_FICHIER[0], -AXE_FICHIER[1])
    return affinity.scale(g, -ECH, -ECH, origin=(0,0))       # demi-tour : couronne en haut

def logo():
    g = logo2d_final()
    m = ext(unary_union([g, disque((0,0), R_AXE)]), 0, E_LOGO)
    m += cone((0,0), -BOIS + 0.5, -BOIS, R_AXE, R_AXE + 0.25)                # pied de l'axe renforcé (perçage 5)
    m += cyl(0, 0, Z(0.5), 0.01, R_AXE)
    bout = D_FOND + DEPASSE
    m += ext(section(0), Z(bout) + 0.3, Z(0.5) + 0.01)
    m += ext(section(0), Z(bout), Z(bout) + 0.31) ^ cone((0,0), bout, bout - 0.3, R_AXE - 0.3, R_AXE)
    return m

def rotor_milieu():
    m = cone((0,0), D_FOND, 6.2, 11.7, 11.7)
    m += cone((0,0), 6.2, 5.5, R_FOUR + 0.8, R_FOUR)                                        # congé du fourreau
    m += cone((0,0), 6.2, D_HAUT + 0.3, R_FOUR, R_FOUR) + cone((0,0), D_HAUT + 0.31, D_HAUT, R_FOUR, R_FOUR - 0.3)
    for s in (-1, 1):
        c = P(R_F, s*D_F)
        m += cone(c, 6.2, 5.6, 2.2, R_PION) + cone(c, 6.2, 2.0, R_PION, R_PION) + cone(c, 2.01, 1.5, R_PION, R_PION - 0.5)
        # butées : bras sous l'inverseur + doigt qui touche le canon M6
        a, c2 = P(9.0, s*A_STOP), P(R_STOP, s*A_STOP)
        m += ext(LineString([a, c2]).buffer(2.0, quad_segs=24), Z(D_FOND), Z(6.2))
        m += ext(disque(c2, W_STOP/2), Z(6.3), Z(2.0))
    return m

def alesage():
    """D glissant (+0,15) sauf sur la zone de serrage des 2 demi-fourreaux (cote exacte de l'axe)."""
    v = ext(section(JEU), Z(D_FOND) - 1, Z(D_SERRE[1]))
    v += ext(section(0.0), Z(D_SERRE[1]) - 0.01, Z(D_SERRE[0]))
    v += ext(section(JEU), Z(D_SERRE[0]) - 0.01, Z(D_HAUT - 0.5))
    v += cone((0,0), D_HAUT + 0.5, D_HAUT - 0.01, R_AXE, R_AXE + 0.3)                 # entrée chanfreinée
    return v

def rotor():
    m = rotor_milieu().rotate([0,0,-135])             # -90 : inverseur vers -x ; -45 : position arrêt
    m -= alesage()
    m -= ext(box(-4.6, -W_FENTE/2, 4.6, W_FENTE/2), Z(6.2), Z(D_HAUT - 0.5))        # fente : fourreau élastique
    return m

def inverseur():
    w, p, h = CORPS; zc = Z(D_LEV)
    m = ext(box(-w/2, -R_PIV - p, w/2, -R_PIV), zc - h/2, zc + h/2)
    m += Manifold.cylinder(L_CAN, 3.0, 3.0, 96).rotate([-90,0,0]).translate([0, -R_PIV - 0.01, zc])
    for x in (-4.7, 0, 4.7):
        m += ext(box(x-.4, -R_PIV - p - 4.0, x+.4, -R_PIV - p + .01), zc - 1.6, zc + 1.6)
    return m.rotate([0,0,-90])

def levier(a):                                        # a = bascule du levier, repère inverseur
    m = Manifold.cylinder(L_LEV - 1.5, 1.5, 1.5, 48).rotate([-90,0,0]) + Manifold.sphere(1.5, 48).translate([0, L_LEV - 1.5, 0])
    return m.rotate([0,0,-a]).translate([0, -R_PIV, Z(D_LEV)]).rotate([0,0,-90])

# ---- cinématique du levier (2D) : angle logo 0..90 -> bascule
def seg(p, a, b_):
    ab = b_ - a; t = np.clip(np.dot(p - a, ab)/np.dot(ab, ab), 0, 1); return np.linalg.norm(p - (a + t*ab))
def pousse(th, side, piv=R_PIV, L=L_LEV, A=A_LEV, rf=R_F, df=D_F):
    mid = th - 45                                     # angle du rotor autour du milieu de course
    O = np.array([0, -piv])
    pins = [np.array(P(rf, s*df + mid)) for s in (-1, 1)]
    def touche(a):
        r = math.radians(a); t = O + L*np.array([math.sin(r), math.cos(r)])
        return any(seg(q, O, t) < 1.5 + R_PION - 1e-6 for q in pins)
    a, n, snap = side*A, 0, False
    while touche(a):
        if snap: return None
        a -= side*0.25; n += 1
        if a*side < 0 or n > 200:
            side = -side; a = side*A; snap = True
    return side, a

def course(sens, side, **kw):
    ths = range(0, 91) if sens > 0 else range(90, -1, -1); out = {}
    for th in ths:
        r = pousse(th, side, **kw)
        if r is None: return None
        side, a = r; out[th] = a
    return side, out

VARIANTES = {   # nom : (échelle du fichier, rayon d'axe, méplat, rayon fourreau)
    "34mm": (34.0/47.72, 2.25, 1.44, 3.25),           # logo 34 mm (choix de l’auteur), pivot au nez, axe Ø 4,5, perçage 5
}

def controle(nom, OUT):
    global ECH, R_AXE, PLAT, R_FOUR
    ECH, R_AXE, PLAT, R_FOUR = VARIANTES[nom]
    print("=====", nom)
    g = logo2d_final()
    trous = [Polygon(r) for p in getattr(g, "geoms", [g]) for r in p.interiors]
    yeux = sorted((t for t in trous if abs(t.centroid.y - 6.85) < 2), key=lambda t: t.centroid.x)
    print("logo", np.round([g.bounds[2]-g.bounds[0], g.bounds[3]-g.bounds[1]],1), "écart yeux %.2f, axe Ø %.1f, jeu au bord du trou le plus proche %.2f" %
          (yeux[1].bounds[0]-yeux[0].bounds[2], 2*R_AXE, min(t.distance(disque((0,0), R_AXE)) for t in trous)),
          "; tient après érosion 0,2 :", len(getattr(g.buffer(-0.2),"geoms",[1])) == 1)
    for s0 in (1, -1):
        a = course(1, s0); r = course(-1, a[0]) if a else None
        if a and r and a[0] == -s0 and r[0] == s0: break
    ok = n = 0
    for piv in (24.0, 25.0, 26.0):
        for L_ in (17.5, 19.0, 20.5):
            for A in (10, 12, 14):
                n += 1; x = course(1, s0, piv=piv, L=L_, A=A); y = course(-1, x[0], piv=piv, L=L_, A=A) if x else None
                ok += bool(x and y and x[0] == -s0 and y[0] == s0)
    print(f"bascule aller/retour, tolérances : {ok}/{n}")
    L, R, S = logo(), rotor(), inverseur()
    Rc = R
    bois = ext(box(-60,-60,60,60) - disque((0,0), R_AXE + 0.25), -BOIS, 0)
    pire = dict(rotor_inv=0, rotor_levier=0, logo_bois=0)
    for sens, tab in ((1, a[1]), (-1, r[1])):
        for th, al in tab.items():
            if th % 3: continue
            Rt = Rc.rotate([0,0,float(th)])
            pire["rotor_inv"] = max(pire["rotor_inv"], (Rt ^ S).volume())
            for Lg in (L_LEV,):
                pire["rotor_levier"] = max(pire["rotor_levier"], (Rt ^ levier(al)).volume())
            pire["logo_bois"] = max(pire["logo_bois"], (L.rotate([0,0,float(th)]) ^ bois).volume())
    for Lg in (17.5, 20.5):
        m_ = Manifold.cylinder(Lg - 1.5, 1.5, 1.5, 48).rotate([-90,0,0]) + Manifold.sphere(1.5, 48).translate([0, Lg - 1.5, 0])
        col = 0
        for th in range(0, 91, 3):
            al = course(1, s0, L=Lg)[1][th]
            lv = m_.rotate([0,0,-al]).translate([0, -R_PIV, Z(D_LEV)]).rotate([0,0,-90])
            col = max(col, (rotor().rotate([0,0,float(th)]) ^ lv).volume()) if th % 15 == 0 else col
        print(f"levier {Lg} mm / rotor : {col:.3f} mm3")
    pts = np.vstack([np.array(p.exterior.coords) for p in getattr(g, "geoms", [g])])
    c0 = (pts.min(0) + pts.max(0))/2; c1 = np.array([-c0[1], c0[0]])
    print("marge de matière autour du trou Ø 5 : %.2f mm" % min(g.boundary.distance(Point(0,0)) - (R_AXE + 0.25) for _ in (0,)))
    print("rayon balayé %.1f ; déplacement du centre du logo arrêt->marche %.1f" % (np.hypot(*pts.T).max(), np.linalg.norm(c1 - c0)), "centre", np.round(c0,1))
    print("interférences max mm3 :", {k: round(v,3) for k,v in pire.items()})
    print("butées (contact mm3) à -2°, 0°, 90°, 92° :", [round((Rc.rotate([0,0,t]) ^ S).volume(),2) for t in (-2,0,90,92)])
    print("rotor/bois", round((R ^ bois).volume(),3), "; serrage axe/rotor mm3", round((L ^ R).volume(),3), "; corps rotor", len(R.decompose()))
    pieces = {"logo": poser(L, True), "rotor": poser(R.rotate([0,0,135]), False)}
    pos = {"logo": (60, 90), "rotor": (115, 90)}
    sc = trimesh.Scene()
    for n_, m in pieces.items():
        t = stl(m, f"{OUT}/{n_}_{nom}.stl")
        nz = t.face_normals[:,2]; z = t.triangles_center[:,2]
        print(n_, "étanche" if t.is_watertight else "NON ÉTANCHE", "corps", len(t.split(only_watertight=False)),
              "dim", np.round(t.extents,1), "surplomb>46° %.1f mm2" % t.area_faces[(nz<-0.72)&(z>0.15)].sum())
        T = np.eye(4); T[:2,3] = pos[n_]; sc.add_geometry(t, node_name=n_, geom_name=n_, transform=T)
    sc.export(f"{OUT}/plateau_{nom}_A1mini.3mf")
    print("plateau :", np.round(sc.bounds,1).tolist())

if __name__ == "__main__":
    OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
    for nom in VARIANTES: controle(nom, OUT)
