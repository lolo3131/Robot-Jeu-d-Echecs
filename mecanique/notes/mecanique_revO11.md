# Échiquier ECHECS : rév. O.11.2, nouveau chariot en 2 demi-pièces vissées (08/12/2026)

**Demande de l’auteur (07/12)** : chariot O.9.1 avec des points durs, des galets qui freinent et d'autres qui ne touchent pas le tube ; axes imprimés couchés = problème. Reprendre le chariot en 2 parties clipsées, axes imprimés debout, chariot bien libre.
**Sources** : claude/revO11.py (pièces + export), claude/controles_O11.py (contrôles). Script autonome (ne dépend plus de revO6 … revO9).
**Vue 3D** : artifact « Chariot O.11 : vue 3D », slug 492b9a6d-89b8-4049-a080-01d71630e35d.
**Seules pièces changées** : chariot (2 demi-pièces), galets V (nouveau profil), douilles (nez Ø 3,9). Le reste de la O.10 est inchangé.

## Causes des défauts O.9.1
- Hyperstatisme : galets V sur les 2 tubes, rigides en travers ; tout écart d'entraxe entre les tubes de la poutre fait se contrarier les galets.
- 4 galets du dessus pour 3 appuis possibles : l'un d'eux ne touche jamais.
- Flancs V droits sur l'arête à 90° du tube : contact sur toute la face, à des rayons différents (glissement).
- Axes Ø 2,95 imprimés couchés : ovales, supports.

## Principe O.11 (isostatique)
| Tube | Galets | Rôle |
|---|---|---|
| Avant (y −28) | 2 galets V dessus rigides (x ±14), 1 galet V dessous sur balancier (x 0) | référence : hauteur, travers, lacet, tangage |
| Arrière (y +28) | 1 galet plat dessus rigide, 1 galet plat dessous sur balancier (x 1,5) | appui simple : roulis seulement, libre en travers |

- 3 appuis du dessus (2 V + 1 plat) = un plan : les 5 galets touchent toujours (contrôlé).
- Galet V bombé Ø 13,2 × 7 (693ZZ) : 2 arcs tangents à 45° au contact (rayon 5 vers le fond, 3 vers le bord) ; 1 point de contact par face, à 0,65 du sommet, au même rayon 5,9 : roulement pur. Axe à 12,32 de l'axe du tube. Surplomb maxi 57° au fond de gorge.
- Galet plat : celui de la O.7 (Ø 10 bombé), axe à 11,90 (sommet du tube arrondi R 0,4).

## Balanciers (précharge des galets du dessous)
- Bras rigide + lame verticale (plan yz) de 1,4 mm, sur toute la profondeur de la pièce (22,25 mm) : pivot parallèle à l'axe du galet (le galet ne se met pas de travers), effort hors plan repris dans le plan de la lame.
- Avant : lame x 14,3 … 15,7, z −9,5 … −2, profondeur 20,3 ; bras de 15 ; k ≈ 5,5 N/mm ; flèche 0,65 → ≈ 3,6 N ; 8,1 MPa.
- Arrière : lame x −13,2 … −11,8, z −9,5 … −2, profondeur 20,3 ; bras de 14 ; k ≈ 6,3 N/mm ; flèche 0,52 → ≈ 3,3 N ; 6,9 MPa (lame décalée pour laisser 3 mm aux broches du X−).
- O.11.2 : chaque bras pose à plat sur le plan de joint (avant pour x ≥ 5,5, arrière pour x ≤ −4) et s'en écarte à 45° là où les 2 bras se croisent.
- Réglage à l'essai : poncer la lame (plus souple) ; E PETG pris à 2 000 MPa.

## Les 2 demi-pièces (O.11.2)
- **Avant** (11,0 cm³) : corps y −20,3 … 0, siège en V de l'aimant (alésage en goutte R 12,8, pointe vers l'avant), 3 axes des galets V, balancier avant, cornes du fil A à gauche (z 14,5) et du fil B à droite (z 10), 3 avant-trous M2 (Ø 1,6 × 5,5).
- **Arrière** (11,3 cm³) : corps y 0 … 20,3, dégagement de l'aimant, vis M3 × 12 de pression (x −7, z 8, suivant −y : pousse l'aimant dans le V de l'avant), 2 axes des galets plats, balancier arrière, cornes fil B à gauche (z 10) et fil A à droite (z 14,5), console du fin de course X−, encoche des fils de l'aimant (x 7,2 … 10,8, ouverte vers le bas), 3 passages Ø 2,4 + puits Ø 4,6 des vis M2.
- Arêtes extérieures arrondies (r 3 et 2) ; poches d'allègement sur l'avant seulement.

## Assemblage (O.11.2 : 3 vis M2, plus de clips)
- Essai de l’auteur (08/12) : crochets et peigne trop petits pour être imprimés correctement ; assemblage par vis demandé.
- Plan de joint plat (y 0). 3 vis M2 × 12 tête cylindrique à (x, z) = (−15 ; 2,5), (−15 ; 12,5), (15 ; 7,5) : les 2 de gauche encadrent la vis M3 de l'aimant (qui pousse les demi-pièces l'une contre l'autre).
- Dans l'arrière : passage Ø 2,4 de y 0 à 8, tête posée à y 8 au fond d'un puits Ø 4,6 ouvert sur la face arrière (12 mm de long) : le tournevis passe dans le puits. Dans l'avant : avant-trou Ø 1,6 × 5,5, 4 mm de filet.
- Tunnels des fils des cornes raccourcis (|x| ≥ 16,3) pour faire place aux vis ; parois mini 0,6 (cornes) et 0,8 (alésage de l'aimant).
- Ordre : galets + douilles (têtes d'axes écrasées au fer), aimant dans le V de l'avant, demi-pièce arrière, 3 vis M2 — AVANT de poser le chariot sur la poutre (les puits à z 2,5 et 7,5 sont derrière le tube arrière) ; enfiler sur les tubes en appuyant sur les galets du dessous, régler l'aimant, vis M3 × 12, micro-rupteur X−.

## Fin de course X− (à plat sur la console de la demi-pièce arrière)
- Corps x −26 … −19,5 (bouton côté −x), y −1 … 11,8 (pivot du levier à y 11), z −7,3 … −1,5 ; 2 vis M2 × 10 par le dessus.
- Contact levier / dôme du bloc gauche à x 20,9 : identique à la O.9 (contrôlé).

## Impression (PETG, A1 mini, sans support ni bordure)
| Pièce | Qté | Orientation | 1re couche |
|---|---|---|---|
| chariot_O11_avant | 1 | face avant en haut, plan de joint sur le plateau, axes debout | ≈ 303 mm², 2 îlots (au lieu de 108 en 7) |
| chariot_O11_arriere | 1 | face arrière en haut, plan de joint sur le plateau, axes debout | ≈ 310 mm², 3 îlots (au lieu de 135 en 11) |
| galet_V_O11 | 4 (3 + 1) | lèvre sur le plateau | 105 mm² |
| galet_plat_O7 | 1 (+ 1 du plateau 3) | inchangé | 35 mm² |
| chapelet_douilles_O11 | 1 (7 douilles) | nez en haut ; barrettes 1 × 0,8 à mi-hauteur entre les douilles | 7 × 20 mm², tenues entre elles |

- O.11.1 (semelle d'accroche à pattes) abandonnée : trop difficile à enlever.
- Lames : 3 parois au moins pour qu'elles soient pleines. Plateau texturé propre (liquide vaisselle).
- Plateau 3MF : plateau_4_chariot_O11_2_PETG_012.3mf (page des pièces imprimées : plateau 4).

## Rév. O.11.3 (08/12) : logement des roulements des galets
- Essai de l’auteur : les 693ZZ entrent trop en force. Cause : 6 nervures à Ø 7,76 (serrage 0,24 au diamètre) + retrait des trous imprimés.
- Nouveau logement (galet V et galet plat du chariot) : alésage Ø 8,2, 6 nervures fines (r 0,3) au sommet à Ø 7,96 (serrage nominal 0,04), effilées vers le haut ; lèvre Ø 6,4 inchangée. Paroi au fond de la gorge du galet V : 1,0.
- Jauge jauge_693 : 3 bagues Ø 12 × 7 avec ce logement, nervures à Ø 7,88 (1 encoche), 7,96 (2, celle des galets), 8,04 (3). Bon serrage : entre au pouce jusqu'à la lèvre et ne tombe pas bague retournée.
- Plateau 5 : plateau_5_galets_chariot_O11_3_PETG_012.3mf (4 galets V, 2 galets plats O11, jauge). Plateau 4 : demi-chariots + chapelet de douilles.
- Montage : roulement poussé par le haut (côté chanfrein), au pouce ou à l'étau entre cales planes, jamais au marteau.
- Outil de pose (plateau 5) : poussoir_693 (manche Ø 14 × 20 à méplats, nez Ø 7,9 × 1,6 qui n'appuie que sur la bague extérieure, couronne Ø 7,2 … 7,9, creux Ø 7,1 × 0,6 devant les flasques ; pion de centrage Ø 2,9 × 3,5) et socle_693 (Ø 22 × 4, téton Ø 6,1 × 1,2 dans la lèvre du galet). Contrôlé : seule la bague extérieure est touchée ; l'épaulement reste à 0,1 du galet quand le roulement est sur la lèvre.

## Rév. O.11.4 (08/12) : 2 vis M3 × 10 au lieu de 3 M2 × 12
- Essai de l’auteur : trous des M2 trop petits ; passage en M3, vis plus courtes demandées.
- 2 vis M3 × 10 tête cylindrique (DIN 912, Ø 5,5 × 3) en bas des 2 montants : (x, z) = (±15,4 ; 3,5). Arrière : passage Ø 3,5 de y 0 à 6 (entrée chanfreinée 0,4), tête à y 6 au fond d'un puits Ø 6,4 ouvert sur la face arrière (clé de 2,5). Avant : avant-trou Ø 2,6 × 6 (entrée chanfreinée), 4 mm de filet.
- Pourquoi 2 et pas 3 : au-dessus de z 4,5, les attaches des fils (vis M2 × 8 verticales et tunnels à y ±4,8) occupent les montants ; une M3 n'y passe pas. Pourquoi pas plus court : la tête ne peut pas être à moins de 6 du joint (au-delà, le puits Ø 6,4 mord dans l'alésage de l'aimant) ; M3 × 10 = 4 mm de filet, M3 × 8 n'en donnerait que 2.
- Tenue : précharge des 2 M3 (centaines de N) ≫ effort d'écartement de la vis de pression de l'aimant ; l'aimant dans le V sert aussi de clé.
- Parois mini 0,6 (alésage, attaches, face extérieure). 1re couche : 293 / 298 mm². Plateau 4 : plateau_4_chariot_O11_4_PETG_012.3mf.

## Rév. O.11.5 (08/12) : axes des galets en vis M3 + écrous prisonniers ; console X− renforcée
- Décision de l’auteur : axes des galets du chariot et des blocs en vis M3 de son coffret (M2 / M3 / M4, écrous, rondelles), écrous prisonniers. Poulies : axes imprimés Ø 3,9 conservés (pas de roulement : le PETG tournerait sur le filet).
- Principe : vis M3 tête cylindrique, tête côté extérieur sur la douille O.11 (nez Ø 3,9), roulement, téton d'appui imprimé (corps Ø 6, nez Ø 3,9) percé Ø 3,2, puis écrou M3 dans une alvéole (5,72 sur plats) avec fente d'introduction (largeur = sur-plats) ouverte vers le dehors. La bague intérieure est pincée entre les 2 nez. Pas de rondelle M3 du commerce contre le roulement (Ø 6 à 7 : frotterait sur les flasques ZZ).
- Chariot : 5 vis M3 × 16 (tête à |y| 31,7 … 34,7) ; écrous à |y| 16,5 … 19 ; fentes vers le haut (galets du dessus) ou vers le bas (galets des balanciers). Blocs des balanciers élargis (x ±4,6 autour de l'axe, z −16,6 … −7). Poches d'allègement de l'avant supprimées (place des écrous).
- Blocs : script autonome claude/blocsO11.py (reprend revO6 → revO8 → revO9, vérifié contre la vue : 16 mm³ d'écart dus à la quantification) ; 6 vis M3 × 12 (tête x −3,7 … −6,7, bout x 8,3) ; écrou x 5 … 7,5 dans un bossage renforcé Ø 9,2 ; fente vers le haut (galets du dessus) ou le bas (galet du dessous) ; parois ≥ 1,0. Blocs plus courts à l'impression (17,5 au lieu de 24,7 : plus d'axes).
- Console du X− : semelle 4 mm (z −11,3 … −7,3), pont x −19,2 … −14,8, y 12 … 19,7, jusqu'à z −15 (dessous à 45°), jambe de force pleine sous la semelle (coin de y 0 à 12, de z −11,3 à −15). Avant : semelle de 3 en porte-à-faux de 12 mm.
- Contrôles : 1 morceau par pièce ; vis et écrous ∩ pièces, tubes, galets, aimant = 0 ; écrou glissé le long de chaque fente : 0 ; alvéoles grossies de 0,6 ∩ autres vides = 0 ; vue 3D : seule interférence = levier libre du X− (normal) ; blocs avec vis : aucune interférence à y −17,2 / −15 / 150 / 315.
- Plateaux : 2 (blocs refaits), 4 (plateau_4_chariot_O11_5_PETG_012.3mf), 6 (facultatif : 4 galets V Ø 15 et 4 galets plats au logement desserré + 7 douilles).
- Visserie : chariot 5 × M3 × 16 + 5 écrous M3, 2 × M3 × 10 (assemblage) ; blocs 6 × M3 × 12 + 6 écrous M3.

## Rév. O.11.6 (08/12) : toutes les poulies sur roulements 693ZZ
- Décision de l’auteur : poulies sur roulements, les mêmes que les galets (693ZZ, 3 × 8 × 4). 14 poulies (12 + 2) : 2 par bloc (empilées), 2 par coin arrière, renvoi P1 (berceau) et P2 (bride) de chaque moteur.
- Poulie poulie12_693 (blocsO11.py) : Ø 12 × 4, gorge en V et rayon de fil 4,8 inchangés (tracé des fils inchangé) ; 693ZZ affleurant des 2 faces (pas de place pour une lèvre : pas des fils A / B = 4,5) ; alésage Ø 8,2, 6 nervures fines au sommet Ø 7,96, entrées chanfreinées 0,2 ; paroi sous le fond de gorge 0,5 (comme le galet V Ø 15). Pose : à l'étau entre 2 cales planes jusqu'à affleurer.
- Supports (supports_O11.py, booléens sur les géométries d'impression O.9, mêmes orientations) : axe imprimé Ø 3,9 coupé à zf − 2,0, son pied sert de nez d'appui Ø 3,9 sur la bague intérieure (dessus de colonne 0,2 plus bas) ; avant-trou Ø 2,6 (vis taraudée) jusqu'à zf − 11 (coins, berceaux) ou jusqu'à 0,6 au-dessus du moteur (brides). Vis M3 tête cylindrique, tête directement sur la bague intérieure : coins et berceaux M3 × 12, brides M3 × 10. Pourquoi pas d'écrou ni de douille sous la tête : au niveau du fil A, il n'y a que 3,5 mm entre le dessus de la poulie (z −6,5) et le dessous du plateau (z −3) ; la tête (3,0) y tient seule.
- Blocs : nez Ø 3,9 sous le roulement du bas (z 8,0), avant-trou Ø 2,6 traversant la semelle, vis M3 × 16 par le dessus (tête z 16,5 … 19,5, plateau à 20), entretoise Ø 4,5 / 3,3 × 0,5 entre les 2 roulements (chapelet de 4) ou rondelle M3 étroite Ø 6 (DIN 433).
- Défaut ancien corrigé : sur le coin arrière gauche, le haut du manchon du rail (z local 32,55) recouvrait de 1,5 mm le flasque bas de la poulie extérieure (fil B, z local 31) depuis la O.6 ; dégagement r 6,4 sous la poulie.
- Contrôles : poulies ∩ supports = 0 (les 8 poulies fixes) ; vis ∩ supports = seulement le filet dans les avant-trous ; vue 3D : aucune autre interférence (seul le levier libre du X−, normal).
- Plateaux : 1 (berceaux), 2 (brides, blocs, coins), 6 (14 poulies, entretoises, galets des blocs et douilles).
- Visserie totale M3 : chariot 5 × 16 + 2 × 10 ; blocs 6 × 12 (galets) + 2 × 16 (poulies) ; coins 4 × 12 ; berceaux 2 × 12 ; brides 2 × 10 ; 11 écrous M3. Roulements 693ZZ : 5 (chariot) + 6 (blocs) + 14 (poulies) = 25.

## Rév. O.11.7 (08/12) : écrous M3 prisonniers sous toutes les poulies
- Remarque de l’auteur : il manquait les écrous prisonniers sur les supports de poulies (O.11.6 : vis taraudées dans le PETG).
- Supports (supports_O11.support_O11_7) : passage Ø 3,2, alvéole d'écrou (5,72 sur plats, 2,7 de haut) au bout de la vis (+0,5 … +3,2 au-dessus du bout), fente d'introduction sur le côté. Directions des fentes : coins vers l'avant (côté bout du rail : écrous à glisser avant d'enfiler le rail), berceaux vers +x, bride gauche à 30°, bride droite vers +y. Colonnes des coins renforcées d'un bossage Ø 9,6 (hors du bout du rail). Parois ≥ 0,6 … 1,0.
- Blocs : écrou dans la semelle (z 1,0 … 3,7), fente vers la face des manchons (face posée à l'impression).
- Contrôles : vis et écrous ∩ pièces = 0 ; écrou glissé le long de chaque fente = 0 ; poulies ∩ supports = 0 ; nez d'appui intacts ; 1 morceau par pièce ; vue 3D : rien de nouveau.
- Visserie : + 10 écrous M3 (coins 4, berceaux 2, brides 2, blocs 2) → 21 écrous M3 en tout.

## Rév. O.11.8 (08/12) : chariot repris (support du X−, raccords)
- Remarques de l’auteur (capture du demi-chariot arrière dans Bambu Studio) : pas assez de place pour les fils du fin de course ; mauvais raccords entre le support du X− et le corps (fente le long de l'arrondi du corps, marche contre la face arrière).
- Balanciers inversés : lame avant à gauche (x −15,7 … −14,3, bras à plat pour x ≤ −4), lame arrière à droite (x 12,9 … 14,3, bras à plat pour x ≥ 7, bras de 12,1, k ≈ 8,5 N/mm, précharge 0,40 → 3,4 N). Les 2 balanciers ne posent jamais à plat au même endroit du plan de joint.
- Dessous gauche du demi-chariot arrière entièrement libre : ≈ 15 × 10 × 20 mm sous les broches du X− (x −17,9 … −3,2, y 0,3 … 10, z −22 … −2) pour souder et passer les fils (contrôlé).
- Support du X− d'un seul tenant (console_X) : talon x −26 … −14,8, y 12,3 … 18,3 hors du corps (hors du manchon du bloc gauche en bout de course) et jusqu'à 20,3 sous le corps, de z −15 jusqu'à +1,5 dans le corps (comble l'arrondi R 3 : plus de fente), arête arrière arrondie R 2 comme le corps ; semelle sous le rupteur et jambe de force pleine noyées dedans ; dessous du talon à 45° au-dessus de l'espace des fils (sans support).
- Fils de l'aimant : sortent de l'encoche vers l'arrière au-dessus du bras arrière (x 7,5 … 10,5, z −8 … −2,5 libre) ; fils du X− : par le dessous gauche puis derrière le chariot (vue 3D : aucun contact).
- Contrôles : tous repassés (1 morceau par pièce, aucune interférence, 5 galets en contact, X− à 20,9, vis et écrous libres) ; 1re couche 304 / 295 mm². Seul le plateau 1 (chariot) change.

## Rév. O.11.9 (08/12) : logements des roulements resserrés d'après la jauge
- Essai de la jauge_693 : le 693ZZ entre correctement au pouce dans la bague à **1 encoche** (nervures Ø 7,88). Les trous de l'A1 mini sortent donc environ 0,08 mm plus grands que prévu.
- NERV_R passe de 3,98 à 3,94 : nervures à Ø 7,88 (serrage nominal 0,06 par nervure) sur tous les logements 693ZZ, c'est-à-dire les galets V et plats du chariot, les galets V Ø 15 et plats des blocs, et toutes les poulies poulie12_693. Alésage Ø 8,2 et lèvre Ø 6,4 inchangés.
- La jauge est inchangée (bague 1 = 7,88 / 2 = 7,96 / 3 = 8,04). Sa bague à 1 encoche correspond désormais aux galets.
- À réimprimer : plateaux 1 (galets du chariot), 3 (galets et poulies des blocs), 6 (poulies). Les dimensions extérieures sont identiques ; seuls les sommets des nervures changent.

## Rév. O.11.10 (08/12) : demi-chariots imprimés face extérieure sur le plateau
- Essais de l’auteur (4 essais) : à mi-hauteur de l'impression, les montants se décollent. Cause : posée sur le plan de joint, chaque demi-pièce est faite de 2 ou 3 îlots séparés (≈ 110 à 190 mm², 32 mm² pour la console du X−) que l'alésage de l'aimant sépare jusqu'à 16 … 18 mm de haut. Leurs flancs intérieurs surplombent à 45° vers l'alésage : le PETG se relève, la buse accroche, et la tour s'arrache.
- Nouvelle orientation : face extérieure sur le plateau, plan de joint en haut. Un seul îlot dès la 1re couche (avant 731 mm², arrière 699 mm²), 20,3 mm de haut au lieu de 26. Les montants montent sur la semelle pleine de 2,7 mm du fond de l'alésage. L'alésage (centré sur le plan de joint, pointe du V vers la face extérieure) s'élargit vers le haut : aucun surplomb.
- Modifications :
  - arêtes de la face extérieure chanfreinées 1,5 × 45° (au lieu des arrondis R 2) ;
  - tétons des galets retirés des pièces et imprimés à part : entretoise_galet (Ø 6 × 3,8 + nez Ø 3,9 × 1,9, percée Ø 3,3), en chapelet de 7 (5 + 2) sur le plateau 1 ;
  - trous horizontaux en goutte (vis des cornes, lamages, vis du X−), pointe vers le nouveau haut ;
  - console du X− portée à 45° depuis le corps (y ≤ x + 37,5 pour x < −19,2 : rien sous y 18,3, place du manchon du bloc gauche) ;
  - puits des vis M3 d'assemblage, ouverts sur le plateau : 2 couches de pont (bande Ø 3,5 × 6,4, puis carré 3,5) sous le siège des têtes.
- Montage d'un galet : vis M3 × 16 → douille (nez vers le galet) → galet → entretoise (nez vers le galet) → pièce → écrou prisonnier.
- Contrôles : tous repassés (1 morceau, aucune interférence, 5 galets en contact, X− à 20,9, vis et écrous libres). Surplombs restants : toits des alvéoles d'écrous et ponts des puits (ponts courts, ≤ 5,7 mm). Seul le plateau 1 change.

## Rév. O.11.11 (08/12) : blocs de la poutre à flasque pleine, imprimés à plat
- Essais de l’auteur : les blocs se décollent systématiquement pendant l'impression. Ils étaient posés debout sur les bouts des 2 manchons : ≈ 200 mm² en 3 îlots (2 bouts chanfreinés + semelle des poulies), avec toute la flasque portée par des supports arborescents.
- Matière ajoutée (demande de l’auteur) : la flasque ajourée (x 3,7 … 8) est remplie jusqu'à son enveloppe convexe, avec la rainure du rail retaillée. Cela ajoute 2,3 cm³ par bloc (gauche 8,5 → 10,8 cm³) et rend la flasque plus rigide. Cette matière ajoutée a été contrôlée contre toute la vue 3D (rail, pieds, coins, moteurs, cabestans, nappes, chariot en bout de course) à y −17 / 0 / 150 / 315 : aucun contact.
- Nouvelle orientation : face d'appui (côté galets) sur le plateau. 1re couche 1 112 mm² (gauche) et 1 100 mm² (droit) en 2 grands îlots (de part et d'autre de la rainure du rail, réunis à 4 mm). Hauteur 15,8 mm. Sans support ni bordure. Axes des galets et manchons debout ; la rainure du rail est à 45°. Surplombs restants : toits des alvéoles d'écrous (ponts de 5,7 mm), petits trous.
- Les 3 tétons sortaient de la face d'appui ; ils sont remplacés par 3 douilles O.11 de forme identique (Ø 6 × 1,4 + nez Ø 3,9 × 0,3), posées nez vers le galet. Un 2e chapelet de 7 douilles est ajouté sur le plateau 3. Galet de bloc : vis M3 × 12 → douille → galet → douille → bloc → écrou.
- Paramètre bloc_O11(flottant, avec_fdc, tetons, plein) : la pièce à imprimer est bloc_O11(…, tetons=False) ; la vue 3D garde tetons=True (douilles collées).
- Plateaux 2 (blocs : couche 0,2, sans support) et 3 (2 chapelets de douilles) refaits.

## Rév. O.11.12 (08/12) : petites pièces en grappes
- Essai de l’auteur (photo du plateau 3) : les petites pièces se détachent une à une. Les entretoises de poulies (0,5 mm) sont arrachées, un galet plat (base ≈ 34 mm² pour 7 mm de haut) est arraché et traîné sur les douilles, et il y a des fils de PETG.
- Les pièces d'une même sorte sont reliées par des barrettes 1,2 × 0,6 posées sur le plateau (1re couche ; 0,5 pour les entretoises de poulies). Chaque grappe n'a qu'une seule 1re couche et ses pièces se tiennent entre elles. Couper à la pince coupante au ras de la pièce. Source : claude/grappes_O11.py.
- Grappes : chapelet de 7 douilles (153 mm²) ; chapelet de 7 entretoises de galet (153 mm²) ; 6 entretoises de poulies (57 mm²) ; 2 et 4 galets plats (73 et 150 mm²) ; 4 et 5 poulies Ø 12 (238 et 298 mm²).
- Plateaux refaits : 1 (chariot), 3 (galets et poulies des blocs), 6 (2 grappes de 5 poulies + cabestans).

## Rév. O.11.13 (09/12) : blocs, galet du dessous sur balancier, manchons à nervures
- Essai de l’auteur : la poutre montée sur les rails ne roule pas librement. Elle se met en parallélogramme quand on la pousse, et les galets des blocs, libres à la main, deviennent durs une fois sur le rail.
- Galets durs : le galet du dessous était rigide, avec un serrage fixe de 0,25 (V) et 0,5 (plats). Le moindre écart de cote du rail ou de l'impression se transformait en effort énorme. Solution (comme le chariot) : balancier. Le bossage du galet du dessous (r 4,6 : écrou, douille, cône) est au bout d'un bras souple. Ce bras est le bras courbe gauche de la flasque, aminci à 3 mm et profond de 4,3 (x 3,7 … 8), encastré dans le montant à y −20,5. Fentes de 0,6 autour, dessous du bras dégagé. Précharge 0,6 mm : k ≈ 6,7 N/mm, soit ≈ 4 N et ≈ 13 MPa. Les 2 galets du dessus restent rigides : ce sont eux qui guident (V du bloc gauche).
- La quille du X− (dôme) était portée par le bossage du dessous ; elle tient maintenant à la flasque par une âme x 7,6 … 10,6, y ±2,5, au-dessus du balancier, dans l'ancien volume de la quille.
- Parallélogramme : les logements carrés des manchons faisaient 10,3 sur plats (≈ 10,4 imprimés, voir la jauge). Avec 0,4 de jeu sur 11 mm de manchon, chaque tube pivotait d'environ 2°, soit plusieurs mm de décalage d'un bout à l'autre de la poutre. Il y a maintenant 8 nervures r 0,3 par manchon (2 par face, sommet à 9,85 sur plats, effilées à l'entrée) : le tube entre serré à la main (ou au maillet doux), sans jeu. Après avoir mis la poutre d'équerre, une goutte de colle cyanoacrylate dans chaque manchon la fige (facultatif).
- Montage : galets et vis posés, enfiler le bloc par le bout du rail en appuyant le galet du dessous vers le bas (le balancier descend de 0,6).
- Contrôles : pièces d'un seul morceau ; en coupant la racine, le balancier se sépare (528 mm³) : il n'est relié qu'à la racine. Balancier descendu de 0 à 1,2 mm : aucun contact avec le corps. Vue 3D (balanciers montés, galets au contact) : blocs ∩ galets, douilles, roulements, poulies = 0 ; blocs ∩ tubes = 2,9 mm³ (écrasement des nervures, voulu) ; matière ajoutée ∩ reste de la vue = 0 ; chariot : seul le levier libre du X− (normal). Impression : 1re couche 1 074 / 1 065 mm², sans support.
- Plateau 2 refait.

## Rév. O.11.14 (09/12) : rail droit et tube arrière de la poutre posés à plat
- Question de l’auteur : le rail des galets plats ne devrait-il pas être tourné de 45° ? Oui. Un galet plat bombé sur l'arête du tube (R ≈ 0,4) appuie sur une toute petite surface, avec une forte pression sur le PETG : piste creusée, roulement irrégulier, sensible aux défauts de l'arête extrudée. La pointe ne sert qu'aux galets V. Décision : les deux (rail droit et tube arrière de la poutre).
- Rail droit (galets plats des blocs) posé à plat. Bloc droit :
  - galets du dessus à z 10 (5 + 5, au lieu de 12,07) ;
  - galet du dessous sur balancier à −10 + 0,6 ;
  - dégagement du rail carré (x ≤ 5,6 ; |z| ≤ 5,6).
- Impression du bloc droit : le dégagement est un pont de 11,2 mm à 1,9 mm du plateau. C'est inévitable : un toit à 45° traverserait la flasque, épaisse de 4,3 mm. Le rail garde 0,6 de jeu. 1re couche 747 mm².
- Tube arrière de la poutre (y +28) posé à plat :
  - manchons arrière des 2 blocs à logement carré à plat, nervures réorientées ;
  - demi-chariot arrière : galets plats à z ±10 (au lieu de ±11,9), bloc du balancier arrière recentré sur l'axe (z −14,6 … −5,5). Annulé en O.11.15.
- Pied avant droit et coin arrière droit, refaits à partir des pièces d'origine (rails_O11.py) :
  - manchon du rail extérieur 15,1 de large, dessous en V à 45° et toit extérieur à 45° ;
  - logement carré 10,3 avec toit intérieur à 45° : imprimé debout (axe du rail couché) sans aucun pont, le rail tenu par les pentes du toit (0,3 de jeu) ;
  - manchon du coin arrière droit commencé à 1 mm en retrait (le manchon du bloc droit le touchait en bout de course, y 315).
- Contrôles : contrôles du chariot tous à 0 (5 galets en contact, X− à 20,9). Vue 3D complète, poutre à y −17 / 0 / 150 / 315 : aucune interférence poutre / pièces fixes (sauf le levier du Y−, normal). Galets des blocs ∩ rails = 0, au contact. Rail ∩ manchons des supports = 0, même grossi de 0,1. Pièces d'un seul morceau.
- Plateaux refaits : 1 (demi-chariot arrière), 2 (blocs), 4 (supports Y). Rien à recouper : le rail droit et le tube arrière de la poutre sont simplement tournés de 45° au montage.

## Rév. O.11.15 (09/12) : chariot conservé, galets plats du chariot Ø 13,81
- Remarque de l’auteur : avec le tube arrière à plat, l'écart entre les galets plats du chariot est trop grand. Il ne veut pas réimprimer le chariot.
- La modification O.11.14 du demi-chariot arrière est annulée : le chariot est identique à la O.11.10 déjà imprimée (vérifié par booléens : 0 mm³ d'écart). Axes des galets plats à ±11,905.
- Galets plats du chariot agrandis : rayon 11,905 − 5 = 6,905, soit Ø 13,81 × 7, bombé 0,4. Même 693ZZ et même logement (nervures Ø 7,88). Précharge du balancier arrière inchangée (0,4 mm, ≈ 3,4 N).
- Jeux : haut du galet du dessus à z 18,8 (plateau à 20) ; bas du galet du dessous à −18,8 (fond à −23).
- Contrôles : 5 galets au contact sans pénétration. Vue 3D : aucune nouvelle interférence (blocs en bout de course compris).
- Les galets plats des blocs restent Ø 10 (bloc droit refait en O.11.14, axes à ±10).
- Impression : grappe de 2 (grappe_galets_plats_chariot_O11_15_x2) sur le plateau 1, et fichier à part galets_plats_chariot_O11_15_PETG_012.3mf.

## Rév. O.11.16 (10/12) : fichier d'impression du bloc droit corrigé
- Remarque de l’auteur : le bloc droit semble inversé. C'est exact : la vue 3D montrait le bon bloc droit (miroir en x du bloc construit), mais le fichier d'impression était une simple rotation du bloc construit, donc son symétrique. Tant que le bloc était symétrique en y (jusqu'à la O.11.12), les deux revenaient au même. Depuis la O.11.13 (balancier d'un seul côté) et la O.11.14 (manchon arrière carré), le fichier donnait un bloc avant / arrière permutés : manchon carré à l'avant, balancier du mauvais côté.
- Correction : blocsO11.bloc_impression(droit), qui prend le miroir puis une rotation (dét. +1, −x vers le haut). Vu de dessus tel qu'imprimé : manchon carré à droite sur le bloc gauche, à gauche sur le bloc droit. Plateau 2 refait.

## Rév. O.11.17 (10/12) : moteurs tournés, connecteur vers l'électronique
- Remarque de l’auteur (photo) : les fils des moteurs partent vers le haut de l'échiquier, vers les rails, au lieu d'aller vers l'électronique à l'avant.
- Les moteurs sont tournés de 180° autour de leur axe. Les trous de fixation (carré de 31) et l'axe ne bougent pas : bride, poulie de renvoi et cabestan sont inchangés.
- Berceaux (moteurs_O11.py) : encoche de 18 mm dans la paroi avant (y −115 … −113,3), sur toute la hauteur de la paroi (z −46 … −37,3) : pas de pont à l'impression. L'encoche arrière d'origine est gardée, on peut donc monter le moteur dans les deux sens. Le connecteur dépasse vers l'avant jusqu'à y −119.
- Contrôles : moteur tourné ∩ berceau = 0 ; vue 3D : aucune nouvelle interférence. Surplombs des berceaux inchangés.
- Plateau 5 refait (berceaux seulement à réimprimer).

## Rév. O.11.18 (10/12) : fin de course Y− sur le pied avant gauche
- Question de l’auteur : pourquoi la fin de course de l'axe des blocs est-elle sur le bloc gauche (mobile) plutôt que sur le support fixe à côté du moteur gauche ? Choix O.5 : ses fils rejoignaient le câble mobile de la poutre. En fixe : fils immobiles et courts, plus rien de mobile sous la poutre. Décision de l’auteur : ne modifier que le pied avant gauche (le bloc gauche est conservé tel qu'imprimé).
- Micro-rupteur (12,8 × 6,5 × 5,8) sur le pied avant gauche (fdc_y_O11.py), placé en global :
  - corps x −16,5 … −3,7, y −60,5 … −54, z −32,9 … −27,1 ;
  - bouton vers +y (vers le bloc), levier le long de x, articulé côté +x ;
  - posé sur un socle plein sur le fond, contre le côté intérieur du manchon du rail ; 2 avant-trous M2 (vis M2 × 10 par le dessus).
- La place du rupteur et du levier est dégagée dans l'ancien dôme du pied.
- Le levier est poussé par la face avant (y local −36) de la semelle de rupteur du bloc gauche, qui devient une simple butée. Positions de la poutre :
  - contact à y −14,8 ;
  - bascule ≈ −15,8 (avant : ≈ −16,3) ;
  - levier à fond ≈ −16,8 ;
  - corps du rupteur touché à −18,1 ; pied touché à −18,4.
- W8 : fils fixes d'environ 20 cm du pied avant gauche vers l'électronique (avant : environ 80 cm, mobiles le long du rail).
- Contrôles : le socle ne touche ni le rail, ni le berceau, ni les câbles ; vue 3D : seul le levier est poussé par le bloc en bout de course. Plateau 4 refait.

- Correctif (remarque de l’auteur) : sur le coin arrière droit, l'union du manchon carré (O.11.14) avait rebouché l'alvéole d'écrou M3 et le passage Ø 3,2 de la poulie la plus proche du bout du rail. rails_O11.revider_O11_7 recoupe maintenant dégagements, passages et alvéoles. Contrôle : écrous et vis ∩ coin = 0 (les 2 poulies), écrous glissés le long des fentes sans interférence, rail ∩ coin = 0. Le coin arrière gauche, les berceaux et les brides avaient bien leurs alvéoles (contrôlé).

## Rév. O.11.19 (10/12) : coins arrière, écrous accessibles de l'extérieur
- Remarque de l’auteur : pas de logement d'écrou visible sur le coin arrière gauche. Le logement existait, mais la fente de la poulie côté rail (285° à gauche, 315° à droite) débouchait dans le manchon du rail : il fallait glisser l'écrou avant d'enfiler le rail, et rien ne le signalait.
- Les 2 coins sont refaits à partir des pièces O.9 (supports_O11.support_O11_7, nouveaux angles dans anciens/angles_ecrous.json) :
  - fente de la poulie côté rail tournée vers l'extérieur de l'échiquier (gauche 180°, droite 0°) ;
  - fente de l'autre poulie vers l'arrière (90°) au lieu de l'avant, à la demande de l’auteur : les 4 écrous s'insèrent par l'extérieur. Si les coins sont un jour vissés contre des parois, poser les écrous avant de les fixer ;
  - manchon carré du coin droit refait par-dessus (rails_O11, source anciens/coin_arriere_droit_O11_19.json).
- Contrôles : écrous et vis ∩ coins = 0. L'écrou glisse sans interférence et sort de la pièce à 6 … 8,5 mm. Rails ∩ coins = 0 ; poulies, roulements, vis ∩ coins = 0 ; vue 3D : rien de nouveau. Surplombs ≈ 97 … 99 mm² (inchangés).
- Plateau 4 refait ; fichier à part : coins_arriere_O11_19_PETG_02.3mf.

## Plateaux d'impression rangés par fonction (08/12)
Demande de l’auteur : plateaux par fonction (chariot, supports X, supports Y, moteurs, le reste). Une plaque s'imprime avec une seule hauteur de couche : les pièces fines (0,12) sont sur des plateaux à part.
| N° | Fonction | Couche | Contenu |
|---|---|---|---|
| 1 | Chariot | 0,12 | 2 demi-chariots, 4 galets V O.11, 2 galets plats, 7 douilles, jauge 693 |
| 2 | Supports X : blocs | 0,2 + supports arborescents + bordure | bloc gauche, bloc droit |
| 3 | Supports X : galets, poulies, douilles | 0,12 | 4 galets V Ø 15, 4 galets plats, 4 poulies 693, 4 entretoises, 7 douilles |
| 4 | Supports Y | 0,2 | 2 pieds avant, 2 coins arrière |
| 5 | Moteurs | 0,2 | 2 berceaux, 2 brides |
| 6 | Supports Y et moteurs : poulies, cabestans | 0,12 | 2 cabestans, 10 poulies 693 (8 + 2) |
| 7 | Le reste | 0,2 | platine électronique, bride J1, bouton de trappe, poussoir et socle de pose des 693 |
Fichiers P1 … P7 (claude/plateaux_fonction.py : rangement en étagères). Retirés : anciennes poulies Ø 12 à axe imprimé, anciens galets V15 / plats et douilles 693 à nez 4,2.

## Contrôles (controles_O11.py)
Pièces d'un seul morceau ; avant ∩ arrière = 0 ; vis M2 : têtes et tournevis (Ø 3,8, 30 mm) libres, tiges seulement dans les avant-trous de l'avant ; pièces ∩ tubes = 0 (même tubes grossis de 0,6) ; pièces ∩ aimant = 0 ; les 5 galets touchent leur tube sans le pénétrer ; galets ∩ pièces = 0 (enveloppes à 0,3 hors axes) ; haut des galets z 18,92 (plateau 20), bas −18,92 (fond −23) ; blocs gauche et droit en bout de course (x 18,95 et 315) : rien ne touche (sauf le levier libre du X−, qui fléchit) ; tête de vis de l'aimant libre (tube, galet plat).

## Points à valider aux essais
- Précharge réelle des balanciers (poncer la lame si trop dur).
- Tenue des vis M2 dans les avant-trous de 1,6 (PETG) : ne pas forcer au serrage.
- Roulage des galets V bombés sur les tubes nus.

## O.11.20 (10/12/2026) — brides moteur renforcées, pont avant des berceaux

**Brides (hauts de support moteur).** La colonne Ø 8 de la poulie P2 ne laissait que 0,7 mm de paroi autour de l'alvéole
de l'écrou M3 (5,72 sur plats, 6,6 sur angles), et la fente d'introduction l'ouvrait : elle cassait à l'insertion de
l'écrou ou au vissage de la poulie. Correction (`supports_O11.bride_O11_20`) :
- bossage plein Ø 13 de la plaque jusqu'à 0,45 sous la poulie, cône vers Ø 8 juste sous la poulie (dégagement de la
  poulie inchangé) ; limité au flanc d'origine côté pied avant ;
- même alvéole et même fente latérale qu'en O.11.7 (gauche 30°, droite 90°), vis M3 × 10 inchangée ; paroi ≈ 3 mm ;
- dégagement Ø 6,2 au-dessus de la tête de la vis moteur voisine (± 15,5 ; 15,5).
Section au niveau de l'écrou : 75 mm² (au lieu de 44 à gauche et 18 à droite). Aucune interférence avec la scène.

**Berceaux (bas de support moteur).** L'encoche avant de la O.11.17 (connecteur) ouvrait le cadre : même pont qu'à
l'arrière, recopié en miroir (`moteurs_O11.berceau_O11_20`) : 2 montants posés sur les parois, traverse de 3 mm à
z 12,5 – 15,5 au-dessus de l'encoche (connecteur jusqu'à z 7,5, encoche jusqu'à 11). Imprimé debout comme à l'arrière
(pont de 20 mm).

Fichiers : plateau P5 reconstruit ; `moteurs_O11_20_PETG_02.3mf` (les 4 pièces) ; anciennes géométries dans
`anciens/*_O11_19.json`.

## O.11.21 (10/12/2026) — cabestans à 2 gorges, fil en 2 brins noués, tension par la bague

**Problème (l’auteur, au montage)** : sur le tambour lisse de 7 mm, les 2 brins d'un même fil (vers P1 et vers P2)
s'enroulaient l'un vers l'autre, se chevauchaient et se coinçaient ; tendre le fil aux cornes du chariot était peu
pratique. Fil tressé Ø 0,13.

**Nouveau cabestan (cabestans_O11.py)**, 2 pièces par moteur :
- **Moyeu** (fixé sur l'arbre) : alésage en D sur le méplat, vis sans tête M3 × 4 dans la collerette (z −20,6 … bas
  de la joue), clé de 1,5 passée sous la joue (vis vers +x à gauche, vers −x à droite) ; joue basse à 45° ; gorge
  basse de 1,6 (brin vers P1) ; joue de séparation Ø 33 × 1 ; 4 avant-trous M2 (r 10, à 0/90/180/270°) ; puits Ø 3 du
  nœud (135°), ouvert dessus, relié à la gorge par un trou Ø 1.
- **Bague** (libre sur l'arbre, posée sur la séparation) : gorge haute de 1,6 (brin vers P2), joue haute Ø 34 × 0,8 ;
  2 lumières en arc ± 48° (r 10) avec lamage 0,6 pour 2 vis M2 × 8 ; puits du nœud (90°).
- Tambour r 14,935 : fil au rayon 15,0 (pas/mm GRBL inchangés). Gorges centrées à z_fil ∓ 1,3 ; brins horizontaux
  (tangents à P1 et P2 à y −92 ∓ 15, comme avant), inclinés de ≈ 2° (P1) et ≈ 3° (P2). 8 tours de 0,13 = 1,04 mm.
- Sommets : gauche (B, −13) bague −10,1, têtes M2 −8,7 ; droit (A, −8,5) bague −5,6, têtes M2 −4,2 (plateau −3).
- Contrôles : 1 morceau par pièce ; aucune interférence avec la vue (bride, poulies, vis moteur, berceau, câbles) ;
  vis M2 libres dans les lumières sur ± 47°.
- Impression : les 2 pièces retournées (face du dessus sur le plateau), sans support, couche 0,12, 100 %.

**Montage** : chaque fil coupé en 2 brins ; bout « chariot » pincé dans sa corne (sans tension) ; bout « cabestan »
passé par le trou de sa gorge, ressorti par le puits, 3 nœuds simples, tiré pour coincer le nœud ; 4 tours ½ par
gorge (chariot au milieu de la course). Sens (vu de dessus, en suivant le brin de sa poulie vers le nœud) : gauche,
brin bas anti-horaire et brin haut horaire ; droit, l'inverse (schéma enroulement_O11_21.png). Tension : poutre contre
les 2 pieds avant, tenir le moyeu, tourner la bague dans le sens qui enroule son brin (gauche : horaire ; droit :
anti-horaire), ≈ 10 N, serrer les 2 M2. 96° de réglage par position (25 mm de fil) ; au-delà, reporter les vis dans
les 2 trous suivants. Retendre après quelques heures.

Visserie : 2 vis sans tête M3 × 4, 4 vis M2 × 8. Plateau P6 refait ; fichier à part cabestans_O11_21_PETG_012.3mf.

## O.11.22 (11/12/2026) — bague du cabestan avec sa propre joue basse
- Remarque de l’auteur : la gorge haute était fermée en bas par la joue du moyeu ; le fil pouvait se coincer dans le
  joint entre la bague et le moyeu.
- La bague a maintenant sa propre joue basse (Ø 32,4 ; cône à 45° côté gorge, 0,3 de plat dessous) : chaque gorge est
  d'une seule pièce (gorge basse dans le moyeu, gorge haute dans la bague). Le joint bague / moyeu est entre 2 joues
  (Ø 32,4 et 33), à 1,2 mm au-dessus du rayon du fil : hors de portée.
- Gorges ramenées à 1,4 (8 tours de 0,13 = 1,04) ; joue haute du moyeu 0,6. Gorge haute centrée à z_fil + 1,32, gorge
  basse à z_fil − 2,25 : ≈ 3,4° pour les 2 brins (P2 à ≈ 22 mm, P1 à ≈ 38 mm).
- Têtes des vis M2 : −8,8 (gauche), −4,3 (droit ; plateau à −3). Cabestan gauche : vis sans tête à z −19,3 ; un
  passage Ø 3,4 creusé sous la joue basse laisse entrer la vis et la clé.
- Contrôles repassés : 1 morceau par pièce, aucune interférence avec la vue, vis M2 libres sur ± 47°, vis sans tête
  posable par l'extérieur. Plateau P6 refait ; fichier à part cabestans_O11_22_PETG_012.3mf.
