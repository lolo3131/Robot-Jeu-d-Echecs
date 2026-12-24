#!/usr/bin/env python3
"""Logo ECHECS (heaume Q1f) -> modèle 3D imprimable (Bambu Lab A1 mini).

Principe : plaque noire (silhouette + contour) de BASE mm, zones blanches
en relief de RELIEF mm par-dessus. Impression mono-buse : changement de
filament (noir -> blanc) à la hauteur BASE.

Géométrie reprise telle quelle de heaume_Q1f.svg (mêmes coordonnées).
Usage : python3 logo_heaume_3d.py [hauteur_mm] [dossier_sortie]
"""
import sys, os
from shapely.geometry import Polygon, box
from shapely.ops import unary_union
from shapely import affinity
import trimesh

HAUTEUR = float(sys.argv[1]) if len(sys.argv) > 1 else 60.0   # hauteur du logo (mm)
OUT = sys.argv[2] if len(sys.argv) > 2 else "."
BASE = 2.0      # épaisseur de la plaque noire (mm) = 10 couches de 0,2
RELIEF = 0.6    # relief blanc (mm) = 3 couches de 0,2
TRAIT = 8.0     # épaisseur du contour dans le SVG (unités SVG)

# --- Géométrie SVG (unités SVG, y vers le bas) ---
HEAUME = Polygon([(112, 128), (128, 66), (162, 108), (200, 50), (238, 108),
                  (272, 66), (288, 128), (300, 236), (252, 326), (200, 352),
                  (148, 326), (100, 236)])
QUARTIERS_BLANCS = unary_union([box(0, 0, 200, 216), box(200, 216, 400, 416)])
BANDEAU = Polygon([(80, 184), (320, 184), (320, 248), (80, 248)])
FENTES = unary_union([
    Polygon([(124, 200.7), (190, 212.3), (190, 231.3), (128, 219.7)]),
    Polygon([(276, 200.7), (210, 212.3), (210, 231.3), (272, 219.7)])])
ARETE = Polygon([(190, 60), (210, 60), (214, 290), (200, 312), (186, 290)])

# Ordre de dessin du SVG : quartiers blancs, bandeau noir, fentes blanches, arête noire
blanc = ((QUARTIERS_BLANCS - BANDEAU) | FENTES) - ARETE
blanc = blanc & HEAUME
# Le contour (trait 8, centré) mange 4 unités vers l'intérieur
blanc = blanc & HEAUME.buffer(-TRAIT / 2, join_style="mitre")
# Silhouette extérieure : contour à joints arrondis
silhouette = HEAUME.buffer(TRAIT / 2, join_style="round", quad_segs=16)

# --- Mise à l'échelle en mm, y retourné (SVG -> repère imprimante) ---
minx, miny, maxx, maxy = silhouette.bounds
k = HAUTEUR / (maxy - miny)
cx, cy = (minx + maxx) / 2, (miny + maxy) / 2

def to_mm(g):
    g = affinity.translate(g, -cx, -cy)
    return affinity.scale(g, k, -k, origin=(0, 0))

silhouette_mm = to_mm(silhouette)
blanc_mm = to_mm(blanc).buffer(0)
# Retire les éclats trop fins pour une buse de 0,4 (ouverture/fermeture 0,2 mm)
blanc_mm = blanc_mm.buffer(-0.1).buffer(0.1)
# ... et les îlots minuscules (< 1 mm², ex. pointe centrale de la couronne)
blanc_mm = unary_union([p for p in getattr(blanc_mm, "geoms", [blanc_mm]) if p.area >= 1.0])

def extrude(geom, h, z0):
    parts = getattr(geom, "geoms", [geom])
    meshes = [trimesh.creation.extrude_polygon(p, h) for p in parts if p.area > 0.05]
    m = trimesh.util.concatenate(meshes)
    m.apply_translation((0, 0, z0))
    return m

noir = extrude(silhouette_mm, BASE, 0)
blanc3d = extrude(blanc_mm, RELIEF, BASE)
complet = trimesh.boolean.union([noir, blanc3d], engine="manifold")

os.makedirs(OUT, exist_ok=True)
tag = f"{int(round(HAUTEUR))}mm"
noir.export(os.path.join(OUT, f"logo_ECHECS_heaume_{tag}_noir.stl"))
blanc3d.export(os.path.join(OUT, f"logo_ECHECS_heaume_{tag}_blanc.stl"))
complet.export(os.path.join(OUT, f"logo_ECHECS_heaume_{tag}.stl"))

w = silhouette_mm.bounds[2] - silhouette_mm.bounds[0]
print(f"Dimensions : {w:.1f} x {HAUTEUR:.1f} x {BASE + RELIEF:.1f} mm")
print(f"Zones blanches : {len(getattr(blanc_mm, 'geoms', [blanc_mm]))} îlots")
print(f"Volume : {complet.volume / 1000:.2f} cm3 (~{complet.volume / 1000 * 1.24:.1f} g PLA plein)")
print("Étanche :", noir.is_watertight, blanc3d.is_watertight, complet.is_watertight)
