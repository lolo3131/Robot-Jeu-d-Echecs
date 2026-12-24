# Montage, étape 2 « Alimentation et drivers » + firmware 0.1.2 / 0.1.3 (06/12/2026) + étape 4 « LED » et firmware 0.1.4 à 0.1.6 (validée le 07/12)

Complète claude/appli_compagnon_ECHECS.md.

## Câblage ESP32 → CNC shield (vérifié sur photos le 06/12)
- Boîtier Dupont 1 × 8 sur JD 8…15 (broches D5 … 3V3 de l'ESP32).
- Côté shield, bloc STEP/DIR du dessus (à côté du bouton RST) : rangée côté étiquettes = STEP et « 5V », rangée du fond = DIR et GND. Cavalier EN–GND en place.
- Fins de course : fil de l'ESP32 sur X+ et Y+ (même signal D9 / D10 que X− et Y−), contacts sur X− et Y−.

| ESP32 | Fil | Shield |
|---|---|---|
| D5 | bleu | X.STEP (moteur A) |
| D17 | vert | Y.STEP (moteur B) |
| D16 | noir | X+ (fin de course X) |
| D4 | blanc | Y+ (fin de course Y) |
| D2 | gris | X.DIR |
| D15 | lavande | Y.DIR |
| GND | vert | GND |
| 3V3 | bleu | « 5V » |

À confirmer au multimètre : GND ↔ « − » du bornier 12–36 V ; X.STEP ↔ 7e broche du driver X ; X+ ↔ X− et Y+ ↔ Y−.

## LED de retour : 8 WS2812B au lieu de 2 (câblage final du 07/12)
- Données de **TX0 (GPIO 1)** sur DIN de la LED 1 ; + et − sur le **5 V du câble USB du module CPT**, masse commune avec l'ESP32.
- **Diode en série sur le + obligatoire** (1N4007 ou 1N4148, bague côté LED) : VDD ≈ 4,2 V → seuil haut de DIN ≈ 2,9 V < 3,3 V. R3 330 Ω côté LED conseillée sur les données.
- Leçon de l'essai du 06/12 : **sans la diode** (LED en 5 V, signal 3,3 V en direct), le ruban lisait mal les données — couleurs et LED décalées de façon apparemment régulière en 0.1.4 et 0.1.5 (16 bits « parasites »), puis différemment en 0.1.6 → ce n'était pas un défaut du firmware. Avec la diode : test complet réussi le 07/12.
- Ordre des canaux du ruban : **G, R, B** (standard WS2812B).

## Firmware
- **0.1.2** (06/12) : brochage N.8 (STEP A 5, STEP B 17, DIR A 2, DIR B 15 ; FDC X 16, Y 4 en tirage interne, contacts C + NC : `FDC?` = 1 au niveau haut, donc « déclenché » tant qu'aucun contact n'est branché). Ordres de test : `BRUT?`, `SORTIE STEPA|STEPB|DIRA|DIRB|TOUT 0|1`, `SORTIES?`, `PAS A|B n [µs]`. DIR A allume aussi la LED bleue « D2 » de la carte.
- **Première mise à jour sans fil (OTA) réussie** : 06/12, 1 175 ko en 28,9 s.
- **0.1.3** (compilée, chargée par OTA en 28,5 s) : `PAS A|B ±n [µs]` (signe = DIR, + met DIR à 1 ; demi-période 500 µs par défaut = 1 000 pas/s) ; `EN 0|1` → `OK EN v` (sans effet). 1/16 de pas : 3 200 pas par tour, 800 pas = un quart de tour. Pas encore de `STOP` ni de `MAG` (le bouton Arrêter de l'atelier reçoit « ERR commande inconnue ») : à ajouter en 0.2.
- **0.1.4** (06/12) : 8 WS2812B sur GPIO 1 par le RMT (10 MHz), LED éteintes dès le début de `setup()`. Ordres `LED n r g b` (n = 1..8, 0 = toutes ; 0..255 ramené au plafond) → `OK LED n r g b` ; `LEDS?` → `LEDS <nb> <plafond %>`. **Plus de `Serial`** (journal muet, TX0 pris par les LED) : plus aucun message sur l'USB, le téléversement USB reste possible. Sauvegarde de la 0.1.3 : `firmware/echecs_esp32_0.1.3.ino.sauve`.
- **0.1.5** (OTA) : plafond 26/255 = **10 %** (≈ 50 mA au plus pour 8 LED en blanc) ; **LED 1 verte** à la fin de `setup()` (firmware démarré, annonce Bluetooth lancée). (Son passage à l'ordre R, G, B était une fausse piste, annulé en 0.1.6.)
- **0.1.6** (compilée, OTA en 31,3 s ; version en service) : ordre G, R, B ; chaque trame précédée de 300 µs à 0 (2 symboles RMT) ; trame entière en mémoire RMT (`RMT_MEM_NUM_BLOCKS_4`, 256 symboles ≥ 194), sans recharge sous interruption pendant le Bluetooth.

## Étape 2 du Montage (montage.dart, réécrite le 06/12)
Consignes :
1. Tout hors tension, moteurs débranchés.
2. Chaque DRV8825 : sens (EN sur EN), radiateur, cavalier M2 seul ; cavalier EN–GND.
3. Sous tension : bornier du shield = tension du bus (≈ 17 V avec le bloc Dell), « 5V » = 3,3 V ; rien ne chauffe après 30 s.
4. Vref sous tension, sans moteur : 0,35 V (≈ 0,7 A), jamais plus de 0,5 V.
5. Hors tension (attendre 10 s) : moteur A (droite) sur l'embase X, B (gauche) sur l'embase Y. Jamais de branchement sous tension.
6. Chariot au milieu (courroies montées).
7. Remettre sous tension, se reconnecter, firmware ≥ 0.1.3.
8. Lancer le test, main près de S1.

Test : version ≥ 0.1.3 ; question « maintien » ; pour A puis B : `PAS x 800`, question (quart de tour régulier ?), `PAS x -800`, question (retour ?) ; question échauffement après 1 min. Notes de diagnostic : vibre sans tourner → paires de bobines ; angle faux → cavaliers M0 M1 M2 ; rien → STEP, Vref, embase ; pas de retour → DIR ou pas perdus.

### Résultat réel (06/12)
- Premier allumage avec moteurs : les 2 moteurs vibraient et sifflaient sans tourner, ESP32 invisible en Bluetooth. Cause : **Vref non réglé** (potentiomètres d'usine). Après réglage à 0,35 V : plus de bruit, ESP32 démarre normalement.
- **Étape 2 validée** : maintien, quart de tour aller-retour de A puis de B, échauffement OK. Un premier essai avait échoué parce que le bouton Arrêter envoie STOP et MAG, que la 0.1.3 refuse, et que `_pas` prenait n'importe quel ERR pour un refus : filtre corrigé (`ERR PAS` seulement).

## Étape 3 « Fins de course » (adaptée le 06/12 au câblage N.8) — validée
- Consignes : micro-rupteurs en **C + NC** sur X− et Y− (signal + GND), fil ESP32 sur X+ et Y+, test lancé sans rien toucher.
- Test : contrôle d'abord le repos (`FDC 0 0` attendu ; un 1 au repos → contact débranché, câblé en C + NO, ou X+/Y+ non relié à X−/Y−), puis attend 30 s un appui sur X puis sur Y (1 = déclenché). Contrôle du repos sauté avec l'échiquier simulé.

## Étape 4 « LED de retour (8 × WS2812B) » (id `leds`) — validée le 07/12
Le Montage passe à **12 étapes** (origine devient la 5).
- Consignes : sens du ruban (flèche DIN → DOUT, LED 1 = DIN libre) ; TX0 (GPIO 1, JD 3) → DIN, fil court (R3 330 Ω conseillée) ; + et − sur le 5 V USB du module CPT **avec diode en série sur le + (obligatoire)**, masse commune ; firmware ≥ 0.1.6 ; à la mise sous tension seule la LED 1 s'allume, en vert.
- Test : version ≥ 0.1.6 (sauf simulé), `LEDS?` = 8 ; les 8 LED en rouge, vert, bleu (question à chaque couleur ; si non : « LED 1 allumée ? ») ; puis une LED blanche court de 1 à 8 deux fois (400 ms par LED), question ordre / nombre ; à la fin, tout éteint puis LED 1 remise en vert, même en cas d'erreur.
- Simulateur : `LED …` → `OK LED …`, `LEDS?` → `LEDS 8 10`.

## Atelier : bouton Arrêter du Montage (corrigé le 06/12)
- Avant : il répondait « Non » à la question affichée → faux diagnostics (ex. « Aucune LED »). Maintenant `Montage.annuler()` : le test s'interrompt sans conclure, l'étape revient « à faire » avec la note « test arrêté ».

## Divers
- Simulateur : `PAS` accepté (`OK PAS …`) sans bouger le chariot.
- montage.json : étapes 2 à 5 remises « à faire » le 06/12 (elles n'avaient été validées qu'en simulé) ; 2, 3 et 4 validées en réel les 06–07/12.
- Atelier : ligne de boutons du module Liaison passée en `Wrap` (débordement de 227 px dans un panneau de 550 px).
- Pilotage : `connecter {"nom": "ECHECS"}` prend l'échiquier simulé (« ECHECS (simulé) ») ; pour le vrai, passer son `id` (vu dans `etat` → `appareils_vus`).
- Liaison BLE : déconnexions spontanées encore vues le 06/12, à traiter en 0.2 (intervalle de connexion, délai de supervision).
