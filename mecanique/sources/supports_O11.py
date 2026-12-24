#!/usr/bin/env python3
"""Rév. O.11.6 / O.11.7 (08/12/2026) : poulies Ø 12 sur roulements 693ZZ (les mêmes que les galets), axes = vis M3.
Modifie les supports de poulies d'origine (coins arrière, berceaux P1, brides P2 : géométries O.9 de la page
« Pièces imprimées », orientées pour l'impression) par booléens :
- l'axe imprimé Ø 3,9 est coupé au ras du dessous du roulement (zf − 2,0) : son pied reste comme nez d'appui Ø 3,9
  sur la bague intérieure (le dessus de la colonne est 0,2 plus bas : la bague extérieure est libre) ;
- avant-trou Ø 2,6 (vis M3 taraudée dans le PETG) sous le nez.
Vis M3 tête cylindrique, tête directement sur la bague intérieure du roulement (la tête Ø 5,5 passe au-dessus des
flasques ZZ, en retrait). Coins et berceaux : M3 × 12 ; brides : M3 × 10 ; blocs (2 poulies empilées + entretoise
0,5) : M3 × 16 (dans blocsO11.py).
Repères : local de chaque pièce = repère de la vue 3D (instances à translation pure) ; zf_local = niveau du fil.
"""
import json, base64, itertools
import numpy as np
from manifold3d import Manifold, Mesh

ZA, ZB = -8.5, -13.0
# pièce : (origine du repère local dans le repère global, [(x, y, z_fil global, vis)], fond de l'avant-trou en z local)
SUPPORTS = {
    "coin_arriere_gauche": ((-22.5, 362.0, -46.0), [(-26.2, 362.0, ZB, 12), (-6.8, 362.0, ZA, 12)], None),
    "coin_arriere_droit": ((358.5, 362.0, -46.0), [(362.2, 362.0, ZA, 12), (342.8, 362.0, ZB, 12)], None),
    "berceau_moteur_gauche": ((15.5, -92.0, -46.0), [(-26.2, -102.2, ZB, 12)], None),
    "berceau_moteur_droit": ((320.5, -92.0, -46.0), [(362.2, -102.2, ZA, 12)], None),
    "bride_moteur_gauche": ((15.5, -92.0, -23.0), [(-6.8, -72.2, ZB, 10)], 0.6),
    "bride_moteur_droit": ((320.5, -92.0, -23.0), [(342.8, -72.2, ZA, 10)], 0.6),
}
AVTROU_R = 1.3
PASSAGE_R = 1.6           # O.11.7 : passage Ø 3,2 (écrou M3 prisonnier sous la colonne)
ECROU_RC = 3.3            # alvéole 5,72 sur plats
BOSSAGE_R = 4.8           # renfort autour de l'alvéole


def lire_f32(f):
    j = json.load(open(f))
    v = np.frombuffer(base64.b64decode(j["p"]), dtype="<f4").astype(np.float64).reshape(-1, 3)
    me = Mesh(vert_properties=v.astype(np.float32), tri_verts=np.arange(len(v)).reshape(-1, 3).astype(np.uint32))
    me.merge()
    return Manifold(me)


def lire_i16(f):
    j = json.load(open(f))
    v = (np.frombuffer(base64.b64decode(j["p"]), dtype="<i2").astype(np.float64) * j["s"]).reshape(-1, 3)
    me = Mesh(vert_properties=v.astype(np.float32), tri_verts=np.arange(len(v)).reshape(-1, 3).astype(np.uint32))
    me.merge()
    return Manifold(me)


def rotations():
    out = []
    for perm in itertools.permutations(range(3)):
        for signs in itertools.product((1, -1), repeat=3):
            M = np.zeros((3, 3))
            for i, (p, s) in enumerate(zip(perm, signs)):
                M[i, p] = s
            if abs(np.linalg.det(M) - 1) < 1e-9:
                out.append(M)
    return out


def trouver_orientation(local, impr):
    """Transformation affine (rotation d'axes + translation) qui amène 'local' sur 'impr' (min à 0)."""
    bi = np.array(impr.bounding_box())
    best = None
    for M in rotations():
        T = np.hstack([M, np.zeros((3, 1))])
        m = local.transform(T)
        b = np.array(m.bounding_box())
        if np.abs((b[3:] - b[:3]) - (bi[3:] - bi[:3])).max() > 0.3:
            continue
        t = bi[:3] - b[:3]
        m = m.translate(list(t))
        d = (m - impr).volume() + (impr - m).volume()
        if best is None or d < best[0]:
            best = (d, np.hstack([M, t.reshape(3, 1)]))
    return best


def outils(nom):
    o, axes, fond = SUPPORTS[nom]
    coupe = None
    trou = None
    for (x, y, zf, L) in axes:
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        c = Manifold.cylinder(8.0, 2.3, 2.3, 48).translate([lx, ly, lz - 2.0])          # ancien axe, au-dessus du nez
        # dégagement de la poulie (r 6,4, de zf − 2,15 à zf + 2,5) : le haut du manchon du rail gauche touchait le
        # flasque bas de la poulie extérieure du coin arrière gauche (défaut présent depuis la O.6, 1,5 mm de recouvrement)
        c = c + (Manifold.cylinder(4.65, 6.4, 6.4, 64) - Manifold.cylinder(6.0, 2.1, 2.1, 32).translate([0, 0, -0.5])).translate([lx, ly, lz - 2.15])
        z_bas = (fond if fond is not None else lz - 11.0)
        t = Manifold.cylinder(lz - 2.0 - z_bas + 0.01, AVTROU_R, AVTROU_R, 32).translate([lx, ly, z_bas])
        coupe = c if coupe is None else coupe + c
        trou = t if trou is None else trou + t
    return coupe, trou


def vis_locales(nom):
    """Vis M3 (tête Ø 5,5 × 3 posée sur le roulement, dessus de la poulie à zf + 2) pour la vue et les contrôles."""
    o, axes, fond = SUPPORTS[nom]
    m = None
    for (x, y, zf, L) in axes:
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        v = Manifold.cylinder(3.0, 2.75, 2.75, 40).translate([lx, ly, lz + 2.0])
        v = v + Manifold.cylinder(L, 1.5, 1.5, 32).translate([lx, ly, lz + 2.0 - L])
        m = v if m is None else m + v
    return m


# ---------------------------------------------------------------- O.11.7 : écrous M3 prisonniers sous les poulies
import math
from manifold3d import CrossSection


def hexa(cx, cy, rc, ang):
    """Hexagone (plan xy), un sommet dans la direction ang (degrés)."""
    return CrossSection([[(cx + rc * math.cos(math.radians(ang + 60 * k)), cy + rc * math.sin(math.radians(ang + 60 * k))) for k in range(6)]])


def alveole(lx, ly, z0, z1, ang):
    """Alvéole d'écrou + fente d'introduction (largeur = sur-plats) vers la direction ang, sur 25 mm."""
    af = ECROU_RC * math.sqrt(3)
    fente = CrossSection.square([25.0, af]).translate([0, -af / 2]).rotate(ang).translate([lx, ly])
    return Manifold.extrude(hexa(lx, ly, ECROU_RC, ang) + fente, z1 - z0).translate([0, 0, z0])


def niveaux_ecrou(lz, L):
    bout = lz + 2.0 - L                     # bout de la vis (tête posée sur la poulie à zf + 2)
    return bout + 0.5, bout + 3.2           # alvéole de 2,7 (écrou 2,4)


def ecrous_locaux(nom, angles):
    """Écrous M3 (pour la vue et les contrôles), aux alvéoles choisies."""
    o, axes, fond = SUPPORTS[nom]
    m = None
    for (x, y, zf, L), ang in zip(axes, angles):
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        z0, z1 = niveaux_ecrou(lz, L)
        e = Manifold.extrude(hexa(lx, ly, 3.175, ang), 2.4).translate([0, 0, z0 + 0.15])
        e = e - Manifold.cylinder(4, 1.5, 1.5, 24).translate([lx, ly, z0 - 1])
        m = e if m is None else m + e
    return m


def support_O11_7(nom, imp_local, angles):
    """Pièce O.11.7 dans son repère local : supports O.9 + bossages (coins), axe coupé, dégagement de poulie,
    passage Ø 3,2, alvéole d'écrou M3 + fente. angles : [(angle de la fente, bossage ?), ...] par poulie."""
    o, axes, fond = SUPPORTS[nom]
    m = imp_local
    for (x, y, zf, L), (a, bo) in zip(axes, angles):
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        z0, z1 = niveaux_ecrou(lz, L)
        if bo:
            b = Manifold.cylinder(z1 - z0 + 2.4, BOSSAGE_R, BOSSAGE_R, 48).translate([lx, ly, z0 - 1.2])
            b = b ^ Manifold.cube([40, 40, 80]).translate([lx - 20, -3.0, 0])      # pas dans le bout du rail
            m = m + b
    coupe, _ = outils(nom)
    m = m - coupe
    for (x, y, zf, L), (a, bo) in zip(axes, angles):
        lx, ly, lz = x - o[0], y - o[1], zf - o[2]
        z0, z1 = niveaux_ecrou(lz, L)
        m = m - Manifold.cylinder(lz - 2.0 - (z0 - 1.0) + 0.01, PASSAGE_R, PASSAGE_R, 32).translate([lx, ly, z0 - 1.0])
        m = m - alveole(lx, ly, z0, z1, a)
    return m


# ---------------------------------------------------------------- O.11.20 : brides moteur renforcées
# La colonne Ø 8 des brides ne laissait que 0,7 mm autour de l'alvéole (et la fente la coupait) : elle cassait à
# l'insertion de l'écrou ou au vissage. Bossage plein Ø 13 de la plaque au dessous de la poulie (cône vers Ø 8 sous
# la poulie), même alvéole + fente latérale (mêmes directions), dégagement Ø 6,2 au-dessus de la tête de la vis
# moteur voisine. Paroi mini autour de l'alvéole ≈ 3 mm (au lieu de 0,7).
BRIDE_R = 6.5
BRIDE_VIS_MOTEUR = {"bride_moteur_gauche": (-15.5, 15.5), "bride_moteur_droit": (15.5, 15.5)}
BRIDE_ANG = {"bride_moteur_gauche": 30.0, "bride_moteur_droit": 90.0}     # fentes d'introduction : mêmes directions qu'en O.11.7
PLAQUE_Z = 2.9


def bride_O11_20(nom, local):
    o, axes, fond = SUPPORTS[nom]
    x, y, zf, L = axes[0]
    lx, ly, lz = x - o[0], y - o[1], zf - o[2]
    z0, z1 = niveaux_ecrou(lz, L)
    ztop = lz - 2.6
    b = Manifold.cylinder(ztop, BRIDE_R, BRIDE_R, 64).translate([lx, ly, 0])
    b = b + Manifold.cylinder(0.45, BRIDE_R, 4.0, 64).translate([lx, ly, ztop])
    xo = 28.1 * (1 if lx > 0 else -1)            # pas au-delà du flanc d'origine (pied avant voisin)
    b = b - Manifold.cube([10, 40, 40]).translate([xo if lx > 0 else xo - 10, ly - 20, -1])
    m = local + b
    coupe, _ = outils(nom)
    m = m - coupe
    vx, vy = BRIDE_VIS_MOTEUR[nom]
    m = m - Manifold.cylinder(20, 3.1, 3.1, 40).translate([vx, vy, PLAQUE_Z])
    m = m - Manifold.cylinder(lz - 2.0 - (z0 - 1.0) + 0.01, PASSAGE_R, PASSAGE_R, 32).translate([lx, ly, z0 - 1.0])
    m = m - alveole(lx, ly, z0, z1, BRIDE_ANG[nom])
    return m


def ecrou_bride(nom):
    o, axes, fond = SUPPORTS[nom]
    x, y, zf, L = axes[0]
    lx, ly, lz = x - o[0], y - o[1], zf - o[2]
    z0, z1 = niveaux_ecrou(lz, L)
    e = Manifold.extrude(hexa(lx, ly, 3.175, BRIDE_ANG[nom]), 2.4).translate([0, 0, z1 - 2.4])
    return e - Manifold.cylinder(4, 1.5, 1.5, 24).translate([lx, ly, z1 - 3])
