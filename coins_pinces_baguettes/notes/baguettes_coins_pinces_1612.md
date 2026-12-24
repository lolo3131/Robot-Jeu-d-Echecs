# Baguettes, coins et pinces : version du 16/12/2026 (v4b)

## Mise à jour v8 (17/12) : grands côtés, pince du milieu et baguettes pince à pince
- **CORRECTION (17/12, retour de l’auteur sur pièces imprimées : baguettes de 152 mm trop longues)** : les 33 cm de l’auteur sont l'**entraxe** des deux pinces existantes d'un grand côté, pas l'écart entre chapeaux. Écart entre chapeaux = 330 - 26 = 304 ; moins la pince du milieu (26) = 278 ; soit **139 mm par baguette**, retenue à **L = 138 mm** (1 mm de marge, cachée sous le recouvrement de 1,6 mm). Recoupe : plateau de 650 → entraxe 327,3 → L = 137,7 ; photo ≈ 138. **4 baguettes** : `baguette art deco pince a pince 138 mm x4.stl` (3 ex-152 mm ne servent plus aux grands côtés).
- Les **petits côtés** (500) : **152,5 mm** (demande de l’auteur, +0,5 sur les 152 ; écart de 151,3 à 152 mesuré entre chapeaux, un seul tronçon, pas de pince du milieu) : `baguette art deco pince a pince 152.5 mm x2.stl` (3260,3 mm3, 166,1 x 6,5 x 8,0 couchée, interférences 0,0).
- Texte d'origine (périmé) : 33 cm lus comme écart entre chapeaux, `L = (330 - 26) / 2 = 152 mm`.
- Contrôles à 138 : étanche, 1 corps, genre 0, 2945,7 mm3, 151,6 x 6,5 x 8,0 couchée, interférences 0,0, surplombs 18,5 mm2. Plateau : `plateau baguettes pince a pince 138 et 152.5 A1 mini.3mf` (2 pinces, 4 x 138, 2 x 152,5).
- Générateur : `baguettes_art_deco.py` inchangé, `b.L = 152` imposé par `run5.py` (voisines = deux pinces à double peau, une de chaque côté). Pièce symétrique en x (écart de volume 0,0).
- Contrôles : maillage étanche, 1 corps, genre 0, 3249,4 mm3, emprise 165,6 x 6,5 x 8,0 couchée ; interférence avec pinces (peau et décor) et bois : 0,0 ; surplombs 18,5 / 16,7 mm2 (> 47° / > 70°), comme la baguette d'angle. Plateau A1 mini : 2 pinces + 4 baguettes, `plateau3mf_gc.py`.
- **Petits côtés (droite et gauche)** : même écart de 152 mm entre les 2 pinces de chaque côté, donc **1 baguette pince à pince par petit côté** : **6 baguettes identiques au total** (`baguette art deco pince a pince x6.stl`), plus 2 pinces du milieu (grands côtés). Plateau A1 mini regroupé : `plateau cotes pince a pince art deco A1 mini.3mf` (2 pinces + 6 baguettes ; script `plateau3mf_pp.py`, local).
- **Point ouvert** : sur la photo, un rivet laiton tombe pile au milieu du côté, donc sous la pince du milieu (environ 18 mm au-dessus du bas du flanc). À retirer ou remplacer par une vis fraisée, ou à décaler la pince (baguettes alors inégales).

## Mise à jour v7 (18/12) : rainures de coquille à l'Art déco
- Les rainures de la coquille (coin 6 rainures, pince 7) reprennent le vocabulaire Art déco des autres cannelures : **pointe de diamant** au moyeu, élargissement jusqu'à une demi-largeur de 0,7 mm aux 55 % de la longueur, puis resserrement : la sortie au bord du chapeau ne fait plus que 0,6 mm de large (avant 1,0 à 1,8). Fond plat, profondeur 0,25 (moyeu) à 0,6 mm. Réglages : `wmax`, `wsortie`, `dmax`, `d0` dans `rainures_coquille()`. Remplace la description v6 des rainures de 1,0 à 1,8 mm.
- Contrôles : coin 10451,6 mm3 (genre 0, 1 corps), pince 6353,9 mm3 (genre 1, la fente, 1 corps), STL étanches ; interférence baguette avec coin, pince (simple et double peau), bois : 0,0. Baguettes inchangées (2688 mm3).
- 3MF repacké : 12 pièces, 176 mm d'emprise, hauteur max 36 mm.

## Mise à jour v6 (17/12) : chapeaux en ellipse, coquille de Compostelle
- **Chapeau en ellipse** (d'après la photo de la coquille de l’auteur) : coin = ellipse 24 x 16,5 centrée sur l'angle du plateau, grand axe sur la diagonale, plus les bandes de 5,35 mm ; pince = demi-ellipse 26 x 10,5. Bout des bandes droit (raccord baguette inchangé). `EL_C`, `EL_P`, `plan_chapeau()`, `pince_ellipse()`.
- **Nervures de coquille** : rainures CARRÉES débouchantes (elles traversent le bord du chapeau), du moyeu (r = 3,6) au bord, largeur 1,0 à 1,8 mm, profondeur 0,35 à 0,65 mm. Coin : 5 nervures (6 rainures entre 16° et 74° ; pas plus près des bras, elles sortiraient par le bout des bandes). Pince : 6 nervures (7 rainures entre 30° et 150°). `rainures_coquille()`.
- Les fentes des coins restent supprimées. Les anciens éventails du dessus sont remplacés par la coquille.
- Arrondi des arêtes : sphère de l'outil d'adoucissement à 24 segments (16 avant ; 32 trop lent). Le chanfrein 45° côté plateau d'impression reste (nécessaire sans support).
- Surplombs : coin 168 / 82, pince 100 / 54, baguette 18 / 16 mm2 (> 47° / > 70°).

## Mise à jour v5 (17/12, après les photos des pièces imprimées)
- **Cause du chapeau trop étroit** : dans `adoucir` (coins_pinces_sablier.py), le prolongement fictif dans le bois se faisait par pas de 2 mm. Sous un chapeau de 1,8 mm il restait un vide de 0,2 mm, et l'ouverture morphologique (outil de 1,2 mm) rongeait tout le chapeau au-delà d'environ 2 mm de la paroi. Corrigé : pas de 0,5 mm (1 mm en x). La lèvre de la pince en profite aussi (volume +3 %).
- **Chapeau du coin** : quart de disque de rayon `RQ` = 14 mm centré sur l'angle du plateau + bandes de `WC` = 5,35 mm le long des deux bords (même largeur que la baguette, 8 mm avec la paroi), congés de 3 mm aux jonctions. Bout des bandes droit : le raccord avec la baguette est droit, plus de pointe de chapeau en porte-à-faux (`plan_chapeau()`). L'éventail du dessus suit ce nouveau contour.
- **Plus aucune fente sur les coins** (retour en arrière, `fente_coin` et `fente_losange` supprimées). Les cannelures gravées restent (8°, 45°, 82° dans l'angle ; éventails). Les pinces gardent leur fente.
- Surplombs : coin 140 / 74 mm2 (> 47° / > 70°), baguette 18 / 17 mm2 (31 / 27 avant). Emprises : coin 36 x 77,3 x 36, baguette 142 x 6,5 x 8.
- `plateau3mf.py` (local) : emboîte les 12 pièces sur la A1 mini et écrit le 3MF.

## Mise à jour v4c (16/12) : pince symétrique
- La pince porte maintenant la peau de recouvrement (1,6 mm) à ses **deux bouts** : elle enserre la baguette actuelle d'un côté et la future baguette de l'autre (`pince_deco(cote=0)`). Une seule pièce, **x8** : `pince art deco x8.stl` (remplace les deux versions « peau à gauche / à droite »).
- Vérifié : pince symétrique en x, aucune interférence avec la baguette actuelle, avec son image miroir (future baguette) ni avec le bois. Surplombs pince 93 / 55 mm2 (> 47° / > 70°), emprise 36 x 77,9 x 22,6.
- La baguette de l'autre côté sera le complément de la même pince : même méthode que `baguettes_art_deco.py`.

## Mise à jour v4b (16/12)
- **Coin** : plus de fente dans l'angle (on verrait l'arête moche du bois). À la place, **une fente sur chaque face latérale** (bras A et B), x = -3,8 depuis l'angle, de z = 13,5 à H - 13,5, largeur 1,0 mm. Section **en losange** (ouverture 1,0 sur les deux faces, 2,65 au milieu) : le plafond de la fente monte à 45° de chaque côté, donc pas de pont de 45 mm à l'impression. Cannelures d'angle à 8°, 45° et 82°, sans fente (`fente_losange`, `fente_coin`).
- **Impression** : les parois verticales posées à plat. Baguette : face extérieure sur le plateau (le chapeau devient un ailerons vertical de 1 mm) ; coin et pince : déjà face extérieure sur le plateau. Le 2e bras du coin reste debout (36 mm), inévitable.
- Décor du dessus de la baguette moins profond (0,3 à 0,4 au lieu de 0,4 à 0,55), car le chapeau est maintenant une ailette de 1 mm.
- Surplombs (> 47° / > 70°) : baguette 31 / 27 mm2 (bandes autour des encoches de 1,6 mm aux bouts) ; coin 155 / 74 mm2 (base 71 / 49 ; le décor ajoute environ 70 / 25, les fentes losange environ 15 / 0).
- Emprises : baguette 147,7 x 6,5 x 8,0 (couchée), coin 36 x 77,3 x 36, pince 36 x 77,9 x 22,6.

Objectif de l’auteur : joints parfaits entre la baguette d'angle et les coins et pinces, finition la plus belle possible.
Les coins et pinces sont donc refaits (à réimprimer) et la baguette recalculée dessus.
Scripts : `coins_pinces_sablier.py` (v8), `coins_pinces_art_deco.py`, `baguettes_art_deco.py` (v4). Historique de la baguette : `baguettes_art_deco_1512.md`.

## Ce qui change (avant -> après)
| Réglage | Avant | Après | Où |
|---|---|---|---|
| Paroi des coins et pinces T | 3,5 | 2,65 (même face extérieure que la baguette) | `T` |
| Arrondi de l'arête verticale du coin R | 6 | 3 (à T = 2,65 et R = 6 la paroi dans l'angle tombait à 1,3 mm) | `R` |
| Chapeau du coin | 2,5 | 1,8 | `TOPc` |
| Lèvre haute de la pince (bout / angle) | 1,8 / 4,0 | 1,5 / 2,4 | `TIP`, `ROOT` |
| Largeur des bouts, coin et pince | 25 et 24 | 26 et 26 (+1 mm de chaque côté) | `END_C`, `END_P` |
| Cannelure centrale (pince, angle du coin) | rainure V de 0,7 | fente effilée traversante, on voit le bois | `fente_pince()`, `fente_coin()` |
| Cannelures voisines | pince x = ±2,5 ; coin 22,5° et 67,5° | pince x = ±3,0 ; coin 8° et 82° (à R = 3 elles se touchaient) | `decor_*` |
| Baguette | 125 mm entre les chapeaux | inchangé : 125 mm entre le bout du chapeau du coin et celui de la pince (les pinces se décalent de 2 mm vers l'extérieur du plateau) | `L` |

Fentes : pince largeur 2,0 mm au milieu, entrée évasée à 45° de 0,45 mm, de z = 13,5 à H - 13,5 ; coin largeur 1,6 mm, évasement 0,4 mm, à 45° dans l'angle. Réglables : `w`, `c` dans `fente_pince()` et `fente_coin()`.

## Recouvrement (le joint)
- La **peau extérieure** du coin et de la pince (0,9 mm d'épaisseur, sur la hauteur de la baguette, de H - 5,5 à H + 1,0) déborde de **1,6 mm** sur le bout de la baguette (`LAP`, `TS`, `coin_peau()`, `pince_peau()`). Le jeu de 0,1 mm se perd dans ce recouvrement et le joint visible est un trait fin.
- Sur le chapeau, le coin et la pince sont plus hauts que la baguette (1,8 et 1,5 à 2,4 contre 1,0) : le joint est une marche, qui l'ombre.
- Les bouts de la baguette sont calculés sur un bloc prolongé de 2 mm dans les voisins, puis recoupés au joint exact : arêtes du joint à 0,3 mm (avant : chanfrein de 1,2 mm côté baguette, qui élargissait visuellement le joint).
- La pince n'a la peau que du côté de la baguette : **deux pinces**, `peau a gauche` (à droite de sa baguette, vue de l'extérieur) et `peau a droite` (miroir), 4 de chaque. Baguette « coin à gauche » avec pince « peau à gauche » ; baguette « coin à droite » avec pince « peau à droite ». Le coin est le même sur ses deux bras.

## Contrôles faits par calcul
- Coin, pince, baguettes : maillages étanches, 1 corps ; coin et pince genre 1 (le trou de la fente), baguette genre 0.
- Interférences baguette avec coin, pince (avec leur peau) et bois : 0,0000 mm3, pièce et symétrique.
- Fentes : aucun matériau sur le rayon à travers la paroi (pince x = 0, z = 40 ; coin à 45°, z = 40).
- Bois : coin et pince sans interférence avec flancs et plateau.
- Surplombs au-delà de 47° à l'impression, sans support : baguette 32 mm2 (avant 21), coin 134 mm2 (dont 70 déjà dans la forme de base, la rampe de la butée), pince 93 mm2 (91 avant). La fente du coin, à 45° dans l'angle, ajoute une bande presque horizontale d'environ 0,6 mm de large, à pont très court.
- Emprises à l'impression (A1 mini) : baguette 147,6 x 8,0 x 6,5, coin 36 x 77 x 36, pince 36 x 78 x 23.

## À tester sur pièce
1. Une baguette avec un coin et une pince, pour voir si la peau de 0,9 mm sort propre et si le jeu de 0,1 mm convient (le monter en 0,15 ou 0,2 si trop serré : `JEU`).
2. La pince plus fine : serrage de la lèvre (1,5 à 2,4 au lieu de 1,8 à 4,0), à régler par `H` si besoin.
3. La paroi du coin dans l'angle (environ 1,5 mm après la gorge de 1 mm) et la fente de 1,6 mm.
4. Points faibles : pointe du chapeau de la baguette le long de la courbe du coin (environ 15 mm de long) et ailes basses de la paroi.

## Fichiers de sortie
`coin art deco x4.stl`, `pince art deco peau a gauche x4.stl`, `pince art deco peau a droite x4.stl`, `baguette art deco coin a gauche.stl`, `baguette art deco coin a droite.stl`.
