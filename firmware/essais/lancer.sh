#!/bin/sh
# Essai du bloc MOUVEMENT du firmware sur ordinateur (g++ et python3 suffisent).
# Usage : ./lancer.sh [chemin du .ino]   (par défaut : ../echecs_esp32/echecs_esp32.ino)
set -e
ici="$(cd "$(dirname "$0")" && pwd)"
ino="${1:-$ici/../echecs_esp32/echecs_esp32.ino}"
tmp="$ici/tmp"
mkdir -p "$tmp"
# brochage et constantes pris dans le firmware lui-même
sed -n '/^#define BROCHE_STEP_A/,/^#define FDC_DECLENCHE/p' "$ino" | grep '^#define' > "$tmp/defs_broches.h"
sed -n '/^#define PAS_PAR_MM/,/^#define V_PARK/p' "$ino" | grep '^#define' > "$tmp/defs_constantes.h"
sed -n '/==== DEBUT MOUVEMENT/,/==== FIN MOUVEMENT/p' "$ino" > "$tmp/mouvement.inc"
sed -n '/^static void arreterTout() {/,/^}/p' "$ino" > "$tmp/arreter.inc"
test -s "$tmp/mouvement.inc" && test -s "$tmp/arreter.inc"
# trajets planifiés par le planificateur de référence (même algorithme que profil_vitesse.dart)
python3 "$ici/cas_essai.py" > "$tmp/cas.txt"
g++ -std=c++17 -O1 -Wall -Wno-unused-function -Wno-unused-variable -I"$tmp" -o "$tmp/essai_mouvement" "$ici/essai_mouvement.cpp"
"$tmp/essai_mouvement" "$tmp"
