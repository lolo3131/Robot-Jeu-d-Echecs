#!/usr/bin/env python3
"""Échiquier ECHECS : baguette d'angle Art déco, protège l'arête supérieure du plateau entre un coin et une pince.

Usage : python3 baguettes_art_deco.py [dossier_sortie]
        -> 'baguette art deco coin a gauche.stl' et 'baguette art deco coin a droite.stl' (vu de l'extérieur), orientés pour l'impression.
Dépendances : manifold3d, numpy ; coins_pinces_sablier.py et coins_pinces_art_deco.py (mêmes dossiers).
Impression (A1 mini) : PETG, couches 0,2, 4 parois, sans support ; FACE EXTÉRIEURE (la paroi) à plat sur le plateau d'impression, comme les coins et pinces.

Section en L : paroi qui sort du bois de T = 2,65 mm, chapeau de TOP = 1,0 mm qui déborde de W = 5,35 mm sur le plateau : 8 mm de
large vus de dessus, 6,5 mm de haut (hauteur interne HI = 5,5 : plateau 5 mm + 0,5 mm).
125 mm = écart entre le bout du chapeau du coin et le bout du chapeau de la pince, au niveau de la paroi (x = 0 … L).
Les bouts sont le complément exact des vrais coin et pince (coupes de coin_fini() et pince_finie() posés de part et d'autre,
jeu JEU) : le chapeau suit l'arrondi du chapeau du coin et la langue de la pince, la paroi s'emboîte dans leurs redans.
La forme dépasse donc 125 mm en bas de paroi et aux pointes du chapeau. Pièce non symétrique : symetrique() donne l'autre coin.
Version 4 (16/12/2026) : les coins et pinces sont refaits (paroi 2,65 comme la baguette, chapeaux amincis, 1 mm de plus de chaque côté,
fente centrale ajourée) et leur PEAU EXTÉRIEURE (0,9 mm, sur la hauteur de la baguette) déborde de 1,6 mm sur le bout de la baguette :
le joint visible est un trait fin (arêtes à 0,3 mm), le jeu de 0,1 mm ne se voit plus. Bouts calculés sur un bloc prolongé de 2 mm dans les
voisins puis recoupé à la forme exacte : arêtes du joint nettes (plus de chanfrein de 1,2 mm côté baguette).
Version 4b (16/12/2026) : imprimée paroi à plat (avant : chapeau à plat), chanfrein 45° côté face extérieure, rainures du dessus moins profondes (0,4 au lieu de 0,55 : le chapeau devient une nervure verticale de 1 mm).
Version 3 (15/12/2026) : -2 mm de large, paroi 2,65, chapeau 1 mm, bas remonté de 0,5, rainures plus profondes (0,8 à 1,0 sur la
face, 0,5 sur le dessus), bords des rainures arrondis (CHF_FIN), pièce symétrique.
Repère : x le long de l'arête (0 = bout du chapeau du coin), y vers l'intérieur (face extérieure y = -T, arête du plateau
y = 0), z vers le haut (dessus du plateau z = 0). Toutes les arêtes accessibles sont chanfreinées (adoucir, même outil que les
coins et pinces), contact bois (face intérieure y = 0, dessous du chapeau z = 0) laissé franc, décor en V à 45° imprimable.
"""
import sys, math, struct
import numpy as np
from manifold3d import Manifold, CrossSection, OpType
import coins_pinces_art_deco                      # applique les redans Art déco aux coins et pinces
import coins_pinces_sablier as sab

L = 125.0                     # longueur hors-tout, fixée par l’auteur le 15/12
T = 2.65                      # paroi extérieure : ce qui sort du bois (2,65 demandé le 15/12 ; coins et pinces alignés dessus le 16/12)
TOP = 1.0                     # épaisseur du chapeau (1,8 sur le coin et 1,5 à 2,4 sur la pince depuis le 16/12 : le joint se fait en marche)
W = 5.35                      # débord du chapeau sur le plateau : largeur vue de dessus = T + W = 8 mm (demande du 15/12)
PLATEAU = 5.0                 # épaisseur du plateau
HI = 5.5                      # hauteur interne : plateau 5 mm + 0,5 mm (bas remonté de 0,5 le 15/12)
FLANC = 5.0                   # épaisseur des flancs
JEU = 0.1                     # jeu de chaque côté avec le coin et la pince (L est mesuré sans jeu)
RALLONGE = 16.0               # le bloc de départ dépasse de RALLONGE de chaque côté, puis on en retire coin et pince
CHF = 1.2                     # arêtes accessibles adoucies (chanfrein 45° côté plateau d'impression, rondes ailleurs)
CHF_FIN = 0.3                 # arrondi léger des bords des rainures, passé après le décor
DANS_LE_BOIS = 2.0            # prolongement fictif : les arêtes qui touchent le bois restent vives
TS = sab.TS                   # épaisseur de la peau de recouvrement du coin et de la pince (0,9)
EXT = 2.0                     # bouts prolongés de EXT dans les voisins avant adoucissement, puis recoupés au joint exact

def cs(p):
    p = np.array(p, float)
    a = np.dot(p[:, 0], np.roll(p[:, 1], -1)) - np.dot(p[:, 1], np.roll(p[:, 0], -1))
    return CrossSection([(p if a > 0 else p[::-1]).tolist()])
def rect(a0, b0, a1, b1): return cs([(a0, b0), (a1, b0), (a1, b1), (a0, b1)])
def ext_z(c, z0, z1): return Manifold.extrude(c, z1 - z0).translate([0, 0, z0])
def hull(pts): return Manifold.hull_points(np.array(pts, float).tolist())

# ---------------------------------------------------------------- forme de base

def voisins():
    """Vrais coin et pince AVEC leur peau de recouvrement (sans décor), posés de part et d'autre dans le repère de la baguette
    (bout du chapeau du coin en x = 0). La pince porte sa peau du côté x < 0 : c'est la pince « gauche » (voir coins_pinces_art_deco)."""
    coin = (sab.coin_fini() + sab.coin_peau(sab.coin())).mirror([1, 0, 0]).translate([-(sab.END_C - sab.T), 0, -sab.H])
    pince = (sab.pince_finie() + sab.pince_peau(sab.pince(), -1)).translate([L + sab.END_P/2, 0, -sab.H])
    return coin, pince

def coupe_xy(m, z): return m.slice(z)
def coupe_xz(m, y):
    """Coupe à y donné, en (x, z)."""
    return m.rotate([90, 0, 0]).slice(y).mirror([0, 1])

def plus_grand(c):
    return max(c.decompose(), key=lambda p: p.area())

def contours(coin=None, pince=None, jeu=JEU):
    """Contour du chapeau (x, y) et profils de la paroi (x, z) = complément des deux voisins (décalés de jeu), pris sur toute
    l'épaisseur du chapeau (z) et de la paroi (y) : le chapeau de la pince est plus large en haut qu'en bas (redans).
    La paroi a deux couches : la peau extérieure (y de -T à -T+TS), que le coin et la pince recouvrent, et le reste."""
    if coin is None: coin, pince = voisins()
    occ_xy = None
    for z in np.linspace(0.02, TOP - 0.02, 5):
        for m in (coin, pince):
            c = coupe_xy(m, z); occ_xy = c if occ_xy is None else occ_xy + c
    def occ_y(y0, y1):
        occ = None
        for y in np.linspace(y0, y1, 4):
            for m in (coin, pince):
                c = coupe_xz(m, y); occ = c if occ is None else occ + c
        return occ
    occ_out = occ_y(-T + 0.05, -T + TS - 0.05)
    occ_in = occ_y(-T + TS + 0.05, -0.05)
    plan = rect(-RALLONGE, -T, L + RALLONGE, W) - occ_xy.offset(jeu)
    bloc = rect(-RALLONGE, -HI, L + RALLONGE, TOP)
    return plus_grand(plan), plus_grand(bloc - occ_out.offset(jeu)), plus_grand(bloc - occ_in.offset(jeu))

def forme(plan, prof_out, prof_in):
    paroi = sab.ext_y(prof_out, -T, -T + TS) + sab.ext_y(prof_in, -T + TS, 0)
    chapeau = ext_z(plan, 0, TOP)
    return paroi + chapeau

def bois():
    """Plateau (5 mm) et flanc (5 mm) : le bois réel, sans rien d'autre."""
    return (Manifold.cube([600, 200, PLATEAU]).translate([-200, 0, -PLATEAU])
            + Manifold.cube([600, FLANC, 100]).translate([-200, 0, -PLATEAU - 100]))

def adoucir(m, bo, chf=CHF):
    """Ouverture morphologique : arêtes saillantes hors contact bois chanfreinées à 45° côté face extérieure y = -T (face posée à
    l'impression, comme les coins et pinces) et arrondies ailleurs. Outil = celui de coins_pinces_sablier.adoucir. Le prolongement
    dans le bois se fait par pas de 0,5 mm pour rester continu même sous un chapeau de 1 mm."""
    pas = np.arange(0.0, DANS_LE_BOIS + 1e-9, 0.5)
    ajout = [m.translate([0, dy, -dz]) ^ bo for dy in pas for dz in pas]
    plein = m + Manifold.batch_boolean(ajout, OpType.Add)
    disque = Manifold.cylinder(0.02, chf*(math.sqrt(2) - 1), chf*(math.sqrt(2) - 1), 16).rotate([-90, 0, 0]).translate([0, -chf, 0])
    outil = Manifold.batch_hull([Manifold.sphere(chf, 16), disque])        # 45° côté y- (face extérieure, posée à l'impression)
    r = plein.minkowski_difference(outil.mirror([0, 1, 0])).minkowski_sum(outil) - bo
    return max(r.decompose(), key=lambda p: p.volume())

# ---------------------------------------------------------------- décor Art déco

def v_face(p, q, dp, dq):
    """Rainure en V à 45° sur la face extérieure y = -T, de p à q (x, z), profondeurs dp et dq."""
    d = np.array(q, float) - p; d /= np.linalg.norm(d); n = np.array((-d[1], d[0]))
    pts = []
    for (x, z), h in ((p, dp), (q, dq)):
        w = h + 0.2
        pts += [(x + n[0]*w, -T - 0.2, z + n[1]*w), (x - n[0]*w, -T - 0.2, z - n[1]*w), (x, -T + h, z)]
    return hull(pts)

def v_top(p, q, dp, dq):
    """Rainure en V à 45° sur le dessus du chapeau z = TOP, de p à q (x, y)."""
    d = np.array(q, float) - p; d /= np.linalg.norm(d); n = np.array((-d[1], d[0]))
    pts = []
    for (x, y), h in ((p, dp), (q, dq)):
        w = h + 0.2
        pts += [(x + n[0]*w, y + n[1]*w, TOP + 0.2), (x - n[0]*w, y - n[1]*w, TOP + 0.2), (x, y, TOP - h)]
    return hull(pts)

def dans_face(x, z, h): return (x, -T + h, z)
def dans_top(x, y, h): return (x, y, TOP - h)

def dedans(polys, pt):
    c = False
    for poly in polys:
        for i in range(len(poly)):
            (x1, y1), (x2, y2) = poly[i], poly[i - 1]
            if (y1 > pt[1]) != (y2 > pt[1]) and pt[0] < x1 + (x2 - x1)*(pt[1] - y1)/(y2 - y1): c = not c
    return c

def rayon(hub, ang, r0, polys, seg, d0=0.35, d1=0.8, rmax=30.0):
    """Rayon qui s'élargit, à bouts effilés, arrêté au bord intérieur de la face (ou à rmax)."""
    u = np.array((math.sin(ang), math.cos(ang))); r1 = r0
    while r1 < rmax and dedans(polys, hub + u*(r1 + 0.1)): r1 += 0.1
    Lr = r1 - r0
    if Lr < 2.0: return []
    e = min(1.0, Lr/3)
    k = [(r0, 0.12), (r0 + e, d0 + (d1 - d0)*e/Lr), (r1 - e, d1 - (d1 - d0)*e/Lr), (r1, 0.12)]
    return [seg(hub + u*a, hub + u*b, ha, hb) for (a, ha), (b, hb) in zip(k, k[1:])]

def arc(hub, r, a0, a1, pt, d=0.6):
    """Demi ou quart de cercle : sections radiales partagées ; pt(u, v, h) place le point dans la face."""
    sec = []
    A = np.linspace(a0, a1, 24)
    for i, a in enumerate(A):
        h = max(0.08, d*min(1.0, min(i, len(A) - 1 - i)/4))
        u = np.array((math.sin(a), math.cos(a))); w = h + 0.2
        sec.append([pt(*(hub + u*(r - w)), -0.2), pt(*(hub + u*(r + w)), -0.2), pt(*(hub + u*r), h)])
    return [hull(sec[i] + sec[i + 1]) for i in range(len(sec) - 1)]

def cannelure(a0, a1, seg_fn, d=0.7):
    return [seg_fn(a0, a0 + 1.6, 0.05, d), seg_fn(a0 + 1.6, a1 - 1.6, d, d), seg_fn(a1 - 1.6, a1, d, 0.05)]

def decor_dessus(plan):
    """Éventail central sur le chapeau (moyeu au bord extérieur, rayons vers le plateau) + 2 filets de chaque côté."""
    poly = plan.offset(-1.2).to_polygons()
    seg = lambda p, q, a, b: v_top(p, q, a, b)
    hub = np.array((L/2, -1.1)); tout = []
    for a in (-78, -52, -26, 0, 26, 52, 78):
        tout += rayon(hub, math.radians(a), 2.0, poly, seg, 0.3, 0.4, rmax=6.5)
    tout += arc(hub, 1.3, -math.pi/2, math.pi/2, dans_top, 0.4)
    for y in (0.9, 2.9):                                    # filets parallèles à l'arête, effilés aux deux bouts
        for x0, x1 in ((14.0, 50.0), (L - 50.0, L - 14.0)):
            tout += cannelure(x0, x1, lambda a, b, ha, hb, y=y: v_top((a, y), (b, y), ha, hb), 0.4)
    return tout

def decor_face(prof):
    """Face extérieure : éventail central (moyeu en bas) + 2 filets de chaque côté, rainures profondes (0,75 à 1,0 mm)."""
    poly = prof.offset(-1.2).to_polygons()
    seg = lambda p, q, a, b: v_face(p, q, a, b)
    hub = np.array((L/2, -HI + 1.3)); tout = []
    for a in (-78, -52, -26, 0, 26, 52, 78):
        tout += rayon(hub, math.radians(a), 1.9, poly, seg, 0.6, 0.95, rmax=6.5)
    tout += arc(hub, 1.3, -math.pi/2, math.pi/2, dans_face, 0.8)
    for z in (-1.0, -3.1):
        for x0, x1 in ((14.0, 50.0), (L - 50.0, L - 14.0)):
            tout += cannelure(x0, x1, lambda a, b, ha, hb, z=z: v_face((a, z), (b, z), ha, hb), 0.8)
    return tout

def baguette(voisines=None):
    coin, pince = voisines or voisins()
    plan, po, pi = contours(coin, pince)
    exact = forme(plan, po, pi)
    # bouts prolongés de EXT dans les voisins : l'adoucissement (1,2 mm) ne ronge pas le joint, qui est recoupé ensuite à la forme exacte
    plan_e, po_e, pi_e = contours(coin, pince, JEU - EXT)
    base = adoucir(forme(plan_e, po_e, pi_e), bois()) ^ exact
    deco = Manifold.batch_boolean(decor_dessus(plan) + decor_face(pi), OpType.Add)
    m = max((base - deco).decompose(), key=lambda p: p.volume())
    return adoucir(m, bois(), CHF_FIN)                       # joint et bords des rainures : arrondi léger de 0,3 mm

def symetrique(m):
    """Pièce de l'autre coin (coin à droite vu de l'extérieur) : image miroir, même emprise en x."""
    return m.mirror([1, 0, 0]).translate([L, 0, 0])

def a_plat(m):
    """Face extérieure y = -T (la paroi, partie verticale en usage) posée à plat sur le plateau d'impression, pièce centrée sur la A1 mini.
    Le chapeau monte alors à la verticale (nervure de 1 mm, 8 mm de haut) : aucun surplomb."""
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
    m = baguette()
    ecrire_stl(a_plat(m), f'{out}/baguette art deco coin a gauche.stl')
    ecrire_stl(a_plat(symetrique(m)), f'{out}/baguette art deco coin a droite.stl')
