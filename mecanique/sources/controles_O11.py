#!/usr/bin/env python3
"""Contrôles du chariot O.11 (revO11.py dans le même dossier)."""
import math, json
import numpy as np
from manifold3d import Manifold, CrossSection
import revO11 as R

res = {}
A, zA = R.demi_avant()
B, zB = R.demi_arriere()
G = R.galets_montes()
TA, TB = R.tube_plein(-R.TY), R.tube_plein(R.TY)
AIM = R.aimant()
res["volumes_cm3"] = {"avant": round(A.volume() / 1000, 2), "arriere": round(B.volume() / 1000, 2)}
res["morceaux"] = {"avant": sum(1 for c in A.decompose() if c.volume() > 0), "arriere": sum(1 for c in B.decompose() if c.volume() > 0)}
res["A_inter_B_mm3"] = round((A ^ B).volume(), 3)
res["pieces_inter_tubes_mm3"] = round(((A + B) ^ (TA + TB)).volume(), 3)
res["pieces_inter_aimant_mm3"] = round(((A + B) ^ AIM).volume(), 3)

# jeu mini pièces / tubes (tube grossi)
for m in (0.3, 0.5, 0.6):
    res[f"pieces_inter_tubes_grossis_{m}"] = round(((A + B) ^ (R.tube_plein(-R.TY, m) + R.tube_plein(R.TY, m))).volume(), 3)

# galets : contact avec le tube (galet grossi 0,03 touche ; galet réduit 0,03 ne pénètre pas)
gv, gp = R.galet_V(), R.galet_plat()


def galet_place(nom, decal=0.0):
    base = gv if nom.startswith("V") else gp
    r_off = base
    x, yc, z = {"V_haut_g": (-R.XV, -R.TY, R.Z_V), "V_haut_d": (R.XV, -R.TY, R.Z_V), "V_bas": (0.0, -R.TY, -R.Z_V),
                "P_haut": (R.XP, R.TY, R.Z_P), "P_bas": (R.XP, R.TY, -R.Z_P)}[nom]
    return R.place_galet(base, x, yc, z)


def tube_offset(y, d):
    return R.tube_plein(y, d)


contacts = {}
for nom in ("V_haut_g", "V_haut_d", "V_bas", "P_haut", "P_bas"):
    g = galet_place(nom)
    y = -R.TY if nom.startswith("V") else R.TY
    touche = (g ^ tube_offset(y, 0.03)).volume()
    penetre = (g ^ tube_offset(y, -0.03)).volume()
    contacts[nom] = {"touche_a_0.03": touche > 1e-4, "penetre_a_-0.03_mm3": round(penetre, 4)}
res["galets_contact_tubes"] = contacts

# galets / pièces (hors axes) : aucun contact
tous_g = None
for nom in ("V_haut_g", "V_haut_d", "V_bas", "P_haut", "P_bas"):
    g = galet_place(nom)
    tous_g = g if tous_g is None else tous_g + g
res["galets_inter_pieces_mm3"] = round((tous_g ^ (A + B)).volume(), 3)
# galets avec 0,3 de marge (hors zone des axes : on retire un cylindre Ø 6,6 autour de chaque axe)
axes = None
for (x, z, s) in ((-R.XV, R.Z_V, -1), (R.XV, R.Z_V, -1), (0.0, -R.Z_V, -1), (R.XP, R.Z_P, 1), (R.XP, -R.Z_P, 1)):
    c = R.cyly(x, z, s * 15, s * 40, 3.3)
    axes = c if axes is None else axes + c
gros = None
for nom in ("V_haut_g", "V_haut_d", "V_bas", "P_haut", "P_bas"):
    base = gv if nom.startswith("V") else gp
    x, yc, z = {"V_haut_g": (-R.XV, -R.TY, R.Z_V), "V_haut_d": (R.XV, -R.TY, R.Z_V), "V_bas": (0.0, -R.TY, -R.Z_V),
                "P_haut": (R.XP, R.TY, R.Z_P), "P_bas": (R.XP, R.TY, -R.Z_P)}[nom]
    env = R.cyly(x, z, yc - 3.5 - 0.3, yc + 3.5 + 0.3, (R.GV_R if nom.startswith("V") else R.GP_R) + 0.3)
    gros = env if gros is None else gros + env
res["enveloppes_galets_0.3_inter_pieces_hors_axes_mm3"] = round(((gros - axes) ^ (A + B)).volume(), 3)

# balanciers : position libre (avant montage) et montée ; le galet du dessous doit toucher avec la précharge
res["galet_V_bas_axe_libre_z"] = round(zA, 3)
res["galet_P_bas_axe_libre_z"] = round(zB, 3)
res["precharges"] = R.raideurs()

# enveloppe en z
bb = (A + B).bounding_box()
res["enveloppe_pieces"] = [round(v, 2) for v in bb]
res["z_max_pieces_vs_plateau_20"] = round(bb[5], 2)
zg = max(g.bounding_box()[5] for g in [galet_place(n) for n in ("V_haut_g", "P_haut")])
zgb = min(g.bounding_box()[2] for g in [galet_place(n) for n in ("V_bas", "P_bas")])
res["z_galets"] = {"haut": round(zg, 2), "bas": round(zgb, 2), "plateau": R.ZPLAT, "fond": R.ZFOND}

# micro-rupteur
MS = R.micro_rupteur("libre")
for d in (3.15, 9.65):                      # têtes des vis M2 (Ø 3,8 × 1,6) sur le rupteur
    MS = MS + R.cylz(R.SW_X[1] - 1.5, R.SW_Y[1] - d, R.SW_Z[1], R.SW_Z[1] + 1.6, 1.9)
res["rupteur_inter_pieces_mm3"] = round((MS ^ (A + B)).volume(), 3)


# ---------------------------------------------------------------- blocs de poutre (enveloppes simplifiées, d'après revO6/O8)
def bloc_obstacles(xc, droit):
    """Obstacles du bloc gauche (ou droit) dans le repère du chariot placé en x global xc."""
    RAIL = -22.5
    def gx(xl):                       # x local bloc → x global (gauche) ; droit : miroir autour de 168
        return RAIL + xl
    obs = []
    # manchons des tubes de poutre : cylindres r 9 de x local 8,5 à 19,5, autour des tubes (y ±28, z 0)
    for s in (-1, 1):
        obs.append(("manchon", Manifold.cylinder(11.0, 9.0, 9.0, 64).rotate([0, 90, 0]).translate([gx(8.5), s * R.TY, 0])))
    # poulies Ø 12 empilées : axe x local 15,7, y 0, z 8 … 16,5 (+ axe jusqu'à 18,3) ; semelle x 10,5 … 19,7, z 0,5 … 7,4
    obs.append(("poulies", Manifold.cylinder(8.5, 6.0, 6.0, 64).translate([gx(15.7), 0, 8.0])))
    obs.append(("semelle", R.box(gx(10.5), gx(19.5), -4.0, 4.0, 0.5, 7.4)))
    # quille (y ±2,5) : x local 3,7 … 13,2, z −12 … 5,6 (sans le dôme)
    obs.append(("quille", R.box(gx(3.7), gx(12.2), -2.5, 2.5, -12.5, 5.65)))
    # flasque du bloc : x local 3,7 … 8
    obs.append(("flasque", R.box(gx(3.7), gx(8.0), -27.0, 27.0, -15.0, 16.0)))
    out = []
    for nom, m in obs:
        if droit:
            m = m.mirror([1, 0, 0]).translate([336.0, 0, 0])
        out.append((nom, m.translate([-xc, 0, 0])))
    return out


DOME = (-22.5 + 11.2, 0.0, -2.5, 3.0)
fins = {}
for (xc, droit, nom) in ((18.95, False, "gauche_fond_X-"), (19.9, False, "gauche_bascule"), (315.0, True, "droite_315")):
    d = {}
    for (n, m) in bloc_obstacles(xc, droit):
        d[n] = round((m ^ (A + B + tous_g + MS)).volume(), 3)
    fins[nom] = d
res["blocs_en_bout_de_course_mm3"] = fins
# fin de course : le levier touche-t-il le dôme ? cherche x_c où le levier libre touche le dôme
lev = R.micro_rupteur("libre")
dome = lambda xc: Manifold.sphere(3.0, 48).translate([DOME[0] - xc, DOME[1], DOME[2]])
xs = [x / 10 for x in range(180, 260)]
contact = None
for xc in sorted(xs, reverse=True):
    if (lev ^ dome(xc)).volume() > 1e-4:
        contact = xc
        break
res["X-_levier_libre_touche_le_dome_a_xc"] = contact
res["X-_corps_ou_bouton_touche_le_dome_a_18.95"] = round((R.box(R.SW_X[0], R.SW_X[1], R.SW_Y[0], R.SW_Y[1], R.SW_Z[0], R.SW_Z[1]) ^ dome(18.95)).volume(), 3)

# ---------------------------------------------------------------- O.11.2 : vis d'assemblage
VIS = R.vis_assemblage()
res["vis_inter_pieces_hors_trous_mm3"] = round((VIS ^ (A + B)).volume(), 3)   # tige dans l'avant-trou Ø 1,6 : attendu > 0 (filetage)
tete = None
for (x, z) in R.VIS_ASS:
    c_ = R.cyly(x, z, R.VA_TETE_Y, R.YF + 30, 2.75, 40)      # tête Ø 5,5 + clé jusqu'à 30 mm derrière la face
    tete = c_ if tete is None else tete + c_
res["tetes_et_tournevis_inter_arriere_mm3"] = round((tete ^ B).volume(), 3)
res["tournevis_inter_galets_mm3"] = round((tete ^ tous_g).volume(), 3)
fil = None
for (x, z) in R.VIS_ASS:
    c_ = R.cyly(x, z, R.VA_TETE_Y - R.VA_L, R.VA_TETE_Y, 1.5, 32)
    fil = c_ if fil is None else fil + c_
res["tiges_inter_arriere_mm3"] = round((fil ^ B).volume(), 3)
res["tiges_filetage_dans_avant_mm3"] = round((fil ^ A).volume(), 3)
# parois minimales autour des trous : trous grossis de 0,8 ne débouchent ni dans l'alésage, ni dans les cornes
gros = None
for (x, z) in R.VIS_ASS:
    c_ = R.cyly(x, z, -6.0, R.VA_TETE_Y, R.VA_PASSAGE_R + 0.6, 32) + R.cyly(x, z, R.VA_TETE_Y, R.YF, R.VA_PUITS_R + 0.6, 40)
    gros = c_ if gros is None else gros + c_
res["trous_grossis_0.6_inter_vides_cornes_mm3"] = round((gros ^ (R.corne_vides(1) + R.corne_vides(-1))).volume(), 3)
res["trous_grossis_0.6_inter_alesages_mm3"] = round((gros ^ (R.alesage(R.R_FUT_A, -1, R.YFL + 0.8) + R.alesage(R.R_FUT_B, 1, 15.5))).volume(), 3)
# balanciers : jeu entre les bras A et B à la précharge (bras A descend de PRE_A au bloc, B de PRE_B)
res["balanciers_A_inter_B_mm3"] = round((A ^ B).volume(), 3)


# ---------------------------------------------------------------- O.11.5 : axes M3 + écrous prisonniers
VA = R.vis_axes()
res["axes_M3_inter_pieces_mm3"] = round((VA ^ (A + B)).volume(), 3)
res["axes_M3_inter_tubes_mm3"] = round((VA ^ (TA + TB)).volume(), 3)
res["axes_M3_inter_galets_mm3"] = round((VA ^ tous_g).volume(), 3)
res["axes_M3_inter_aimant_mm3"] = round((VA ^ AIM).volume(), 3)
# parois autour des alvéoles d'écrou (hors fente) : alvéole grossie de 0,6 contre les autres vides
vid = R.corne_vides(1) + R.corne_vides(-1) + R.alesage(R.R_FUT_A, -1, R.YFL + 0.8) + R.alesage(R.R_FUT_B, 1, 15.5) + R.vis_assemblage_vides(1) + R.vis_assemblage_vides(-1)
gros = None
for (x, z, s) in R.AXES_M3():
    ya, yb = sorted((s * (R.AX_ECROU_Y[0] - 0.6), s * (R.AX_ECROU_Y[1] + 0.6)))
    g_ = R.ext_y(R.hexa_xz(x, z, R.AX_ECROU_RC + 0.6), ya, yb)
    gros = g_ if gros is None else gros + g_
res["alveoles_ecrous_grossies_0.6_inter_autres_vides_mm3"] = round((gros ^ vid).volume(), 3)
# les fentes débouchent : un écrou glissé depuis l'extérieur le long de la fente ne touche rien
fentes_ok = []
for (x, z, s), sens in zip(R.AXES_M3(), (1, 1, -1, 1, -1)):
    ya, yb = sorted((s * (R.AX_ECROU_Y[0] + 0.05), s * (R.AX_ECROU_Y[0] + 2.45)))
    piece_ = A if s < 0 else B
    mx = 0.0
    for dz in range(0, 26):
        e_ = R.ext_y(R.hexa_xz(x, z + sens * dz, 3.175), ya, yb)
        mx = max(mx, (e_ ^ piece_).volume())
    fentes_ok.append(round(mx, 3))
res["ecrou_glisse_par_la_fente_interference_max_mm3"] = fentes_ok
# console X− : 1 seul morceau avec l'arrière (déjà dans 'morceaux')


# ---------------------------------------------------------------- impression : surplombs
def surplombs(m, haut):
    """haut : vecteur 'vers le haut' à l'impression. Retourne l'aire des faces orientées vers le bas à plus de 45°
    hors plateau, regroupée par hauteur."""
    mesh = m.to_mesh()
    V = np.asarray(mesh.vert_properties)[:, :3]
    F = np.asarray(mesh.tri_verts)
    h = np.array(haut, float)
    p0, p1, p2 = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
    n = np.cross(p1 - p0, p2 - p0)
    aire = np.linalg.norm(n, axis=1) / 2
    nn = n / np.maximum(np.linalg.norm(n, axis=1)[:, None], 1e-12)
    cosd = nn @ h
    hauteur = ((p0 + p1 + p2) / 3) @ h
    hmin = (V @ h).min()
    sel = (cosd < -0.7072) & (hauteur > hmin + 0.05)
    tot = aire[sel].sum()
    # regroupement grossier par tranches de hauteur
    hist = {}
    for hh, a in zip(hauteur[sel], aire[sel]):
        k = round(float(hh - hmin), 0)
        hist[k] = hist.get(k, 0.0) + float(a)
    return round(float(tot), 1), {k: round(v, 1) for k, v in sorted(hist.items()) if v > 2.0}


res["surplombs_avant (O.11.10 : +y en haut)"] = surplombs(A, (0, 1, 0))
res["surplombs_arriere (O.11.10 : −y en haut)"] = surplombs(B, (0, -1, 0))
res["surplombs_galet_V (z en haut)"] = surplombs(gv, (0, 0, 1))[0]

if __name__ == "__main__":
    print(json.dumps(res, indent=1, ensure_ascii=False, default=str))
