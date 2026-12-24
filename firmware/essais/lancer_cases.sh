#!/bin/sh
# Essai du bloc MATRICE et du brochage du firmware sur ordinateur (g++ suffit).
# Usage : ./lancer_cases.sh [chemin du .ino]   (par défaut : ../echecs_esp32/echecs_esp32.ino)
set -e
ici="$(cd "$(dirname "$0")" && pwd)"
ino="${1:-$ici/../echecs_esp32/echecs_esp32.ino}"
tmp="$ici/tmp"
mkdir -p "$tmp"
sed -n '/^#define BROCHE_STEP_A/,/^#define FDC_DECLENCHE/p' "$ino" | grep '^#define' > "$tmp/defs_broches.h"
grep -E '^#define (BROCHE_MAG|BROCHE_LED) ' "$ino" >> "$tmp/defs_broches.h"
sed -n '/==== DEBUT MATRICE/,/==== FIN MATRICE/p' "$ino" > "$tmp/matrice.inc"
test -s "$tmp/matrice.inc"
g++ -std=c++17 -O1 -Wall -Wno-unused-function -I"$tmp" -o "$tmp/essai_cases" "$ici/essai_cases.cpp"
"$tmp/essai_cases"
