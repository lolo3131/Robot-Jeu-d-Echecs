# Calibration sur les cases de 50 mm (13/12/2026)

## Fait
- Firmware **0.2.3** téléversé par OTA (36 s). Sauvegarde : `firmware/echecs_esp32_0.2.2.ino.sauve`.
  - recherche HOME : X 420, Y **500** mm ; rangement après HOME : a1 (25 ; 25).
- En flash : `COURSE 25 375 -25 425`, `ORIGINE 24.25 -25` (théoriques).
- **1er HOME : OK** (6,6 s), chariot rangé à (25 ; 25).
- Atelier recompilé (grille 50 mm). Sauvegardes : `atelier/sauve_1312/`.
- **Coins dans `atelier/profil.json` (relevé)** : a1 (30 ; 25), h1 (375 ; 25), a8 (25 ; 375), h8 (375 ; 375).
- Coins reportés dans `lib/mobile/page_mouvement.dart` (13/12). Sauvegarde : `atelier/sauve_1312/page_mouvement_avant_coins.dart`.

## 14/12 : boutons h1 et a8 dans l'atelier (page Mouvement), pas encore compilé
- Demande de l’auteur : calibrer les 4 coins depuis l'atelier pour corriger l'équerrage imparfait de X et Y.
- `panneau_mouvement.dart` : 4 boutons « Ici = centre de … » disposés comme l'échiquier (a8 h8 / a1 h1), affichage des 4 coins (« non mesuré » si absent), « Valeurs théoriques » passé à la grille de 50 (25 / 375, 4 coins).
- `profil.dart` : `verifierCote` (a1 → h1 ou a8 : 7 cases de 50 mm ± 6 %, moins de 10 mm de travers). Utilisé aussi par la commande pilote `calib` (h1 et a8 n'étaient pas contrôlés).
- L'interpolation bilinéaire sur les 4 coins existait déjà (`centreIndices`, depuis le 11/12) : **c'est l'appli qui corrige, le firmware reçoit des mm.**
- Sauvegardes : `atelier/sauve_1412/` (panneau_mouvement, profil, pilote).
- Non adaptés (écart < 2 mm, sans effet sur le choix de la case) : case sous le clic et `casePlusProche` restent sur a1/h8.

## À faire
1. Compiler et installer sur le téléphone (commande donnée à l’auteur, pas encore confirmée) : `flutter run -d <id-du-téléphone> --release` depuis `echecs_app`.
2. Relancer l'atelier (`R`) pour les nouveaux boutons.
3. Question à l’auteur : déplacer la correction des 4 coins dans le firmware (coins en flash, ordre par case) ?

## Remarques
- La recherche Bluetooth par nom trouve d'abord « ECHECS (simulé) » : connecter par id (`cfb0b3b0-…`).
- Le firmware range toujours le chariot en (25 ; 25) après HOME, a1 calibré est à (30 ; 25).
- Non adapté : `portique.dart` (dessin), pièces prises (ancien bac), `calib_raz` (grille par défaut de 55 mm).
