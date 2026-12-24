# Câblage « 8 et 8 » de l'ESP32 (20/12/2026)

Remplace le brochage de la rév. N.8 (claude/cablage_electrique_revN8.md) pour les rangées et les fils du shield. La carte et les colonnes ne changent pas. L’auteur a câblé ce plan le 20/12.

## Pourquoi
Chaque nappe se branche sur une prise 1×8 d'un seul bloc : colonnes sur la barrette gauche, rangées sur la barrette droite. Avant, les rangées étaient éparpillées sur 3 morceaux (1-2-3 en bas, 4-5-6 et 7-8 en haut). « Tout du même côté » est impossible (12 et 13 GPIO contigus pour 16 fils).

## Brochage
Barrette gauche (EN, 36, 39, 34, 35, 32, 33, 25, 26, 27, 14, 12, 13, GND, VIN) et droite (23, 22, TX0, RX0, 21, 19, 18, 5, 17, 16, 4, 2, 15, GND, 3V3), lignes 1 à 15 depuis l'antenne.

| Signal | GPIO | Ligne |
|---|---|---|
| Colonnes a à h | 26, 25, 33, 32, 35, 34, 39, 36 (nappe en sens inverse, corrigé en 0.2.10) | gauche 9 à 2 : a sur la ligne 9, h sur la ligne 2 |
| Rangées 1 à 8 | 21, 19, 18, 5, 17, 16, 4, 2 | droite 5 à 12 |
| STEP A (shield D2) | 23 (avant 5) | droite 1 |
| STEP B (shield D3) | 22 (avant 17) | droite 2 |
| DIR A (shield D5) | 13 (avant 2) | gauche 13 |
| DIR B (shield D6) | 15 (inchangé) | droite 13 |
| X− (shield D9) | 27 (avant 16) | gauche 10 |
| Y− (shield D10) | 14 (avant 4) | gauche 11 |
| PWM électroaimant | 12 (inchangé) | gauche 12 |
| Données LED | TX0 = GPIO 1 (inchangé) | droite 3 |
| GND, 3V3 du shield | inchangés | droite 14, 15 |

RX0 (droite 4) reste libre. Fil rouge de la nappe des rangées côté antenne : rangée 1 sur la ligne 5 de la barrette droite. Nappe des colonnes : le connecteur ne se retourne pas ; au premier essai (20/12) les colonnes étaient inversées (a↔h, b↔g…), donc la colonne a est sur la ligne 9 (GPIO 26) et la colonne h sur la ligne 2 (GPIO 36).

## Incident du 23/12 au remontage (résolu) : HOME en échec sur X−
- Symptômes : `ERR HOME X- reste appuye` (`apres recul`) ; au recul, le chariot bougeait sur Y au lieu de X.
- Cause : X.DIR était sur D12 (commande de l'électroaimant) au lieu de D13, dans le boîtier partagé avec X− et Y−. Le moteur A ne changeait pas de sens.
- Remède : prise modifiée, X.DIR sur D13 ; brochage et firmware 0.2.10 inchangés (électroaimant sur D12). « Tout fonctionne » (l’auteur).
- Repère pour la suite : si un recul part à 90°, contrôler d'abord les deux fils DIR.

## Firmware 0.2.10 (20/12/2026, après le premier essai)
- Seul changement : BROCHES_COLONNES = {26, 25, 33, 32, 35, 34, 39, 36} (colonnes a à h).
- Tirage : par broche et non plus par indice. Les broches 34 à 39 (colonnes e à h) sont des entrées seules avec tirage externe, les autres (a à d) ont le tirage interne.
- Essais sur ordinateur repassés : 24 + 247 contrôles, 0 échec. Compilé par l'atelier (1205 Ko, binaire contenant « 0.2.10 »). Téléversement par l’auteur.
- Avant modification sauvegardé dans `atelier/sauve_2012c/`.
- Téléversé par l’auteur le 20/12 ; test des 64 cases : 63 validées au premier passage, colonnes dans le bon ordre.

## Incidents du 20/12 (résolus)
- f8 restait fermée (rangée 8 × colonne f) malgré une ampoule neuve : défaut dans la branche de la case, résolu en ressoudant la liaison ampoule-diode (mauvais contact). Aucun défaut sur la carte de l'ESP (le défaut disparaissait en débranchant l'une ou l'autre nappe).
- Colonne c entière lue fermée après l'intervention sur f8 : fuite sur le plateau, apparue pendant la manipulation ; résolue par l’auteur (cause non précisée).
- Rangée 8 : après avoir collé les nappes à la colle chaude, passer l'aimant sur a8 à d8 faisait apparaître la colonne entière fermée (e8 à h8 normales). Cause probable : fuite ou couplage sur la rangée 8 (GPIO 2) qui écrase le tirage interne de 45 kΩ des colonnes a à d (GPIO 26, 25, 33, 32), mais pas le tirage externe de 10 kΩ de e à h. Remède : 4 résistances de 10 kΩ ajoutées entre le 3,3 V et les colonnes a à d (lignes 6 à 9 du support gauche), comme R30 à R33. Résultat : « tout marche mieux » (l’auteur). La fuite elle-même n'a pas été localisée (mesures en continuité sans résultat ; mesure en Ω non faite).
- Pour diagnostiquer : l'atelier sert de détecteur (page Cases) ; débrancher une nappe isole ESP / plateau ; une fuite résistive ne bippe pas en continuité (mesurer en Ω).

## Firmware 0.2.9 (colonnes dans l'ordre d'origine, remplacé par 0.2.10)
- Constantes : BROCHE_STEP_A 23, BROCHE_STEP_B 22, BROCHE_DIR_A 13, BROCHE_DIR_B 15, BROCHE_FDC_X 27, BROCHE_FDC_Y 14.
- Nouvelle lecture de la matrice (absente avant) : rangées en drain ouvert, une seule à 0 à la fois, 60 µs d'attente, lecture toutes les 50 ms, anti-rebond sur 3 lectures identiques.
- `CASES?` répond `CASES` + 64 bits en 16 chiffres hexadécimaux (bit n = colonne n % 8, rangée n / 8, codage de Geometrie.versHex) ; `CASES` part aussi tout seul à chaque changement.
- Essais sur ordinateur : `firmware/essais/lancer_cases.sh` (brochage, codage, anti-rebond : 24 contrôles) et `lancer.sh` (mouvement : 247 contrôles), tous passés. Compilation ESP32 faite par l'atelier : 1205 Ko.
- Pas encore téléversé sur la carte, pas encore essayé sur le matériel.

## Atelier et appli Android
- Atelier : panneau Contacts, broches affichées 27 (X−) et 14 (Y−). À relancer avec `R`.
- Appli Android : aucune broche dans son code, rien à changer ; elle reçoit `CASES` du firmware.
- Originaux sauvegardés dans `atelier/sauve_2012a/` (firmware et panneau_contacts.dart).

## Points de vigilance
- GPIO 2 (rangée 8) est une broche de démarrage : une pièce sur le plateau peut la tenir à 1 pendant un téléversement par USB. Retirer les pièces avant un téléversement par câble ; la mise à jour sans fil (OTA) n'est pas concernée.
- La LED bleue D2 du module est sur GPIO 2 : elle peut vaciller très légèrement au balayage.
- À refaire au premier essai : étape Montage « Fins de course » (X−, Y− sur 27 et 14), moteurs (sens DIR A et DIR B), puis test des 64 cases.
