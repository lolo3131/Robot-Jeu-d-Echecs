# Coins et pinces : pied large + muret intérieur en rampe, « Design 1 » (15/12/2026)

Demande de l’auteur : bas des pieds plus large, qui remonte de 5 mm à l'intérieur pour coincer les flancs (5 mm). Fond du caisson à 10 mm du bas des flancs. Seule la version Art déco est générée. Remplace la v6 (retour de l’auteur : flanc mal enserré, plot qui dépassait du pied, pied visible à peine plus large).

## Géométrie (scripts `coins_pinces_sablier.py` v7 + `coins_pinces_art_deco.py`)
- Pied visible : pince 36 mm de large (24 avant), coin 34 mm par face depuis l'angle (21,5 avant). Socle plein à pleine largeur de z = -4 à 5,5, puis redans Art déco. Réglages : FOOT_P, FOOT_C, SOCLE.
- Le muret est entièrement dans le contour du pied (rien ne dépasse) :
  - Pince : muret ±15 mm (pied ±18 × 20 de profondeur), y de 5,5 à ~16.
  - Coin : muret en L le long des deux flancs, bras de 30 mm depuis l'angle ; angle intérieur du pied R10 ; le bras B démarre en rampe (pas de surplomb de 5 mm).
- Profil du muret : jeu 0,5 mm au flanc, 2 mm vertical, rampe (1,25 mm de recul par mm de hauteur) jusqu'à 5 mm, plat 2,5 mm, retombée à 45°. Marge sous le fond (z = 10) : 5 mm.
- Arches sous le pied : pince 1,5 mm, coin 0,8 mm (à 1,5 le pied du coin est rongé par l'adoucissement).
- Pourquoi la rampe : pièce imprimée sur sa face extérieure, une butée verticale de 5 mm serait un surplomb à 90° (support).

## Contrôles faits (STL finaux)
- Maillages fermés, genre 0, 1 corps. Coin 11 324,7 mm³ ; pince 7 687,3 mm³ (relus dans les STL).
- Interférence avec le bois réel (flancs + plateau) : 0,0000 mm³.
- Muret : 5,00 mm de haut, face la plus proche du flanc à y = 5,50.
- Surplombs à l'impression : seul ajout = ressaut de 2 mm à y = 5,5 (pince ≈ 66 mm², coin ≈ 57 mm²). Pas de support.
- Pince, pose (2D) : impossible rigide ; possible en accrochant le pied puis en basculant d'environ 9°, avec 0,75 mm de flexion supplémentaire de la lèvre haute (idem v6). Coin non simulé en 3D.

## À tester sur pièce
Facilité de pose de la pince (flexion de la lèvre haute), serrage des flancs par le muret, impression du ressaut de 2 mm.
