#!/usr/bin/env python3
"""Écrit sur la sortie standard les trajets d'essai pour essai_mouvement.cpp :
CAS nom x0 y0 durée_attendue / JONCTION v / MOVE x y v vs a"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planificateur_ref import planifier, ordres_move, duree

A = 120.0
CAS = {
    "droite_50":  [(100, 100), (150, 100)],
    "droite_100": [(100, 100), (200, 100)],
    "droite_300": [(60, 100), (360, 100)],
    "virage_90":  [(100, 100), (200, 100), (200, 200)],
    "contournement": [(100, 100), (150, 100), (175, 125), (175, 175), (200, 200), (250, 200)],
    "aigu": [(100, 100), (150, 100), (125, 125), (175, 125), (175, 100)],
    "demi_tour": [(100, 100), (160, 100), (100, 100)],
    # 15 segments : deux paquets (12 + 3), arrêt entre les deux
    "long_zigzag": [(60 + 25 * i, 100 + (25 if i % 2 else 0)) for i in range(15)],  # 14 segments : paquets de 12 + 2
    "long_escalier": [(60 + 20 * (i // 2) + (20 if i % 2 else 0), 60 + 20 * ((i + 1) // 2)) for i in range(16)],
}
for nom, ch in CAS.items():
    segs = planifier(ch, accel=A)
    print("CAS %s %.1f %.1f %.3f" % (nom, ch[0][0], ch[0][1], duree(segs, A)))
    for i, s in enumerate(segs[:-1]):
        pass
    ordres = ordres_move(segs, A)
    for i, (s, o) in enumerate(zip(segs, ordres)):
        if i < len(segs) - 1:
            vs = float(o.split()[4])
            print("JONCTION %.2f" % (vs if vs > 0 else 5.0))
    for o in ordres:
        print(o)
