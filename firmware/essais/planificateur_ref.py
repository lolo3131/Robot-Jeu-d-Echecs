#!/usr/bin/env python3
"""Planificateur de vitesse de référence : même algorithme que lib/atelier/profil_vitesse.dart.

Sert (1) à calculer les valeurs attendues des essais Dart (test/profil_vitesse_test.dart) et
(2) à produire les ordres MOVE rejoués par essai_mouvement.cpp sur le code réel du firmware.
"""
import math, json, sys

def vitesse_virage(phi_deg, a, delta, v_min, v_max):
    """Vitesse de passage d'un virage de phi degrés (0 = tout droit, 180 = demi-tour) :
    déviation de jonction (comme GRBL $11) : v² = a·δ·s / (1 − s), s = cos(φ/2)."""
    if phi_deg >= 175.0:
        return v_min
    s = math.cos(math.radians(phi_deg) / 2.0)
    if s >= 0.9999:
        return v_max
    v = math.sqrt(a * delta * s / (1.0 - s))
    return max(v_min, min(v_max, v))

def planifier(chemin, v_max=60.0, accel=120.0, deviation=0.8, v_depart=5.0, paquet=12):
    pts = [chemin[0]]
    for p in chemin[1:]:
        if math.hypot(p[0] - pts[-1][0], p[1] - pts[-1][1]) >= 0.5:
            pts.append(p)
    if len(pts) < 2:
        return []
    v_max = max(v_max, v_depart)
    n = len(pts) - 1
    L = [math.hypot(pts[i+1][0]-pts[i][0], pts[i+1][1]-pts[i][1]) for i in range(n)]
    u = [((pts[i+1][0]-pts[i][0]) / L[i], (pts[i+1][1]-pts[i][1]) / L[i]) for i in range(n)]
    vj = [v_depart]
    for i in range(1, n):
        d = max(-1.0, min(1.0, u[i-1][0]*u[i][0] + u[i-1][1]*u[i][1]))
        phi = math.degrees(math.acos(d))
        vj.append(vitesse_virage(phi, accel, deviation, v_depart, v_max))
    vj.append(v_depart)
    for i in range(paquet, n, paquet):   # la file du firmware tient 16 ordres : arrêt entre deux paquets
        vj[i] = v_depart
    for i in range(n-1, -1, -1):
        vj[i] = min(vj[i], math.sqrt(vj[i+1]**2 + 2*accel*L[i]))
    for i in range(n):
        vj[i+1] = min(vj[i+1], math.sqrt(vj[i]**2 + 2*accel*L[i]))
    segs = []
    for i in range(n):
        v0, v1 = vj[i], vj[i+1]
        pointe = math.sqrt((2*accel*L[i] + v0*v0 + v1*v1) / 2.0)
        pointe = max(min(v_max, pointe), v0, v1)
        segs.append(dict(x=pts[i+1][0], y=pts[i+1][1], longueur=L[i], entree=v0, pointe=pointe, sortie=v1))
    return segs

def duree(segs, accel):
    t = 0.0
    for s in segs:
        v0, vc, v1, L = s['entree'], s['pointe'], s['sortie'], s['longueur']
        da = (vc*vc - v0*v0) / (2*accel); dd = (vc*vc - v1*v1) / (2*accel)
        t += (vc - v0)/accel + (vc - v1)/accel + max(0.0, L - da - dd)/vc
    return t

def ordres_move(segs, accel, taille_paquet=12):
    """Lignes MOVE x y v vs a ; la sortie du dernier segment de chaque paquet est 0 (arrêt)."""
    lignes = []
    for i, s in enumerate(segs):
        dernier_du_paquet = (i % taille_paquet == taille_paquet - 1) or i == len(segs) - 1
        vs = 0.0 if dernier_du_paquet else s['sortie']
        lignes.append("MOVE %.1f %.1f %.1f %.1f %.0f" % (s['x'], s['y'], s['pointe'], vs, accel))
    return lignes

if __name__ == "__main__":
    # trajets d'essai, en mm machine (zone du plateau : x 25…375, y -25…425)
    cas = {
        # ligne droite d'une case, de deux cases, de 6 cases
        "droite_50":  [(100, 100), (150, 100)],
        "droite_100": [(100, 100), (200, 100)],
        "droite_300": [(60, 100), (360, 100)],
        # virage à 90° au milieu d'une ligne de 200 mm
        "virage_90":  [(100, 100), (200, 100), (200, 200)],
        # contournement : 45°, 90°, 45°
        "contournement": [(100, 100), (150, 100), (175, 125), (175, 175), (200, 200), (250, 200)],
        # zigzag à angles aigus (135°) puis demi-tour
        "aigu": [(100, 100), (150, 100), (125, 125), (175, 125), (175, 100)],
        "demi_tour": [(100, 100), (160, 100), (100, 100)],
    }
    sortie = {}
    for nom, ch in cas.items():
        segs = planifier(ch)
        sortie[nom] = dict(chemin=ch, segs=segs, ordres=ordres_move(segs, 120.0), duree=duree(segs, 120.0))
    json.dump(sortie, open(sys.argv[1] if len(sys.argv) > 1 else "cas.json", "w"), indent=1)
    for nom, c in sortie.items():
        print("%-14s %d seg, %.2f s, jonctions %s" % (nom, len(c['segs']), c['duree'],
              [round(s['sortie'], 1) for s in c['segs']]))
