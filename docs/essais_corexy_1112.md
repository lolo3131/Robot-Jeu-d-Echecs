# Premiers essais moteur sur la mécanique O.11 (11/12/2026)

Firmware 0.1.6, puis 0.1.7 (fins de course), puis **0.2.0** (déplacements), puis **0.2.1** (rangement en a1 après HOME). Ordres envoyés par le pilotage de l'atelier (l'atelier n'a pas de terminal brut). Chariot au milieu, cabestans O.11.22.

## Résultats CoreXY (0.1.6)
- Montage, étape 2 (A ±800, B ±800) relancée sur la mécanique : OK.
- Contrôle CoreXY, 800 pas = un quart de tour = 23,6 mm de fil (rayon 15) :
  - A +800 puis B +800 → **vers la droite**, droit, ≈ 23 mm ;
  - A +800 puis B −800 → **vers l'avant** (côté électronique), droit, ≈ 24 mm ;
  - chaque aller-retour revient pile sur le trait de crayon ; ni fil détendu, ni poutre en biais, ni à-coup.
- Moteur seul (confirmé lentement, `PAS A -800 2000`) : A −800 = gauche + arrière, donc **A + = droite + avant**, **B + = droite + arrière**.

## Convention (appliquée en 0.2.0)
Avec x vers la droite et y vers l'arrière (loin de l'électronique) :
- Δx = (ΔA + ΔB) / 2 ; Δy = (ΔB − ΔA) / 2 ;
- ΔA = Δx − Δy ; ΔB = Δx + Δy (en mm de fil, 33,953 pas par mm au 1/16, cabestan R 15).
- Origine HOME à l'avant gauche (X−, Y−).

## Fins de course : C + NO, firmware 0.1.7
- Avec la 0.1.6, `FDC 1 1` au repos et 0 à l'appui : les 2 micro-rupteurs (X− sur le chariot, Y− sur le pied avant gauche) sont câblés en **C + NO**. Décision de l’auteur : garder ce câblage.
- **0.1.7** (OTA) : `#define FDC_DECLENCHE LOW`. Contrôle : repos `FDC 0 0` ; X− appuyé → `1 0`, Y− appuyé → `0 1`. Sauvegarde : `firmware/echecs_esp32_0.1.6.ino.sauve`.
- Conséquence : un fil coupé se lit « repos », sans alarme → courses maxi de recherche dans HOME (0.2.0).

## Firmware 0.2.0 (compilé, OTA ; sauvegarde de la 0.1.7 : `firmware/echecs_esp32_0.1.7.ino.sauve`)
- Moteurs sur interruption de minuterie à 40 kHz (`timerBegin(1 MHz)`, alarme 25 µs) : Bresenham + rampe trapézoïdale en virgule fixe, registres GPIO directs. Accélération 400 mm/s², départ 5 mm/s, maxi 150 mm/s, défaut 90.
- **HOME** (machine à états, Bluetooth toujours servi) : dégagement si un contact est déjà appuyé ; X− à 25 mm/s (360 mm maxi), recul 3, approche lente 3 mm/s (6 mm maxi), recul 1 ; puis la même chose en Y− (380 mm maxi). Position donnée alors : **ORIGINE** (repère du plateau, coin de a1, cases de 42), 21 ; −15 par défaut. → `OK HOME` + `POS`, ou `ERR HOME <raison>`.
- **MOVE x y [v]** : refusé sans HOME ou hors course (**COURSE 21 … 315 × −15 … 315**, valeurs O.11 par défaut) ; file de 16 ; `POS` toutes les 100 ms ; `OK MOVE x y` à l'arrivée. Une fin de course touchée en reculant arrête tout (`ERR FDC`, HOME requis).
- **STOP** → `OK STOP` + `POS` (l'origine reste valable : les pas sont comptés). **POS?**. **MAG 0** → OK ; MAG > 0 refusé pour l'instant (électroaimant : PWM sur GPIO 12, plafond 68 %, prévu en 0.2.2).
- **COURSE? / COURSE xmin xmax ymin ymax**, **ORIGINE? / ORIGINE x y** : mémorisés en flash (Preferences « echecs »).
- Liaison perdue → arrêt. **PAS** refusé pendant un trajet et annule l'origine.

## Essais 0.2.0
- 1er HOME : X− OK ; en Y, la poutre en biais n'a pas atteint Y− (pied gauche), recherche arrêtée à la course maxi. L’auteur a retendu les fils (poutre contre les 2 pieds avant).
- **HOME OK en 19 s**, arrêt sur les 2 fins de course.
- MOVE à 60 mm/s : (121 ; −15) droite, (121 ; 85) fond, (168 ; 168) diagonale : sens corrects, sans à-coup ni pas perdus.
- **course complète** à 40 mm/s : (21 ; −15) → (315 ; −15) → (315 ; 315) → (21 ; 315) → (168 ; 168) : tout fluide, rien ne touche, quelques mm de marge à chaque coin (l’auteur).

## Marge aux fins de course et recalage
- Constat de l’auteur : plus de marge à droite qu'à gauche, faux déclenchements de X− à gauche.
- `ORIGINE 19.75 -15` (décalage 1,25 mm vers la droite) : (315 ; −15) touche à droite. `ORIGINE 20.25 -15` (0,75 mm) : (21 ; −15), (315 ; −15), (315 ; 315) passent, mais (21 ; 315) déclenche X− (`ERR FDC`). Fenêtre trop étroite : le contact X− dépend de y (poutre légèrement en biais).
- **Décision de l’auteur : solution logicielle**, calibration des 4 coins. **ORIGINE 20.25 −15 est restée en flash.**
- Centres réels mesurés à l'œil, aimant centré (mm, repère plateau) : **a1 (21 ; 21)**, **h1 (313,5 ; 21)**, **a8 (22 ; 315)**, **h8 (313 ; 315)**. Écart par rapport au nominal : jusqu'à −2 mm en x à droite, +1 mm en x à gauche au fond.
- Atelier : `Profil` gagne `h1` et `a8` facultatifs ; `centreIndices` fait une interpolation bilinéaire entre les 4 coins (corrige équerrage et parallaxe) ; commande pilote `calib {"case": "a1"|"h1"|"a8"|"h8"}` (position actuelle) ; `calib_raz` efface h1/a8. Sauvegardes : `atelier/sauve_1112/` (`profil.json.avant4coins`, `profil_apres42.dart`, `pilote.dart`).
- `atelier/profil.json` écrit avec les 4 coins ; atelier recompilé par l’auteur (il affiche bien les 4 coins). Les 4 coins ont été parcourus avec la grille bilinéaire : centrés, sans toucher. Non adaptés : `cases.dart`, `cerveau.dart` (`_coteMm`, conversions inverses), `itineraire.dart`, `portique.dart` : ils utilisent encore a1/h8 seuls (écart < 2 mm). Étape « course » du Montage : passe maintenant par a1, h1, h8, a8 (plus (21 ; 315)).

## Firmware 0.2.1 (12/12, OTA) : rangement en a1 après HOME
- Problème (l’auteur) : après les 2 fins de course le chariot restait collé aux micro-rupteurs ; les vibrations donnaient de fausses détections qui invalidaient le HOME.
- HOME : après Y−, le chariot va se garer en a1 (`PARK_X/Y` = 21 ; 21, 30 mm/s) puis seulement `OK HOME` + `POS`. STOP pendant le rangement garde l'origine. Test : chariot centré en a1 après détection des 2 fins de course. Sauvegarde : `firmware/echecs_esp32_0.2.0.ino.sauve`.

## Appli Android (prototype, 12/12) : `echecs_app/lib/mobile/`
- Mode sombre, page d'accueil (logo heaume + bouton « Mouvement »), page Mouvement : connexion BLE (service UART Nordic), HOME (confirmation), STOP, vitesse, flèches 0,1 / 1 / 10 / 42 mm, échiquier tactile (a1 en bas à gauche, appui = déplacement), raccourcis a1 h1 h8 a8 e4, journal. Grille bilinéaire des 4 coins codée en dur. Téléphone : id `<id-du-téléphone>`, `flutter run -d <id-du-téléphone>`. Non compilé depuis le shell distant : à valider sur le téléphone (permission Bluetooth).

## Nappe du chariot (12/12) : option A retenue
- Nappe continue de 8 conducteurs (pas 1,27, 28 AWG), ≈ 1,2 m, soudée au chariot, fichée en Dupont (barrette 1 × 8) côté électronique ; serre-nappes imprimés au chariot, au bloc droit (quart de tour tranche → plat, ≈ 50 mm) et au fond.
- Conducteurs : électroaimant 2 + 2 (+ bus ≈ 17 V, drain de Q1, doublés), X− 2 (C et NO), 2 de réserve. Pas de servo : le chariot O.11 porte un **électroaimant** (erreur de ma part corrigée le 12/12). Le câble marron / rouge / orange de la photo est le fin de course X− provisoire.
- À faire : dessiner les 3 serre-nappes d'après le modèle O.11, boîtier 1 × 8 côté électronique (L1+ / L1− vers J6, X− vers l'embase du shield).

## Points ouverts
- Firmware 0.2.2 : MAG en PWM sur GPIO 12 (plafond 68 %), tests d'impulsion.
- Origine (21 ; −15) / (20,25 ; −15) : fenêtre étroite sur X− ; à revoir mécaniquement si besoin.
- Vref des DRV8825 à régler (radiateurs brûlants après une longue session, drivers toujours actifs).
- Liaison BLE : perdue à la fin du 1er HOME raté et après chaque OTA (normal).
