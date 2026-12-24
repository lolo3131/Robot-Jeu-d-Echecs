# Nouvelles dimensions : cases de 50 mm (13/12/2026)

> **Mise à jour du 18/12/2026** : les cases reçues font **51,00 × 51,00 × 2,25 mm** (décision du 17/12 : 51 mm ; épaisseur réelle 2,25 mm au lieu de 2 mm). Les cotes ci-dessous sont à reprendre avec un pas de 51 : échiquier 408 mm, centres de cases de 25,5 à 382,5 mm, course de 357 mm entre les rangées 1 et 8, hauteur plateau + cases 7,25 mm. Hors tout 650 × 500, bordures, zones d'attente et longueurs de tubes (548 et 428) : à recalculer et à confirmer par l’auteur. Voir `docs/rainurage_detection_1712.md` et `docs/INDEX.md`.

**Demande de l’auteur** (+ croquis) : cases de 50 × 50 × 2 mm (érable et noyer, fabriquées par un artisan). Hors tout 650 × 500.
- Longueur 650 (avant-arrière) : 100 (côté moteurs) + 50 (attente) + 400 (échiquier) + 50 (attente) + 50 (bord).
- Largeur 500 : 50 + 400 + 50.

## Tubes carrés alu 10 × 10 × 1 (transposition de la O.11, pas encore modélisée ni contrôlée en 3D)
| Tube | O.11 (cases 42) | Cases 50 | Qté |
|---|---|---|---|
| Rails Y (avant-arrière) | 428 | **548** | 2 |
| Poutre X (gauche-droite) | 364 | **428** | 2 |

Total 1 952 mm. 1 barre de 2 m, ou 2 barres de 1 m (548 + 428 = 976, traits de scie ≈ 2 mm).
Les 2 rails O.11 actuels (428) ont la longueur de la nouvelle poutre : réutilisables, il ne resterait que 2 × 548 à couper.

## Hypothèses
- Mêmes blocs, chariot, pieds et coins ; rails à 22,5 mm du bord de l'échiquier.
- Course de l'aimant : x 25 … 375, y −25 … 425 (attente devant et derrière).

## Alimentation (13/12)
**Dell HA90PM180**, 90 W, sortie 19,5 V 4,62 A, entrée 100-240 V 1,5 A (C5 3 broches), **130 × 65 × 22**. Alimente tout le montage (essai de l’auteur). Remplace le PA-12 65 W (3,34 A, 140 × 58 × 26).
- Étiquette : à brancher sur une prise avec terre : conserver le fil de terre si embase passe-paroi.
- Plus de courant disponible qu'avec le 65 W : garder le fusible F1 en série.
Estimation avec parois de 8 : bloc à plat contre la paroi avant, y −142 … −77, ≈ 16 mm de la poutre en butée avant ; ≈ 195 mm de long avec les 2 connecteurs, pour ≈ 327 mm libres entre les moteurs.

## À vérifier avant de couper
- Implantation de l'électronique à côté du bloc (≈ 130 × 80 mm restants) ; brides du bloc à redessiner.
- Force de l'aimant à travers cases 2 mm + support du plateau.
