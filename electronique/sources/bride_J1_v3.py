# Bride J1 v3 (écrous M3 prisonniers) : prise femelle Dell achetée (corps cylindrique Ø 14 x 21) - échiquier ECHECS
# Repère : z = 0 face intérieure de la paroi (et plateau d'impression), z monte vers l'intérieur du caisson.
# Vis : mêmes positions que la première embase imprimée (embase_J1.py) : (0 ; ±11), Ø 3,4.
# Fixation : vis M3 depuis l'extérieur à travers la paroi, écrou dans un logement hexagonal de la patte.
import math, numpy as np, manifold3d as m3, trimesh
EP_PAROI, RETRAIT = 8.0, 0.5
CORPS_D, CORPS_L = 14.0, 21.0
BAGUE = 1.8                                  # bague métal devant le plastique (mesurée sur photo)
Z_FOND = CORPS_L + BAGUE - (EP_PAROI - RETRAIT)  # arrière du plastique derrière la paroi : 15,3
ALES_D = 14.2                                # alésage
NERV_R, NERV_SAIL = 0.6, 0.25                # 4 nervures de serrage -> Ø 13,7
EXT_D = 18.4
TROU_CABLE_D = 9.0                           # gaine souple arrière ≈ Ø 8
EP_PATTE = 5.6                               # 3,0 de matière sous l'écrou
ECROU_PLAT, ECROU_PROF = 5.65, 2.6           # M3 : 5,5 sur plats, 2,4 d'épaisseur
VIS_Y, VIS_D = 11.0, 3.4
FEN_L, FEN_H = 5.0, 6.0                      # fenêtres à colle
SEG = 128
R = ALES_D / 2
def cyl(r, z0, z1, x=0.0, y=0.0, seg=SEG, r1=None):
    return m3.Manifold.cylinder(z1 - z0, r, r if r1 is None else r1, seg).translate([x, y, z0])
def box(x0, x1, y0, y1, z0, z1):
    return m3.Manifold.cube([x1-x0, y1-y0, z1-z0]).translate([x0, y0, z0])
def bride():
    h_cone = R - TROU_CABLE_D/2              # toit à 45° : imprimable sans support
    z_cone = Z_FOND - (R - CORPS_D/2)        # l'arête du corps porte sur le cône à z = Z_FOND
    z_top = z_cone + h_cone
    # semelle arrondie (enveloppe de 3 cercles), arête haute adoucie
    def semelle(d, z0, z1):
        cs = m3.CrossSection.batch_hull([
            m3.CrossSection.circle(EXT_D/2 + 2.6 - d, SEG),
            m3.CrossSection.circle(5.0 - d, 64).translate([0, VIS_Y]),
            m3.CrossSection.circle(5.0 - d, 64).translate([0, -VIS_Y])])
        return m3.Manifold.extrude(cs, z1 - z0).translate([0, 0, z0])
    m = semelle(0, 0, EP_PATTE - 0.8)
    for i in range(4):
        d = 0.2*(i+1)
        m += semelle(d, EP_PATTE - 0.8 + 0.2*i, EP_PATTE - 0.8 + 0.2*(i+1))
    # fourreau + congé de raccord à 45°
    m += cyl(EXT_D/2, 0, z_top - 1.0) + cyl(EXT_D/2, z_top - 1.0, z_top, r1=EXT_D/2 - 1.0)
    m += cyl(EXT_D/2 + 1.8, EP_PATTE - 0.01, EP_PATTE + 1.8, r1=EXT_D/2)
    # vis + logements d'écrous (2 plats perpendiculaires à y), ouverts côté caisson
    for y in (VIS_Y, -VIS_Y):
        m -= cyl(VIS_D/2, -1, EP_PATTE + 1, 0, y, 48)
        m -= cyl(ECROU_PLAT/math.sqrt(3), EP_PATTE - ECROU_PROF, z_top + 2, 0, y, 6)
    # alésage, toit conique, sortie du câble, chanfrein d'entrée
    vide = cyl(R, -1, z_cone) + cyl(R, z_cone, z_top, r1=TROU_CABLE_D/2) + cyl(TROU_CABLE_D/2, z_top - 0.01, z_top + 1)
    vide += cyl(R + 0.6, -0.01, 0.6, r1=R)
    m -= vide
    # nervures de serrage à 45°
    for a in (45, 135, 225, 315):
        rc = R - NERV_SAIL + NERV_R
        x, y = rc*math.cos(math.radians(a)), rc*math.sin(math.radians(a))
        nerv = cyl(NERV_R, 1.0, z_cone - 1.0, x, y, 32) + cyl(0.2, 0.4, 1.0, x, y, 32, r1=NERV_R)
        m += nerv
    # fenêtres à colle chaude (±x)
    z0 = 6.0
    for s in (1, -1):
        m -= box(min(s*4, s*14), max(s*4, s*14), -FEN_L/2, FEN_L/2, z0, z0 + FEN_H)
    return m, z_cone, z_top
if __name__ == "__main__":
    m, zc, zt = bride()
    g = m.to_mesh()
    t = trimesh.Trimesh(np.asarray(g.vert_properties)[:, :3], np.asarray(g.tri_verts))
    t.export("bride_J1_v3_ecrou_M3.stl")
    print("cone", round(zc,2), "haut", zt, "volume cm3", round(m.volume()/1000, 2), "étanche", t.is_watertight, "corps", len(m.decompose()))
    print("bbox", t.bounds.round(2).tolist())
    # contrôles
    corps = cyl(CORPS_D/2, Z_FOND - CORPS_L, Z_FOND)
    i = m ^ corps
    print("interférence corps (nervures) mm3", round(i.volume(), 2))
    print("interférence corps reculé de 0,05 hors nervures", round((m ^ cyl(6.8, -5.7, Z_FOND - 0.05)).volume(), 3))
    print("butée si corps recule de 0,5 :", round((m ^ cyl(CORPS_D/2, Z_FOND, Z_FOND+0.5) ).volume(), 2))
    for y in (11, -11):
        ecrou = cyl(5.5/math.sqrt(3), EP_PATTE - ECROU_PROF, EP_PATTE - ECROU_PROF + 2.4, 0, y, 6) - cyl(1.5, 0, 10, 0, y)
        print("écrou M3 gêné mm3", round((m ^ ecrou).volume(), 3),
              "| trajet d'insertion gêné", round((m ^ cyl(5.5/math.sqrt(3), EP_PATTE - ECROU_PROF + 0.01, 40, 0, y, 6)).volume(), 3),
              "| tourné de 30° (doit bloquer)", round((m ^ ecrou.translate([0,-y,0]).rotate([0,0,0]).translate([0,0,0]) if False else m ^ (cyl(5.5/math.sqrt(3), 3.1, 5.4, 0, 0, 6).rotate([0,0,30]).translate([0,y,0]))).volume(), 2))
    # surplombs > 45° (hors plateau)
    n, c, a = t.face_normals, t.triangles_center, t.area_faces
    bad = (n[:,2] < -0.72) & (c[:,2] > 0.05)
    print("surplombs >46° mm2", round(a[bad].sum(), 1), "z", sorted(set(c[bad,2].round(1)))[:10])
