"""Grappe de 8 bagues d'adaptation : aimant 8 mm dans le puits 10,2 des pieces d'echecs (design valide le 17/12/2026).
Bague fendue (2 mm), h 1,5 : droit 10,4 sur 0,5 au pied puis cone jusqu'a 9,8 en tete (cote etroit enfonce en premier).
Barrettes 0,8 x 0,4 sur la 1re couche, a couper a ras a la pince.
Usage : python3 grappe_bagues.py sortie.stl   (numpy, manifold3d 4)
"""
import sys
import numpy as np
from manifold3d import Manifold as M, CrossSection as CS

RI, RP, RT, H, FENTE = 4.1, 5.2, 4.9, 1.5, 2.0
PAS = 12.4                      # 2 mm entre deux bagues
LARG, HAUT = 0.8, 0.4           # barrettes

def bague():
    profil = [(RI, 0), (RP - 0.15, 0), (RP, 0.15), (RP, 0.5), (RT, H), (RI, H)]
    a = CS([profil]).revolve(128)
    fente = M.cube([7, FENTE, H + 2]).translate([0, -FENTE / 2, -1]).rotate([0, 0, -45])   # loin des barrettes
    return a - fente

def grappe():
    b = bague()
    cases = [(0, 0), (1, 0), (2, 0), (3, 0), (3, 1), (2, 1), (1, 1), (0, 1)]       # en serpentin
    g = M.batch_boolean([b.translate([i * PAS, j * PAS, 0]) for i, j in cases], __import__('manifold3d').OpType.Add)
    d0, d1 = RP - 0.5, PAS - RP + 0.5
    for (i, j), (k, l) in zip(cases[:-1], cases[1:]):
        if j == l:
            x = min(i, k) * PAS
            g += M.cube([d1 - d0, LARG, HAUT]).translate([x + d0, j * PAS - LARG / 2, 0])
        else:
            g += M.cube([LARG, d1 - d0, HAUT]).translate([i * PAS - LARG / 2, min(j, l) * PAS + d0, 0])
    return g

def ecrire_stl(m, chemin):
    g = m.to_mesh(); v = np.asarray(g.vert_properties)[:, :3].astype(np.float32); t = v[np.asarray(g.tri_verts).astype(int)]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    rec = np.zeros(len(t), dtype=[('n', '<f4', 3), ('v', '<f4', (3, 3)), ('a', '<u2')])
    rec['n'] = n; rec['v'] = t
    with open(chemin, 'wb') as fh:
        fh.write(b'grappe 8 bagues aimant'.ljust(80, b' ')); fh.write(np.uint32(len(t)).tobytes()); fh.write(rec.tobytes())

if __name__ == '__main__':
    g = grappe()
    assert len(g.decompose()) == 1
    ecrire_stl(g, sys.argv[1])
