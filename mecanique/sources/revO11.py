#!/usr/bin/env python3
"""Échiquier ECHECS, rév. O.11 (07/12/2026) : NOUVEAU CHARIOT en 2 demi-pièces, axes imprimés debout.

Rév. O.11.2 (08/12) : plus de peigne ni de crochets (trop petits à imprimer) : plan de joint plat, 3 vis M2 × 12
(têtes au fond de puits Ø 4,6 sur la face arrière) ; demi-pièces posées sur le plan de joint (≈ 300 mm² de 1re couche) ;
semelle d'accroche O.11.1 abandonnée ; douilles en chapelet. Export : pieces_impression_chapelet() / sauver().
(Les fonctions du peigne, des crochets et de la semelle restent dans le fichier mais ne sont plus utilisées.)

Défauts du chariot O.9.1 (essais de l’auteur, 07/12) : points durs, galets qui freinent, galets qui ne touchent pas le tube,
axes imprimés couchés (ovales, supports). Causes : chariot hyperstatique (galets V sur les 2 tubes, rigides en travers),
4 galets du dessus pour 3 points d'appui possibles, flancs V qui frottent sur toute la face du tube.

Principe O.11 (isostatique) :
- tube AVANT (y −28) = référence : 2 galets V du dessus rigides (x ±14) + 1 galet V du dessous préchargé (x 0) ;
- tube ARRIÈRE (y +28) = appui simple : 1 galet plat dessus rigide + 1 galet plat dessous préchargé (x 1,5) ;
  3 appuis du dessus (2 V + 1 plat) = un plan, toujours en contact ; les plats laissent le tube arrière libre en travers ;
- galets V à flancs BOMBÉS : contact en 1 point sur chaque face du tube, au même rayon (6,6) : roulement pur ;
- précharge par BALANCIER : bras rigide + lame souple verticale (pivot parallèle à l'axe du galet), lame sur toute la
  profondeur de la pièce : posée sur le plateau d'impression, effort hors plan repris dans le plan de la lame ;
- 2 demi-pièces : AVANT (galets V, siège en V de l'aimant, 2 cornes) imprimée face avant en haut ;
  ARRIÈRE (galets plats, vis de l'aimant, 2 cornes, fin de course X−) imprimée face arrière en haut :
  tous les axes sont DEBOUT à l'impression ;
- assemblage : peigne (dents alternées sur 4 mm de part et d'autre du plan de joint) + 2 crochets souples sur la
  demi-pièce avant qui se clipsent dans la demi-pièce arrière ; 2 butées en x ; sans vis.

Repère : chariot (origine sur l'axe de l'aimant, z 0 = axe des tubes de la poutre = z −23 global, x le long de la poutre,
y vers l'arrière). Usage : python3 revO11.py [dossier]   Dépendances : manifold3d, trimesh, numpy
"""
import sys, os, math, json
import numpy as np
from manifold3d import Manifold, CrossSection

SEG = 72
S2 = math.sqrt(2)

# ============================================================== cotes
TY = 28.0                     # axes des tubes de poutre : y ±28 (tube avant = −28 = référence)
TUBE_C, TUBE_R = 10.0, 0.4    # tube 10 × 10 × 1 nu, rayon d'angle (0,3 … 0,5)
DIAG = TUBE_C / S2            # 7,071 : sommet vif à l'axe
ZPLAT = 20.0                  # dessous du plateau (z −3 global)
ZFOND = -23.0                 # dessus du fond (z −46 global)

# galet V bombé (nouveau) : Ø 13,2 × 7, roulement 693ZZ. Contact à r 5,9, à 0,65 du sommet sur chaque face du tube.
GV_R, GV_W = 6.6, 7.0
GV_RC, GV_D = 5.9, 0.65          # rayon de contact, distance du contact au sommet (suivant y)
GV_RHO_O, GV_RHO_I = 3.0, 5.0    # bombé côté bord (raide, imprimable) et côté fond (doux : surplomb ≤ 57°)
Z_V = DIAG + GV_RC - GV_D        # 12,321 : axe des galets V
# galet plat (O.7, inchangé) : Ø 10 au milieu
GP_R0 = 5.0                   # galet plat d'origine Ø 10
TUBE_ARR_CARRE = True         # O.11.14 : tube arrière (y +28) tourné de 45° : faces dessus / dessous à plat
# O.11.15 : le chariot déjà imprimé (axes des galets plats à ±11,905, prévus pour le tube sur la pointe) est conservé ;
# avec le tube arrière à plat (face à 5), les galets plats du chariot passent à Ø 13,81 (rayon 11,905 − 5 = 6,905).
Z_P = DIAG - TUBE_R * (S2 - 1) + GP_R0                                    # 11,905
GP_R = Z_P - TUBE_C / 2 if TUBE_ARR_CARRE else GP_R0                      # 6,905 (O.11.15) ; 5 sur la pointe

XV = 14.0                     # galets V du dessus à x ±14 ; galet V du dessous à x 0
XP = 1.5                      # galets plats (dessus et dessous) à x 1,5
PRE_A, PRE_B = 0.65, 0.40     # flèche de précharge des balanciers (mm), réglée par les calculs ci-dessous

YF = 20.3                     # faces extérieures des demi-pièces (y ±20,3) : 0,63 du sommet intérieur des tubes
YFL = 16.8                    # faces intérieures des flasques
SL = 2.0                      # demi-épaisseur de la zone de peigne : y −2 … +2
GY = 0.05                     # jeu en bout de dent
GZ = 0.15                     # jeu latéral des dents (par côté)
XB = (12.5, 19.2)             # bandes du peigne (|x|), de la paroi du fût au bord extérieur
ZC0, ZC1 = -2.0, 17.5         # corps des demi-pièces (z)
BANDES = [(-2.5, -1.0, "B"), (-1.0, 3.5, "A"), (3.5, 8.0, "B"), (8.0, 12.7, "A"), (12.7, 16.5, "B"), (16.5, 17.5, "A")]

R_FUT_A, R_FUT_B = 12.8, 12.9 # alésage de l'aimant (Ø 25) : siège en V côté avant, dégagement côté arrière
AIM_R, AIM_Z = 12.5, (-1.0, 19.0)

FILS = {"A": (14.5, -1), "B": (10.0, 1)}             # niveau (z) et côté (y) des fils CoreXY à gauche (x < 0) ; à droite : y opposé
X_CORNE = 17.6

# balanciers : lame verticale (plan yz) sur toute la profondeur de la pièce
LAME_T = 1.4
LAME_A = (-15.7, -15.7 + LAME_T)        # O.11.8 : lame avant à gauche (x −15,7 … −14,3)
LAME_B = (12.9, 12.9 + LAME_T)          # O.11.8 : lame arrière à droite : tout le dessous gauche libre pour les fils du X−
LAME_Z = (-9.5, -2.0)
BRAS_Z = (-15.0, -9.5)
BLOC_Z1 = -7.0
BLOC_BAS = -16.6          # O.11.5 : dessous des blocs des balanciers (écrou M3)

# fin de course X− (micro-rupteur 12,8 × 6,5 × 5,8) : à plat, sur la demi-pièce arrière
MS_L, MS_H, MS_T = 12.8, 6.5, 5.8
SW_X = (-26.0, -19.5)                   # bouton côté −x (face à x −26), broches côté +x (x −19,5)
SW_Y = (-1.0, 11.8)                     # pivot du levier à y 11
SW_Z = (-7.3, -1.5)
SW_TAB_Z = (-10.3, -7.3)

VIS_AIMANT = (-7.0, 8.0)                # vis M3 de pression (x, z), dans la demi-pièce arrière, suivant −y


# ============================================================== primitives
def box(x0, x1, y0, y1, z0, z1):
    return Manifold.cube([x1 - x0, y1 - y0, z1 - z0]).translate([x0, y0, z0])


def cylz(x, y, z0, z1, r, seg=SEG):
    return Manifold.cylinder(z1 - z0, r, r, seg).translate([x, y, z0])


def cyly(x, z, y0, y1, r, seg=SEG, r2=None):
    a, b = (y0, y1) if y1 >= y0 else (y1, y0)
    ra, rb = (r, r if r2 is None else r2) if y1 >= y0 else (r if r2 is None else r2, r)
    return Manifold.cylinder(b - a, ra, rb, seg).rotate([-90, 0, 0]).translate([x, a, z])


def _cs(pts):
    a = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return CrossSection([pts if a > 0 else pts[::-1]])


def ext_z(cs, z0, z1):
    return Manifold.extrude(cs, z1 - z0).translate([0, 0, z0])


def ext_x(cs, x0, x1):
    """section (u, v) = (y, z) extrudée suivant x."""
    return Manifold.extrude(cs, x1 - x0).transform(np.array([[0, 0, 1, x0], [1, 0, 0, 0], [0, 1, 0, 0]], float))


def ext_y(cs, y0, y1):
    """section (u, v) = (x, z) extrudée suivant y."""
    return Manifold.extrude(cs, y1 - y0).transform(np.array([[1, 0, 0, 0], [0, 0, 1, y0], [0, 1, 0, 0]], float))


def revolve(profile, seg=96):
    return Manifold.revolve(CrossSection([profile]), seg)


def larme(cx, cy, r, sens, tronque=None, n=48):
    """Section de trou en goutte dans le plan (x, y) : cercle + pointe à 45° vers y·sens (sens ±1),
    tronquée à |y − cy| = tronque (plafond plat ponté). Pour un trou d'axe z dans une pièce imprimée y vers le haut."""
    a0 = 135.0 if sens > 0 else -45.0               # arc de 270° qui laisse libre le secteur de la pointe
    pts = []
    for i in range(n + 1):
        a = math.radians(a0 + 270.0 * i / n)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    pts.append((cx, cy + sens * r * S2))
    cs = _cs(pts)
    if tronque is not None:
        if sens > 0:
            lim = CrossSection.square([4 * r, 4 * r]).translate([cx - 2 * r, cy + tronque])
        else:
            lim = CrossSection.square([4 * r, 4 * r]).translate([cx - 2 * r, cy - tronque - 4 * r])
        cs = cs - lim
    return cs


def goutte_xz(cx, cz, r, sens_y=None):
    """Trou d'axe y (vertical à l'impression) : simple cercle (plan xz)."""
    return CrossSection.circle(r, 40).translate([cx, cz])


def trou_z_goutte(x, y, z0, z1, r, haut):
    """Trou d'axe z dans une pièce imprimée avec y·haut vers le haut : section en goutte pointe vers y·haut."""
    return ext_z(larme(x, y, r, haut), z0, z1)


def tube(y):
    sq = CrossSection.square([TUBE_C - 2 * TUBE_R, TUBE_C - 2 * TUBE_R], True).offset(TUBE_R, circular_segments=32)
    sq = sq - CrossSection.square([TUBE_C - 2.0, TUBE_C - 2.0], True)
    return ext_x((sq if (y > 0 and TUBE_ARR_CARRE) else sq.rotate(45)).translate([y, 0]), -60, 60)


def tube_plein(y, marge=0.0):
    """O.11.14 : le tube arrière (y > 0) est posé à plat, le tube avant reste sur la pointe."""
    sq = CrossSection.square([TUBE_C - 2 * TUBE_R, TUBE_C - 2 * TUBE_R], True).offset(TUBE_R + marge, circular_segments=32)
    return ext_x((sq if (y > 0 and TUBE_ARR_CARRE) else sq.rotate(45)).translate([y, 0]), -60, 60)


# ============================================================== galets, roulement, douille
LOG_R, NERV_R, NERV_RAY, LEVRE_R, RLT_Z0, RLT_B = 4.10, 3.94, 0.3, 3.2, 1.5, 4.0
# O.11.3 : les 693ZZ (Ø 8) entraient trop en force (nervures à r 3,88 : 0,24 de serrage au diamètre, plus le retrait
# des trous imprimés). Alésage Ø 8,2 et 6 nervures fines (r 0,3) dont le sommet est à Ø 7,88 (O.11.9, d'après la jauge : bague à 1 encoche) : 0,06 de serrage nominal.


def logement(chanfrein, nerv_r=None):
    """Logement du 693ZZ : lèvre Ø 6,4 côté plateau, alésage Ø 8,2, 6 nervures d'écrasement (sommet à nerv_r),
    effilées vers le haut (entrée du roulement par le dessus)."""
    nerv_r = NERV_R if nerv_r is None else nerv_r
    H = 7.0
    v = Manifold.cylinder(H - RLT_Z0 + 1.0, LOG_R, LOG_R, 96).translate([0, 0, RLT_Z0])
    v = v + Manifold.cylinder(chanfrein + 0.01, LOG_R, LOG_R + chanfrein + 0.01, 96).translate([0, 0, H - chanfrein])
    v = v + Manifold.cylinder(RLT_Z0 + 2.0, LEVRE_R, LEVRE_R, 96).translate([0, 0, -1.0])
    nerv = None
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        cx, cy = (nerv_r + NERV_RAY) * math.cos(a), (nerv_r + NERV_RAY) * math.sin(a)
        for (z0, z1) in ((RLT_Z0, 3.0), (4.0, RLT_Z0 + RLT_B - 0.3)):
            n_ = Manifold.cylinder(z1 - z0 - 0.4, NERV_RAY, NERV_RAY, 24).translate([0, 0, z0])
            n_ = n_ + Manifold.cylinder(0.4, NERV_RAY, 0.08, 24).translate([0, 0, z1 - 0.4])
            n_ = n_.translate([cx, cy, 0])
            nerv = n_ if nerv is None else nerv + n_
    return v - nerv


JAUGE_NERV = (3.94, 3.98, 4.02)       # sommet des nervures (Ø 7,88 / 7,96 / 8,04) : 1, 2, 3 encoches


def jauge_roulement():
    """3 bagues d'essai Ø 12 × 7 avec le logement du galet, nervures à Ø 7,88 (1 encoche, celle des galets depuis la O.11.9), 7,96 (2)
    et 8,04 (3), reliées par des barrettes à mi-hauteur. Le bon logement : le 693ZZ entre au pouce, à fond sur la lèvre,
    et ne tombe pas quand on retourne la bague."""
    m = None
    for k, nr in enumerate(JAUGE_NERV):
        b = Manifold.cylinder(7.0, 6.0, 6.0, 72) - logement(0.3, nr)
        for e in range(k + 1):                                   # encoches sur le haut du bord
            a = math.radians(90 + 25 * (e - k / 2))
            b = b - box(-0.5, 0.5, -1.5, 1.5, 6.0, 8.0).rotate([0, 0, math.degrees(a) - 90]).translate([6.0 * math.cos(a), 6.0 * math.sin(a), 0])
        b = b.translate([14.0 * k, 0, 0])
        m = b if m is None else m + b
        if k:
            m = m + box(14.0 * k - 8.3, 14.0 * k - 5.7, -0.6, 0.6, 2.5, 4.0)
    return m


def profil_V_bombe(n=40):
    """Profil (r, z) du galet V : 2 arcs tangents à 45° au point de contact (r 5,9 ; z 3,5 ± 0,65) :
    arc de rayon 5 vers le fond (les 2 flancs se rejoignent à r ≈ 5,08, 0,17 sous le sommet du tube),
    arc de rayon 3 vers le bord (r 6,6). Contact en 1 point par face, au même rayon : roulement pur."""
    ci = (GV_RC - GV_RHO_I / S2, GV_D + GV_RHO_I / S2)
    co = (GV_RC - GV_RHO_O / S2, GV_D + GV_RHO_O / S2)
    def w_i(r):
        return ci[1] - math.sqrt(GV_RHO_I ** 2 - (r - ci[0]) ** 2)
    def w_o(r):
        return co[1] - math.sqrt(GV_RHO_O ** 2 - (r - co[0]) ** 2)
    r0 = ci[0] + math.sqrt(GV_RHO_I ** 2 - ci[1] ** 2)          # fond : w = 0
    flanc = [(r0 + (GV_RC - r0) * i / n, None) for i in range(n + 1)]
    flanc = [(r, max(w_i(r), 0.0)) for r, _ in flanc] + [(GV_RC + (GV_R - GV_RC) * i / n, w_o(GV_RC + (GV_R - GV_RC) * i / n)) for i in range(1, n + 1)]
    w_bord = flanc[-1][1]
    pts = [(0.0, 0.0), (GV_R, 0.0)]
    pts += [(r, 3.5 - w) for (r, w) in flanc[::-1]]
    pts += [(r, 3.5 + w) for (r, w) in flanc[1:]]
    pts += [(GV_R, 7.0), (0.0, 7.0)]
    return pts, r0, w_bord


def galet_V():
    pts, _, _ = profil_V_bombe()
    return revolve(pts) - logement(0.3)


def galet_plat():
    """Galet plat bombé × 7 (693ZZ) : Ø 10 jusqu'à la O.11.14, Ø 13,81 en O.11.15 (tube arrière à plat, chariot inchangé)."""
    r_mil, r_face, H, n = GP_R, GP_R - 0.4, 7.0, 32          # O.11.15 : Ø 13,81 (bombé 0,4 comme le Ø 10)
    s, c = r_mil - r_face, H / 2
    R = (c * c + s * s) / (2 * s)
    pts = [(0.0, 0.0)] + [(r_mil - R + math.sqrt(R * R - (H * i / n - c) ** 2), H * i / n) for i in range(n + 1)] + [(0.0, H)]
    return revolve(pts) - logement(0.2)


def roulement():
    return Manifold.cylinder(4.0, 4.0, 4.0, 64).translate([0, 0, 1.5]) - Manifold.cylinder(6, 1.5, 1.5, 32).translate([0, 0, 0])


DOU_L, DOU_RE, DOU_RI, NEZ_R, NEZ_H = 1.7, 3.0, 1.65, 1.95, 0.3


def douille():
    """Douille O.11 : nez Ø 3,9 (était 4,2) : ne peut pas toucher le flasque ZZ du 693."""
    return (Manifold.cylinder(DOU_L - NEZ_H, DOU_RE, DOU_RE, 48) +
            Manifold.cylinder(NEZ_H, NEZ_R, NEZ_R, 48).translate([0, 0, DOU_L - NEZ_H])) - \
        Manifold.cylinder(DOU_L + 2, DOU_RI, DOU_RI, 32).translate([0, 0, -1])


def place_galet(m, x, yc, z):
    """Galet construit axe z (0 … 7) : posé axe y, centré en (x, yc, z)."""
    return m.translate([0, 0, -3.5]).rotate([90, 0, 0]).translate([x, yc, z])


# ============================================================== axes imprimés (téton + nez + axe + bout)
AXE_R = 1.475


def axe(x, z, cote):
    """O.11.5 : téton d'appui de la bague intérieure seulement (corps Ø 6 + nez Ø 3,9) ; l'axe est une vis M3."""
    s = cote
    yc = s * TY
    yf = s * YF
    y_corps = yc - s * 3.9            # 0,4 avant la face du galet
    y_nez = yc - s * 2.0              # bague intérieure du roulement
    m = cyly(x, z, yf - s * 0.3, y_corps, 3.0, 48)
    m = m + cyly(x, z, y_corps - s * 0.01, y_nez, NEZ_R, 48)
    return m


def entretoise_galet():
    """O.11.10 : l'ancien téton du chariot, imprimé à part (le chariot est imprimé face extérieure sur le plateau) :
    corps Ø 6 × 3,8 (de la face de la pièce à 0,4 du galet) + nez Ø 3,9 × 1,9 sur la bague intérieure, percé Ø 3,3."""
    L1 = (TY - 3.9) - YF                     # 3,8
    L2 = 1.9
    m = Manifold.cylinder(L1, 3.0, 3.0, 48) + Manifold.cylinder(L2, NEZ_R, NEZ_R, 48).translate([0, 0, L1 - 0.01])
    return m - Manifold.cylinder(L1 + L2 + 2, 1.65, 1.65, 32).translate([0, 0, -1])


# O.11.5 : axes des galets = vis M3 × 16 tête cylindrique (tête côté extérieur, sur la douille) + écrou M3 prisonnier
AX_PASSAGE_R = 1.6        # Ø 3,2 : passage de la vis dans le téton et la pièce
AX_ECROU_RC = 3.3         # écrou M3 (5,5 sur plats, 6,35 sur angles) : alvéole 5,72 sur plats
AX_ECROU_Y = (16.5, 19.0) # |y| de l'alvéole (2,5 d'épaisseur ; 1,3 de fond côté face de la pièce)
AX_VIS_L = 16.0


def hexa_xz(cx, cz, rc):
    """Hexagone dans le plan (x, z), sommets en haut et en bas (plats verticaux : l'écrou glisse suivant z)."""
    return _cs([(cx + rc * math.cos(math.radians(90 + 60 * k)), cz + rc * math.sin(math.radians(90 + 60 * k))) for k in range(6)])


def vides_axe(x, z, cote, sens_fente):
    """Passage Ø 3,2 de la vis (du bout du nez jusqu'à 1,5 au-delà de l'écrou) + alvéole de l'écrou + fente d'introduction
    de l'écrou ouverte vers z·sens_fente (largeur = sur-plats)."""
    s = cote
    y_nez = s * (TY - 2.0)
    v = cyly(x, z, y_nez + s * 0.01, s * (AX_ECROU_Y[0] - 1.5), AX_PASSAGE_R, 32)
    ya, yb = sorted((s * AX_ECROU_Y[0], s * AX_ECROU_Y[1]))
    af = AX_ECROU_RC * math.sqrt(3)
    hx = hexa_xz(x, z, AX_ECROU_RC)
    fente = CrossSection.square([af, 30.0]).translate([x - af / 2, z if sens_fente > 0 else z - 30.0])
    v = v + ext_y(hx + fente, ya, yb)
    return v


def vis_axes():
    """Pour les contrôles et la vue : 5 vis M3 × 16 (tête Ø 5,5 × 3 sur la douille) + 5 écrous M3."""
    m = None
    for (x, z, s) in AXES_M3():
        yh = s * (TY + 2.0 + DOU_L)                        # dessous de tête = face extérieure de la douille
        c = cyly(x, z, yh, yh + s * 3.0, 2.75, 40) + cyly(x, z, yh - s * AX_VIS_L, yh + s * 0.01, 1.5, 32)
        ya, yb = sorted((s * (AX_ECROU_Y[0] + 0.05), s * (AX_ECROU_Y[0] + 2.45)))
        c = c + (ext_y(hexa_xz(x, z, 3.175), ya, yb) - cyly(x, z, ya - 1, yb + 1, 1.5, 24))
        m = c if m is None else m + c
    return m


def AXES_M3():
    zA = -Z_V + PRE_A
    zB = -Z_P + PRE_B
    return [(-XV, Z_V, -1), (XV, Z_V, -1), (0.0, zA, -1), (XP, Z_P, 1), (XP, zB, 1)]


# ============================================================== peigne
def zone_bandes(proprio, y0, y1, gz=GZ, exclu=()):
    """Dents du peigne de 'proprio' dans la tranche y0 … y1, sur les 2 bandes |x| ∈ XB."""
    m = None
    for (z0, z1, p) in BANDES:
        if p != proprio:
            continue
        for s in (-1, 1):
            xa, xb = sorted((s * XB[0], s * XB[1]))
            d = box(xa, xb, y0, y1, z0 + gz, z1 - gz)
            for (ex0, ex1, ez0, ez1) in exclu:
                d = d - box(ex0, ex1, y0 - 1, y1 + 1, ez0, ez1)
            m = d if m is None else m + d
    return m


def zone_creux(proprio_autre, y0, y1):
    """Creux (dans la demi-pièce) où entrent les dents de l'autre demi-pièce : intervalles de l'autre, élargis du jeu."""
    m = None
    for (z0, z1, p) in BANDES:
        if p != proprio_autre:
            continue
        for s in (-1, 1):
            xa, xb = sorted((s * (XB[0] - 0.4), s * (XB[1] + 1.2)))
            d = box(xa, xb, y0, y1, z0 - 0.01, z1 + 0.01)
            m = d if m is None else m + d
    return m


def chanfrein_dents(m, cote):
    """Chanfrein 0,5 × 45° sur les arêtes z des bouts de dents (entrée du peigne)."""
    yt = cote * SL
    for (z0, z1, p) in BANDES:
        for zz in (z0, z1):
            if zz in (16.5, 17.5):          # O.11.1 : dent fine du haut (0,7) sans chanfrein : posée à plat sur le plateau
                continue
            for s in (-1, 1):
                xa, xb = sorted((s * XB[0], s * (XB[1] + 1.0)))
                pts = [(yt - cote * 0.55, zz - 0.7), (yt + cote * 0.3, zz - 0.7), (yt + cote * 0.3, zz + 0.7), (yt - cote * 0.55, zz + 0.7)]
                # garde la matière à moins de 0,5 du bout : retire un losange centré sur l'arête
                los = _cs([(yt + cote * 0.6, zz), (yt - cote * 0.0, zz - 0.6), (yt - cote * 0.6, zz), (yt - cote * 0.0, zz + 0.6)])
                m = m - ext_x(los, xa, xb)
    return m


# ============================================================== crochets (demi-pièce avant)
CR_Z = (11.55, 12.55)       # lame du crochet (épaisseur 1,0 en z), dans la dent A [8 ; 12,7]
CR_FENTE = (11.05, 11.55)
CR_X0 = 13.3                # racine de la lame (x 12,5 … 13,3)
CR_HOOK_X = (17.2, 19.0)
CR_HOOK = 0.35              # saillie du crochet en z (dans la dent B au-dessus)


def crochet_vides():
    """Fentes qui libèrent la lame du crochet (dans la dent A), des 2 côtés."""
    v = None
    for s in (-1, 1):
        xa, xb = sorted((s * CR_X0, s * (XB[1] + 1)))
        f = box(xa, xb, -SL - 0.3, SL + 0.5, CR_FENTE[0], CR_FENTE[1])          # fente sous la lame
        f = f + box(xa, xb, -SL - 0.45, -SL + 0.4, CR_Z[0] - 0.01, CR_Z[1] + 0.2)  # fente entre la lame et la paroi
        v = f if v is None else v + f
    return v


def crochet_dents():
    """Bec du crochet : rampe à 45° côté +y (entrée), face de retenue à y 0,6, saillie +z de 0,35 (+0,15 de jeu)."""
    h = None
    zt = CR_Z[1]
    for s in (-1, 1):
        xa, xb = sorted((s * CR_HOOK_X[0], s * CR_HOOK_X[1]))
        sec = _cs([(0.6, zt - 0.3), (SL - GY, zt - 0.3), (SL - GY, zt), (SL - GY - (GZ + CR_HOOK), zt + GZ + CR_HOOK),
                   (0.6, zt + GZ + CR_HOOK)])
        b = ext_x(sec, xa, xb)
        h = b if h is None else h + b
    return h


def crochet_encoches():
    """Encoches dans les dents B au-dessus des crochets (y 0,45 … 2, ouvertes vers l'extérieur en x)."""
    e = None
    z0 = CR_Z[1] + GZ - 0.01
    for s in (-1, 1):
        xa, xb = sorted((s * (CR_HOOK_X[0] - 0.3), s * (XB[1] + 2)))
        b = box(xa, xb, 0.45, SL + 0.2, z0, z0 + CR_HOOK + 0.15 + 0.01)
        e = b if e is None else e + b
    return e


# ============================================================== cornes (accroches des fils CoreXY)
def corne_vides(cote):
    """Tunnels des fils (losange 1,2, suivant x, du bord extérieur jusqu'à |x| 15,6) + avant-trous des vis M2 × 8
    (par le dessus, goutte) + lamages des têtes. cote −1 : avant, +1 : arrière."""
    v = None
    for sx in (-1, 1):
        for fil, (zf, sy_g) in FILS.items():
            sy = sy_g if sx < 0 else -sy_g
            if sy != cote:
                continue
            y = sy * 4.8
            los = _cs([(y + 0.85, zf), (y, zf + 0.85), (y - 0.85, zf), (y, zf - 0.85)])
            xa, xb = sorted((sx * 16.3, sx * (XB[1] + 2)))      # O.11.2 : tunnel raccourci (place des vis M2)
            t = ext_x(los, xa, xb)
            z_tete = 17.5 if zf > 12 else 15.0
            t = t + trou_z_goutte(sx * X_CORNE, y, z_tete - 8.0 - 0.5, z_tete + 0.01, 0.8, -cote)   # O.11.10 : pointe vers le joint
            t = t + trou_z_goutte(sx * X_CORNE, y, z_tete, ZC1 + 2, 2.3, -cote)   # lamage de la tête
            v = t if v is None else v + t
    return v


def evidements(cote):
    """Allègement : 2 poches borgnes suivant z dans les coins (|x| 13,6 … 18,4 ; |y| 8 … 15), section en goutte
    pointe vers le haut de l'impression, fermées aux 2 bouts (z −0,5 … 16)."""
    v = None
    for sx in (-1, 1):
        xa, xb = sorted((sx * 13.6, sx * 18.4))
        ya, yb = sorted((cote * 8.8, cote * 14.2))
        sec = CrossSection.square([xb - xa, yb - ya]).translate([xa, ya])
        pointe = _cs([(xa, cote * 14.2), (xb, cote * 14.2), ((xa + xb) / 2, cote * (14.2 + (xb - xa) / 2))])
        p = ext_z(sec + pointe, -0.5, 16.0)
        v = p if v is None else v + p
    return v


# ============================================================== DEMI-PIÈCE AVANT (référence, galets V)
def rrect(u0, u1, v0, v1, r, coins=(1, 1, 1, 1)):
    """Rectangle (u, v) aux coins arrondis (coins : (u0v0, u1v0, u1v1, u0v1), 1 = arrondi)."""
    cs = CrossSection.square([u1 - u0, v1 - v0]).translate([u0, v0])
    rond = cs.offset(-r, circular_segments=32).offset(r, circular_segments=32)
    for k, (cu, cv) in enumerate(((u0, v0), (u1, v0), (u1, v1), (u0, v1))):
        if not coins[k]:
            su, sv = (1 if cu == u0 else -1), (1 if cv == v0 else -1)
            rond = rond + CrossSection.square([r + 0.01, r + 0.01]).translate([cu if su > 0 else cu - r - 0.01, cv if sv > 0 else cv - r - 0.01])
    return rond


CHF_EXT = 1.5             # O.11.10 : chanfrein 45° des arêtes de la face extérieure (posée sur le plateau d'impression)


def crect(u0, u1, v0, v1, c, coins=(1, 1, 1, 1)):
    """Rectangle (u, v) aux coins chanfreinés à 45° de c (coins : (u0v0, u1v0, u1v1, u0v1), 1 = chanfreiné)."""
    pts = []
    for k, (cu, cv) in enumerate(((u0, v0), (u1, v0), (u1, v1), (u0, v1))):
        su, sv = (1 if cu == u0 else -1), (1 if cv == v0 else -1)
        if coins[k]:
            a, b = (cu, cv + sv * c), (cu + su * c, cv)
            pts += [a, b] if k % 2 == 0 else [b, a]
        else:
            pts.append((cu, cv))
    return _cs(pts)


def corps(cote):
    """Corps : arêtes parallèles à y r 3 ; O.11.10 : arêtes de la face extérieure chanfreinées 1,5 × 45° (elle est posée
    sur le plateau d'impression) ; arêtes côté plan de joint vives."""
    ya, yb = (-YF, 0.0) if cote < 0 else (0.0, YF)
    m = ext_y(rrect(-XB[1], XB[1], ZC0, ZC1, 3.0), ya, yb)
    ext = (1, 0, 0, 1) if cote < 0 else (0, 1, 1, 0)       # coins (y, z) côté face extérieure
    m = m ^ ext_x(crect(ya, yb, ZC0, ZC1, CHF_EXT, ext), -XB[1] - 1, XB[1] + 1)
    ext2 = (1, 1, 0, 0) if cote < 0 else (0, 0, 1, 1)      # coins (x, y)
    m = m ^ ext_z(crect(-XB[1], XB[1], ya, yb, CHF_EXT, ext2), ZC0 - 1, ZC1 + 1)
    return m


def alesage(r, sens, tronque):
    return ext_z(larme(0.0, 0.0, r, sens, tronque), ZC0 - 5, ZC1 + 5)


def balancier_A():
    """O.11.8 : lame à gauche (x −15,7 … −14,3 ; z −9,5 … −2) sur toute la profondeur y −20,3 … 0, bras rigide jusqu'au
    bloc du galet du dessous (x 0). Le bras pose à plat sur le plateau pour x ≤ −4 ; vers +x il s'écarte du plan de joint
    à 45° (le balancier arrière, à droite, pose à plat pour x ≥ 7 : les 2 ne se touchent jamais)."""
    lame = box(LAME_A[0], LAME_A[1], -YF, 0.0, LAME_Z[0] - 0.01, LAME_Z[1] + 0.3)
    bras = box(LAME_A[0], 4.6, -YF, 0.0, BRAS_Z[0], BRAS_Z[1])
    bloc = box(-4.6, 4.6, -YF, 0.0, BLOC_BAS, BLOC_Z1)
    x0 = -4.0
    garde = ext_z(_cs([(x0, 0.0), (-60, 0.0), (-60, -60), (x0 + 60, -60)]), -30, 10)
    m = ((bras + bloc) ^ garde) + lame
    zax = -Z_V + PRE_A
    m = m - vides_axe(0.0, zax, -1, -1)
    return m, zax


def demi_avant():
    """O.11.2 : plan de joint plat (y 0), plus de peigne ni de crochets ; 3 avant-trous M2 des vis d'assemblage."""
    m = corps(-1)
    m = m - alesage(R_FUT_A, -1, YFL + 0.8)                    # siège en V de l'aimant (pointe vers −y, tronquée à −17,6)
    m = m - corne_vides(-1)
    m = m - degagement_tetes_X()
    m = m - vis_assemblage_vides(-1)
    for sx in (-1, 1):
        m = m - vides_axe(sx * XV, Z_V, -1, 1)
    bal, zax = balancier_A()
    m = m + bal
    return m, zax


# ============================================================== DEMI-PIÈCE ARRIÈRE (galets plats, vis de l'aimant, X−)
def balancier_B():
    """O.11.8 : lame à droite (x 12,9 … 14,3) sur toute la profondeur y 0 … 20,3 ; bras posé à plat sur le plateau pour
    x ≥ 7 ; vers −x il s'écarte du plan de joint à 45°. Le dessous gauche du demi-chariot arrière est libre (fils du X−)."""
    lame = box(LAME_B[0], LAME_B[1], 0.0, YF, LAME_Z[0] - 0.01, LAME_Z[1] + 0.3)
    bras = box(XP - 4.6, LAME_B[1], 0.0, YF, BRAS_Z[0], BRAS_Z[1])
    zb_ = -Z_P + PRE_B
    bloc = box(XP - 4.6, XP + 4.6, 0.0, YF, min(BLOC_BAS, zb_ - 5.0), max(BLOC_Z1, zb_ + 4.1))   # O.11.14 : suit l'axe
    x0 = 7.0
    garde = ext_z(_cs([(x0, 0.0), (60, 0.0), (60, 60), (x0 - 60, 60)]), -30, 10)
    m = ((bras + bloc) ^ garde) + lame
    zax = -Z_P + PRE_B
    m = m - vides_axe(XP, zax, 1, -1)
    return m, zax


CONSOLE_Y0 = 12.3          # face avant du talon (le micro-rupteur s'arrête à y 11,8)


def console_X():
    """O.11.8 : support du micro-rupteur X− d'un seul tenant, sans raccords fragiles :
    - talon x −26 … −14,8, y 12,3 … 18,3 (x < −19,2 : hors du manchon du bloc gauche en bout de course) ou 20,3 sous le
      corps (affleure la face arrière, arête arrondie R 2 comme le corps), de z −15 jusque dans le corps (z +1,5 : comble
      l'arrondi du corps, plus de fente) ;
    - semelle sous le micro-rupteur (x −26 … −18, z −11,3 … −7,3) et jambe de force pleine dessous, noyées dans le talon ;
    - entre la semelle et le corps (x −18 … −14,8, y < 12,3) et sous tout le côté gauche : vide, pour souder et passer
      les fils des broches (la lame du balancier arrière est passée à droite)."""
    zt0 = SW_TAB_Z[0] - 1.0
    y1 = CONSOLE_Y0
    talon_ext = box(SW_X[0], -19.0, y1, 18.3, -15.0, SW_TAB_Z[1])               # hors du corps, sous le niveau du rupteur
    talon_int = Manifold.batch_hull([box(-19.2, -18.0, y1, YF, -15.0, 1.5),       # sous le corps : dessous à 45° (sans support)
                                     box(-19.2, -14.8, y1 + 3.2, YF, -15.0, 1.5)])
    talon_int = talon_int ^ ext_z(crect(-19.2, -14.8, y1 - 1.0, YF, CHF_EXT, (0, 0, 0, 1)), -16.0, 2.0)   # arête comme le corps
    talon = talon_ext + talon_int
    talon = talon - ext_x(_cs([(YF + 1, -16.0), (YF + 1, -13.0), (YF - 2.0, -16.0)]), -30, 0)       # arête basse chanfreinée
    tab = box(SW_X[0], -18.0, 0.0, y1 + 1.0, zt0, SW_TAB_Z[1])
    jf = Manifold.batch_hull([box(SW_X[0] + 0.5, -18.5, 0.0, 0.6, zt0 - 0.01, zt0 + 0.5),
                              box(SW_X[0] + 0.5, -18.5, y1, y1 + 2.0, -15.0, zt0 + 0.5)])
    m = talon + tab + jf
    # O.11.10 : imprimé face arrière sur le plateau : à gauche du corps (x < −19,2), rien sous y 18,3 (manchon du bloc) ;
    # tout ce qui dépasse est porté à 45° depuis le coin (x −19,2 ; y 18,3) : y ≤ x + 37,5 ; sans support.
    m = m ^ ext_z(_cs([(-19.2 - 78.3, 18.3 - 78.3), (60, -60), (60, 60), (-19.2, 60), (-19.2, 18.3)]), -40, 40)
    for d in (3.15, 9.65):
        y = SW_Y[1] - d
        m = m - trou_z_goutte(SW_X[1] - 1.5, y, -16.0, SW_TAB_Z[1] + 0.01, 0.85, -1)
    return m


def degagement_tetes_X():
    """Dégagement des 2 têtes de vis M2 du micro-rupteur (Ø 4,4, de la face du rupteur à +2,2)."""
    v = None
    for d in (3.15, 9.65):
        c = cylz(SW_X[1] - 1.5, SW_Y[1] - d, SW_Z[1] - 0.01, SW_Z[1] + 2.2, 2.2, 40)
        v = c if v is None else v + c
    return v


def micro_rupteur(etat="libre"):
    """Pour les contrôles et la vue : corps + levier (plan xy), broches vers +x."""
    m = box(SW_X[0], SW_X[1], SW_Y[0], SW_Y[1], SW_Z[0], SW_Z[1])
    zc = (SW_Z[0] + SW_Z[1]) / 2
    for d in (1.6, 6.4, 11.2):
        y = SW_Y[1] - d
        m = m + box(SW_X[1], SW_X[1] + 3.5, y - 0.3, y + 0.3, zc - 1.6, zc + 1.6)
    ecart = {"libre": 3.0, "bascule": 2.0, "fond": 1.0}[etat]
    a = math.degrees(math.asin(ecart / 12.5))
    lev = box(-0.4, 0.0, -12.5, 0.0, zc - 1.8, zc + 1.8).rotate([0, 0, -a]).translate([SW_X[0], SW_Y[1] - 0.8, 0])
    return m + lev


def demi_arriere():
    """O.11.2 : plan de joint plat (y 0), plus de peigne, d'encoches ni de butées ; 3 vis M2 × 10 d'assemblage
    (têtes au fond de puits Ø 4,6 ouverts sur la face arrière : passage du tournevis). Sans poches d'allègement."""
    m = corps(1)
    m = m - alesage(R_FUT_B, 1, 15.5)                          # dégagement de l'aimant (pointe vers +y, tronquée à 15,5)
    m = m - cyly(VIS_AIMANT[0], VIS_AIMANT[1], 5.0, YF + 1, 1.25, 40)   # vis M3 de pression de l'aimant
    m = m - box(7.2, 10.8, 5.0, 15.5, ZC0 - 1, 4.0)           # encoche des fils de l'aimant, ouverte vers le bas
    m = m - corne_vides(1)
    bal, zax = balancier_B()
    m = m + bal + console_X()
    m = m - degagement_tetes_X()
    m = m - vis_assemblage_vides(1)
    m = m - vides_axe(XP, Z_P, 1, 1)
    return m, zax


# ============================================================== vis d'assemblage M3 (O.11.4)
# O.11.2 : 3 vis M2 × 12 ; O.11.4 : trous M2 trop petits -> 2 vis M3 × 10 (tête cylindrique DIN 912 Ø 5,5 × 3).
# Les M3 ne passent que dans le bas des 2 montants (z ≤ 4,5) : plus haut, les attaches des fils (vis M2 × 8 et tunnels à
# y ± 4,8) occupent les montants. Tête posée à y 6 (le plus près possible du joint : au-delà, le puits Ø 6,4 mord dans
# l'alésage de l'aimant) : M3 × 10 = 4 mm de filet dans l'avant.
VIS_ASS = [(-15.4, 3.5), (15.4, 3.5)]   # (x, z)
VA_TETE_Y = 6.0          # dessous de tête dans la demi-pièce arrière
VA_PASSAGE_R = 1.75      # Ø 3,5 dans l'arrière
VA_AVTROU_R = 1.3        # Ø 2,6 dans l'avant (la vis taraude le PETG), 6 de profondeur
VA_PUITS_R = 3.2         # Ø 6,4 : tête Ø 5,5 + clé
VA_L = 10.0              # longueur de la vis


def vis_assemblage_vides(cote):
    v = None
    for (x, z) in VIS_ASS:
        if cote > 0:
            c = cyly(x, z, -0.01, VA_TETE_Y + 0.01, VA_PASSAGE_R, 40) + cyly(x, z, VA_TETE_Y, YF + 1, VA_PUITS_R, 48)
            c = c + cyly(x, z, -0.01, 0.4, VA_PASSAGE_R + 0.4, 40, VA_PASSAGE_R)        # chanfrein d'entrée (patte d'éléphant)
            # O.11.10 : puits imprimé ouvert vers le bas : 2 couches de pont (bande Ø 3,5 × 6,4 puis carré 3,5) au-dessus
            # du siège de la tête, pour imprimer le passage Ø 3,5 sans surplomb
            c = c + box(x - VA_PASSAGE_R, x + VA_PASSAGE_R, VA_TETE_Y - 0.24, VA_TETE_Y + 0.01, z - VA_PUITS_R, z + VA_PUITS_R)
            c = c + box(x - VA_PASSAGE_R, x + VA_PASSAGE_R, VA_TETE_Y - 0.48, VA_TETE_Y - 0.23, z - VA_PASSAGE_R, z + VA_PASSAGE_R)
        else:
            c = cyly(x, z, -6.0, 0.01, VA_AVTROU_R, 32)
            c = c + cyly(x, z, -0.4, 0.01, VA_AVTROU_R, 32, VA_AVTROU_R + 0.4)
        v = c if v is None else v + c
    return v


def vis_assemblage():
    """Vis M3 × 10 tête cylindrique (contrôles et vue) : tête Ø 5,5 × 3 sur y 6, tige jusqu'à y −4."""
    m = None
    for (x, z) in VIS_ASS:
        c = cyly(x, z, VA_TETE_Y, VA_TETE_Y + 3.0, 2.75, 40) + cyly(x, z, VA_TETE_Y - VA_L, VA_TETE_Y + 0.01, 1.5, 32)
        m = c if m is None else m + c
    return m


# ============================================================== assemblage, contrôles
def aimant():
    return cylz(0.0, -AIM_DY, AIM_Z[0], AIM_Z[1], AIM_R, 96)


AIM_DY = R_FUT_A * S2 - AIM_R * S2 - 0.0     # recul de l'aimant dans le V (centre à y −0,42)


def galets_montes():
    gv, gp = galet_V(), galet_plat()
    out = {}
    for sx in (-1, 1):
        out[f"V_haut_{'g' if sx < 0 else 'd'}"] = place_galet(gv, sx * XV, -TY, Z_V)
    out["V_bas"] = place_galet(gv, 0.0, -TY, -Z_V)
    out["P_haut"] = place_galet(gp, XP, TY, Z_P)
    out["P_bas"] = place_galet(gp, XP, TY, -Z_P)
    return out


def raideurs():
    E = 2000.0
    w = YF
    out = {}
    for nom, (lame, xg, pre) in {"A": (LAME_A, 0.0, PRE_A), "B": (LAME_B, XP, PRE_B)}.items():
        t = lame[1] - lame[0]
        L = LAME_Z[1] - LAME_Z[0]
        a = abs((lame[0] + lame[1]) / 2 - xg)
        I = w * t ** 3 / 12
        k = E * I / (a * a * L)
        F = k * pre
        sig = 6 * F * a / (w * t * t)
        out[nom] = dict(lame_t=t, lame_L=L, bras=a, k_N_mm=round(k, 2), precharge_mm=pre, effort_N=round(F, 2),
                        contrainte_MPa=round(sig, 1), deformation_pct=round(100 * sig / E, 2))
    return out


def vol(m):
    return m.volume()


def inter(a, b):
    return (a ^ b).volume()


def composantes(m):
    return len(m.decompose())


if __name__ == "__main__":
    A, zA = demi_avant()
    B, zB = demi_arriere()
    print("composantes A, B :", composantes(A), composantes(B))
    print("volumes A, B (cm3) :", round(vol(A) / 1000, 2), round(vol(B) / 1000, 2))
    print("A ∩ B :", round(inter(A, B), 3))
    print(json.dumps(raideurs(), indent=1, ensure_ascii=False))


# ============================================================== export (STL orientés pour l'impression)
def a_plat(m, haut):
    """Oriente la pièce pour l'impression : 'haut' = '-y', '+y' ou 'z' ; pose sur z 0, centre en x/y."""
    if haut == "-y":
        m = m.rotate([-90, 0, 0])
    elif haut == "+y":
        m = m.rotate([90, 0, 0])
    b = m.bounding_box()
    return m.translate([-(b[0] + b[3]) / 2, -(b[1] + b[4]) / 2, -b[2]])


def pieces_impression():
    A, _ = demi_avant()
    B, _ = demi_arriere()
    return [
        ("chariot_O11_avant", a_plat(A, "+y"), 1, "O.11.10 : face avant (galets V) sur le plateau, plan de joint en haut ; une seule pièce dès la 1re couche ; sans support ni bordure"),
        ("chariot_O11_arriere", a_plat(B, "-y"), 1, "O.11.10 : face arrière (galets plats) sur le plateau, plan de joint en haut ; sans support ni bordure"),
        ("galet_V_O11", a_plat(galet_V(), "z"), 4, "galet V bombé Ø 13,2 × 7 (693ZZ), lèvre sur le plateau ; 3 + 1 de réserve ; O.11.9 : logement Ø 8,2, nervures à Ø 7,88"),
        ("galet_plat_chariot_O11_15", a_plat(galet_plat(), "z"), 2, "O.11.15 : galet plat du chariot Ø 13,81 × 7 (693ZZ) pour le tube arrière à plat ; logement Ø 8,2, nervures Ø 7,88"),
        ("jauge_693", a_plat(jauge_roulement(), "z"), 1, "3 bagues d'essai du logement 693ZZ : nervures Ø 7,88 / 7,96 / 8,04 (1, 2, 3 encoches) ; la 1 = galets O.11.9"),
        ("poussoir_693", a_plat(poussoir_693(), "z"), 1, "outil de pose du 693ZZ : appuie sur la bague extérieure seulement ; manche sur le plateau"),
        ("socle_693", a_plat(socle_693(), "z"), 1, "outil de pose : socle Ø 22 avec téton de centrage dans la lèvre du galet"),
        ("douille_O11", a_plat(douille(), "z"), 7, "douille Ø 6 / 3,3 × 1,7, nez Ø 3,9 ; 5 + 2 de réserve"),
        ("entretoise_galet_O11", a_plat(entretoise_galet(), "z"), 7, "O.11.10 : ancien téton du chariot, imprimé à part : Ø 6 × 3,8 + nez Ø 3,9 × 1,9, percé Ø 3,3 ; 5 + 2 de réserve"),
    ]


def sauver(dossier):
    import trimesh
    os.makedirs(dossier, exist_ok=True)
    rows = []
    for nom, m, q, rem in pieces_impression_chapelet():
        mesh = m.to_mesh()
        t = trimesh.Trimesh(vertices=np.asarray(mesh.vert_properties)[:, :3], faces=np.asarray(mesh.tri_verts))
        t.export(os.path.join(dossier, nom + ".stl"))
        b = t.bounds
        rows.append((nom, q, round(t.volume / 1000, 2), " × ".join(f"{v:.1f}" for v in (b[1] - b[0])), rem))
    with open(os.path.join(dossier, "liste_pieces_O11.csv"), "w") as f:
        f.write("piece;quantite;volume_cm3;encombrement_mm;remarque\n")
        for r in rows:
            f.write(";".join(str(x) for x in r) + "\n")
    return rows


# ============================================================== O.11.1 : semelle d'accroche détachable (impression)
SEM_EP = 0.44          # 1re couche 0,2 + 2 couches de 0,12
SEM_JEU = 0.45         # jeu entre la semelle et la pièce (> compensation patte d'éléphant 0,15 du trancheur)
SEM_MARGE = 5.0        # débord de la semelle autour de l'empreinte
PATTE_R = 0.6          # pattes de liaison (≈ 1,2 de large, 0,44 d'épaisseur) : se cassent à la pince


def _empreinte(m, ep=SEM_EP):
    cs = None
    for h in np.arange(0.03, ep + 0.12, 0.04):
        s = m.slice(float(h))
        cs = s if cs is None else cs + s
    return cs


def _plein(cs):
    """Empreinte sans ses trous (la semelle ne va pas dans les alésages)."""
    out = None
    for poly in cs.to_polygons():
        P = np.asarray(poly, float)
        if len(P) < 3:
            continue
        a = 0.5 * np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1])
        if a > 0:
            c = CrossSection([P.tolist()])
            out = c if out is None else out + c
    return out


def _sites_pattes(cs, pas=3.0, filtre=None):
    """Points du contour de l'empreinte, tous les 'pas' mm, avec la normale sortante ; 'filtre(x, y, nx, ny)' choisit."""
    pts = []
    for poly in cs.to_polygons():
        P = np.asarray(poly, float)
        if len(P) < 3:
            continue
        aire = 0.5 * np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1])
        if aire < 0:                       # trou : on n'y met pas de pattes
            continue
        reste = 0.0
        for i in range(len(P)):
            a, b = P[i], P[(i + 1) % len(P)]
            L = float(np.linalg.norm(b - a))
            if L < 1e-6:
                continue
            t = (b - a) / L
            n = np.array([t[1], -t[0]])    # contour anti-horaire : normale sortante à droite
            d = reste
            while d < L:
                p = a + t * d
                if filtre is None or filtre(p[0], p[1], n[0], n[1]):
                    pts.append((p, n))
                d += pas
            reste = d - L
    return pts


def semelle(m, filtre=None, pas=3.0, enveloppe=True, marge=SEM_MARGE):
    """Semelle de ep 0,44 qui élargit les premières couches : enveloppe convexe de l'empreinte + marge, séparée de la pièce
    par un jeu de 0,45 et reliée à elle par des pattes de 1,2 mm (à casser à la pince après impression)."""
    emp = _plein(_empreinte(m))
    base = emp.hull() if enveloppe else emp
    plaque = base.offset(marge, circular_segments=48) - emp.offset(SEM_JEU, circular_segments=32)
    pattes = None
    for p, n in _sites_pattes(m.slice(0.05), pas, filtre):
        c = CrossSection.circle(PATTE_R, 16).translate([p[0] + n[0] * (SEM_JEU / 2 + 0.05), p[1] + n[1] * (SEM_JEU / 2 + 0.05)])
        pattes = c if pattes is None else pattes + c
    s = ext_z(plaque, 0.0, SEM_EP) - m
    if pattes is not None:                 # les pattes mordent de 0,3 dans la pièce : soudées à elle et à la plaque
        s = s + ext_z(pattes ^ emp.offset(SEM_JEU + 0.3, circular_segments=32), 0.0, SEM_EP)
    return s, (len(_sites_pattes(m.slice(0.05), pas, filtre)))


def _filtre_chariot(cote, dx):
    """Pattes seulement sur les faces en x (bouts des dents côté alésage, lames, bras, console, butées côté extérieur),
    jamais sur les faces d'appui du peigne (normales ±y à l'impression), ni sur les bouts extérieurs des dents de l'avant
    ni sur les faces intérieures des butées de l'arrière (jeu 0,15 entre les deux). dx : décalage x de l'impression."""
    def f(x, y, nx, ny):
        if abs(nx) < 0.9:
            return False
        xl = x - dx
        if cote < 0:
            return abs(xl) < 18.9
        return not (19.0 < abs(xl) < 19.6 and nx * xl < 0)
    return f


def pieces_impression_semelle():
    """Pièces orientées pour l'impression, avec leur semelle (rév. O.11.1). Les douilles sont groupées en grappe de 7."""
    out = []
    A, _ = demi_avant()
    B, _ = demi_arriere()
    dxs = {"chariot_O11_avant": (-1, -(A.bounding_box()[0] + A.bounding_box()[3]) / 2),
           "chariot_O11_arriere": (1, -(B.bounding_box()[0] + B.bounding_box()[3]) / 2)}
    for nom, m, q, rem in pieces_impression():
        if nom.startswith("chariot"):
            s, n = semelle(m, _filtre_chariot(*dxs[nom]), 2.5)
            out.append((nom, m + s, q, rem + f" ; semelle 0,44 + {n} pattes à casser"))
        elif nom == "galet_plat_O7":
            s, n = semelle(m, None, 4.5, enveloppe=False, marge=4.0)
            out.append((nom, m + s, q, rem + f" ; collerette 0,44 + {n} pattes"))
        elif nom == "douille_O11":
            g = None
            for k in range(7):
                d = m.translate([9.0 * k, 0, 0])
                g = d if g is None else g + d
            s, n = semelle(g, None, 4.0, enveloppe=True, marge=3.0)
            out.append(("grappe_douilles_O11", g + s, 1, "7 douilles O.11 (5 + 2) sur une semelle commune ; pattes à casser"))
        else:
            out.append((nom, m, q, rem))
    return out


# ============================================================== O.11.2 : douilles en chapelet (sans semelle)
def pieces_impression_chapelet():
    """Pièces orientées pour l'impression, SANS semelle. Les 7 douilles sont reliées par des barrettes 1 × 0,8 posées à
    mi-hauteur (z 0,5 … 1,3, rien sur le plateau entre elles) : elles se tiennent entre elles ; casser à la pince."""
    out = []
    for nom, m, q, rem in pieces_impression():
        if nom == "douille_O11":
            g = None
            pas = 2 * DOU_RE + 2.0
            for k in range(7):
                d = m.translate([pas * k, 0, 0])
                g = d if g is None else g + d
                if k:
                    g = g + box(pas * k - pas + DOU_RE - 0.3, pas * k - DOU_RE + 0.3, -0.5, 0.5, 0.5, 1.3)
            out.append(("chapelet_douilles_O11", g, 1, "7 douilles O.11 (5 + 2) reliées par des barrettes à mi-hauteur ; casser à la pince"))
        elif nom == "entretoise_galet_O11":
            g = None
            pas = 2 * DOU_RE + 2.0
            for k in range(7):
                d = m.translate([pas * k, 0, 0])
                g = d if g is None else g + d
                if k:
                    g = g + box(pas * k - pas + DOU_RE - 0.3, pas * k - DOU_RE + 0.3, -0.5, 0.5, 1.0, 1.8)
            out.append(("chapelet_entretoises_galets_O11", g, 1, "7 entretoises de galet (5 + 2) Ø 6 × 3,8 + nez Ø 3,9 × 1,9, barrettes à mi-hauteur ; casser à la pince"))
        else:
            out.append((nom, m, q, rem))
    return out


# ============================================================== O.11.3 : outil de pose des 693ZZ dans les galets
def poussoir_693():
    """Poussoir : manche Ø 14 × 20 (bout plat pour l'étau), épaulement, nez Ø 7,9 × 1,6 qui n'appuie QUE sur la bague
    extérieure (couronne Ø 7,2 … 7,9 ; creux Ø 7,1 × 0,6 au centre : ne touche ni les flasques ZZ ni la bague intérieure),
    pion de centrage Ø 2,9 × 3,5 dans l'alésage du roulement (le roulement se pose sur le pion).
    Nez de 1,6 : le roulement est en butée sur la lèvre du galet (dessus du roulement 1,5 sous le dessus du galet) avant
    que l'épaulement ne touche le galet ; l'épaulement protège la lèvre si on serre trop fort.
    Imprimé manche sur le plateau, pion en haut."""
    m = Manifold.cylinder(20.0, 7.0, 7.0, 72)
    m = m - box(-8, 8, -0.4, 0.4, 19.4, 21) if False else m
    nez = Manifold.cylinder(1.6, 3.95, 3.95, 72).translate([0, 0, 20.0])
    m = m + nez
    m = m - Manifold.cylinder(0.61, 3.55, 3.55, 72).translate([0, 0, 21.6 - 0.6])
    m = m + Manifold.cylinder(3.5 + 0.6, 1.45, 1.45, 40).translate([0, 0, 21.0])
    m = m + Manifold.cylinder(0.4, 1.45, 1.1, 40).translate([0, 0, 21.0 + 4.1])           # bout du pion chanfreiné
    # méplats de prise sur le manche
    for s in (-1, 1):
        m = m - box(-8, 8, s * 6.2 - (0 if s > 0 else 2), s * 6.2 + (2 if s > 0 else 0), 3.0, 17.0)
    return m


def socle_693():
    """Socle : disque Ø 22 × 4, téton de centrage Ø 6,1 × 1,2 qui entre dans la lèvre Ø 6,4 du galet (plus court que la
    lèvre : ne touche pas le roulement) ; le dessous du galet porte à plat sur tout le socle (lèvre soutenue)."""
    m = Manifold.cylinder(4.0, 11.0, 11.0, 72)
    m = m + Manifold.cylinder(1.2, 3.05, 3.05, 48).translate([0, 0, 4.0])
    m = m + Manifold.cylinder(0.3, 3.05, 2.8, 48).translate([0, 0, 5.2 - 0.001])
    return m
