# Calibrage des 4 coins mémorisé dans l'ESP32 (23/12/2026)

Remplace la remarque de `appli_android_v1_2312.md` selon laquelle un calibrage fait sur le Mac n'est pas reporté sur le téléphone (vrai tant que les applis n'ont pas été relancées / réinstallées).

## Fonctionnement
- Firmware 0.2.14 : `COINS?` -> `COINS a1x a1y h1x h1y a8x a8y h8x h8y` ou `COINS AUCUN` ; `COINS <8 valeurs>` -> `OK COINS` (Preferences « echecs », clé `coins`).
- Atelier Mac et appli Android lisent les coins à chaque connexion et les envoient à chaque coin modifié. L'ESP32 fait foi.
- ESP32 sans calibrage : seul l'atelier envoie le sien (4 coins mesurés). Le téléphone ne fait que lire.
- `profil.json` reste la copie locale.

## Fichiers modifiés
Firmware `echecs_esp32.ino` ; `profil.dart`, `liaison.dart`, `atelier_app.dart`, `simulateur.dart`, `mobile/controleur.dart`. Originaux : `atelier/sauve_2312_coins/`.

## État
- Firmware compilé et envoyé par Bluetooth ; l'échiquier annonce 0.2.14.
- Code Dart écrit mais **pas encore compilé ni essayé** : relancer l'atelier (`R`), réinstaller l'appli Android, puis vérifier dans le journal la ligne `COINS ...` après connexion.
