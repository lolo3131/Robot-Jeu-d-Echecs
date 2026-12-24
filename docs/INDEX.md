# Échiquier connecté ECHECS : quel document fait foi (état au 23/12/2026)

Mécanique en rév. O.11.x (jusqu'à O.11.22, 11/12), électronique en V1 (23/12), cases de **51 × 51 × 2,25 mm** reçues le 18/12 (noyer et érable). Les anciennes révisions (O.3 à O.10, N.3 à N.6, cases de 42 mm) sont archivées hors du dépôt.

| Sujet | Document qui fait foi |
|---|---|
| Mécanique (rév. O.11.22) | `mecanique/notes/mecanique_revO11.md` ; générateur `mecanique/sources/revO11.py` ; plateaux d'impression `mecanique/impression_O11/` ; orientation des moteurs à gauche du joueur : `docs/orientation_moteurs_gauche_1412.md` |
| Électronique (V1) | dossier PDF `electronique/electronique.pdf` ; scripts du dossier `electronique/sources/dossier/` ; notes de la rév. N.8 `electronique/notes/cablage_electrique_revN8.md` ; alimentation 5 V par MP1584 : `electronique/notes/alim_5V_mp1584_1312.md` ; montage de l'alimentation et des drivers : `electronique/notes/montage_alimentation_drivers.md` |
| **Détection des pièces : rainurage du plateau, ampoules reed, diodes, sens du bois** | **`docs/rainurage_detection_1712.md`** (mis à jour le 18/12 : cases de 2,25 mm, contreplaqué 5 plis, ampoules reçues, fil de cuivre nu, vernis) |
| LED et retour utilisateur | `electronique/notes/modes_led_1212.md` |
| Dépannage de l'électroaimant | `electronique/notes/depannage_electroaimant_1212.md` |
| Bouton logo (marche / arrêt) | `bouton_logo/notes/bouton_logo_1712.md` |
| Pièces d'échecs Art déco (v10) | `pieces_echecs/notes/pieces_echecs_art_deco_1712.md` |
| Coins, pinces et baguettes du caisson (Art déco) | `coins_pinces_baguettes/notes/baguettes_coins_pinces_1612.md` ; `coins_pinces_baguettes/notes/baguettes_art_deco_1512.md` ; `docs/pieds_butee_interieure_1512.md` |
| Vitesse de déplacement des pièces | `docs/profil_vitesse_pieces_1512.md` |
| Dimensions et calibration (cases de 50, à reprendre à 51 mm) | `docs/dimensions_cases50_1312.md` ; `docs/calibration_cases50_1312.md` |
| Appli compagnon et firmware | `docs/appli_compagnon_ECHECS.md` ; sources `app/` et `firmware/` (firmware 0.2.14) |

## Ajouts au 23/12/2026
Le code (application et firmware) est fonctionnel au 23/12 ; les mentions « pas compilé » ou « pas essayé » des notes datent de leur écriture.

| Sujet | Document |
|---|---|
| Câblage « 8 et 8 » de l'ESP32 (remplace la rév. N.8 pour les rangées et le shield) | `electronique/notes/cablage_8et8_2012.md`, `docs/schemas/electronique_brochage.svg` |
| Cerveau du jeu, vérification des coups, évolutions du firmware | `docs/verification_arrivee_2312.md` |
| Calibrage des 4 coins mémorisé dans l'ESP32 | `docs/calibrage_esp32_2312.md` |
| Application Android | `docs/appli_android_v1_2312.md` |
| Logo « ECHECS » | `docs/logo_ECHECS_2312.md`, `logo/` |
| Bride de la prise d'alimentation | `electronique/notes/bride_J1_v3.md` |
| Pièces montées (cale d'aimant, coins, bride) | `docs/montage_2312.md` |
| Aimants des pièces, puissance de l'électroaimant, calibrage | `docs/aimants_calibrage_2312.md` |

## Ce qui change avec les cases de 51 mm (18/12), à reporter dans les documents et le code
- pas de la grille : 51 mm au lieu de 50 ; centres de cases de 25,5 à 382,5 mm, course de 357 mm entre les rangées 1 et 8 ; le firmware et la calibration de l'appli sont encore calés sur 25 → 375 ;
- échiquier de 8 × 51 = 408 mm au lieu de 400 : hors tout 650 × 500, bordures, zones d'attente, rails (548 et 428) et poutre à confirmer ;
- hauteur au-dessus de l'électroaimant : plateau 5 + cases 2,25 = 7,25 mm (marge de 1,75 à 2,75 mm, au lieu de 2 à 3 mm) ;
- ampoules reed : reçues le 18/12 (sachets de 25), à mesurer et trier avant rainurage ;
- l'embase J1 imprimée est remplacée par une prise femelle achetée.

## Périmé
- L'implantation de la matrice de l'ancien câblage rév. L (rainure 16 × 2,8 × 2,2 dans un support en bouleau de 3 mm, nappe au pas de 1,27, cases de 55 mm) est remplacée par `docs/rainurage_detection_1712.md` ; le brochage ESP32 de la rév. L l'est aussi (rév. N.8).
- Les PDF des rév. E et F (01/11/2026) décrivaient l'ancienne version à caméra, Raspberry Pi Zero 2 W, marqueurs ArUco, cases de 55 mm, pièces Ø 25, Uno et GRBL avec micro-servo, potence repliable, plateau en vinyle sur HDF. Ils sont remplacés par `docs/dossier_echiquier_2026-12-18.pdf`. Seul le schéma de l'électroaimant y restait juste.
- `docs/accessoire_traceur.md` : accessoire abandonné le 01/12.
