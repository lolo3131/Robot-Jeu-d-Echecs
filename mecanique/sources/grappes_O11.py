"""O.11.12 : petites pièces reliées en grappes par des barrettes posées SUR LE PLATEAU (1re couche) : une seule 1re couche
par grappe, les pièces se tiennent entre elles (une pièce accrochée par la buse ne part plus seule). Barrettes 1,2 × 0,6
(0,5 pour les entretoises de poulies), à couper à la pince coupante au ras de la pièce."""
import json, base64, numpy as np
from manifold3d import Manifold, Mesh
import revO11 as R, blocsO11 as BL

LARG, HAUT, JEU = 1.2, 0.6, 2.0


def depuis_geo(nom):
    j = json.load(open(f"plt/geo/{nom}.json"))
    v = np.frombuffer(base64.b64decode(j["p"]), dtype="<f4").reshape(-1, 3)
    me = Mesh(vert_properties=v.astype(np.float32), tri_verts=np.arange(len(v)).reshape(-1, 3).astype(np.uint32)); me.merge()
    return Manifold(me)


def centrer(m):
    b = m.bounding_box()
    return m.translate([-(b[0] + b[3]) / 2, -(b[1] + b[4]) / 2, -b[2]])


def rayons(m):
    """rayon maxi de la pièce et rayon de sa 1re couche (autour de l'axe z passant par le centre)."""
    b = m.bounding_box()
    r_max = max(b[3] - b[0], b[4] - b[1]) / 2
    pts = np.vstack([np.asarray(p) for p in m.slice(0.05).to_polygons()])
    return r_max, float(np.hypot(pts[:, 0], pts[:, 1]).max())


def grappe(m, n, haut=HAUT, jeu=JEU):
    m = centrer(m)
    r_max, r0 = rayons(m)
    pas = 2 * r_max + jeu
    g = None
    for k in range(n):
        g = m.translate([pas * k, 0, 0]) if g is None else g + m.translate([pas * k, 0, 0])
        if k:
            x0, x1 = pas * (k - 1) + r0 - 0.35, pas * k - r0 + 0.35
            g = g + R.box(x0, x1, -LARG / 2, LARG / 2, 0.0, min(haut, m.bounding_box()[5]))
    assert len(g.decompose()) == 1
    return g


def pieces():
    return {
        "chapelet_douilles_O11": (grappe(R.a_plat(R.douille(), "z"), 7), "7 douilles O.11 reliées par des barrettes sur le plateau"),
        "chapelet_entretoises_galets_O11": (grappe(R.a_plat(R.entretoise_galet(), "z"), 7), "7 entretoises de galet (5 + 2) reliées par des barrettes sur le plateau"),
        "chapelet_entretoises_693": (grappe(BL.entretoise_693(), 6, 0.5), "6 entretoises de poulies (2 + 4 de réserve) Ø 4,5 / 3,3 × 0,5, barrettes 1,2 × 0,5"),
        "grappe_galets_plats_chariot_O11_15_x2": (grappe(R.a_plat(R.galet_plat(), "z"), 2), "O.11.15 : 2 galets plats Ø 13,81 du chariot (tube arrière à plat) reliés par une barrette sur le plateau"),
        "grappe_galets_plats_O11_x4": (grappe(depuis_geo("galet_plat_O11"), 4), "4 galets plats O.11 (blocs) reliés par des barrettes sur le plateau"),
        "grappe_poulies12_693_x4": (grappe(depuis_geo("poulie12_693"), 4), "4 poulies Ø 12 (693ZZ) reliées par des barrettes sur le plateau"),
        "grappe_poulies12_693_x5": (grappe(depuis_geo("poulie12_693"), 5), "5 poulies Ø 12 (693ZZ) reliées par des barrettes sur le plateau"),
    }
