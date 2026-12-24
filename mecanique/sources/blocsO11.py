#!/usr/bin/env python3
"""Échiquier ECHECS, rév. O.11.5 (08/12/2026) : BLOCS DE POUTRE avec axes de galets en vis M3 + écrous prisonniers.

Script autonome : reprend la géométrie des blocs O.9 (revO6.bloc → revO8.bloc_O8 → revO9.bloc_O9, avec les cotes
de la O.8.2 : axe des galets du dessus à 11,77) et remplace les 3 axes imprimés Ø 2,95 de chaque bloc par :
- téton d'appui de la bague intérieure (Ø 6, nez Ø 3,9 comme la douille O.11) percé Ø 3,2 ;
- vis M3 × 12 tête cylindrique côté extérieur (tête sur la douille O.11) ;
- écrou M3 prisonnier dans une alvéole du bossage (fente d'introduction vers l'extérieur du bloc, en z).
Les axes Ø 3,9 imprimés des 2 poulies sont inchangés.
Repère local du bloc : origine sur l'axe du rail, z 0 à l'axe des tubes de poutre, x vers l'intérieur (bloc gauche).
Usage : python3 blocsO11.py   Dépendances : manifold3d, numpy
"""
import math
import numpy as np
from manifold3d import Manifold, CrossSection

SEG = 72
# ---------------------------------------------------------------- cotes (revO6 + O.8.2)
CASE = 42.0
DX = CASE / 2 - 22.5
Z = -23.0
DIAG = 7.07
Z_AXE_HAUT = DIAG + 4.6 + 0.1              # 11,77 (O.8.2)
ZA, ZB = -8.5, -13.0
R_EFF = 4.8
RAIL_X0 = -21.0 + DX                       # −22,5
X_IN = -10.1 + DX                          # −11,6
XP_BLOC = X_IN + R_EFF                     # −6,8
XP_LOC = XP_BLOC - RAIL_X0                 # 15,7
POUTRE_DY = 28.0
DZ_PLATE = DIAG + 5.0 - Z_AXE_HAUT         # 0,3
BL_X0 = 3.7
BL_MANCHON = (8.5, 19.5)
BL_R_MANCHON = 9.0
BL_YG = 20.0
DOME_X = (11.2, -2.5, 3.0)
MSY_MAT = [[-1, 0, 0, 16.5], [0, -1, 0, -29.5], [0, 0, 1, -16.0]]
MS_TROUS = ((3.15, 1.5), (9.65, 1.5))
SERRAGE_BAS = {False: 0.6, True: 0.6}      # O.11.13 : précharge du galet du dessous, sur balancier (avant : 0,25 / 0,5 rigides)
DOU_L, DOU_RE, NEZ_RE, NEZ_H = 1.7, 3.0, 1.95, 0.3     # O.11 : nez Ø 3,9
AXE_P_R, BOUT, JEU_HAUT = 1.95, 1.5, 0.3


# ---------------------------------------------------------------- primitives (revO6)
def cyl(r, h, z0=0.0, r2=None, seg=SEG):
    return Manifold.cylinder(h, r, r if r2 is None else r2, seg).translate([0, 0, z0])


def box(x0, x1, y0, y1, z0, z1):
    return Manifold.cube([x1 - x0, y1 - y0, z1 - z0]).translate([x0, y0, z0])


def vcyl(x, y, z0, z1, r, seg=SEG):
    return Manifold.cylinder(z1 - z0, r, r, seg).translate([x, y, z0])


def _cs(pts):
    a = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return CrossSection([pts if a > 0 else pts[::-1]])


def disque(c, r, seg=48):
    return CrossSection.circle(r, seg).translate([c[0], c[1]])


def trait(p0, p1, w):
    return (disque(p0, w / 2) + disque(p1, w / 2)).hull()


def courbe(pts, w):
    cs = None
    for i in range(len(pts) - 1):
        t = trait(pts[i], pts[i + 1], w)
        cs = t if cs is None else cs + t
    return cs


def union2(lst):
    cs = lst[0]
    for c in lst[1:]:
        cs = cs + c
    return cs


def lisser(cs, r):
    return cs.offset(r).offset(-r)


def ext_x(cs, x0, x1):
    return Manifold.extrude(cs, x1 - x0).transform(np.array([[0, 0, 1, x0], [1, 0, 0, 0], [0, 1, 0, 0]], dtype=float))


def ext_y(cs, y0, y1):
    return Manifold.extrude(cs, y1 - y0).transform(np.array([[1, 0, 0, 0], [0, 0, 1, y0], [0, 1, 0, 0]], dtype=float))


def ext_z(cs, z0, z1):
    return Manifold.extrude(cs, z1 - z0).translate([0, 0, z0])


def _bez(p0, p1, p2, p3, n=16):
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c, d = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out


def _goutte(cx, cz, r, vers_haut=True, n=40):
    s = 1 if vers_haut else -1
    pts = []
    for i in range(n + 1):
        a = math.radians(45 - 270 * i / n) if vers_haut else math.radians(-45 + 270 * i / n)
        pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    pts.append((cx, cz + s * r * math.sqrt(2)))
    return pts


def tube_y(x, y0, y1, z, s=10.0):
    return Manifold.cube([s, y1 - y0, s], True).rotate([0, 45, 0]).translate([x, (y0 + y1) / 2, z])


RAIL_CARRE_DROIT = True   # O.11.14 : rail droit (galets plats) tourné de 45° : faces dessus / dessous à plat
TUBE_ARR_CARRE = True     # O.11.14 : tube arrière de la poutre (galets plats du chariot) tourné de 45°
TUBE_DEMI = 5.0           # demi-côté du tube 10 × 10


def rail_carre(flottant):
    return bool(flottant and RAIL_CARRE_DROIT)


def niveaux(flottant):
    """(axe des galets du dessus, axe du galet du dessous en position libre) en z local du bloc."""
    if rail_carre(flottant):
        zh = TUBE_DEMI + 5.0                          # galet plat Ø 10 sur la face plate du dessus
        return zh, -zh + SERRAGE_BAS[flottant]
    dz = DZ_PLATE if flottant else 0.0
    return Z_AXE_HAUT + dz, -Z_AXE_HAUT + SERRAGE_BAS[flottant] - dz


def _rail_libre(marge=0.6, L=200.0, carre=False):
    if carre:
        return Manifold.cube([10.0 + 2 * marge, L, 10.0 + 2 * marge], True)
    return tube_y(0.0, -L / 2, L / 2, 0.0, 10.0 + 2 * marge)


def _socket_x(length, carre=False):
    c = Manifold.cube([length, 10.3, 10.3], True)
    return c if carre else c.rotate([45, 0, 0])


SOCK_NERV = 9.85 / 2      # O.11.13 : sommet des nervures des manchons (10 sur plats nominal : 0,075 de serrage par face)


def nervures_manchon(yc, carre=False):
    """2 nervures r 0,3 par face du logement carré (10,3 sur plats, à 45°) du manchon d'axe (y yc, z 0), suivant x de 9 à
    19,5 ; effilées sur les 1,5 derniers mm (entrée du tube, côté x 19,5)."""
    m = None
    for k in range(4):
        a = math.radians((0 if carre else 45) + 90 * k)
        n = np.array([math.cos(a), math.sin(a)]); t = np.array([-n[1], n[0]])
        for u in (-2.6, 2.6):
            c = n * (SOCK_NERV + 0.3) + t * u
            r = cyl(0.3, 9.0, 0, seg=20) + cyl(0.3, 1.5, 9.0, 0.05, seg=20)
            r = r.rotate([0, 90, 0]).translate([9.0, yc + c[0], c[1]])
            m = r if m is None else m + r
    return m


def pt(mat, p):
    return tuple(np.array(mat, dtype=float) @ np.array([p[0], p[1], p[2], 1.0]))


# ---------------------------------------------------------------- bloc O.8 (copie de revO8.bloc_O8)
def bloc_O8(flottant=False, avec_fdc=False):
    X0 = BL_X0
    zh, zb = niveaux(flottant)
    ZARC = 5.65
    tr = []
    for s in (-1, 1):
        tr += [disque((s * BL_YG, zh), 3.5),
               courbe([(s * BL_YG, zh - 1.0), (s * 22.6, 7.6), (s * 24.6, 4.6)], 4.4),
               courbe(_bez((s * 23.6, -4.8), (s * 17.0, -10.5), (s * 8.0, -12.5), (0.0, zb), 10), 4.4),
               courbe(_bez((s * 21.3, ZARC), (s * 14.0, ZARC + 0.4), (s * 6.0, ZARC), (0.0, ZARC), 8), 3.5)]
    tr += [disque((0, zb), 3.6), trait((0, zb), (0, ZARC), 5.0)]
    fl = lisser(union2(tr), 1.6)
    m = ext_x(fl, X0, 8.0)
    arc = union2([courbe(_bez((s * 19.8, ZARC), (s * 13.0, ZARC + 0.3), (s * 6.0, ZARC), (0.0, ZARC), 8), 3.3) for s in (-1, 1)])
    ail = ext_z(lisser(_cs([(X0, -21.0), (8.5, -21.0), (12.0, -9.0), (13.2, -2.0), (13.2, 2.0), (12.0, 9.0), (8.5, 21.0),
                            (X0, 21.0)]), 0.1).offset(-2.0).offset(2.0), -20, 20)
    m = m + (ext_x(arc, X0, 13.2) ^ ail)
    for s in (-1, 1):
        b = cyl(3.5, 5.5, 0).rotate([0, 90, 0]).translate([X0, s * BL_YG, zh])
        b = Manifold.batch_hull([b, cyl(2.6, 0.8, 0).rotate([0, 90, 0]).translate([X0 + 5.5, s * BL_YG, zh])])
        m = m + b
    bb = cyl(3.6, 7.0, 0).rotate([0, 90, 0]).translate([X0, 0, zb])
    m = m + Manifold.batch_hull([bb, cyl(2.8, 1.0, 0).rotate([0, 90, 0]).translate([X0 + 7.0, 0, zb])])
    for s in (-1, 1):
        c = cyl(BL_R_MANCHON, BL_MANCHON[1] - X0, 0).rotate([0, 90, 0]).translate([X0, s * POUTRE_DY, 0])
        coin = Manifold.extrude(_cs([(X0, s * POUTRE_DY - 4.5), (X0, s * POUTRE_DY + 4.5), (X0 + 30, s * POUTRE_DY + 34.5),
                                     (X0 + 30, s * POUTRE_DY - 34.5)]), 30).translate([0, 0, -15])
        c = c ^ coin
        bout = Manifold.batch_hull([cyl(BL_R_MANCHON, 0.1, 0).rotate([0, 90, 0]).translate([BL_MANCHON[1] - 1.3, s * POUTRE_DY, 0]),
                                    cyl(BL_R_MANCHON - 1.2, 0.1, 0).rotate([0, 90, 0]).translate([BL_MANCHON[1] - 0.1, s * POUTRE_DY, 0])])
        c = (c - box(BL_MANCHON[1] - 1.3, 40, -60, 60, -20, 20)) + bout
        m = m + c
    D = DOME_X
    q = lisser(union2([trait((X0 + 1.5, zb - 0.6), (X0 + 4.5, zb - 0.6), 5.0),
                       trait((X0 + 4.5, zb - 0.6), (D[0] - 1.0, D[1] - 1.0), 5.0),
                       trait((D[0] - 1.0, D[1] - 1.0), (12.2, 3.0), 5.0),
                       trait((X0 + 1.5, zb), (X0 + 1.5, ZARC), 3.0)]), 1.5)
    m = m + ext_y(q, -2.5, 2.5)
    sem = lisser(CrossSection.square([7.0, 8.0]).translate([12.5, -4.0]), 0.1)
    sem = sem.offset(-1.5).offset(1.5)
    sem = Manifold.batch_hull([ext_z(sem, 0.5, 7.4), box(9.5, 10.0, -1.5, 1.5, 2.5, 7.4)])
    m = m + sem + vcyl(XP_LOC, 0, 7.4, 7.8, 3.6)
    m = m + Manifold.sphere(D[2], 40).translate([D[0], 0, D[1]])
    if avec_fdc:
        pad = lisser(CrossSection.square([7.0, 7.2]).translate([-36.0, -10.2]), 0.1).offset(-1.2).offset(1.2)
        m = m + ext_x(pad, X0, 16.5)
        m = m + box(X0, 16.5, -29.3, -27.8, -11.3, -9.9)
        m = m + box(16.5, 18.2, -36.0, -27.8, -10.2, -7.0) + box(16.7, 18.2, -36.0, -27.8, -11.7, -10.0)
    m = m ^ box(X0, 60, -60, 60, -40, 40)
    m = m - _rail_libre(0.6, carre=rail_carre(flottant))
    for s in (-1, 1):
        m = m - _socket_x(BL_MANCHON[1] - BL_MANCHON[0] + 1.0, carre=(s > 0 and TUBE_ARR_CARRE)).translate([(BL_MANCHON[0] + BL_MANCHON[1] + 1.0) / 2, s * POUTRE_DY, 0])
        m = m - cyl(1.45, 6.0, 0).rotate([0, 90, 0]).translate([X0 - 0.05, s * BL_YG, zh])
    m = m - cyl(1.45, 8.0, 0).rotate([0, 90, 0]).translate([X0 - 0.05, 0, zb])
    gt = _cs([(XP_LOC + p[1], p[0]) for p in _goutte(0.0, 0.0, 1.95, True)])
    m = m - ext_z(gt, 1.0, 8.0)
    if avec_fdc:
        for (cx, cy) in MS_TROUS:
            p = pt(MSY_MAT, (cx, cy, 0))
            m = m - vcyl(p[0], p[1], -10.5, -4.6, 0.9, 24)
    return m, zb, zh


def teton(p_face, L):
    """Téton (revO8) dirigé vers −x depuis la face p_face : corps Ø 6, nez (Ø 3,9 en O.11)."""
    t = cyl(DOU_RE, L - NEZ_H + 0.3, -0.3) + cyl(NEZ_RE, NEZ_H, L - NEZ_H)
    return t.rotate([0, -90, 0]).translate(list(p_face))


def axe_x(x0, x1, y, z, r):
    a, b = sorted((x0, x1))
    return cyl(r, b - a, 0, seg=40).rotate([0, 90, 0]).translate([a, y, z])


def axe_poulies(m, roulements=False):
    z_haut = (ZA - 2.0 - Z) + 4.0
    if not roulements:
        return m + vcyl(XP_LOC, 0, 1.0, 7.9, 2.05, 40) + vcyl(XP_LOC, 0, 7.8, z_haut + JEU_HAUT + BOUT, AXE_P_R, 40)
    # O.11.6 : poulies sur 693ZZ ; nez Ø 3,9 jusqu'au dessous du roulement bas (z 8,0), avant-trou Ø 2,6 traversant
    m = m + vcyl(XP_LOC, 0, 1.0, 7.9, 2.05, 40) + vcyl(XP_LOC, 0, 7.8, 8.0, AXE_P_R, 40)
    m = m - vcyl(XP_LOC, 0, -1.0, 8.01, 1.6, 32)                        # O.11.7 : passage Ø 3,2
    # écrou M3 prisonnier dans la semelle (z 1,0 … 3,7), fente vers +x (face posée sur le plateau d'impression)
    af = ECROU_RC * math.sqrt(3)
    hx = _cs([(XP_LOC + ECROU_RC * math.cos(math.radians(60 * k)), ECROU_RC * math.sin(math.radians(60 * k))) for k in range(6)])
    fente = CrossSection.square([25.0, af]).translate([XP_LOC, -af / 2])
    return m - ext_z(hx + fente, 1.0, 3.7)


def bloc_O9(flottant=False, avec_fdc=False):
    """Bloc O.9 d'origine (axes imprimés Ø 2,95), pour comparaison."""
    m, zb, zh = bloc_O8(flottant, avec_fdc)
    X0 = BL_X0
    bout = 2.0 - 4.0 - DOU_L - BOUT
    for (y, z, prof) in ((BL_YG, zh, 6.0), (-BL_YG, zh, 6.0), (0.0, zb, 8.0)):
        m = m + teton((X0, y, z), X0 - 2.0)
        m = m + axe_x(X0 + prof + 0.1, bout, y, z, 1.475)
    return axe_poulies(m)


# ---------------------------------------------------------------- O.11.5 : axes M3 + écrous prisonniers
PASSAGE_R = 1.6           # Ø 3,2
ECROU_RC = 3.3            # alvéole : 5,72 sur plats
ECROU_X = (5.0, 7.5)      # alvéole de l'écrou dans le bossage (x local)
VIS_L = 12.0              # M3 × 12 : tête sur la douille (x −3,7), bout à x 8,3


def hexa_yz(cy, cz, rc):
    return _cs([(cy + rc * math.cos(math.radians(90 + 60 * k)), cz + rc * math.sin(math.radians(90 + 60 * k))) for k in range(6)])


def axes_bloc(flottant):
    zh, zb = niveaux(flottant)
    return [(BL_YG, zh, 1), (-BL_YG, zh, 1), (0.0, zb, -1)]      # (y, z, sens de la fente : vers le haut / le bas)


def bossage_ecrou(y, z):
    """Renfort autour de l'alvéole : cylindre r 4,6 suivant x de 3,7 à 8,6, raccordé au bossage d'origine."""
    return cyl(4.6, 8.6 - BL_X0, 0).rotate([0, 90, 0]).translate([BL_X0, y, z])


def flasque_profil(flottant):
    """Profil (y, z) de la flasque du bloc O.8 (même construction que bloc_O8)."""
    zh, zb = niveaux(flottant)
    ZARC = 5.65
    tr = []
    for s in (-1, 1):
        tr += [disque((s * BL_YG, zh), 3.5),
               courbe([(s * BL_YG, zh - 1.0), (s * 22.6, 7.6), (s * 24.6, 4.6)], 4.4),
               courbe(_bez((s * 23.6, -4.8), (s * 17.0, -10.5), (s * 8.0, -12.5), (0.0, zb), 10), 4.4),
               courbe(_bez((s * 21.3, ZARC), (s * 14.0, ZARC + 0.4), (s * 6.0, ZARC), (0.0, ZARC), 8), 3.5)]
    tr += [disque((0, zb), 3.6), trait((0, zb), (0, ZARC), 5.0)]
    return lisser(union2(tr), 1.6)


FL_X1 = 8.0          # O.11.11 : la flasque pleine va de x 3,7 (face d'appui, posée sur le plateau) à x 8


BAL_T = 3.0           # O.11.13 : épaisseur du bras souple du balancier (dans le plan y z), profondeur = flasque (x 3,7 … 8)
BAL_Y_RACINE = -20.5  # le bras est libre à partir de y −20,5 (racine sur le montant de la flasque)
BAL_JEU = 0.6


def balancier_profil(flottant):
    zh, zb = niveaux(flottant)
    C = _bez((-23.6, -4.8), (-17.0, -10.5), (-8.0, -12.5), (0.0, zb), 24)
    bras = courbe(C, BAL_T)
    bal = bras + disque((0.0, zb), 4.6)
    dessous = _cs([p for p in C if p[0] >= BAL_Y_RACINE - 0.5] + [(0.0, -40.0), (BAL_Y_RACINE - 0.5, -40.0)])
    garde = CrossSection.square([60.0, 80.0]).translate([BAL_Y_RACINE, -60.0])
    vide = ((bal.offset(BAL_JEU, circular_segments=32) + dessous) - bal) ^ garde
    return bal, vide, zb


def balancier_bas(m, flottant):
    """O.11.13 : le galet du dessous est porté par un balancier : son bossage (r 4,6 : écrou, douille, cône) au bout d'un
    bras souple (le bras courbe gauche de la flasque, aminci à 3) encastré dans le montant gauche à y −20,5. Fentes de 0,6
    tout autour, dessous du bras dégagé ; la quille du X− est reliée à la flasque par une âme au-dessus du balancier."""
    bal, vide, zb = balancier_profil(flottant)
    m = m - ext_x(vide, BL_X0 - 1.0, 13.5)
    ame = box(7.6, 10.6, -2.5, 2.5, zb + 4.6 + BAL_JEU + 0.3, -0.5) - _rail_libre(0.6, carre=rail_carre(flottant))
    return m + ame


def bloc_O11(flottant=False, avec_fdc=False, tetons=True, plein=True, balancier=True, nervures=True):
    """O.11.11 : plein=True : flasque pleine (enveloppe convexe de la flasque ajourée, x 3,7 … 8), pour la rigidité et pour
    une grande 1re couche (le bloc s'imprime face d'appui sur le plateau) ; tetons=False : pièce à imprimer (les tétons
    sont remplacés par des douilles O.11, de forme identique : Ø 6 × 1,4 + nez Ø 3,9 × 0,3)."""
    m, zb, zh = bloc_O8(flottant, avec_fdc)
    X0 = BL_X0
    if plein:
        m = m + (ext_x(flasque_profil(flottant).hull(), X0, FL_X1) - _rail_libre(0.6, carre=rail_carre(flottant)))
    for (y, z, sens) in axes_bloc(flottant):
        m = m + bossage_ecrou(y, z)
        if tetons:
            m = m + teton((X0, y, z), X0 - 2.0)
    m = axe_poulies(m, True)
    if balancier:
        m = balancier_bas(m, flottant)
    if nervures:
        for s in (-1, 1):
            m = m + (nervures_manchon(s * POUTRE_DY, s > 0 and TUBE_ARR_CARRE) ^ cyl(BL_R_MANCHON, 40, -20).rotate([0, 90, 0]).translate([0, s * POUTRE_DY, 0]))
    for (y, z, sens) in axes_bloc(flottant):
        m = m - axe_x(2.0 - 0.01, ECROU_X[1] + 1.5, y, z, PASSAGE_R)
        af = ECROU_RC * math.sqrt(3)
        fente = CrossSection.square([af, 30.0]).translate([y - af / 2, z if sens > 0 else z - 30.0])
        m = m - ext_x(hexa_yz(y, z, ECROU_RC) + fente, ECROU_X[0], ECROU_X[1])
    return m


def vis_bloc(flottant):
    """Vis M3 × 12 des galets (tête Ø 5,5 × 3 sur la douille, x −3,7 … −6,7) + écrous ; vis M3 × 16 des 2 poulies
    (tête sur le roulement du haut, z 16,5 … 19,5, bout à z 0,5) + entretoise 0,5 ; pour les contrôles et la vue."""
    m = vcyl(XP_LOC, 0, 16.5, 19.5, 2.75, 40) + vcyl(XP_LOC, 0, 0.5, 16.51, 1.5, 32)
    hx = _cs([(XP_LOC + 3.175 * math.cos(math.radians(60 * k)), 3.175 * math.sin(math.radians(60 * k))) for k in range(6)])
    m = m + (ext_z(hx, 1.15, 3.55) - vcyl(XP_LOC, 0, 0, 5, 1.5, 24))     # écrou M3 de l'axe des poulies
    m = m + (vcyl(XP_LOC, 0, 12.0, 12.5, 2.25, 32) - vcyl(XP_LOC, 0, 11, 13, 1.65, 24))
    xh = 2.0 - 4.0 - DOU_L                       # −3,7 : face extérieure de la douille
    for (y, z, sens) in axes_bloc(flottant):
        c = axe_x(xh - 3.0, xh, y, z, 2.75) + axe_x(xh, xh + VIS_L, y, z, 1.5)
        c = c + (ext_x(hexa_yz(y, z, 3.175), ECROU_X[0] + 0.05, ECROU_X[0] + 2.45) - axe_x(ECROU_X[0] - 1, ECROU_X[1] + 1, y, z, 1.5))
        m = m + c
    return m


# ---------------------------------------------------------------- O.11.6 : poulie Ø 12 sur 693ZZ, entretoise
PROF_P12 = [(0.0, 0.0), (6.0, 0.0), (6.0, 0.6), (4.6, 2.0), (6.0, 3.4), (6.0, 4.0), (0.0, 4.0)]


def poulie12_693():
    """Poulie Ø 12 × 4 (gorge en V inchangée, fil au rayon 4,8) avec un 693ZZ (3 × 8 × 4) affleurant des 2 côtés :
    alésage Ø 8,2, 6 nervures fines au sommet Ø 7,88 (O.11.9) (z 0,4 … 1,5 et 2,5 … 3,6), entrées chanfreinées 0,2.
    Paroi sous le fond de gorge : 0,5 (comme le galet V Ø 15). Le roulement s'enfonce à l'étau entre 2 cales planes
    jusqu'à affleurer les 2 faces."""
    m = Manifold.revolve(CrossSection([PROF_P12]), 96)
    v = cyl(4.1, 6.0, -1.0, seg=96)
    for z0, s in ((0.0, 1), (4.0, -1)):
        v = v + (cyl(4.3, 0.2, z0 - 0.0 if s > 0 else z0 - 0.2, 4.1 if s > 0 else 4.3, seg=96) if s > 0 else cyl(4.1, 0.2, z0 - 0.2, 4.3, seg=96))
    nerv = None
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        import revO11 as R; cx, cy = (R.NERV_R + 0.3) * math.cos(a), (R.NERV_R + 0.3) * math.sin(a)
        for (z0, z1) in ((0.4, 1.5), (2.5, 3.6)):
            n_ = cyl(0.3, z1 - z0, z0, seg=24).translate([cx, cy, 0])
            nerv = n_ if nerv is None else nerv + n_
    return m - (v - nerv)


def entretoise_693():
    """Entretoise Ø 4,5 / 3,3 × 0,5 entre les bagues intérieures des 2 poulies empilées des blocs."""
    return cyl(2.25, 0.5, 0.0, seg=48) - cyl(1.65, 2.0, -1.0, seg=32)


def chapelet_entretoises(n=4):
    m = None
    for k in range(n):
        e = entretoise_693().translate([6.5 * k, 0, 0])
        m = e if m is None else m + e
        if k:
            m = m + box(6.5 * k - 6.5 + 2.0, 6.5 * k - 2.0, -0.4, 0.4, 0.12, 0.36)
    return m


# ---------------------------------------------------------------- galet V Ø 15 (O.8.2) avec le logement O.11.3
def galet_V15_O11():
    import revO11 as R
    GV_APEX, GV_R, GV_RG, H = 4.6, 7.5, 0.12, 7.0
    rc = GV_APEX + GV_RG * math.sqrt(2)
    pts = [(0.0, 0.0), (GV_R, 0.0), (GV_R, 3.5 - (GV_R - GV_APEX))]
    for i in range(13):
        a = math.radians(225 - 90 * i / 12)
        pts.append((rc + GV_RG * math.cos(a), 3.5 + GV_RG * math.sin(a)))
    pts += [(GV_R, 3.5 + (GV_R - GV_APEX)), (GV_R, H), (0.0, H)]
    return Manifold.revolve(CrossSection([pts]), 96) - R.logement(0.3)


# ---------------------------------------------------------------- O.11.16 : pièces à imprimer, orientées
def bloc_impression(droit):
    """Bloc à imprimer, face d'appui (x 3,7) sur le plateau. Le bloc droit est le SYMÉTRIQUE (miroir en x) du bloc
    construit, comme dans la vue : depuis la O.11.13 (balancier d'un seul côté) et la O.11.14 (manchon arrière carré), le bloc
    n'est plus symétrique en y et une simple rotation donnerait une pièce inversée (avant / arrière permutés)."""
    if not droit:
        m = bloc_O11(False, True, tetons=False)
        T = np.array([[0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 0, -BL_X0]], float)
    else:
        m = bloc_O11(True, False, tetons=False).mirror([1, 0, 0])
        T = np.array([[0, -1, 0, 0], [0, 0, 1, 0], [-1, 0, 0, -BL_X0]], float)     # rotation (dét. +1) : −x vers le haut
    return m.transform(T)
