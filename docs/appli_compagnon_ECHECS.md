# Appli compagnon ECHECS : architecture, atelier Mac, firmware ESP32 (29/11/2026 ; essai réel du 06/12/2026)

## Principe (validé définitivement par l’auteur le 29/11/2026)
- **Le cerveau est dans l'appli.** L'ESP32 n'est qu'un périphérique :
  - génération des pas X/Y ;
  - PWM de l'électroaimant (et pression du stylo) ;
  - lecture brute des 64 ampoules reed ;
  - fins de course ;
  - sécurités (liaison perdue → arrêt et aimant coupé).
- **L'appli fait tout le reste** : règles, interprétation des cases, Stockfish, lichess (API Board), commande vocale, trajets avec évitement des pièces, planification, conversion des dessins du traceur, calibrations.
- **Électronique rév. N** (voir claude/cablage_electrique_revN.md et l'artifact « Électronique rév. N ») :
  - plus d'Arduino Uno ni de GRBL : le CNC shield V3 porte les 2 DRV8825, pilotés directement par l'ESP32 ;
  - plus d'alimentation commandée (simple interrupteur) ;
  - firmware ESP32 minimal en Bluetooth LE.
- **Brochage retenu (carte 30 broches)** :
  - STEP X 16, STEP Y 17, DIR X 2, DIR Y 15, PWM électroaimant 12 ;
  - fin de course X− 4, Y− 39 (+10 kΩ vers 3,3 V) ;
  - pas de broche EN : cavalier EN–GND sur le shield, drivers toujours actifs ;
  - rangées et colonnes de la matrice inchangées ;
  - rail « 5 V » du shield alimenté en 3,3 V.
  - **Attention rév. N.8** : brochage changé (STEP A 5, STEP B 17, DIR A 2, DIR B 15, X− 16, Y− 4, LED sur TX0 ; 39 = colonne b). Voir claude/n8_board.py. Le firmware 0.2 doit suivre la N.8.
- **Mode « traducteur » chess.com** : l'ESP32 imite un échiquier Millennium (protocole ChessLink) sans connaître les règles.
  - Il transmet à l'appli les LED demandées par chess.com et renvoie à chess.com la position fournie par l'appli.
  - À valider par un essai sur ESP32 nu (Chess for Android puis chess.com).
  - Contrainte : appli Android native avec service au premier plan.

## Nom et logo
- **ECHECS** : Esprit Calme, Humain, Endurant, Conquérant, Stratège. Logo : heaume Q1f. Voir claude/identite_visuelle_ECHECS.md.

## Environnement de développement (installé le 29/11/2026)
- **Matériel et outils** : MacBook Air (Apple Silicon), Flutter 3.50.1 (Homebrew), Android Studio, Xcode, CocoaPods, arduino-cli (Homebrew).
- **Cible principale** : Android. Pas de version Windows.
- **Projet Flutter** : `~/Jeux d'echec/echecs_app`, identifiant fr.laurent.echecs, plateformes android et macos.
  - Paquets : universal_ble 3.4.2, crypto, chess 0.8.1.
  - Sur Android, `main.dart` lance l'appli compagnon (pour l'instant la page « Bonjour Papa ») ; sur macOS, il lance l'atelier.
- **Téléphone** : activer Débogage USB et Installer via USB.
- **APK** : `flutter build apk --release`.
- **Lancer l'atelier** : `cd ~/"Jeux d'echec/echecs_app" && flutter run -d macos`. `r` recharge, `R` relance (nécessaire quand des modules sont ajoutés).
- **Cœur Arduino ESP32 4.0.0 seul** : index réduit `firmware/package_esp32seul_index.json` (outils esp-x32, esptool, mklittlefs, mkspiffs, libs).
  - FQBN : `esp32:esp32:esp32:PartitionScheme=min_spiffs,UploadSpeed=115200`.
  - **Téléversement USB à 115 200 bauds obligatoire** (06/12) : à 921 600 (défaut), esptool échoue avec « Unable to verify flash chip connection » (CH340 sous macOS). Constante `fqbn` de `outils_firmware.dart` corrigée le 06/12 ; prise en compte à la prochaine compilation de l'atelier (la version compilée `build/.../Debug/ECHECS Atelier.app` date du 29/11).
  - Commande manuelle : `arduino-cli upload -p /dev/cu.usbserial-10 --fqbn esp32:esp32:esp32:PartitionScheme=min_spiffs,UploadSpeed=115200 --input-dir build echecs_esp32` (depuis `~/Jeux d'echec/firmware`), ≈ 80 s.
  - Port USB de la carte ESP32 : `/dev/cu.usbserial-10`.
  - Le cœur 4.0 a une nouvelle API Bluetooth (`BLE.h`, objets « poignées ») ; l'ancienne `BLEDevice.h` n'existe plus.
- **Stockfish** : installé (`/opt/homebrew/bin/stockfish`).

## Protocole appli ↔ ESP32 (v0, lignes de texte)
- **Liaison BLE, service UART Nordic** : 6e400001-…, RX …02 (écrit par l'appli), TX …03 (notifié), données OTA …04. Suffixe commun `-b5a3-f393-e0a9-e50e24dcca9e`.
- **Ordres** :
  - `PING n` → `PONG n`
  - `ID?` → `ID ECHECS <version> <date>`
  - `HOME` → `OK HOME` ; obligatoire avant tout MOVE
  - `MOVE x y [v]` → `POS x y` pendant le trajet, puis `OK MOVE x y` (mm, origine au coin de a1)
  - `MAG p` (0–100) → `OK MAG p`
  - `EN 0|1` → `OK EN` (sans effet en rév. N : drivers toujours actifs)
  - `POS?` → `POS x y`
  - `CASES?` → `CASES` + 16 caractères hexa (a1 = bit 0, h8 en tête)
  - `FDC?` → `FDC x y` (1 = appuyé)
  - `STOP` → `OK STOP`
  - `OTA BEGIN taille md5` / `OTA END` / `OTA ABORT`, avec `OTA ACK n` tous les 4 ko
- **Événements spontanés** : `CASES` à chaque changement, `POS` toutes les 100 ms pendant un trajet.
- **Géométrie** :
  - cases de 55 mm ;
  - rangements en colonnes f = −2, −1 (blancs, à gauche) et 8, 9 (noirs, à droite) ;
  - course x −110 … 550, y 0 … 440 mm.

## Firmware ESP32 (`~/Jeux d'echec/firmware/echecs_esp32/echecs_esp32.ino`)
- **Version 0.1.1 (29/11)** : nouvelle API Bluetooth du cœur ESP32 4.0 (`BLE.h`).
  - Ordres disponibles : PING, ID?, FDC? (GPIO 4 et 39, brochage rév. N : réponse sans signification en N.8) et la mise à jour OTA (tampon circulaire, contrôle md5, redémarrage).
  - Compile sans erreur : 1 173 ko, emplacement de 1,9 Mo.
  - **Essai réel du 06/12/2026, sur la carte N.8 alimentée par le bloc Dell** : téléversement USB OK à 115 200 bauds ; annonce BLE « ECHECS » vue par l'atelier (RSSI ≈ −65 à −72 dBm) ; connexion, `ID?` → `ID ECHECS 0.1.1 Nov 29 2026`, 5/5 PING (latence moyenne ≈ 420 ms, 150 à 810 ms), `FDC?` → `FDC 0 0`. MTU 23. Déconnexion spontanée ensuite (code 0x08, délai de supervision dépassé) : à surveiller.
- **À faire en 0.2** : brochage N.8, HOME, MOVE, MAG (PWM 20 kHz plafonnée à 68 %), POS?, CASES, STOP, sécurité de perte de liaison ; demander un MTU plus grand (OTA) et un intervalle de connexion court (latence). Mode traducteur ChessLink plus tard.

## Atelier Mac « ECHECS Atelier » (`lib/atelier/`)
Exigence : **tout est pilotable par Claude**. Bac à sable macOS désactivé, Bluetooth autorisé. Interface en mode sombre. Le panneau du module et le journal se redimensionnent et s'échangent, à l'horizontale ou à la verticale.

| Module | Contenu | État |
|---|---|---|
| Liaison | recherche, connexion, RSSI, temps de réponse, filtre ECHECS | testé en simulé (29/11) et avec l'ESP32 réel (06/12) |
| Échiquier simulé | ESP32 simulé parlant le protocole v0 ; plateau à poser, retirer, déplacer | testé |
| Firmware | outils, compilation, téléversement USB, mise à jour BLE (OTA) | compilation OK ; USB OK en manuel à 115 200 bauds (06/12), atelier corrigé à recompiler ; OTA à essayer |
| Mouvement | origine, déplacement manuel, aller à une case, vitesse, calibration a1/h8 (refusée hors 55 mm ± 6 %), répétabilité, vue de la trajectoire avec la mécanique XY rév. M, **pièces simulées et évitement** (clic pièce puis case d'arrivée, socles Ø 25 mm par défaut) | testé |
| Électroaimant | puissance, prise / maintien / lâcher, impulsion, cycle, banc de force par type de pièce, échauffement, vue de dessus de la machine | testé (pion : 50 % mini → 60 % conseillé) |
| Cerveau du jeu | partie, coups légaux, saisie SAN / UCI / français, FEN / PGN, Stockfish, planification avec évitement et rangements, détection des coups joués à la main | testé |
| Cases | 64 cases en direct, test des 64 cases, compteurs et rebonds, diagnostic de la matrice (rangée ou colonne à la masse ou coupée, fantômes), journal des changements | testé (64/64 en simulé) |
| Montage | 11 étapes de mise en service avec tests et questions Oui / Non, avancement mémorisé (`atelier/montage.json`) | testé en simulé |
| Journal | trames, pilotage, erreurs ; puce **ChessLink** : trames du mode traducteur avec chess.com simulé (V/v, W/w, S/s, L/l, X/x avec octet de contrôle) | ajouté 29/11, pas encore vérifié en partie |

- **Pilotage par fichiers** dans `~/Jeux d'echec/atelier/pilote/` :
  - Claude dépose `commande-<id>.json` ;
  - l'atelier répond dans `reponse-<id>.json`, écrit d'un coup ;
  - la commande est ensuite renommée en `traitee-<id>.json`.
  - Utilisé le 06/12 depuis une session cloud (shell Linux sur le Mac + atelier lancé en arrière-plan) : fw_ports, fw_compiler, fw_televerser, rechercher, connecter, ping, envoyer, rssi.
- **État et réglages** :
  - `atelier/etat.json` : état complet, rafraîchi chaque seconde ;
  - `atelier/journal.log` : journal ;
  - `atelier/profil.json` : vitesse, calibration, puissances, socles ;
  - `atelier/disposition.json` : disposition des panneaux.
- **Familles de commandes** :
  - liaison et journal (etat, rechercher, connecter, ping, envoyer, journal, afficher, disposition) ;
  - simulateur (`sim_*`), firmware (`fw_*`), mouvement (`mvt_*`, calib) ;
  - aimant (mag, mag_banc), évitement (`iti_*`), jeu (`jeu_*`, stockfish_installer) ;
  - cases (`cases_*`), montage (`montage_*`), chesslink.
- **Test complet du 29/11 (≈ 70 commandes)** : 8 défauts trouvés et corrigés.
  - coup Cf3 joué tout seul après « Nouvelle partie » ;
  - STOP qui bloquait les déplacements suivants ;
  - calibration trop tolérante ;
  - débordement de l'en-tête de la vue Trajectoire ;
  - 3 tests du Montage ;
  - réponses du pilotage lues à moitié écrites.

## Reste à faire
1. Essais avec l'ESP32 réel : ~~téléversement USB~~ et ~~liaison BLE~~ faits le 06/12 ; reste OTA, étapes 1 et 3 du Montage, recompiler l'atelier (fqbn à 115 200 bauds).
2. Firmware 0.2 sur le brochage **N.8** : moteurs, électroaimant, matrice, LED, sécurités. Mettre la nomenclature à jour.
3. Appli Android : partie, voix, lichess, mode traducteur chess.com (essai ChessLink sur ESP32 nu).
4. Fonctions d'atelier non faites : terminal brut, scénarios, espion chess.com réel, traceur, auto-test, journal CSV.
