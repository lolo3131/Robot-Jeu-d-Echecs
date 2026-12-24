#!/usr/bin/env python3
"""Grappe de 8 croix isolantes pour les croisements fil de rangée / fil de colonne (19/12/2026, v2).
Cuivre nu Ø 0,5 mm. 8 grappes = 64 croisements.
- coins convexes arrondis (R 0,8), angles rentrants VIFS en plan ; arêtes inférieures de tout le pourtour arrondies (R 0,35, v4 du 19/12) : le fond de la rainure fraisée n'est pas d'équerre
- DESSUS  : gorge ronde à CLIP pour le fil de colonne (suivant y) : cavité Ø 0,54, col de 0,38, entrée évasée ; le fil se pousse du doigt et s'encliquette
- DESSOUS : gorge en U (0,64 x 0,6) pour le fil de rangée (suivant x) : la croix se pose sur le fil déjà tendu, qui la centre
- hauteur 2,3 (cavité du dessus : fond à 0,82 sous la face ; gorge du dessous : 0,6 ; il reste 0,88 de matière au centre)
- grappe : 2 x 4 croix, barrettes 0,8 x 0,4 sur la 1re couche, à couper à ras
Usage : python3 grappe_croix_isolation.py sortie.stl [largeur_bras] [largeur_col]"""
import sys, numpy as np
from manifold3d import Manifold as M, CrossSection as CS
from shapely.geometry import Polygon, box, Point
from shapely.ops import unary_union

R_FOND = 0.35                          # arrondi de toutes les arêtes inférieures (fond de rainure fraisée non d'équerre)
BRAS = float(sys.argv[2]) if len(sys.argv) > 2 else 2.8   # largeur des bras
OUV  = float(sys.argv[3]) if len(sys.argv) > 3 else 0.38  # largeur du col du clip (fil 0,5)
L, H = 8.0, 2.3
R_CONV = 0.8
RC, C_PROF = 0.27, 0.55               # cavité du clip : rayon, profondeur du centre sous la face du dessus
COL_H, FLARE = 0.12, 0.60             # col : hauteur ; largeur de l'entrée évasée en haut
U_L, U_P = 0.64, 0.60                 # gorge du dessous : largeur, profondeur
PAS, LARG_B, HAUT_B = 10.0, 0.8, 0.4   # grappe

def profil():
    c = unary_union([box(-L/2, -BRAS/2, L/2, BRAS/2), box(-BRAS/2, -L/2, BRAS/2, L/2)])
    c = c.buffer(-R_CONV, join_style=1).buffer(R_CONV, join_style=1)     # convexes arrondis
    return c

def cs(g):
    from shapely.geometry.polygon import orient
    polys = []
    for p in getattr(g, "geoms", [g]):
        if p.is_empty: continue
        p = orient(p, 1.0)
        polys.append(np.array(p.exterior.coords)[:-1])
        polys += [np.array(i.coords)[:-1] for i in p.interiors]
    return CS(polys)

def ext(g, z0, z1): return M.extrude(cs(g), z1 - z0).translate([0, 0, z0])

def corps():
    p = profil()
    # 3 étages : 1re couche rétrécie, corps, dernière couche chanfreinée
    N = 10                                                            # arrondi inférieur : quart de cercle R_FOND en N tranches
    m = None
    for k in range(N):
        z0, z1 = R_FOND * k / N, R_FOND * (k + 1) / N
        zm = (z0 + z1) / 2
        ret = R_FOND - np.sqrt(R_FOND ** 2 - (R_FOND - zm) ** 2)
        t = ext(p.buffer(-ret, join_style=2, mitre_limit=5), z0, z1)
        m = t if m is None else m + t
    m += ext(p, R_FOND, H)                                            # bras pleine largeur jusqu'au dessus
    return m

def gorge_profil(pts_circle=48):
    """profil du clip dans le plan (u = travers, v = hauteur au-dessus du dessous de la croix), ouvert vers le haut (v = H)."""
    cav = Point(0, H - C_PROF).buffer(RC, quad_segs=pts_circle // 4)
    col = Polygon([(-OUV/2, H - C_PROF), (OUV/2, H - C_PROF), (OUV/2, H - COL_H), (FLARE/2, H), (FLARE/2, H + 1), (-FLARE/2, H + 1), (-FLARE/2, H), (-OUV/2, H - COL_H)])
    return unary_union([cav, col])

def u_profil():
    return unary_union([box(-U_L/2, -1, U_L/2, U_P - U_L/2), Point(0, U_P - U_L/2).buffer(U_L/2, quad_segs=12)])

def gorge_sur_y(profil2d):
    """extrude le profil (u, v) suivant y de -L/2-1 à L/2+1."""
    e = M.extrude(cs(profil2d), L + 2).rotate([90, 0, 0])           # extrusion suivant -y, v -> z
    return e.translate([0, L/2 + 1, 0])

def croix():
    m = corps()
    m -= gorge_sur_y(gorge_profil())                                  # dessus, suivant y : fil de colonne
    m -= gorge_sur_y(u_profil()).rotate([0, 0, 90])                   # dessous, suivant x : fil de rangée
    return m

def grappe():
    c = croix()
    cases = [(0, 0), (0, 1), (0, 2), (0, 3), (1, 3), (1, 2), (1, 1), (1, 0)]
    g = M.batch_boolean([c.translate([i * PAS, j * PAS, 0]) for i, j in cases], __import__("manifold3d").OpType.Add)
    d0, d1 = L/2 - 0.4, PAS - L/2 + 0.4
    # barrettes le long de y dans chaque colonne (entre bouts de bras en y, loin des gorges du dessous)
    for i in (0, 1):
        for j in range(3):
            g += M.cube([LARG_B, d1 - d0, HAUT_B]).translate([i * PAS - LARG_B/2, j * PAS + d0, 0])
    # liaison entre colonnes : bout de bras en x, décalée de 0,8 de l'axe pour rester hors de la gorge en U
    g += M.cube([PAS - L + 0.8, LARG_B, HAUT_B]).translate([L/2 - 0.4, 3 * PAS + 0.4, 0])
    return g

def ecrire_stl(m, chemin):
    g = m.to_mesh(); v = np.asarray(g.vert_properties)[:, :3].astype(np.float32); t = v[np.asarray(g.tri_verts).astype(int)]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    rec = np.zeros(len(t), dtype=[('n', '<f4', 3), ('v', '<f4', (3, 3)), ('a', '<u2')]); rec['n'] = n; rec['v'] = t
    with open(chemin, 'wb') as fh:
        fh.write(b'grappe 8 croix isolation'.ljust(80, b' ')); fh.write(np.uint32(len(t)).tobytes()); fh.write(rec.tobytes())

if __name__ == '__main__':
    g = grappe()
    n = len(g.decompose())
    bb = g.bounding_box()
    print("composantes :", n, "| volume %.1f mm3" % g.volume(), "| boîte", np.round(np.array(bb[3:]) - np.array(bb[:3]), 2), "| croix seule %.2f mm3" % croix().volume())
    assert n == 1
    ecrire_stl(g, sys.argv[1] if len(sys.argv) > 1 else "grappe_croix.stl")
