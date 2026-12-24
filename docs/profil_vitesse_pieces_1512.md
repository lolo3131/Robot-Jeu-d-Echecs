# Profil de vitesse des pièces (15/12) — firmware 0.2.7 + app

## Principe
Pièce glissée par l'électroaimant : plus de vitesse constante.
- départ en douceur (accélération), pointe d'autant plus haute que la ligne droite est longue ;
- ralentissement avant chaque virage selon l'angle (méthode « junction deviation » façon GRBL) ;
- pas d'arrêt aux sommets : le firmware enchaîne les segments (inertie → gomme les aspérités).

## Firmware 0.2.7
`MOVE x y [v [vs [a]]]` : v = vitesse de pointe (mm/s), vs = vitesse de sortie (0 = arrêt ; > 5 = enchaîne sur le MOVE suivant), a = accélération (défaut 400, bornes 20–2000).
- File de 4 segments, un `OK MOVE` par segment. 1er segment avec vs > 5 : attend le MOVE suivant 400 ms max.
- Ancienne syntaxe (3 paramètres) inchangée : trapèze 5 → v → 5 mm/s.
- Firmware 0.2.6 : ignore vs et a → arrêt à chaque virage, mais fonctionne.
- Tests hôte (`firmware/essais/lancer.sh`) : 247 contrôles, 0 échec (arrivée exacte, durées, vitesses de jonction, STOP, FDC).

## App (Flutter)
- `lib/atelier/profil_vitesse.dart` : planificateur ; test `test/profil_vitesse_test.dart`.
- Réglages (profil.json) : `profil_vitesse` (true), `vitesse_charge_max` 60 mm/s, `accel_charge` 120 mm/s², `deviation_virage` 0,8 mm. Panneau Mouvement : interrupteur + 3 curseurs. Pilote : `mvt_profil_vitesse`.
- Vitesses de virage (0,8 mm, 120 mm/s²) : 45° → 34 mm/s, 90° → 15, 135° → 8, demi-tour → 5.
- Trajets de plus de 12 segments : arrêt forcé tous les 12.

## À faire / vigilance
- Dart non compilé côté Claude : lancer `flutter analyze` et `flutter test test/profil_vitesse_test.dart`.
- Flasher 0.2.7 puis essais réels ; jeu réel entre pièces voisines ≈ 2,5 mm → garder des vitesses de virage prudentes.
