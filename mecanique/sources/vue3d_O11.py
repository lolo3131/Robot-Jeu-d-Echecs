#!/usr/bin/env python3
"""Vue 3D rév. O.11 : remplace le chariot O.9.1 de la vue O.10 (site/scene.json, site/geo/*.json téléchargés de la page)
par le chariot O.11 (revO11.py) : 2 demi-pièces, 3 galets V bombés + 2 galets plats, roulements, douilles O.11,
électroaimant recalé dans le siège en V (y −0,42), micro-rupteur X− à plat, câbles de l'aimant et du X− refaits.
Usage : python3 vue3d_O11.py [dossier_site]   (revO11.py dans le même dossier)"""
import sys, os, json, base64
import numpy as np
from manifold3d import Manifold
import revO11 as R

SITE = sys.argv[1] if len(sys.argv) > 1 else "site"
SC = 0.02
sc = json.load(open(f"{SITE}/scene.json"))


def ecrire(nom, man):
    me = man.to_mesh()
    v = np.asarray(me.vert_properties)[:, :3]
    t = np.asarray(me.tri_verts)
    q = np.round(v[t].reshape(-1, 3) / SC)
    assert np.abs(q).max() < 32767, nom
    json.dump({"p": base64.b64encode(q.astype("<i2").tobytes()).decode(), "s": SC, "n": int(len(t))},
              open(f"{SITE}/geo/{nom}.json", "w"))


def cable(pts, r=1.1, seg=12):
    m = None
    for p, q in zip(pts, pts[1:]):
        h = Manifold.batch_hull([Manifold.sphere(r, seg).translate(list(p)), Manifold.sphere(r, seg).translate(list(q))])
        m = h if m is None else m + h
    return m


Z0 = -23.0
A, _ = R.demi_avant()
B, _ = R.demi_arriere()
# O.11.10 : entretoises des galets (anciens tétons) imprimées à part : montrées avec leur demi-pièce
_ent = {-1: None, 1: None}
for (_x, _z, _s) in R.AXES_M3():
    _e = R.axe(_x, _z, _s) - R.cyly(_x, _z, _s * (R.YF - 1), _s * (R.TY), 1.65, 32)
    _ent[_s] = _e if _ent[_s] is None else _ent[_s] + _e
ecrire("chariot_O11_avant", A + _ent[-1])
ecrire("chariot_O11_arriere", B + _ent[1])
ecrire("galet_plat_chariot", R.galet_plat())             # O.11.15 : Ø 13,81
pv, _, _ = R.profil_V_bombe(16)
ecrire("galet_V_O11", Manifold.revolve(__import__("manifold3d").CrossSection([pv]), 48) - R.logement(0.3))   # allégé pour la vue
ecrire("douille_O11", R.douille())
ecrire("ms_x", R.micro_rupteur("libre"))
ecrire("vis_M2_O11", R.vis_assemblage())
ecrire("vis_axes_M3", R.vis_axes())
import blocsO11 as BL
_serrage = dict(BL.SERRAGE_BAS)
BL.SERRAGE_BAS.update({False: 0.0, True: 0.0})      # O.11.13 : vue = balanciers montés (galet du dessous au contact)
ecrire("bloc_poutre_gauche", BL.bloc_O11(False, True))
ecrire("bloc_poutre_droit", BL.bloc_O11(True, False).mirror([1, 0, 0]))
ecrire("vis_bloc_gauche", BL.vis_bloc(False))
ecrire("vis_bloc_droit", BL.vis_bloc(True).mirror([1, 0, 0]))
BL.SERRAGE_BAS.update(_serrage)
# O.11.6 : poulies sur 693ZZ, supports modifiés (géométries d'impression ramenées au repère local), vis M3
import supports_O11 as SP
ecrire("poulie12", BL.poulie12_693())
_or = json.load(open("anciens/orient_supports.json"))
for _n in SP.SUPPORTS:
    _t = np.array(_or[_n])[:, 3]
    ecrire(_n, SP.lire_f32(f"plt/geo/{_n}.json").translate(list(-_t)))
    ecrire("vis_" + _n, SP.vis_locales(_n) + SP.ecrous_locaux(_n, [a for a, b in json.load(open("anciens/angles_ecrous.json"))[_n]]))
# câbles indicatifs (x, y du chariot ; z global) vers le bout mobile de la nappe X (x chariot + 22, y 38,5, z −11,2)
G = lambda p: (p[0], p[1], p[2] + Z0)
AIM = [G(p) for p in ((9.0, 12.0, 1.0), (9.0, 12.5, -4.0), (9.5, 22.0, -5.5), (11.0, 25.5, -10.5), (13.0, 33.0, -10.5),
                      (17.0, 37.6, -2.0), (20.5, 37.6, 9.0), (21.5, 37.6, 11.8))]
# O.11.8 : fils du X− par le dessous gauche (libre : lame du balancier arrière passée à droite), sortie derrière le chariot
XM = [G(p) for p in ((-16.2, 5.4, -4.4), (-15.5, 5.0, -6.0), (-15.5, 5.0, -17.0), (-15.0, 22.0, -18.0), (10.0, 22.0, -19.0),
                     (12.0, 26.0, -19.0), (13.5, 33.0, -11.0), (17.5, 37.4, -3.0), (21.0, 37.4, 10.0))]
ecrire("ch_aimant", cable(AIM, 1.1))
ecrire("ch_xmoins", cable(XM, 0.9))

I4 = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]


def M(t):
    return [1, 0, 0, t[0], 0, 1, 0, t[1], 0, 0, 1, t[2]]


for _i in sc["inst"]:                               # O.11.13 / O.11.14 : galets des blocs au contact du rail
    if _i["grp"] == "poutre" and _i["g"] in ("roulette_V15", "roulette_plate10", "roulement_693", "douille_693"):
        _zh = BL.niveaux(_i["m"][3] > 100)[0] if False else (BL.TUBE_DEMI + 5.0 if (_i["m"][3] > 100 and BL.RAIL_CARRE_DROIT) else BL.Z_AXE_HAUT + (BL.DZ_PLATE if _i["m"][3] > 100 else 0.0))
        _i["m"][11] = round(-23.0 + (_zh if abs(abs(_i["m"][7]) - 20.0) < 1e-6 else -_zh), 3)
# O.11.17 : moteurs tournés de 180° autour de leur axe (connecteur vers l'avant, côté électronique)
for _i in sc["inst"]:
    if _i["g"] == "moteur":
        _i["m"][0], _i["m"][5] = -1.0, -1.0
# câbles des moteurs : partent du connecteur avant (y −119), montent au-dessus de l'alimentation et des borniers (z −8)
# et redescendent sur les connecteurs moteurs du shield (x 226,5 et 244,5 ; y −103,6) ; les autres câbles noirs sont gardés
import supports_O11 as _S
_anc = _S.lire_i16("anciens/elec_cable_noir_N8.json")
_garde = [c for c in _anc.decompose() if c.bounding_box()[3] < 30 and c.bounding_box()[4] < -120]
_cab = None
for _xm, _xd, _xv in ((15.5, 226.5, 30.0), (320.5, 244.5, 300.0)):
    _pts = [(_xm, -119.5, -42.8), (_xm, -123.0, -42.8), (_xm, -123.0, -30.0), (_xv, -121.5, -8.0), (_xd, -121.5, -8.0),
            (_xd, -100.0, -8.0), (_xd, -100.0, -18.0), (_xd, -103.6, -29.0)]
    _c = cable(_pts, 1.2)
    _cab = _c if _cab is None else _cab + _c
for _c in _garde:
    _cab = _cab + _c
ecrire("elec_cable_noir", _cab)
# O.11.18 : fin de course Y− sur le pied avant gauche (fixe) ; le bloc gauche ne porte plus de micro-rupteur
import fdc_y_O11 as FY
ecrire("ms_y", FY.micro_rupteur_y("libre"))
ecrire("pied_avant_gauche", FY.pied_gauche_O11_18())
for _i in sc["inst"]:
    if _i["g"] == "ms_y":
        _i["m"] = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]
        _i["grp"] = "fixe"
        _i["n"] = "fin de course Y− (sur le pied avant gauche)"
# O.11.14 : rail droit et tube arrière de la poutre à plat ; pied avant droit refait (coin : plus bas, via plt/geo)
import rails_O11 as RL
ecrire("rails", RL.tube_losange_y(-22.5, -70.0, 358.0, -23.0) + RL.tube_carre_y(358.5, -70.0, 358.0, -23.0))
ecrire("poutre_tubes", RL.tube_x(-28.0, -14.0, 350.0, -23.0, False) + RL.tube_x(28.0, -14.0, 350.0, -23.0, True))
ecrire("pied_avant_droit", RL.support_rail_carre("pied_avant_droit"))
# O.11.21 : cabestans à 2 gorges (moyeu + bague) et leurs vis (2 M2 × 8 + vis sans tête M3)
import cabestans_O11 as CB
for _cote, (_zf, _av) in CB.CABESTANS.items():
    _mo, _ = CB.moyeu(_zf, _av)
    ecrire("cabestan_" + _cote, _mo + CB.bague(_zf))
    ecrire("vis_cabestan_" + _cote, CB.vis(_zf, _av))
inst = [i for i in sc["inst"] if i["grp"] != "chariot" and not i["g"].startswith("vis_") and not i.get("n", "").startswith("roulement de poulie")]
for _n in SP.SUPPORTS:
    _ib = [i for i in inst if i["g"] == _n][0]
    inst.append(dict(g="vis_" + _n, m=_ib["m"], grp=_ib["grp"], c="acier", spin=None, n="vis M3 des poulies + écrous prisonniers"))
for _ip in [i for i in inst if i["g"] == "poulie12"]:
    _m = list(_ip["m"]); _m[11] = _m[11] - 1.5
    inst.append(dict(g="roulement_693", m=_m, grp=_ip["grp"], c="acier", spin=_ip.get("spin"), n="roulement de poulie 693ZZ"))
for _cote in ("gauche", "droit"):
    _ic = [i for i in inst if i["g"] == "cabestan_" + _cote][0]
    inst.append(dict(g="vis_cabestan_" + _cote, m=_ic["m"], grp=_ic["grp"], c="acier", spin=_ic.get("spin"), n="2 vis M2 × 8 de la bague + vis sans tête M3"))
for nb, nv in (("bloc_poutre_gauche", "vis_bloc_gauche"), ("bloc_poutre_droit", "vis_bloc_droit")):
    ib = [i for i in inst if i["g"] == nb][0]
    inst.append(dict(g=nv, m=ib["m"], grp=ib["grp"], c="acier", spin=None, n="3 vis M3 × 12 (axes des galets) + écrous"))
geos = set(sc["geos"]) - {"chariot"}
geos |= {"galet_plat_chariot", "chariot_O11_avant", "chariot_O11_arriere", "galet_V_O11", "douille_O11", "vis_M2_O11", "vis_axes_M3", "vis_bloc_gauche", "vis_bloc_droit"} | {"vis_" + n for n in SP.SUPPORTS} | {"roulement_693"} | {"vis_cabestan_gauche", "vis_cabestan_droit"}
ch = []
ch.append(dict(g="chariot_O11_avant", m=M((0, 0, Z0)), grp="chariot", c="bleu", spin=None, n="demi-chariot avant"))
ch.append(dict(g="chariot_O11_arriere", m=M((0, 0, Z0)), grp="chariot", c="bleu", spin=None, n="demi-chariot arrière"))
ch.append(dict(g="ms_x", m=M((0, 0, Z0)), grp="chariot", c="noir", spin=None, n=""))
ch.append(dict(g="vis_M2_O11", m=M((0, 0, Z0)), grp="chariot", c="acier", spin=None, n="2 vis M3 × 10 d'assemblage"))
ch.append(dict(g="vis_axes_M3", m=M((0, 0, Z0)), grp="chariot", c="acier", spin=None, n="5 vis M3 × 16 (axes des galets) + écrous"))
ch.append(dict(g="electroaimant", m=M((0, -R.AIM_DY, 0)), grp="chariot", c="aimant", spin=None, n=""))
# galets : construits axe z (0 … 7), posés axe y
for (g, x, cote, z, w) in (("galet_V_O11", -R.XV, -1, R.Z_V, -1), ("galet_V_O11", R.XV, -1, R.Z_V, -1),
                           ("galet_V_O11", 0.0, -1, -R.Z_V, 1), ("galet_plat_chariot", R.XP, 1, R.Z_P, -1),
                           ("galet_plat_chariot", R.XP, 1, -R.Z_P, 1)):
    rr = R.GV_RC if g == "galet_V_O11" else R.GP_R
    spin = ["roule", "x", round(w / rr, 5)]
    zg = z + Z0
    if cote < 0:                                   # y = −z_local − 24,5
        mg = [1, 0, 0, x, 0, 0, -1, -R.TY + 3.5, 0, 1, 0, zg]
        md = [1, 0, 0, x, 0, 0, 1, -R.TY - 2.0 - R.DOU_L, 0, -1, 0, zg]
    else:                                          # y = z_local + 24,5
        mg = [1, 0, 0, x, 0, 0, 1, R.TY - 3.5, 0, -1, 0, zg]
        md = [1, 0, 0, x, 0, 0, -1, R.TY + 2.0 + R.DOU_L, 0, 1, 0, zg]
    ch.append(dict(g=g, m=mg, grp="chariot", c="jaune", spin=spin, n="galet du chariot"))
    ch.append(dict(g="roulement_693", m=mg, grp="chariot", c="acier", spin=spin, n=""))
    ch.append(dict(g="douille_O11", m=md, grp="chariot", c="bleu", spin=None, n=""))
ch.append(dict(g="ch_aimant", m=I4, grp="chariot", c="cable_rouge", spin=None, n="nappe"))
ch.append(dict(g="ch_xmoins", m=I4, grp="chariot", c="cable_noir", spin=None, n="nappe"))
sc2 = dict(sc)
sc2["inst"] = inst + ch
sc2["geos"] = sorted(geos)
json.dump(sc2, open(f"{SITE}/scene.json", "w"), ensure_ascii=False)
if os.path.exists(f"{SITE}/geo/chariot.json"):
    os.remove(f"{SITE}/geo/chariot.json")

# liste des pièces
pj = json.load(open(f"{SITE}/pieces.json"))
pj = [p for p in pj if p[0] not in ("chariot", "chariot_O11_avant", "chariot_O11_arriere", "galet_V_O11", "douille_O11")]
for p in pj:
    if p[0] == "roulette_V15":
        p[1] = 5                                   # bloc gauche 3 + 2 de réserve (déjà imprimés)
    if p[0] == "roulette_plate10":
        p[1] = 5                                   # bloc droit 3 + chariot 2
    if p[0] == "douille_693":
        p[1] = 8                                   # blocs 6 + 2 de réserve
vols = {n: round(m.volume() / 1000, 2) for n, m, q, rem in R.pieces_impression()}
pj += [["chariot_O11_avant", 1, vols["chariot_O11_avant"]], ["chariot_O11_arriere", 1, vols["chariot_O11_arriere"]],
       ["galet_V_O11", 4, vols["galet_V_O11"]], ["douille_O11", 7, vols["douille_O11"]]]
json.dump(pj, open(f"{SITE}/pieces.json", "w"), ensure_ascii=False)
print("écrit :", len(sc2["geos"]), "géométries,", len(sc2["inst"]), "instances")

# ---------------------------------------------------------------- contrôle : chariot O.11 dans la scène
if __name__ == "__main__":
    def lire(nom):
        from manifold3d import Mesh
        j = json.load(open(f"{SITE}/geo/{nom}.json"))
        q = np.frombuffer(base64.b64decode(j["p"]), dtype="<i2").astype(np.float64) * j["s"]
        v = q.reshape(-1, 3)
        me = Mesh(vert_properties=v.astype(np.float32), tri_verts=np.arange(len(v)).reshape(-1, 3).astype(np.uint32))
        me.merge()
        return Manifold(me)
    chariot = None
    for it in ch:
        if it["g"] in ("ch_aimant", "ch_xmoins"):
            continue
        m = lire(it["g"]).transform(np.array(it["m"], float).reshape(3, 4))
        chariot = m if chariot is None else chariot + m
    cab = lire("ch_aimant") + lire("ch_xmoins")
    autres = []
    for it in inst:
        if it["grp"] in ("poutre",) or (it["grp"] == "fixe" and not it["g"].startswith("elec_")):
            try:
                autres.append((it["g"], it["grp"], lire(it["g"]).transform(np.array(it["m"], float).reshape(3, 4))))
            except Exception as e:
                pass
    al = []
    for xc in (18.95, 21.0, 168.0, 315.0):
        for yc in (-17.2, 150.0, 315.0):
            for nom, grp, m in autres:
                for qui, obj in (("chariot", chariot), ("câbles", cab)):
                    v = (obj.translate([xc, yc, 0]) ^ (m.translate([0, yc, 0]) if grp == "poutre" else m)).volume()
                    if v > 0.05 and not (nom == "poutre_tubes" and qui == "chariot"):
                        al.append((xc, yc, qui, nom, round(v, 2)))
    print("interférences chariot O.11 / scène :", al or "aucune")
