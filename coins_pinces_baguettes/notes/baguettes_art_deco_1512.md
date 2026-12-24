# Baguette d'angle Art déco entre un coin et une pince (15/12/2026)

Demande de l’auteur : protéger l'arête supérieure du plateau entre un coin et une pince, style Art déco, 125 mm entre le chapeau du coin et celui de la pince. Pièce fournie en deux versions : coin à gauche et coin à droite (vu de l'extérieur).

## Historique des cotes
- v1 : paroi 3,5, chapeau 2,5 sur 12 mm de débord, hauteur interne 6 (plateau 5 + 1), bouts droits.
- v2 : 10 mm de large vus de dessus ; bouts = complément exact des vrais coin et pince (jugé plus joli).
- v3 (actuelle) : 8 mm de large vus de dessus, paroi qui sort du bois de 2,65 mm, chapeau 1,0 mm, bas remonté de 0,5 (hauteur interne 5,5), 6,5 mm de haut vu de côté, rainures plus marquées, bords de rainures arrondis, pièce symétrique.
  Lecture retenue de la réponse de l’auteur (« 0,5 en bas, une pièce moins épaisse, elle sort à 2,65 mm ») : 2,65 = ce qui sort du bois côté paroi ; chapeau amené à 1 mm pour retirer 2 mm au total. À confirmer sur pièce.

## Géométrie (script `baguettes_art_deco.py`, dépend de `coins_pinces_sablier.py` et `coins_pinces_art_deco.py`)
- Repère : x le long de l'arête (0 = bout du chapeau du coin), y vers l'intérieur (face extérieure y = -2,65, arête du plateau y = 0), z = 0 dessus du plateau. Pince centrée à x = L + 12, L = 125.
- Bouts : le script pose `coin_fini()` et `pince_finie()` de part et d'autre, et en retire la coupe du chapeau (union des coupes sur toute l'épaisseur du chapeau) et celle de la paroi (union des coupes sur toute son épaisseur), avec JEU = 0,1 mm. Le chapeau suit l'arrondi du chapeau du coin et la langue de la pince, la paroi s'emboîte dans les redans.
- Hors-tout 142,5 mm (pointes du chapeau côté coin, bas de paroi dans les redans) ; 124,8 mm entre les chapeaux au niveau de la paroi.
- Décor : éventail central (7 rayons + demi-cercle) et 2 filets de chaque côté, dessus (profondeur jusqu'à 0,55) et face extérieure (0,8 à 0,95). Rainures en V à 45°.
- Arêtes accessibles chanfreinées (1,2 mm, 45° côté chapeau) ou arrondies, même outil que les coins et pinces ; bords des rainures arrondis (0,3) ; contact bois laissé franc.
- Symétrique : `symetrique(m)` = image miroir en x, même emprise. À poser : une de chaque par côté si chaque côté a un espace coin-pince à chaque extrémité.

## Impression (A1 mini)
PETG, couches 0,2, 4 parois, sans support. Chapeau posé sur le plateau d'impression. Appui 694 mm², hauteur 6,5 mm. Surplombs > 45° : 21 mm² (débuts des redans de la paroi).

## Contrôles faits
- Les deux STL : maillage fermé, 1 corps, 2 749 mm³ chacun, 142,48 × 8,0 × 6,5 mm.
- Interférence avec coin, pince et bois réel (plateau 5 mm + flanc 5 mm) : 0,0000 mm³, pour les deux pièces.
- Hauteur interne mesurée sur coupe : 5,500 mm.

## À tester sur pièce
Jeu réel (0,1 mm par côté), tenue (collage), fragilité des pointes fines du chapeau côté coin et du bas de paroi dans les redans, décalage de 0,85 mm entre la paroi (2,65) et celles des coins et pinces (3,5), marche de 1,5 mm entre le chapeau (1,0) et celui du coin (2,5).
