"""O.11.17 (10/12/2026) : moteurs tournés de 180° autour de leur axe : le connecteur sort vers l'avant (côté électronique)
au lieu de vers les rails. Berceaux : encoche dans la paroi avant (y −115 … −113,3) pour le connecteur, sur toute la
hauteur de la paroi (pas de pont à l'impression) ; l'encoche arrière d'origine est conservée."""
import json, numpy as np
from manifold3d import Manifold
import supports_O11 as S

XM = {"berceau_moteur_gauche": 15.5, "berceau_moteur_droit": 320.5}
YM, CON_DEMI_L = -92.0, 9.0          # connecteur JST du moteur : 16 de large, centré sur l'axe


def berceau_O11_17(nom):
    t = np.array(json.load(open("anciens/orient_supports.json"))[nom])[:, 3]
    o = S.SUPPORTS[nom][0]
    loc = S.lire_f32(f"anciens/{nom}_O11_7.json").translate(list(-t))           # pièce O.11.7, repère local
    xm = XM[nom] - o[0]
    enc = Manifold.cube([2 * CON_DEMI_L, 3.5, 12.0]).translate([xm - CON_DEMI_L, YM - o[1] - 24.2, -1.0])
    return (loc - enc).translate(list(t)), t


# O.11.20 : l'encoche avant de la O.11.17 ouvrait le cadre du berceau (casse). Même pont qu'à l'arrière, recopié en
# miroir (portique : 2 montants sur les parois + traverse au-dessus de l'encoche, au-dessus du connecteur).
def pont_arriere_local(nom, loc):
    xm = XM[nom] - S.SUPPORTS[nom][0][0]
    return loc ^ Manifold.cube([28.0, 10.0, 8.5]).translate([xm - 14.0, 17.0, 9.0])


def berceau_O11_20(nom):
    t = np.array(json.load(open("anciens/orient_supports.json"))[nom])[:, 3]
    m17, _ = berceau_O11_17(nom)
    loc = m17.translate(list(-t))
    pont = pont_arriere_local(nom, loc).mirror([0, 1, 0])
    return (loc + pont).translate(list(t)), t
