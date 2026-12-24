# Échiquier connecté — accessoire traceur à stylo, rév. M.10 (28/11/2026 ; pièces M.12, sur la mécanique retenue rév. M)

Accessoire qui transforme l'échiquier en traceur : plateau ôté, feuille ou placage posé sur le fond du caisson, stylo levé et baissé par l'électroaimant du chariot Y. Base mécanique : **rév. M, version retenue** (claude/mecanique_revM_tubes_carres.md). Vue 3D : artifact « Mécanique rév. M (retenue) : tubes carrés et roulettes », bouton « Traceur (stylo) ». **Fichiers à imprimer : artifact « Pièces imprimées rév. M »** (vue de chaque plateau, STL par pièce, 3MF par plateau A1 mini) ; source du générateur : claude/generateur_pieces_revM.md.

**Usage prévu par l’auteur (28/11)** : dessiner proprement le futur plateau (cases stylées, ornements autour). Pas besoin d'une grande zone de dessin, sauf pour les 64 cases ; le reste peut se faire en plusieurs fois en repositionnant la pièce à dessiner. Voir « Dessiner le plateau » plus bas.

## Décisions du 28/11
- **Bascule sur roulements** (M.5) au lieu du parallélogramme à lames de la M.4 : pivot plus fiable.
- **Électroaimant actif = stylo baissé** (M.6, choix de l’auteur) : la force d'appui se règle par le PWM (valeur S). Hors tension, un ressort lève le stylo.
- **Stylo traînant** (M.7, demande de l’auteur) : rotule libre près de la pointe, le stylo s'oriente de lui-même dans le sens du trait.
- **Canne côté bascule** (M.8, remarque de l’auteur) : rien ne passe au-dessus ni à travers le stylo.
- **Canne en col de cygne, sans angle vif** (M.9, demande de l’auteur) ; **accessoire découpé en pièces simples**.
- **M.10 (pièces dessinées pour l'impression)** : **stylo à x +88** (bras 110 / 22), **rotule Ø 22** (stylo jusqu'à Ø 12), centre de rotule **14 mm** au-dessus de la pointe, **canne verticale jusqu'à la patte du siège** (x +66,6), bague de blocage **M30 × 1,5**.
- **M.11** : équerre de calage en treillis, 4 mm d'épaisseur.
- **M.12 (impression sur l'A1 mini)** : accessoire et équerre en **PLA mat** (plus rigide, ponts et filets plus nets ; aucune lame ni ressort imprimé dans le traceur) ; **filets trapézoïdaux à 45°** (rotule, écrou, siège, bague) ; bague de blocage sans marche horizontale ; **joues imprimées à plat, tétons vers le haut** (elles flottaient au-dessus des tétons) ; bascule : logement de la rondelle sous un plafond plein (pont de 24 mm, propre en PLA) ; socle sans allègement suspendu.
- **M.14 (chariot)** : la queue d'aronde au bout des bras droits du chariot est inchangée ; le traceur se monte de la même façon.

## Montage
- **Socle** (x +42,5 … +56, y ±13, z −21,5 … −7,5) glissé verticalement sur la queue d'aronde au bout des bras droits du chariot ; logement du ressort de rappel à x +52,5.
- **2 joues** collées sur les flancs du socle (2 tétons Ø 3 chacune) : consoles d'égale contrainte (hauteur ∝ √x), 3 évidements en arc ; chacune porte un **roulement 2 × 5** de l'axe de bascule.
- **Axe de bascule** à x −22, z −2,25, suivant y : axe acier Ø 2 × 34.
- **Bascule** : moyeu, 2 bras en fourche vers la couronne de la **rondelle d'acier Ø 24 × 1,5** (collée par-dessous, au-dessus de l'électroaimant), longeron évidé d'un arc jusqu'au **manchon** (x +52 … +60).
- **Canne en col de cygne** (section 5,5 × 5) : part du manchon, tourne vers le bas (rayon ≈ 10), descend verticalement à x +66,6 jusqu'à la **patte du siège** (tenon collé).
- **Siège de rotule** (coupelle sphérique, filet extérieur M30 × 1,5) relié à la canne par la patte.
- **Fourchette de rappel** clipsée sur la canne à z ≈ −40, avec un **joint torique** autour du stylo.

## Tenue du stylo
- **Stylo vertical à x +88**, à 110 mm de l'axe de bascule.
- **Rotule fendue Ø 22**, libre dans son siège ; centre à **14 mm au-dessus de la pointe**.
- **Pince** : 4 doigts dans le col fileté M17 × 1,5 de la rotule, refermés sur le stylo par l'**écrou conique** ; stylo Ø 12 au plus, **bagues de réduction** pour Ø 6, 8, 10.
- **Liberté d'orientation** : ±5° ; écart de la pointe derrière le centre de rotule **≤ 1,2 mm**, compensable par le logiciel (décalage de cutter traînant).
- **Bague de blocage moletée** : desserrée, stylo traînant ; serrée, stylo rigide (cases et traits fins).

## Fonctionnement
- **Électroaimant coupé (M5) : stylo levé** par le ressort, pointe à ≈ 6 mm de la surface.
- **Électroaimant alimenté (M3 S…) : stylo baissé.** Rapport des bras 110 / 22 (= 5) ; la pointe touche quand la rondelle est encore à **≈ 0,8 mm de l'aimant**.
- **Appui réglé par le PWM** : de très léger à ≈ 1,7 N à pleine puissance (à mesurer). Étalonner avec une balance de cuisine pour S = 300 … 1000.
- **GRBL** : $30 = 1000 ; M3 S… pour baisser, M5 pour lever, G4 P0.15 avant de bouger ; pas de mode laser ($32 = 0).
- Efforts : aimant ≈ 8 N au plus sur la rondelle, ≈ 6,6 N repris par l'axe (≈ 3,3 N par joue).

## Zone atteinte par le stylo
- Stylo : x ≈ −22 … 608 (limité par les côtés du caisson), y ≈ −12 … 442.
- **Les 64 cases (x 0 … 440, y 0 … 440) sont entièrement accessibles en une seule passe.**

## Dessiner le plateau
- **Ce que l'on dessine** : le **placage de 2 mm, seul, avant de le coller** sur le support en bouleau.
- **Découpage conseillé** : un **carré central** (64 cases et cadre, ≈ 460 × 460) dessiné en une passe ; **4 bandes de bordure** dessinées une par une ou deux par deux, puis assemblées autour du carré (effet marqueterie).
- **Calage pour plusieurs passes** : **équerre de calage imprimée** (160 × 160 × 4, en treillis) collée ou vissée dans le coin avant gauche de la zone ; 2 croix de repérage par pièce, visées stylo levé avant de relancer.
- **Hauteur de pointe** : cote nominale réglée pour le placage de 2 mm (pointe à z −88,8 stylo baissé). Sur une feuille posée sur le fond, faire descendre le stylo de 2 mm dans la pince (cale de 6 mm sous la pointe, électroaimant coupé).
- **Stylo bloqué pour les cases**, traînant pour les ornements et les courbes.
- **Encres sur bois** : feutres à encre pigmentée (Pigma Micron 0,3 à 0,8, Posca pour les aplats), essai sur une chute ; vernis en bombe, première couche très légère, puis cire ou huile.
- **Cases foncées** : hachures croisées, pointillés ou motifs plutôt que de grands aplats. **Lettres et chiffres** : polices à trait unique (Hershey).
- **Logiciels** : Inkscape (extension Hershey Text), puis vpype et son module gcode (M3 S… / M5).

## Pièces imprimées (PLA mat, plateau « PLA mat 2 », couches de 0,16 ; masses estimées)
| Pièce | Qté | Encombrement d'impression (mm) | Masse ≈ | Impression |
|---|---|---|---|---|
| Socle (queue d'aronde, ressort) | 1 | 13,5 × 26 × 14 | 2,9 g | debout, glissière verticale |
| Joue de chape (roulement 2 × 5) | 2 | 82 × 35 × 6 | 3,3 g | à plat, tétons vers le haut |
| Bascule (rondelle, manchon) | 1 | 86 × 28 × 7 | 3,9 g | à plat ; logement de la rondelle par-dessous sous un plafond plein (pont de 24 mm) |
| Canne en col de cygne | 1 | 19 × 79 × 5 | 3,0 g | couchée : la courbe dans le plan des couches |
| Siège de rotule avec patte | 1 | 40 × 30 × 8,5 | 2,8 g | debout, coupelle ouverte en haut ; filet à 45° |
| Rotule fendue Ø 22 | 1 | Ø 22 × 25,6 | 4,7 g | méplat de 1 mm, filet à 45° |
| Écrou de pince M17 × 1,5 | 1 | Ø 24 × 5,5 | 1,1 g | à plat |
| Bague de blocage M30 × 1,5 | 1 | Ø 34 × 9,9 | 2,7 g | à plat, lèvre en haut, passages à 45° |
| Fourchette de rappel | 1 | 36 × 20 × 4 | 0,9 g | à plat |
| Bagues de réduction Ø 6, 8, 10 | 3 | Ø 14,6 × 12 | 3,0 g | debout |
| Équerre de calage en treillis (plateau « PLA mat 1 ») | 1 | 160 × 160 × 4 | 8,8 g | à plat, 2 parois |

- Du commerce ou du stock : rondelle d'acier Ø 24 × 1,5, axe Ø 2 × 34, 2 roulements 2 × 5 (stock), ressort de stylo à bille, joint torique ≈ Ø 12 × 2,4 (à adapter au stylo).

## Points à valider
- Force de l'électroaimant sur la rondelle entre 2 et 0,8 mm, et loi S → appui.
- Rotule : frottement assez faible pour que le stylo traîne, jeu assez faible pour ne pas trembler.
- Filets imprimés M17 × 1,5 et M30 × 1,5 : vissage sans point dur (premier essai sur l'écrou et la bague).
- Joint torique : assez souple pour laisser traîner le stylo, assez ferme pour le recentrer.
- Canne : souplesse sans vibration de la pointe ; épaissir la section si elle oscille.
- Collages (joues sur le socle, canne dans le manchon et la patte) : cyanoacrylate ou époxy.
- Encre et vernis sur une chute du placage ; précision du recalage entre passes.
- Aucune pièce d'échecs aimantée sur le fond pendant le tracé.
