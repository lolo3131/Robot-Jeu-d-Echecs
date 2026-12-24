# Pièces d'échecs Art déco « Arches », version 10 (17/12/2026)

Design **validé par l’auteur**. Générateur : `claude/pieces_echecs_art_deco.py`
(`python3 pieces_echecs_art_deco.py dossier`, autonome : numpy, manifold3d 4, scikit-image).

## Cotes communes
- Socle Ø 24, coupole à arches ; aucune partie au-delà de Ø 24.
- Puits d'aimant ouvert dessous : **Ø 10,2 × 9** (Ø 10 demandé + 0,2 de jeu d'impression).

| Pièce | Hauteur (mm) | PLA plein (g) | Par couleur |
|---|---|---|---|
| Pion | 38,9 | 3,23 | 8 |
| Tour | 44,0 | 3,80 | 2 |
| Cavalier | 60,0 | 5,00 | 2 |
| Fou | 60,0 | 4,24 | 2 |
| Dame | 65,4 | 4,87 | 1 |
| Roi | 72,4 | 4,98 | 1 |

Environ 62 g par couleur.

## Après la première impression (version 5, photos du 17/12)
- Constats : montants en haut du fût (roi, dame, fou) trop minces ; naseaux mal définis ; fils fins entre les montants.
- Fûts roi / dame / fou : montants de 2,4 mm de large sur toute la hauteur, paroi 1,6, rayon haut 4,4
  (section en haut ≈ 3,2 mm², avant 1,5 à 2,1).
- Cavalier : naseaux en losanges gravés (aucun trou), bouche en rainure en V, dessous du menton à 45°,
  yeux en losanges ajourés de 2,4 × 6,5 mm étirés vers le bas (plus de globe ni de sourcil).
- Pion et tour inchangés (STL identiques à la version 5).

## Version 8 (montants encore trop fragiles)
- Roi / dame / fou : les rainures du fût s'arrêtent 7 mm sous le dessus du plateau (comme le cavalier),
  d'où un anneau plein sous la collerette et des montants plus courts (largeur 2,4 inchangée).
- Pion, tour, cavalier : STL identiques à la version 7.

## Version 9
- Pion : tête jugée trop grosse, diamètre réduit de 10 % (16 → 14,4 mm, boule du sommet en proportion).
- Les cinq autres pièces : STL identiques à la version 8.

## Version 10
- Cavalier : montants du fût renforcés comme fou / roi / dame (2,4 mm de large, paroi 1,5, rayon haut 4,4),
  section mini 1,7 → 3,0 mm² ; 4,998 g (limite 5 g). Les cinq autres pièces : identiques à la version 9.

## Plateau d'impression (A1 mini)
- « Plateau 16 pieces v10.3mf » : un jeu d'une couleur (8 pions, 2 tours, 2 cavaliers, 2 fous, dame, roi),
  4 × 4 au pas de 36 mm (12 mm entre socles), emprise 132 × 132 mm, ≈ 62 g. Générateur : `claude/plateau_pieces.py`.
- À imprimer une fois par couleur. Fichier relu (16 pièces, maillages fermés), non ouvert dans Bambu Studio.

## Bagues d'adaptation d'aimant (aimants Ø 8)
- Design validé le 17/12 : bague fendue (fente 2), h 1,5, Ø int 8,2 ; extérieur droit Ø 10,4 sur 0,5 au pied puis
  cône jusqu'à Ø 9,8 (côté étroit enfoncé en premier), à ras du dessous de la pièce.
- « Grappe 8 bagues aimant.stl » (47,6 × 22,8 × 1,5), barrettes 0,8 × 0,4 à couper à ras ;
  générateur `claude/grappe_bagues.py`. 4 grappes pour les 32 pièces. Pas encore imprimée.

## Choix retenus
- Roi : même fût et mêmes bagues que la dame.
- Cavalier : tête de cheval sculptée, paroi ≈ 1 mm, col large, crinière en vagues, 2 ajours sur le cou,
  une rainure Art déco à gradins sur le chanfrein, plateau évidé à 8 petites arches.

## Impression (A1 mini, PLA)
- Debout sur le socle, sans support. Contre les fils : filament sec, buse − 5 °C à essayer.

## Contrôles faits
STL v10 relus : maillage fermé, une seule pièce, puits dégagé ; aucun îlot en tranchant tous les 0,2 mm.
Pas de tranchage Bambu Studio côté Claude ; la version 10 n'est pas encore imprimée.
