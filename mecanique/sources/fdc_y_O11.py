"""O.11.18 (10/12/2026) : fin de course Y− déplacée du bloc gauche (mobile) sur le pied avant gauche (fixe) : fils fixes,
courts, vers l'électronique. Le bloc gauche est inchangé (tel qu'imprimé) : c'est la face avant de sa semelle de
micro-rupteur (y local −36) qui appuie sur le levier.
Repère : global (vue 3D). Pied avant gauche : origine (−22,5 ; −64 ; −46), impression = local + (12 ; 21,6 ; 0)."""
import math, numpy as np
from manifold3d import Manifold
import supports_O11 as S

O_PIED = np.array([-22.5, -64.0, -46.0])
T_IMPR = np.array([12.0, 21.6, 0.0])
# micro-rupteur 12,8 × 6,5 × 5,8, face du bouton vers +y (vers le bloc), levier le long de x, articulé côté +x
MS_X = (-16.5, -3.7)
MS_Y = (-60.5, -54.0)
MS_Z = (-32.9, -27.1)
TROUS_X = (MS_X[1] - 3.15, MS_X[1] - 9.65)
TROU_Y = MS_Y[0] + 1.5


def box(x0, x1, y0, y1, z0, z1):
    return Manifold.cube([x1 - x0, y1 - y0, z1 - z0]).translate([x0, y0, z0])


def micro_rupteur_y(etat="libre"):
    m = box(*MS_X, *MS_Y, *MS_Z)
    zc = (MS_Z[0] + MS_Z[1]) / 2
    for d in (1.6, 6.4, 11.2):
        x = MS_X[1] - d
        m = m + box(x - 0.3, x + 0.3, MS_Y[0] - 3.5, MS_Y[0], zc - 1.6, zc + 1.6)
    ecart = {"libre": 3.0, "bascule": 2.0, "fond": 1.0}[etat]
    a = math.degrees(math.asin(ecart / 12.5))
    lev = box(-12.5, 0.0, 0.0, 0.4, zc - 1.8, zc + 1.8).rotate([0, 0, -a]).translate([MS_X[1] - 0.8, MS_Y[1], 0])
    return m + lev


def support_global():
    """Socle plein du micro-rupteur, posé sur le fond, contre le côté intérieur du manchon du rail ; 2 avant-trous M2."""
    s = box(-17.5, -2.7, -62.0, -54.3, -46.0, MS_Z[0])
    s = s + box(-19.0, -2.7, -62.0, -57.5, -46.0, -36.0)            # liaison au pied (côté du manchon)
    for x in TROUS_X:
        s = s - Manifold.cylinder(9.0, 0.8, 0.8, 24).translate([x, TROU_Y, MS_Z[0] - 8.5])
    return s


def pied_gauche_O11_18():
    old = S.lire_f32("anciens/pied_avant_gauche_O9.json").translate(list(-T_IMPR))          # repère local
    sup = support_global().translate(list(-O_PIED))
    libre = box(MS_X[0] - 0.8, MS_X[1] + 0.8, MS_Y[0] - 0.3, MS_Y[1] + 4.0, MS_Z[0], MS_Z[1] + 0.5).translate(list(-O_PIED))
    return (old - libre) + sup                                                               # local ; place du rupteur et du levier


def pied_gauche_impression():
    return pied_gauche_O11_18().translate(list(T_IMPR))
