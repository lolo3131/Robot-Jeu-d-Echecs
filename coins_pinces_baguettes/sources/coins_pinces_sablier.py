#!/usr/bin/env python3
"""Échiquier ECHECS : coin (x4) et pince (x8) « sablier », validés sur rendu le 14/12/2026 (version 5).

Usage : python3 coins_pinces_sablier.py [dossier_sortie]   -> 2 STL orientés pour l'impression.
Dépendances : manifold3d, numpy.
Impression (A1 mini) : PETG, couches 0,2, 4 parois, sans support ; face extérieure sur le plateau.
Statut 14/12 : STL sortis (1 coin, 1 pince à essayer). À régler sur pièce : serrage (H), dégagement des vis et de la prise,
raccord des flancs masqué (le coin couvre 6,5 mm de bois à la taille).
Contrôle par calcul : maillages fermés, 1 corps, ouverture entre lèvres 71,5.
Angle intérieur des coins dégagé de 1 mm (le bois avait des défauts à l'arête, voir degagement).
Demande du 14/12 : toutes les arêtes accessibles chanfreinées (voir adoucir) ; 0 mm d'arête vive hors contact bois.
Repère d'usage : faces extérieures du caisson y = 0 et x = 0, dessous des flancs z = 0, dessus du plateau z = 72.
Version 6 (15/12/2026) : pied plus large et butée intérieure qui remonte de 5 mm derrière le flanc (flancs 5 mm,
fond du caisson à 10 mm du bas des flancs, donc 5 mm de marge sous le fond). La face de la butée côté flanc est verticale
sur 2 mm puis recule en rampe : c'est ce qui la rend imprimable sans support (pièce posée sur sa face extérieure) et ce qui
laisse accrocher le pied puis basculer la pièce vers le caisson. Voir butee_profil(), pince(), coin().
Version 7 (15/12/2026, « Design 1 ») : pied visible beaucoup plus large (pince 36 mm, coin 34 mm par face) avec un socle plein
de z = -4 à 5,5 avant les redans ; le muret reste entièrement dans le contour du pied (pince ±15 mm, coin en L à bras de 30 mm,
bras B démarrant en rampe). Réglages : FOOT_P, FOOT_C, SOCLE, PIED_P, BUTEE_W, BUTEE_L. Voir claude/pieds_butee_interieure_1512.md.
Version 8 (16/12/2026, avec les baguettes) : paroi T 3,5 -> 2,65 (même face extérieure que la baguette), arrondi R 6 -> 3 (sinon la paroi dans l'angle
tombait à 1,3 mm), chapeau du coin 2,5 -> 1,8, lèvre de la pince 1,8/4,0 -> 1,5/2,4, bouts END_C 25 -> 26 et END_P 24 -> 26 (+1 mm de chaque côté).
Recouvrement : coin_peau() et pince_peau() prolongent de LAP = 1,6 mm la peau extérieure (TS = 0,9 mm, hauteur de la baguette) sur la baguette.
Décor Art déco, fente centrale ajourée et pinces à peau côté gauche ou droit : voir coins_pinces_art_deco.py. Les STL sont à réimprimer.
"""
import sys, math, struct
import numpy as np
from manifold3d import Manifold, CrossSection, OpType

H = 71.5                      # hauteur interne entre lèvres, fixée par l’auteur le 14/12 (72 mesurés)
T, R = 2.65, 3.0              # paroi (2,65 = celle de la baguette, 16/12 ; 3,5 avant), arrondi de l'arête verticale (6 avant : à T=2,65 il garderait 1,3 mm de paroi dans l'angle)
TOPc, FOOT = 1.8, 4.0         # chapeau du coin (2,5 avant le 16/12), pied
TIP, ROOT = 1.5, 2.4          # lèvre haute de la pince : au bout / à l'angle (1,8 et 4,0 avant le 16/12)
WAIST, END_C, END_P = 10.0, 26.0, 26.0   # largeurs : taille, bouts du coin, bouts de la pince (côté chapeau / lèvre haute)
FOOT_P, FOOT_C = 36.0, 34.0   # pied visible : largeur de la pince ; longueur de chaque face du coin depuis l'angle (avant : 24 et 21,5)
SOCLE = 9.5                   # hauteur du socle plein à pleine largeur au-dessus du bas (jusqu'à z = 5,5), puis la forme en sablier démarre
RAMP = 10.0                   # taille atteinte à 10 mm du bas et du haut de la pièce
ARCH = 1.5                    # arche sous le pied de la pince
ARCH_C = 0.8                  # arches croisées sous le pied du coin : à 1,5 le pied n'a plus que 2,5 mm au milieu et l'adoucissement le ronge
CHF = 1.2                     # arêtes accessibles adoucies (chanfrein 45° côté plateau d'impression, rondes ailleurs)
DANS_LE_BOIS = 2.0            # prolongement fictif : les arêtes qui touchent le bois restent vives
ZB = -FOOT
JEU, LARG = 1.0, 3.0          # dégagement de l'angle intérieur du coin : jeu, et largeur à plein jeu sur chaque face
FLANC, JEU_F = 5.0, 0.5       # flanc (contreplaqué 5 mm) ; jeu de la gorge : le flanc entre entre la paroi et la butée à 5,5
BUTEE_H, BUTEE_V = 5.0, 2.0   # hauteur de la butée (fond du caisson à 10 mm) ; partie verticale à sa base (surplomb ≤ 2 mm)
RAMPE_K = 1.25                # recul de la rampe par mm de hauteur (1,25 = 39° de la verticale d'impression, 45° maxi)
PIED_P = 20.0                 # profondeur du pied de la pince sous le caisson (13 avant)
BUTEE_W = 15.0                # demi-largeur de la butée de la pince (le pied fait ±18)
BUTEE_L = 30.0                # longueur des bras du muret en L du coin, depuis l'angle

def cs(p):
    p = np.array(p, float)
    a = np.dot(p[:, 0], np.roll(p[:, 1], -1)) - np.dot(p[:, 1], np.roll(p[:, 0], -1))
    return CrossSection([(p if a > 0 else p[::-1]).tolist()])
def rect(a0, b0, a1, b1): return cs([(a0, b0), (a1, b0), (a1, b1), (a0, b1)])
def rnd(c, r): return c.offset(-r, quality=24).offset(r, quality=24)
def ext_z(c, z0, z1): return Manifold.extrude(c, z1 - z0).translate([0, 0, z0])
def ext_y(c, y0, y1): return Manifold.extrude(c, y1 - y0).rotate([90, 0, 0]).translate([0, y1, 0])
def ext_x(c, x0, x1): return Manifold.extrude(c, x1 - x0).rotate([90, 0, 90]).translate([x0, 0, 0])

def end_pied(end):
    """Largeur (pince) ou longueur + T (coin) du pied pour une largeur de chapeau donnée."""
    return FOOT_P if end == END_P else (FOOT_C + T if end == END_C else end)

def ell_profile(end, z1, n=20):
    """(largeur, z) : socle à pleine largeur (pied), quart d'ellipse, taille, quart d'ellipse, bride (chapeau)."""
    eb = end_pied(end)
    zs = ZB + SOCLE
    a_b, bl, a_h, bh = eb - WAIST, ZB + RAMP, end - WAIST, H - (z1 - RAMP)
    pts = [(eb, ZB), (eb, zs)]
    pts += [(eb - a_b*math.cos(t), zs + bl - bl*math.sin(t)) for t in np.linspace(math.pi/2, 0, n)]
    pts += [(end - a_h*math.cos(t), z1 - RAMP + bh*math.sin(t)) for t in np.linspace(0, math.pi/2, n)]
    return pts + [(end, z1)]

def butee_profil(plat=2.5):
    """(d, z) de la butée : d = distance à la face intérieure du flanc. Base verticale de BUTEE_V (la butée touche le flanc
    à 0,5 mm près), rampe vers l'intérieur jusqu'à BUTEE_H, plat, puis retombée à 45° sur le pied (côté intérieur du caisson)."""
    d0 = JEU_F
    d1 = d0 + (BUTEE_H - BUTEE_V)*RAMPE_K
    d2 = d1 + plat
    d3 = d2 + BUTEE_H
    return [(d0, -0.5), (d0, BUTEE_V), (d1, BUTEE_H), (d2, BUTEE_H), (d3, 0.0), (d3, -0.5)]

def bois_pince():
    """Flanc (y de 0 à FLANC) et plateau de 5 mm jusqu'à H : le bois réel, sans le creux du caisson."""
    return (Manifold.cube([200, FLANC, H]).translate([-100, 0, 0])
            + Manifold.cube([200, 200, 5.0]).translate([-100, 0, H - 5.0]))

def bois_coin():
    return (Manifold.cube([200, FLANC, H]).translate([-200, 0, 0])
            + Manifold.cube([FLANC, 200, H]).translate([-FLANC, 0, 0])
            + Manifold.cube([200, 200, 5.0]).translate([-200, 0, H - 5.0]))

WC = 5.35                      # largeur des bandes du chapeau (coin et pince), égale à celle de la baguette : le bout des bandes est droit
EL_C, EL_P = (24.0, 16.5), (13.0, 10.5)   # chapeau en ELLIPSE (comme la coquille de Compostelle de l’auteur) : coin = ellipse centrée sur l'angle, grand axe (24) sur la
                                          # diagonale vers l'intérieur du plateau ; pince = demi-ellipse, 13 de demi-largeur sur 10,5 de profondeur
# la coquille Saint-Jacques est GRAVÉE dans ce chapeau (coins_pinces_art_deco.coquille_*), la matière garde un contour simple et bien rond

def pince_ellipse():
    return CrossSection.circle(1.0, 256).scale([EL_P[0], EL_P[1]])

def plan_chapeau():
    """Chapeau du coin vu de dessus (repère du coin : angle du plateau en 0,0 ; plateau côté x < 0, y > 0) : bandes de WC de large le long
    des deux bords + quart de disque centré sur l'angle."""
    L = END_C - T
    bandes = rect(-L, -T - 1, T + 1, WC) + rect(-WC, -T - 1, T + 1, L)
    ell = CrossSection.circle(1.0, 256).scale([EL_C[0], EL_C[1]]).rotate(135.0)
    return (bandes + ell).offset(3.0, quality=24).offset(-3.0, quality=24)    # congé de 3 mm aux jonctions

def coin():
    zt = H + TOPc
    cx, cy, k = T - R, -T + R, R / math.sqrt(2)
    # arête verticale : chanfrein 45° raccordé à l'arrondi, côté posé sur le plateau d'impression
    plan = rnd(rect(-200, -T, T, 200), R) + cs([(cx, -T), (cx + R*(math.sqrt(2) - 1), -T), (cx + k, cy - k), (cx, cy)])
    env = (ext_z(plan, ZB, zt)
           ^ ext_x(rnd(rect(-T, ZB, 200, zt), 1.8), -200, 200)
           ^ ext_y(rnd(rect(-200, ZB, T, zt), 1.8), -200, 200))
    pr = ell_profile(END_C, zt)
    silF = rnd(cs([(-(w - T), z) for w, z in pr] + [(T + 4, zt), (T + 4, ZB)]), 1.2)
    silR = rnd(cs([(w - T, z) for w, z in pr] + [(-T - 4, zt), (-T - 4, ZB)]), 1.2)
    walls = ext_y(silF, -T - 1, 0) + ext_x(silR, 0, T + 1)
    cap = ext_z(plan_chapeau(), H, zt)
    # pied élargi : tout l'angle sous les deux flancs et sous le creux du caisson (plus d'éventail), angle intérieur arrondi
    LP, RP = FOOT_C, 10.0
    pad = cs([(T + 1, -T - 1), (-LP, -T - 1)]
             + [(-LP + RP - RP*math.cos(t), LP - RP + RP*math.sin(t)) for t in np.linspace(0, math.pi/2, 20)] + [(T + 1, LP)])
    foot = ext_z(pad, ZB, 0) ^ ext_y(silF, -200, 200) ^ ext_x(silR, -200, 200)
    # muret en L dans l'angle intérieur, le long des deux flancs, même profil que la pince (base verticale 2 mm + rampe)
    pb = butee_profil(2.5)
    dmax = pb[-1][0]
    armA = ext_x(cs([(FLANC + d, z) for d, z in pb]), -BUTEE_L, -(FLANC + JEU_F))
    rampe = [(d, z) for d, z in pb[:4]]
    depart = cs([(FLANC + d, z) for d, z in rampe[:3]] + [(FLANC + 80, BUTEE_H), (FLANC + 80, -0.5)])
    armB = (ext_y(cs([(-(FLANC + d), z) for d, z in pb]), FLANC + JEU_F, BUTEE_L)
            ^ ext_x(depart, -100, 100))            # démarre en rampe côté angle : pas de surplomb de 5 mm à l'impression
    bloc = (armA + armB) ^ ext_z(rnd(rect(-BUTEE_L - 2, -0.5, 0.5, BUTEE_L + 2), 5.0), -1, BUTEE_H + 1)
    xs = np.linspace(-LP, 0, 20)
    a = lambda x: ZB + ARCH_C*math.sin(math.pi*(-x)/LP)      # arches croisées sous le pied : pas plus de ARCH_C (voir ci-dessus)
    cf = cs([(x, a(x)) for x in xs] + [(0, ZB - 5), (-LP, ZB - 5)])
    cr = cs([(-x, a(x)) for x in xs] + [(0, ZB - 5), (LP, ZB - 5)])
    m = ((walls + cap + foot + bloc) ^ env) - ext_y(cf, -50, 200) - ext_x(cr, -200, 50)
    return m - bois_coin()

def pince():
    zt = H + ROOT
    d, d2 = 12.0, 14.0     # la lèvre garde l'épaisseur TIP entre d et d2 (la coquille va jusqu'à 12,9 mm)
    top = [(d2, H + TIP)] + [(y, H + TIP + (ROOT - TIP)*(1 - y/d)**2) for y in np.linspace(0, d, 12)[::-1]]
    prof = cs([(-T, ZB), (13, ZB), (13, 0), (0, 0), (0, H), (d2, H)] + top + [(-T, zt)]) ^ rnd(rect(-T, ZB, 40, zt), 2.2)
    pr = ell_profile(END_P, zt)
    sil = rnd(cs([(-w/2, z) for w, z in pr] + [(w/2, z) for w, z in pr[::-1]]), 1.2)
    we, wf = END_P/2, FOOT_P/2
    plan = (rect(-30, -T - 1, 30, 0) + rect(-we, -T - 1, we, WC) + pince_ellipse()).offset(1.2, quality=24).offset(-1.2, quality=24)
    m = ext_y(sil, -T - 1, 15) ^ ext_x(prof, -40, 40) ^ ext_z(plan, ZB - 1, zt + 1)
    # pied élargi (PIED_P au lieu de 13) et butée intérieure derrière le flanc
    pied_plan = rect(-wf, -0.5, wf, 8.0) + rnd(rect(-wf, 0, wf, PIED_P), 8.0)
    pied = ext_z(pied_plan, ZB, 0) ^ ext_y(sil, -T - 1, PIED_P + 1)
    pb = butee_profil(2.5)
    butee = (ext_x(cs([(FLANC + d, z) for d, z in pb]), -BUTEE_W, BUTEE_W)
             ^ ext_z(rnd(rect(-BUTEE_W, FLANC, BUTEE_W, FLANC + pb[-1][0]), 4.0), -1, BUTEE_H + 1))
    m = m + pied + butee
    arch = cs([(u, ZB + ARCH*math.cos(math.pi*u/FOOT_P)**2) for u in np.linspace(-wf, wf, 24)] + [(wf, ZB - 5), (-wf, ZB - 5)])
    return m - ext_y(arch, -50, 60)

def adoucir(m, bois, sens_x):
    """Ouverture morphologique : toutes les arêtes saillantes hors contact bois sont chanfreinées / arrondies."""
    # prolongement fictif dans le bois, par pas de 0,5 mm (de 1 mm en x) : un pas de 2 mm laissait un vide de 0,2 mm sous un chapeau de 1,8 mm
    # d'épaisseur, que l'ouverture mangeait (le chapeau du coin ne gardait que 2 mm de large sur le plateau)
    pas = np.arange(0.0, DANS_LE_BOIS + 1e-9, 0.5)
    pasx = np.arange(0.0, DANS_LE_BOIS + 1e-9, 1.0) if sens_x else [0.0]
    ajout = [m.translate([-sens_x*dx, dy, dz]) ^ bois for dx in pasx for dy in pas for dz in np.concatenate([-pas, pas[1:]])]
    plein = m + Manifold.batch_boolean(ajout, OpType.Add)
    disque = Manifold.cylinder(0.02, CHF*(math.sqrt(2) - 1), CHF*(math.sqrt(2) - 1), 16).rotate([-90, 0, 0]).translate([0, -CHF, 0])
    outil = Manifold.batch_hull([Manifold.sphere(CHF, 24), disque])      # 45° côté y- (face posée à l'impression) ; sphère à 24 segments : arrondi plus rond
    r = plein.minkowski_difference(outil.mirror([0, 1, 0])).minkowski_sum(outil) - bois
    return max(r.decompose(), key=lambda p: p.volume())

BOIS = Manifold.cube([200, 200, H]).translate([-200, 0, 0])

def degagement():
    """Gorge dans l'angle intérieur : le bois ne touche plus le coin à moins de LARG de son arête.
    Fond arrondi autour de l'arête, sortie à 45° (imprimable sans support)."""
    fond = [(JEU*math.sin(t), -JEU*math.cos(t)) for t in np.linspace(0, math.pi/2, 16)]
    bout = LARG + JEU
    return ext_z(cs([(-bout, 0), (-LARG, -JEU)] + fond + [(JEU, LARG), (0, bout), (-bout, bout)]), -0.5, H + 0.5)

def coin_fini():
    return max((adoucir(coin(), bois_coin(), 1) - degagement()).decompose(), key=lambda p: p.volume())

def pince_finie():
    return adoucir(pince(), bois_pince(), 0)


# ---- recouvrement avec la baguette (16/12/2026) : la peau extérieure du coin / de la pince déborde sur la baguette
LAP, TS = 1.6, 0.9            # débord de la peau (mm) et épaisseur de la peau (mm, 2 parois d'impression)
HI_B, TOP_B = 5.5, 1.0        # hauteur interne et chapeau de la baguette (baguettes_art_deco.py) : la peau n'existe que sur cette hauteur

def arrondi_leger(m, r=0.3):
    """Ouverture légère : arêtes vives de la peau arrondies à r (la peau fait 0,9 mm : un outil de 1,2 la détruirait)."""
    outil = Manifold.sphere(r, 12)
    return max(m.minkowski_difference(outil).minkowski_sum(outil).decompose(), key=lambda q: q.volume())

def zone_peau():
    """Peau extérieure : y de -T à -T+TS, z sur la hauteur de la baguette (de H-HI_B à H+TOP_B)."""
    return Manifold.cube([800, TS, HI_B + TOP_B]).translate([-400, -T, H - HI_B])

def peau(brut, dx):
    """Copie du pièce brute (avant adoucissement) décalée de dx le long de l'arête, limitée à la peau : prolonge la peau d'|dx|."""
    return arrondi_leger(brut.translate([dx, 0, 0]) ^ zone_peau())

def coin_peau(brut):
    """Peau des deux bras du coin (bras A le long de -x, bras B symétrique par rapport à la diagonale)."""
    a = peau(brut, -LAP)
    return a + a.mirror([1, 1, 0])

def pince_peau(brut, cote=-1):
    """Peau du seul bout de la pince tourné vers la baguette (cote = -1 : bout x < 0 ; +1 : bout x > 0)."""
    return peau(brut, cote*LAP)

def a_plat(m):
    """Face extérieure y = -T posée sur le plateau d'impression, pièce centrée sur la A1 mini."""
    m = m.rotate([90, 0, 0])
    x0, y0, z0, x1, y1, z1 = m.bounding_box()
    return m.translate([90 - (x0 + x1)/2, 90 - (y0 + y1)/2, -z0])

def ecrire_stl(m, nom):
    g = m.to_mesh()
    tri = np.array(g.vert_properties)[:, :3][np.array(g.tri_verts)].astype('<f4')
    with open(nom, 'wb') as f:
        f.write(b'\0'*80 + struct.pack('<I', len(tri)))
        for t in tri:
            n = np.cross(t[1] - t[0], t[2] - t[0]); n = n/max(np.linalg.norm(n), 1e-12)
            f.write(struct.pack('<12fH', *n, *t.ravel(), 0))

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    ecrire_stl(a_plat(coin_fini()), f'{out}/coin sablier x4.stl')
    ecrire_stl(a_plat(pince_finie()), f'{out}/pince sablier x8.stl')
