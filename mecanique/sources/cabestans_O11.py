#!/usr/bin/env python3
"""O.11.21 / O.11.22 (11/12/2026) : cabestans à 2 gorges, fil en 2 brins noués, tension par la bague du haut.

Problème (l’auteur) : sur le tambour lisse de 7 mm, les 2 brins d'un même fil (vers P1 et vers P2) s'enroulent l'un vers
l'autre, se chevauchent et se coincent. Fil tressé Ø 0,13.

Chaque cabestan = 2 pièces sur l'arbre Ø 5 à méplat du moteur :
- MOYEU (fixe sur l'arbre) : collerette basse avec vis sans tête M3 sur le méplat (alésage en D), joue basse à 45°,
  gorge basse (brin vers P1, berceau), joue de séparation Ø 33 ; 4 avant-trous M2 (r 10, à 0/90/180/270°) ;
  puits du nœud du brin bas, ouvert sur la face du dessus (sous la bague).
- BAGUE (libre sur l'arbre, posée sur la séparation) : gorge haute (brin vers P2, bride), joue haute Ø 34 ;
  2 lumières en arc (± 48° autour de 0° et 180°, r 10) pour 2 vis M2 × 8 (têtes dans un lamage de 0,6) ;
  puits du nœud du brin haut, ouvert dessus.
Tension : desserrer les 2 M2, tourner la bague à la main (elle enroule son brin), resserrer. Plage 96° par position
(25 mm de fil) ; au-delà, reporter les vis dans les 2 trous suivants (90°).
Gorges : tambour r 14,935 (fil Ø 0,13 au rayon 15,0 : pas/mm GRBL inchangés), 1,6 de large chacune (8 tours = 1,04),
centrées à z_fil ∓ 1,3 : brins à ≈ 2° (P1) et 3° (P2) du plan des poulies.
O.11.22 (remarque de l’auteur) : la gorge haute était fermée en bas par la séparation du moyeu : le fil pouvait se
coincer dans le joint bague / moyeu. La bague a maintenant sa propre joue basse (Ø 32,4, cône à 45° côté gorge) : chaque
gorge est d'une seule pièce, le joint est entre 2 joues, hors de portée du fil. Gorges de 1,4 ; gorge haute centrée à
z_fil + 1,32, gorge basse à z_fil − 2,25 (≈ 3,4° pour les 2 brins).
Repère : axe du moteur à l'origine, z global (dessous du plateau z −3).
"""
import math
import numpy as np
from manifold3d import Manifold, CrossSection

R_TAMB = 14.935
R_JOUE = 17.0
R_SEP = 16.5
G = 1.4                 # largeur d'une gorge (8 tours de 0,13 = 1,04)
E_SEP = 0.6             # O.11.22 : joue haute de la gorge du moyeu
E_JOUE = 0.8            # joue haute de la bague
R_JB = 16.2             # O.11.22 : joue basse de la bague (la gorge haute est entièrement dans la bague)
E_JB = 0.3              # partie plate de la joue basse de la bague (cône à 45° côté gorge)
U_HAUT = 1.32           # centre de la gorge haute au-dessus du fil (brin P2, ≈ 22 mm) ; gorge basse ≈ 2,25 dessous
                        # (brin P1, ≈ 38 mm) : même inclinaison ≈ 3,4° pour les 2 brins
Z_COL_BAS = -20.6       # bas de la collerette (bossage du moteur Ø 22 jusqu'à −21)
R_COL = 6.5
ALES_R, MEPLAT = 2.6, 1.95          # alésage Ø 5,2, méplat à 1,95 de l'axe (arbre : 4,5 sur plat)
BAGUE_R = 2.65                      # bague libre sur la partie ronde de l'arbre
R_VIS = 10.0
M2_AVT, M2_PASS, M2_TETE, M2_LAM = 0.8, 1.2, 2.2, 0.6
LUM_DEMI = 48.0
R_PUITS, PUITS_D, NOEUD_D = 11.5, 3.0, 1.0
ANG_PUITS_BAGUE, ANG_PUITS_MOYEU = 90.0, 135.0


def niveaux(zf):
    zc_h = zf + U_HAUT
    z_gh0, z_gh1 = zc_h - G / 2, zc_h + G / 2
    z_top = z_gh1 + E_JOUE
    z_bas_b = z_gh0 - (R_JB - R_TAMB) - E_JB          # dessous de la bague = dessus du moyeu
    z_sep1, z_sep0 = z_bas_b, z_bas_b - E_SEP
    z_gb1, z_gb0 = z_sep0, z_sep0 - G
    return dict(z_sep0=z_sep0, z_sep1=z_sep1, z_gb0=z_gb0, z_gb1=z_gb1, z_gh0=z_gh0, z_gh1=z_gh1,
                z_cone=z_gb0 - (R_JOUE - R_TAMB), z_top=z_top, zc_bas=(z_gb0 + z_gb1) / 2, zc_haut=zc_h)


def _rev(pts, seg=128):
    return Manifold.revolve(CrossSection([pts]), seg)


def _radial(r0, r1, rad, z, ang, seg=24):
    """Cylindre radial (trou du nœud) de r0 à r1, à la hauteur z, dans la direction ang."""
    c = Manifold.cylinder(r1 - r0, rad, rad, seg).rotate([0, 90, 0]).translate([r0, 0, z])
    return c.rotate([0, 0, ang])


def _pol(r, ang):
    a = math.radians(ang)
    return r * math.cos(a), r * math.sin(a)


def moyeu(zf, ang_vis):
    n = niveaux(zf)
    prof = [(ALES_R - 0.5, Z_COL_BAS), (R_COL, Z_COL_BAS), (R_COL, n["z_cone"]), (R_JOUE, n["z_cone"]),
            (R_TAMB, n["z_gb0"]), (R_TAMB, n["z_sep0"]), (R_SEP, n["z_sep0"]), (R_SEP, n["z_sep1"]),
            (ALES_R - 0.5, n["z_sep1"])]
    m = _rev(prof)
    # alésage en D
    d = Manifold.cylinder(n["z_sep1"] - Z_COL_BAS + 2, ALES_R, ALES_R, 48).translate([0, 0, Z_COL_BAS - 1])
    d = d - Manifold.cube([5, 10, 60]).translate([MEPLAT, -5, -40])
    m = m - d.rotate([0, 0, ang_vis])
    # vis sans tête M3 sur le méplat, au milieu de la collerette
    zv = (Z_COL_BAS + n["z_cone"]) / 2
    m = m - _radial(0.5, R_COL + 1, 1.3, zv, ang_vis)
    if zv + 1.7 > n["z_cone"]:          # O.11.22 : passage de la vis et de la clé sous la joue (collerette basse)
        m = m - _radial(R_COL - 0.3, R_JOUE + 1, 1.7, zv, ang_vis)
    # avant-trous M2 (4)
    for a in (0, 90, 180, 270):
        x, y = _pol(R_VIS, a)
        m = m - Manifold.cylinder(n["z_sep1"] - n["z_cone"] + 2, M2_AVT, M2_AVT, 16).translate([x, y, n["z_cone"] - 1])
    # puits du nœud du brin bas (ouvert dessus) + trou radial vers la gorge basse
    x, y = _pol(R_PUITS, ANG_PUITS_MOYEU)
    zb = n["zc_bas"] - PUITS_D / 2 - 0.2
    m = m - Manifold.cylinder(n["z_sep1"] - zb + 1, PUITS_D / 2, PUITS_D / 2, 24).translate([x, y, zb])
    m = m - _radial(R_PUITS, R_TAMB + 1, NOEUD_D / 2, n["zc_bas"], ANG_PUITS_MOYEU)
    return m, zv


def bague(zf):
    n = niveaux(zf)
    prof = [(BAGUE_R, n["z_sep1"]), (R_JB, n["z_sep1"]), (R_JB, n["z_sep1"] + E_JB), (R_TAMB, n["z_gh0"]),
            (R_TAMB, n["z_gh1"]), (R_JOUE, n["z_gh1"]), (R_JOUE, n["z_top"]), (BAGUE_R, n["z_top"])]
    m = _rev(prof)
    h = n["z_top"] - n["z_sep1"]
    for a0 in (0.0, 180.0):
        pts_e, pts_i = [], []
        for k in range(33):
            a = math.radians(a0 - LUM_DEMI + 2 * LUM_DEMI * k / 32)
            pts_e.append(((R_VIS + M2_PASS) * math.cos(a), (R_VIS + M2_PASS) * math.sin(a)))
            pts_i.append(((R_VIS - M2_PASS) * math.cos(a), (R_VIS - M2_PASS) * math.sin(a)))
        fente = CrossSection([pts_e + pts_i[::-1]])
        for a in (a0 - LUM_DEMI, a0 + LUM_DEMI):
            fente = fente + CrossSection.circle(M2_PASS, 24).translate(list(_pol(R_VIS, a)))
        m = m - Manifold.extrude(fente, h + 2).translate([0, 0, n["z_sep1"] - 1])
        pts_e, pts_i = [], []
        for k in range(33):
            a = math.radians(a0 - LUM_DEMI + 2 * LUM_DEMI * k / 32)
            pts_e.append(((R_VIS + M2_TETE) * math.cos(a), (R_VIS + M2_TETE) * math.sin(a)))
            pts_i.append(((R_VIS - M2_TETE) * math.cos(a), (R_VIS - M2_TETE) * math.sin(a)))
        lam = CrossSection([pts_e + pts_i[::-1]])
        for a in (a0 - LUM_DEMI, a0 + LUM_DEMI):
            lam = lam + CrossSection.circle(M2_TETE, 32).translate(list(_pol(R_VIS, a)))
        m = m - Manifold.extrude(lam, M2_LAM + 1).translate([0, 0, n["z_top"] - M2_LAM])
    x, y = _pol(R_PUITS, ANG_PUITS_BAGUE)
    m = m - Manifold.cylinder(h + 2, PUITS_D / 2, PUITS_D / 2, 24).translate([x, y, n["z_sep1"] - 1])
    m = m - _radial(R_PUITS, R_TAMB + 1, NOEUD_D / 2, n["zc_haut"], ANG_PUITS_BAGUE)
    return m


def vis(zf, ang_vis, ang_bague=0.0):
    """2 vis M2 × 8 (têtes Ø 3,8 × 2 dans le lamage) + vis sans tête M3 × 4 (pour la vue et les contrôles)."""
    n = niveaux(zf)
    z_tete = n["z_top"] - M2_LAM
    v = None
    for a in (ang_bague, ang_bague + 180):
        x, y = _pol(R_VIS, a)
        s = Manifold.cylinder(2.0, 1.9, 1.9, 24).translate([x, y, z_tete])
        s = s + Manifold.cylinder(8.0, 0.95, 0.95, 16).translate([x, y, z_tete - 8.0])
        v = s if v is None else v + s
    _, zv = moyeu(zf, ang_vis)
    g = Manifold.cylinder(4.0, 1.45, 1.45, 24).rotate([0, 90, 0]).translate([MEPLAT + 0.05, 0, zv]).rotate([0, 0, ang_vis])
    return v + g


def impression(m):
    """Retournée (face du dessus sur le plateau), min à 0."""
    r = m.rotate([180, 0, 0])
    b = r.bounding_box()
    return r.translate([-b[0], -b[1], -b[2]])


ZA, ZB = -8.5, -13.0
CABESTANS = {"gauche": (ZB, 0.0), "droit": (ZA, 180.0)}      # (z du fil, direction de la vis sans tête)
