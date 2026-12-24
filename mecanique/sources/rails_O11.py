"""O.11.14 (09/12/2026) : rail droit et tube arrière de la poutre tournés de 45° (faces plates dessus / dessous) pour les
galets plats. Manchons du rail droit (pied avant droit, coin arrière droit) : logement carré 10,3 avec toit à 45°
(imprimés debout, axe du rail couché : pas de pont), manchon extérieur carré 15,1 à dessous chanfreiné à 45° et toit à 45°.
Repère local de chaque support = repère de la vue (rail : x 0, z 23, suivant y)."""
import json, base64, numpy as np
from manifold3d import Manifold, CrossSection, Mesh
import supports_O11 as S

T_IMPR = {"pied_avant_droit": np.array([22.6, 21.6, 0.0]), "coin_arriere_droit": np.array([32.3, 23.6, 0.0])}
# manchon (y0, y1) et partie ouverte du logement (y0, y1), repère local
MANCHON = {"pied_avant_droit": ((-8.1, 6.9), (-6.1, 7.5)), "coin_arriere_droit": ((-10.2, 4.4), (-11.7, -3.6))}   # O.11.14 : manchon commencé à −10,2 (manchon du bloc droit en bout de course)
ZR = 23.0


def _cs(pts):
    a = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return CrossSection([pts if a > 0 else pts[::-1]])


def ext_y(cs, y0, y1):
    return Manifold.extrude(cs, y1 - y0).transform(np.array([[1, 0, 0, 0], [0, 0, 1, y0], [0, 1, 0, 0]], float))


EXT = _cs([(-1.2, ZR - 11.35), (1.2, ZR - 11.35), (7.55, ZR - 5.0), (7.55, ZR + 5.75), (0.0, ZR + 13.3), (-7.55, ZR + 5.75), (-7.55, ZR - 5.0)])   # dessous en V à 45°
LOG = _cs([(-5.15, ZR - 5.15), (5.15, ZR - 5.15), (5.15, ZR + 5.15), (0.0, ZR + 10.3), (-5.15, ZR + 5.15)])


SOURCE = {"pied_avant_droit": "anciens/pied_avant_droit_O9.json", "coin_arriere_droit": "anciens/coin_arriere_droit_O11_19.json"}   # O.11.19 : fente côté rail tournée vers l'extérieur


def support_local(nom):
    """Pièce d'origine (avant O.11.14 : manchon en losange), géométrie d'impression ramenée au repère local."""
    return S.lire_f32(SOURCE[nom]).translate(list(-T_IMPR[nom]))


def support_rail_carre(nom):
    m = support_local(nom)
    (a0, a1), (l0, l1) = MANCHON[nom]
    m = m + ext_y(EXT, a0, a1)
    m = m - ext_y(LOG, l0, l1)
    if nom in S.SUPPORTS:                       # O.11.18 : le manchon ne doit pas reboucher les vides de la O.11.7
        m = revider_O11_7(nom, m)
    return m


def revider_O11_7(nom, m):
    """Recoupe dégagements des poulies, passages Ø 3,2 et alvéoles d'écrou M3 (+ fentes) de la O.11.7 (repère local)."""
    from manifold3d import Manifold as M_
    ang = json.load(open("anciens/angles_ecrous.json"))[nom]
    o, axes, fond = S.SUPPORTS[nom]
    coupe, _ = S.outils(nom)
    m = m - coupe
    for (x, y, zf, L), (a, bo) in zip(axes, ang):
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        z0, z1 = S.niveaux_ecrou(lz, L)
        m = m - M_.cylinder(lz - 2.0 - (z0 - 1.0) + 0.01, S.PASSAGE_R, S.PASSAGE_R, 32).translate([lx, ly, z0 - 1.0])
        m = m - S.alveole(lx, ly, z0, z1, a)
    return m


def tube_carre_y(x, y0, y1, z, plein=False):
    sq = CrossSection.square([9.2, 9.2], True).offset(0.4, circular_segments=24)
    if not plein:
        sq = sq - CrossSection.square([8.0, 8.0], True)
    return ext_y(sq.translate([x, z]), y0, y1)


def tube_losange_y(x, y0, y1, z, plein=False):
    sq = CrossSection.square([9.2, 9.2], True).offset(0.4, circular_segments=24)
    if not plein:
        sq = sq - CrossSection.square([8.0, 8.0], True)
    return ext_y(sq.rotate(45).translate([x, z]), y0, y1)


def tube_x(y, x0, x1, z, carre):
    sq = CrossSection.square([9.2, 9.2], True).offset(0.4, circular_segments=24) - CrossSection.square([8.0, 8.0], True)
    if not carre:
        sq = sq.rotate(45)
    return Manifold.extrude(sq.translate([y, z]), x1 - x0).transform(np.array([[0, 0, 1, x0], [1, 0, 0, 0], [0, 1, 0, 0]], float))
