"""Variante Art déco : mêmes enveloppe et serrage que le Sablier ; redans, éventails et cannelures.
Version du 16/12/2026 : coins et pinces plus fins (paroi 2,65, chapeaux amincis) et plus larges de 1 mm de chaque côté, cannelure centrale
ajourée (on voit le bois), peau extérieure qui déborde sur la baguette (recouvrement, voir coins_pinces_sablier.coin_peau)."""
import math, inspect, numpy as np
from manifold3d import Manifold, OpType
import coins_pinces_sablier as s
from coins_pinces_sablier import H, T, R, ZB, TOPc, ROOT, WAIST, END_C, END_P, cs

def _bas(e, plat, n):
    pas = (e - WAIST)/2
    pts = [(e, ZB), (e, ZB + plat)]
    w, z = e, ZB + plat
    for _ in range(2):
        pts += [(w - pas*math.sin(t), z + 2.6*(1 - math.cos(t))) for t in np.linspace(0, math.pi/2, n)[1:]]
        w, z = w - pas, z + 3.4
        pts += [(w, z)]
    return pts

def redans(end, z1, n=14):
    """Deux redans francs en quart d'ellipse ; socle plein à pleine largeur en bas (pied élargi), taille à 10 mm du haut."""
    bas = _bas(s.end_pied(end), s.SOCLE, n)
    haut = _bas(end, 3.2, n)
    return bas + [(a, ZB + z1 - b) for a, b in haut[::-1]]
s.ell_profile = redans

def hull(pts): return Manifold.hull_points(np.array(pts, float).tolist())
def v_face(p, q, dp, dq):
    """Rainure en V à 45° sur la face y = -T, de p à q (x, z), profondeurs dp et dq."""
    d = np.array(q, float) - p; d /= np.linalg.norm(d); n = np.array((-d[1], d[0]))
    pts = []
    for (x, z), h in ((p, dp), (q, dq)):
        w = h + 0.2
        pts += [(x + n[0]*w, -T - 0.2, z + n[1]*w), (x - n[0]*w, -T - 0.2, z - n[1]*w), (x, -T + h, z)]
    return hull(pts)
def v_top(p, q, dp, dq, zt):
    d = np.array(q, float) - p; d /= np.linalg.norm(d); n = np.array((-d[1], d[0]))
    pts = []
    for (x, y), h in ((p, dp), (q, dq)):
        w = h + 0.2
        pts += [(x + n[0]*w, y + n[1]*w, zt + 0.2), (x - n[0]*w, y - n[1]*w, zt + 0.2), (x, y, zt - h)]
    return hull(pts)

def dans_face(x, z, h): return (x, -T + h, z)

def dedans(polys, pt):
    c = False
    for poly in polys:
        for i in range(len(poly)):
            (x1, y1), (x2, y2) = poly[i], poly[i - 1]
            if (y1 > pt[1]) != (y2 > pt[1]) and pt[0] < x1 + (x2 - x1)*(pt[1] - y1)/(y2 - y1): c = not c
    return c

def rayon(hub, ang, r0, polys, seg, d0=0.35, d1=0.8):
    """Rayon qui s'élargit, à bouts effilés, arrêté au bord intérieur de la face."""
    u = np.array((math.sin(ang), math.cos(ang))); r1 = r0
    while r1 < 30 and dedans(polys, hub + u*(r1 + 0.1)): r1 += 0.1
    L = r1 - r0
    if L < 2.0: return []
    e = min(1.0, L/3)
    k = [(r0, 0.12), (r0 + e, d0 + (d1 - d0)*e/L), (r1 - e, d1 - (d1 - d0)*e/L), (r1, 0.12)]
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

def cannelure(z0, z1, seg_fn, d=0.7):
    return [seg_fn(z0, z0 + 1.6, 0.05, d), seg_fn(z0 + 1.6, z1 - 1.6, d, d), seg_fn(z1 - 1.6, z1, d, 0.05)]

def fente(z0, z1, w=0.7, c=0.45, prof=4.0):
    """Fente effilée qui traverse la paroi (repère local : x le long de la fente, z vers le haut, y = 0 sur la face extérieure,
    y > 0 vers l'intérieur). Entrée évasée à 45° sur c (pas d'arête vive, imprimable face extérieure sur le plateau)."""
    P0 = cs([(0, z0), (w, z0 + 5), (w, z1 - 5), (0, z1), (-w, z1 - 5), (-w, z0 + 5)])
    evase = Manifold.batch_hull([s.ext_y(P0.offset(c + 0.3), -0.3, -0.29), s.ext_y(P0, c, c + 0.01)])
    return evase + s.ext_y(P0, c - 0.01, prof)

def inset(end, zt, gauche):
    pr = redans(end, zt)
    if gauche:     # coin, face avant : limité à la partie plane
        return s.rnd(cs([(-(w - T), z) for w, z in pr] + [(T + 4, zt), (T + 4, ZB)]), 1.2).offset(-1.4).to_polygons()
    return s.rnd(cs([(-w/2, z) for w, z in pr] + [(w/2, z) for w, z in pr[::-1]]), 1.2).offset(-1.3).to_polygons()

def fente_pince():
    return fente(13.5, H - 13.5, w=1.0, c=0.45, prof=4.0).translate([0, -T, 0])

def contour_coquille(n, r0, a, phi0, phi1, r_hub, pt, k=36):
    """Silhouette de coquille Saint-Jacques fermée autour du moyeu (0,0) : arc de moyeu, deux côtés rectilignes, bord festonné
    r(phi) = r0 + a |sin(pi n (phi - phi0)/(phi1 - phi0))| (sommets des lobes arrondis, creux anguleux). pt(r, phi en radians) -> (x, y)."""
    P = lambda r, f: np.array(pt(r, math.radians(f)), float)
    rim = [(r0 + a*abs(math.sin(math.pi*n*u)), phi0 + (phi1 - phi0)*u) for u in np.linspace(0, 1, n*k + 1)]
    cote1 = [(r_hub + (rim[0][0] - r_hub)*s_, phi0) for s_ in np.linspace(0, 1, 12)[:-1]]
    cote2 = [(r_hub + (rim[-1][0] - r_hub)*s_, phi1) for s_ in np.linspace(1, 0, 12)[1:]]
    moyeu = [(r_hub, phi1 + (phi0 - phi1)*u) for u in np.linspace(0, 1, 20)[1:-1]]
    return [P(r, f) for r, f in cote1 + rim + cote2 + moyeu]

def gravure(pts, pt, d=0.5):
    """Rainure en V à 45° (profondeur d) le long d'une ligne fermée de points (x, y) ; pt(x, y, h) place le point à h sous la surface."""
    N = len(pts); sec = []
    for i in range(N):
        o, q = pts[i - 1], pts[(i + 1) % N]
        tg = q - o; tg = tg/np.linalg.norm(tg); nr = np.array((-tg[1], tg[0])); w = d + 0.2
        sec.append([pt(*(pts[i] + nr*w), -0.2), pt(*(pts[i] - nr*w), -0.2), pt(*pts[i], d)])
    return [hull(sec[i] + sec[(i + 1) % N]) for i in range(N)]

def rainures_coquille(angles, r_hub, polys, xy, p3, wmax=0.7, wsortie=0.3, dmax=0.6, d0=0.25, k=20):
    """Rainures de la coquille (modèle de l’auteur : coquille de Compostelle) dans la forme Art déco des autres rainures : pointe en diamant au
    moyeu, elles s'élargissent jusqu'à wmax (demi-largeur) aux 55 % de leur longueur, puis se resserrent et débouchent sur le bord du chapeau avec une
    demi-largeur de wsortie seulement (sortie étroite). Fond plat (section carrée), profondeur de d0 à dmax. xy(r, phi) -> (x, y) ; p3(x, y, h)."""
    tout = []
    for fdeg in angles:
        f = math.radians(fdeg)
        r1 = r_hub
        while r1 < 40 and dedans(polys, np.array(xy(r1 + 0.1, f))): r1 += 0.1
        r1 += 0.8                                            # dépasse du bord : la rainure débouche
        P = [np.array(xy(r_hub + (r1 - r_hub)*u, f), float) for u in np.linspace(0, 1, k)]
        tg = P[-1] - P[0]; tg = tg/np.linalg.norm(tg); nr = np.array((-tg[1], tg[0]))
        sec = []
        for i, p in enumerate(P):
            u = i/(k - 1)
            w = 0.08 + (wmax - 0.08)*u/0.55 if u <= 0.55 else wmax - (wmax - wsortie)*(u - 0.55)/0.45
            h = d0 + (dmax - d0)*min(1.0, u/0.45)
            sec.append([p3(*(p + nr*w), -0.3), p3(*(p - nr*w), -0.3), p3(*(p + nr*w), h), p3(*(p - nr*w), h)])
        tout += [hull(sec[i] + sec[i + 1]) for i in range(k - 1)]
    return tout

def coquille_coin(zt):
    xy = lambda r, f: (-r*math.cos(f), r*math.sin(f))
    return rainures_coquille([16 + 58*j/5 for j in range(6)], 3.6, s.plan_chapeau().to_polygons(), xy, lambda x, y, h: (x, y, zt - h))

def plan_pince():
    we = END_P/2
    return (s.rect(-30, -T - 1, 30, 0) + s.rect(-we, -T - 1, we, s.WC) + s.pince_ellipse()).offset(1.2, quality=24).offset(-1.2, quality=24)

def coquille_pince():
    xy = lambda r, f: (r*math.cos(f), r*math.sin(f))
    return rainures_coquille([30 + 120*j/6 for j in range(7)], 3.6, plan_pince().to_polygons(), xy, lambda x, y, h: (x, y, dessus_pince(y) - h))

def decor_coin():
    zt = H + TOPc
    cx, cy = T - R, -T + R
    poly = inset(END_C, zt, True)
    face = []
    for zh, haut in ((-1.8, False), (zt - 2.2, True)):
        hub = np.array((-3.2, zh))
        sens = lambda a: math.pi + a if haut else -a         # 0 = vers le centre de la pièce
        for a in (0, 30, 56, 80):
            face += rayon(hub, sens(math.radians(a)), 3.5, poly, v_face)
        face += arc(hub, 2.0, sens(0.0), sens(math.pi/2), dans_face)
    face = Manifold.batch_boolean(face, OpType.Add)
    tout = [face, face.mirror([1, 1, 0])]                     # la face x = +T est le miroir
    # cannelures de l'angle : à R = 3 les trois anciennes (22,5 / 45 / 67,5) se touchaient ; la centrale reste à 45 degrés (rien n'est
    # percé dans l'angle), les deux autres sont écartées à 8 et 82 degrés
    for phi, z0, z1 in ((8, 19, H - 19), (45, 13.5, H - 13.5), (82, 19, H - 19)):
        f = math.radians(phi)
        n = np.array((math.sin(f), -math.cos(f))); t = np.array((math.cos(f), math.sin(f)))
        ray = R/math.cos(f) if phi < 45 else R               # côté plateau : chanfrein 45°
        P = np.array((cx, cy)) + ray*n
        def seg(a, b, ha, hb, n=n, t=t, P=P):
            pts = []
            for z, h in ((a, ha), (b, hb)):
                w = h + 0.2
                pts += [(*(P + 0.2*n + w*t), z), (*(P + 0.2*n - w*t), z), (*(P - h*n), z)]
            return hull(pts)
        tout += cannelure(z0, z1, seg, 0.45)     # moins creux : l'angle intérieur est dégagé
    tout += coquille_coin(zt)                    # coquille Saint-Jacques gravée sur le chapeau (silhouette seule)
    return Manifold.batch_boolean(tout, OpType.Add)

def dessus_pince(y):
    """Hauteur du dessus de la lèvre haute : plat jusqu'à l'angle, puis congé jusqu'au bout."""
    d = 12.0
    return H + ROOT if y <= 0 else H + s.TIP + (ROOT - s.TIP)*max(0.0, 1 - y/d)**2

def eventail_dessus():
    """Éventail sur le dessus de la pince : il part du bord extérieur et s'ouvre vers le plateau."""
    we = END_P/2
    langue = [(we*math.cos(a), 13*math.sin(a)) for a in np.linspace(0, math.pi, 40)]
    bord = cs([(we, -T), (we, 0)] + langue[1:-1] + [(-we, 0), (-we, -T)]).offset(-1.5).to_polygons()
    def pt(x, y, h): return (x, y, dessus_pince(y) - h)     # h < 0 : au-dessus de la surface
    def seg(p, q, hp, hq, n=10):
        u = (q - p)/np.linalg.norm(q - p); v = np.array((-u[1], u[0]))
        sec = []
        for i in range(n + 1):
            c = p + (q - p)*i/n; h = hp + (hq - hp)*i/n; w = h + 0.2
            sec.append([pt(*(c + v*w), -0.2), pt(*(c - v*w), -0.2), pt(*c, h)])
        return Manifold.batch_boolean([hull(sec[i] + sec[i + 1]) for i in range(n)], OpType.Add)
    hub = np.array((0.0, -0.6)); g = []
    for a in (-76, -50, -25, 0, 25, 50, 76):
        g += rayon(hub, math.radians(a), 3.3, bord, seg, 0.35, 0.55)
    return g + arc(hub, 2.0, -math.pi/2, math.pi/2, pt, 0.55)

def decor_pince():
    zt = H + ROOT
    poly = inset(END_P, zt, False)
    tout = []
    for zh, haut in ((-0.8, False), (zt - 2.2, True)):
        hub = np.array((0.0, zh))
        sens = lambda a: math.pi - a if haut else a
        for a in (-78, -52, -26, 0, 26, 52, 78):
            tout += rayon(hub, sens(math.radians(a)), 3.5, poly, v_face)
        tout += arc(hub, 2.0, sens(-math.pi/2), sens(math.pi/2), dans_face)
    for x, z0, z1 in ((-3.0, 19, H - 19), (3.0, 19, H - 19)):   # la cannelure du milieu est remplacée par la fente
        tout += cannelure(z0, z1, lambda a, b, ha, hb, x=x: v_face((x, a), (x, b), ha, hb))
    tout += coquille_pince()                       # coquille Saint-Jacques gravée sur la lèvre (silhouette seule)
    return Manifold.batch_boolean(tout, OpType.Add)

def coin_deco(coin=None, brut=None):
    """Coin fini : peau de recouvrement et décor gravé (aucun évidement : les fentes ne sont que sur les pinces)."""
    coin = coin if coin is not None else s.coin_fini()
    brut = brut if brut is not None else s.coin()
    m = coin + s.coin_peau(brut)
    return max((m - decor_coin()).decompose(), key=lambda p: p.volume())

def pince_deco(pince=None, brut=None, cote=0):
    """Pince finie : peau de recouvrement, décor et fente centrale. cote = 0 (par défaut) : peau aux DEUX bouts, la pince est symétrique
    et enserre la baguette de chaque côté (la 2e baguette, de l'autre côté, viendra s'y emboîter). cote = -1 ou +1 : un seul bout."""
    pince = pince if pince is not None else s.pince_finie()
    brut = brut if brut is not None else s.pince()
    m = pince + (s.pince_peau(brut, -1) + s.pince_peau(brut, 1) if cote == 0 else s.pince_peau(brut, cote))
    return max((m - decor_pince() - fente_pince()).decompose(), key=lambda p: p.volume())

if __name__ == '__main__':
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    s.ecrire_stl(s.a_plat(coin_deco()), f'{out}/coin art deco x4.stl')
    s.ecrire_stl(s.a_plat(pince_deco()), f'{out}/pince art deco x8.stl')     # symétrique, peau aux deux bouts : 8 identiques
