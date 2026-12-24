#!/usr/bin/env python3
"""Rehausse vissee (M4 au dos de l'electroaimant), serree par la vis de pression du chariot O.11.
z 0 = dessous, z H = face contre l'aimant."""
import numpy as np, trimesh
from manifold3d import Manifold

R, H, CH = 12.5, 10.0, 0.5
FOND = 3.0              # epaisseur sous la tete : M4 x 8 -> 5 mm dans l aimant
R_PASS, R_TETE = 2.2, 4.7   # passage Ø 4,4 ; lamage Ø 9,4 (tete Ø 7 ou rondelle Ø 9)
FENTE, X_FENTE = 4.5, 4.0   # fente des fils, du rayon 4 jusqu au bord

def cyl(r, z0, z1, r2=None):
    return Manifold.cylinder(z1 - z0, r, r if r2 is None else r2, 128).translate([0, 0, z0])

def cale():
    m = cyl(R - CH, 0, CH, R) + cyl(R, CH, H - CH) + cyl(R, H - CH, H, R - CH)
    m -= cyl(R_PASS, -1, H + 1)
    m -= cyl(R_TETE, -1, H - FOND)
    m -= Manifold.cube([R + 2, FENTE, H + 2]).translate([X_FENTE, -FENTE / 2, -1])
    return m

m = cale()
# impression : face aimant sur le plateau, lamage ouvert vers le haut (aucun surplomb)
p = m.rotate([180, 0, 0]).translate([0, 0, H])
g = p.to_mesh()
t = trimesh.Trimesh(np.asarray(g.vert_properties)[:, :3], np.asarray(g.tri_verts))
t.export("cale_aimant_vissee_M4.stl")
down = (t.face_normals[:, 2] < -0.75) & (t.triangles_center[:, 2] > 0.6)
print("etanche", t.is_watertight, "morceaux", len(m.decompose()), "dim", t.extents.round(2), "surplomb mm2", round(t.area_faces[down].sum(), 2))
vis = cyl(3.5, H - FOND - 4.0, H - FOND) + cyl(2.0, H - FOND, H - FOND + 8)
print("vis/piece mm3", round((vis ^ m).volume(), 3), "; dans l'aimant", round(H - FOND + 8 - H, 1), "mm ; tete sous la face basse :", H - FOND - 4.0 >= 0)
