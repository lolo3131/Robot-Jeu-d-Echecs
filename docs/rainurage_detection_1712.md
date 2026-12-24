# Rainurage du plateau et intégration des capteurs (plan du 17/12/2026, mis à jour le 18/12/2026)

**Rainurage terminé le 19/12/2026** (photos du dessus et du dessous de l’auteur) . **Ampoules, diodes et fils soudés (20/12/2026, dit par l’auteur)** ; mesure de ①→③ avec l'aimant : 666 Ω sur les 8 premières cases (valeur de diode en mode ohmmètre, d'après Claude) ; contrôles à faire sur les 64 cases : sens inverse et sans aimant = circuit ouvert, croisements ouverts, voisins ouverts. **Point du 20/12 (dit par l’auteur) : les 64 cases sont testées et retestées ; 3 ampoules qui ne marchaient plus ont été changées ; décision de rester sur les ampoules reed** (capteurs Hall en solution de secours : claude/detection_hall_2012.md, non lancée). Au 20/12, nappes, vernis et collage des cases n'étaient pas encore faits ; **les cases sont collées depuis le 22/12** (voir « Collage des cases »). Cette note remplace, pour l'implantation dans le plateau, la section « Matrice des cases » de claude/cablage_electrique_revL.md (rainure 2,8 × 2,2, nappe au pas de 1,27, cases de 55 mm : périmée). Schéma électrique de la matrice et brochage : claude/cablage_electrique_revN8.md et claude/n8_sheets.py.

## Collage des cases (22/12/2026)
- Les 64 cases sont collées directement sur le plateau avec de la **colle à bois D2**.
- Bois : noyer (foncées) ; cases claires probablement en hêtre (noté « érable moucheté » à la réception).
- Après collage : ponçage terminé ; case f8 restée fermée au contrôle, ampoule changée ; 1re couche de vitrificateur passée.
- Finition retenue : vernis puis cire.

## Données de l’auteur
- Cases reçues le 18/12 : **51,00 × 51,00 × 2,25 mm** (épaisseur réelle ; le plan du 17/12 comptait 2 mm), bois clair (probablement du hêtre) et noyer (foncées). Montage à blanc fait le 18/12 (photos) ; l’auteur démarre l'intégration des capteurs avant de coller les cases.
- Cases collées directement sur le plateau : 5 + 2,25 = **7,25 mm** au total (calcul).
- Plateau : **contreplaqué 5 plis de 5 mm** (≈ 1 mm par pli). Le 3 mm, trouvable, est écarté : trop souple, le plateau ploierait (la rigidité en flexion varie comme l'épaisseur au cube : 3 mm ≈ 22 % du 5 mm).
- **Rainures de 3 mm** (une seule profondeur, plus de poches) : il reste 2 mm sous les rainures.
- Marge au-dessus de l'électroaimant : 2 à 3 mm avec 7 mm de total (17/12), donc **1,75 à 2,75 mm avec 7,25** (calcul). La hauteur de l'électroaimant est réglable : à revérifier au montage.
- Nombre d'aimants par pièce à ajuster plus tard selon le poids.

## Contreplaqué 5 plis : ce que la rainure traverse (calcul, à vérifier sur la tranche)
- Plis de ≈ 1 mm : 1 (face, fil en x), 2 (fil en y), 3 (x), 4 (y), 5 (dessous, x).
- Une rainure de 3,0 mm traverse les plis 1 à 3 ; il reste les plis 4 et 5, de fils croisés, donc une base équilibrée (ce ne serait pas le cas avec un 3 plis).
- Le fond de rainure tombe sur le joint de colle entre les plis 3 et 4 : mesurer l'épaisseur réelle du contreplaqué, essayer sur une chute, utiliser une fraise hélicoïdale qui pousse la matière vers le bas.
- Ampoule Ø 2,5 posée au fond d'une rainure de 3 mm : son sommet est à 0,5 mm sous le dessus du plateau, son axe à 1,75 mm.

## Sens du bois (examen des photos du 18/12)
| Élément | Sens du fil |
|---|---|
| Pli de face du contreplaqué | grand côté (650 mm), donc x (files a → h). Petites fentes de déroulage parallèles au fil, visibles dans la bande hors cases. |
| Cases noyer | y (rangées), en travers du fil du plateau, toutes dans le même sens (quelques-unes obliques de ±20° environ). |
| Cases érable | **non lisible sur les photos** (mouchetures alignées sur y). À vérifier sur les chants : les 2 chants de bout de fil sont plus rugueux et plus poreux. |

Avis de Claude (non validé par l’auteur à ce jour) :
- Garder toutes les cases, érable compris, avec le fil en y (un quart de tour suffit pour une case carrée). Le mouvement du bois, important en travers du fil (de l'ordre de 0,3 à 0,5 mm par case entre l'hiver et l'été), se fait alors selon x, l'axe le plus raide du contreplaqué ; les fentes de déroulage du pli de face sont en travers du fil des cases.
- Risque principal : le cintrage (2,25 mm de bois massif sur une seule face de 5 mm). Estimation grossière : le pire cas se compte en millimètres, et il mange le jeu de 3 mm prévu pour la flexion du plateau.
- Parades : cases acclimatées plusieurs jours dans la pièce de collage ; huile ou vernis sur les 2 faces du plateau et sur les tranches des cases ; contrôle de planéité à la règle après rainurage, après collage, puis une semaine plus tard.
- Une fois collées avec le fil en y, les cases forment une peau de bois dur qui rigidifie surtout l'axe y, l'axe faible de ce contreplaqué (estimation, à condition d'un collage sur toute la surface, à plat, sous presse ou lesté).

## Plan de rainurage (17/12, révisé le 18/12 : le dessus reste dans les 64 cases)
- Fraise Ø 3. Cotes = axe de fraise, coin a1 des cases = 0, x à droite, y vers le fond vu du joueur (LED et logo à gauche).
- Colonnes (dessus) : x = 17,5 + 51 i, de y 5 à 382,5. Rangées (dessus) : y = 13,5 + 51 j, de x 5 à 401,5. (Avant le 18/12 : colonnes jusqu'à y −10 et rangées jusqu'à x −12, donc hors des cases.)
- Case : « L » de 27 mm à y = 25,5 + 51 j depuis la colonne, puis 12 mm vers le bas à x = 44,5 + 51 i.
- Ampoule : verre de x 25,5 + 51 i à 39,5 + 51 i (début au centre de la case). Diode verticale, bague (cathode) vers le bas, côté rangée.
- Collectrices : x = −12 et y = −10, largeur 12 (nappe à plat, décision du 18/12) ; départ vers le logo à gauche, ≈ 23 de large. **Depuis le 18/12 elles sont sur la face inférieure** (voir « Sorties par le dessous »).
- **Mis à jour le 18/12** : rangées et colonnes en **fil de cuivre nu Ø 0,5 mm** (QWORK T2, 50 m, 9,99 €, pas de fil isolé). Les colonnes passent au-dessus des rangées ; à chacun des 64 croisements, une **croix imprimée** **8 × 8 mm** (portée de 6 à 8 le 19/12 ; décision de l’auteur du 19/12, remplace le ruban Kapton) est collée à la cyanoacrylate gel (décision du 19/12, plutôt que la colle chaude) sur le fil de rangée avant de poser le fil de colonne. **Version 2 (19/12, après essai 3D de l’auteur : gorges carrées rejetées)** : coins extérieurs arrondis (R 0,8), angles rentrants vifs en plan (demande de l’auteur) avec **arêtes inférieures arrondies (R 0,35) sur tout le pourtour** (v4 du 19/12, d'après le croquis de l’auteur : le fond de la rainure fraisée a des angles arrondis et non d'équerre), hauteur **2,3** (ramenée de 2,4 à 2,3 le 19/12), bras de **2,8 mm de large sur toute la hauteur** (3,0 possible ; v5 du 19/12 : le décrochement de 0,2 mm en tête, qui ramenait le haut à 2,4, est supprimé). Dessus : gorge ronde à **clip** pour le fil de colonne (cavité Ø 0,54, col de 0,38, entrée évasée 0,6) ; dessous : gorge en U 0,64 × 0,6 (profondeur portée de 0,5 à 0,6 le 19/12) pour le fil de rangée (la croix se pose sur le fil tendu). Il reste 0,88 mm de matière entre les deux fils au croisement ; le dessus du fil de colonne est à 2,0 mm au-dessus du fond de rainure, soit 1,0 mm sous la face du plateau (à contrôler pour le collage des cases). Livrée en **grappe de 8** (2 × 4, 18 × 38 × 2,3 mm, pas de 10 mm, barrettes 0,8 × 0,4 à couper à ras ; 8 grappes = 64 croisements). Générateur : `claude/grappe_croix_isolation.py` (paramètres : largeur de bras, largeur du col). Imprimées et posées (photos du 19 et du 20/12). Note d'origine : le col de 0,38 est à la limite de la buse 0,4 ; si le fil ne s'encliquette pas ou si le col se bouche, relancer avec un col de 0,42 ou 0,46 (2e argument du script). Premier générateur `claude/croix_isolation_croisements.py` (rainures rectangulaires, plaque de 72) : abandonné. Plus de raccord fil nu / isolé.
- **Soudures d'une case (3, repérées ①②③ sur la vue du 18/12)** : ① colonne ↔ patte gauche de l'ampoule, en (17,5 + 51 i ; 25,5 + 51 j) ; ② patte droite de l'ampoule ↔ anode de la diode, en (44,5 + 51 i ; 25,5 + 51 j) ; ③ cathode (bague) de la diode ↔ fil de rangée, en (44,5 + 51 i ; 13,5 + 51 j). Longueurs de patte libres à prévoir : 8 mm entre la colonne et le verre, 5 mm entre le verre et la diode. Diode verticale : anode en haut côté ampoule, bague en bas côté rangée (le courant va de la colonne vers la rangée).
- **Schéma de câblage des cases (19/12)** : PDF « Schema cablage des cases » en 2 feuilles (matrice 8 × 8 avec ampoules et diodes, GPIO, tirages ; détail d'une case avec soudures ①②③) ; générateur `claude/cablage_cases.py`. Rangée 8 en haut, files a → h à gauche, joueur en bas ; colonnes a à d tirées au 3,3 V par R30 à R33 (10 kΩ), e à h par le tirage interne ; GPIO colonnes 36, 39, 34, 35, 32, 33, 25, 26, rangées 27, 14, 13, 18, 19, 21, 22, 23 (rév. N.8).
- 192 soudures, 64 croisements. Le fil, souple et courbe en sortie de bobine, se redresse par traction ; le nettoyer au papier de verre fin puis à l'alcool isopropylique avant la pose, et souder avec un flux le jour même.
- **Vernis** (décision de l’auteur, 18/12) : un coup de vernis sur les fils de cuivre une fois tout en place, avant de coller les cases, pour limiter l'oxydation. Ordre : tout souder, tester les 64 cases et les 64 croisements (circuit ouvert entre chaque rangée et chaque colonne), puis vernir, laisser sécher complètement, retester, et seulement ensuite coller les cases. Garder le vernis hors de la face supérieure du plateau (surface de collage des cases) : masquer ou nettoyer les bords des rainures.
- Brochage ESP32 (rév. N.8, claude/n8_board.py) : files a à h = GPIO 36, 39, 34, 35, 32, 33, 25, 26 ; rangées 1 à 8 = GPIO 27, 14, 13, 18, 19, 21, 22, 23.
- Les 8 rangées de rainures (suivant x) sont dans le sens du fil du pli de face : le bord de la rainure peut éclater ; les 8 colonnes (suivant y) coupent les fibres du pli de face.

## Sorties par le dessous (18/12/2026 : rien du dessus hors des 64 cases)
Demande de l’auteur (18/12) : aucune rainure sur la face supérieure en dehors des 64 cases ; au bord du plateau, on perce et on reprend la rainure par le dessous. Cotes dans le même repère (vue de dessus, coin a1 = 0), contrôlées par calcul le 18/12. Plan d'ensemble et zoom du coin a1 : dessinés le 18/12 (dessus en trait plein, dessous en tirets).
- **Dessus** : toutes les rainures sont dans le carré 0 … 408. Axes de fraise : x 5 … 401,5 et y 5 … 382,5, soit des bords de rainure à 3,5 mm au moins du bord du carré (les cases les recouvrent). Plus aucune rainure de collecte sur le dessus.
- **16 perçages traversants Ø 2** (il reste 2 mm de contreplaqué sous le fond des rainures), centrés sur le bout de chaque rainure : colonnes en (17,5 + 51 i ; 5), rangées en (5 ; 13,5 + 51 j). Distance mini à une autre rainure du dessus : 8,5 mm axe à axe.
- **Dessous**, rainure de 3 mm de large, ≈ 1,5 mm de profondeur (à valider), de chaque perçage jusqu'au bord de la collectrice : colonne i de (17,5 + 51 i ; 5) à (17,5 + 51 i ; −4), 9 mm ; rangée j de (5 ; 13,5 + 51 j) à (−6 ; 13,5 + 51 j), 11 mm. Elles ne recouvrent le dessus qu'aux perçages. Le fil nu se prolonge dans la collectrice jusqu'à sa soudure sur la nappe.
- **Collectrices du dessous, nappe à plat (décision de l’auteur, 18/12)** : poches de **12 mm de large**, ≈ **2,5 mm de profondeur** (proposition : il reste 2,5 mm de contreplaqué ; hors du carré des cases, aucune rainure du dessus ne les recoupe), fraise Ø 3 en plusieurs passes.
  - Rangées : poche x −18 … −6 (axe x = −12), de y −4 à ≈ 374. Colonnes : poche y −16 … −4 (axe y = −10), de x −18 à ≈ 378.
  - Nappe 8 conducteurs, pas 1,27 mm, largeur ≈ 10,2 mm, une par collectrice. Une nappe 28 AWG fait ≈ 1 mm d'épaisseur : **à mesurer au pied à coulisse**, et **à compter** (8 conducteurs exactement ; couper à 8 si elle en a davantage). Bord rouge = conducteur 1, côté fils.
  - **Pelage en escalier** : au droit de chaque fil, le conducteur du bord de la nappe est dénudé sur 2 mm et soudé au fil nu ; les conducteurs déjà servis sont coupés derrière. Rangée j sur le conducteur j (j = 0 … 7) en (−7,56 − 1,27 j ; 13,5 + 51 j) ; colonne i sur le conducteur i en (17,5 + 51 i ; −5,56 − 1,27 i). Rangée 1 et colonne a sont les plus près du coin. 16 soudures en plus : **208 au total** (192 + 16).
  - Départ vers le logo : les deux nappes sortent à gauche côte à côte, ≈ **23 mm de large** (y −16 à 7), longueur à fixer. La nappe des rangées est repliée à 45° au coin (axe de départ y = 1,2) ; la nappe des colonnes part droit. Le pli double l'épaisseur sur quelques millimètres : poche à 2,5 mm de profondeur à cet endroit.
  - Coté : le plan « dessous_collectrices_nappes_a_plat » (18/12). Calcul fait par script ; le départ n'est pas validé contre la position réelle du logo ni les pièces du dessous.
- Le fil nu de chaque rangée et de chaque colonne reste continu : dessus, perçage, rainure du dessous, soudure sur la nappe. La liaison nappes → électronique (connecteur côté ESP32) reste à fixer ; isolant de nappe en PVC : dénuder au fer en chauffant 2 secondes au plus (estimation).
- Tout doit être noyé dans le plateau : aucun fil ni soudure en saillie sous le plateau (jeu de 1,75 à 2,75 mm au-dessus de l'électroaimant ; dans la O.11.6, 3,5 mm entre le dessus des poulies et le dessous du plateau, calculé avec un plateau de 3 mm : à revérifier avec 5 mm).
- Le vernis (voir plus haut) se passe aussi sur les fils des rainures du dessous.
- Inchangés : 64 croisements (croix imprimée à clip 8 × 8 × 2,3 mm au lieu du Kapton), 192 soudures dans les cases (plus 16 sur les nappes).

## Composants (état au 18/12)
- **Ampoules reed** : reçues, sachets HeyNana de 25 pièces (normalement ouvertes, verre). Il en faut 64 : 3 sachets = 75. Nombre de sachets à confirmer. Sur la photo, un corps de verre paraît plus gros que les autres : mesurer.

## Contrôles avant rainurage (révisés le 18/12)
1. **Cases** : pied à coulisse sur 4 ou 5 cases (51,00 × 51,00 × 2,25) ; 8 cases alignées = 408,00 mm ; épaisseur des 64 cases (dispersion au-delà de 0,05 mm = marche d'escalier visible entre cases).
2. **Ampoules** : Ø du verre ≤ 2,8 mm (rainure de 3), longueur ≈ 14 mm ; tri à l'ohmmètre avec un aimant de pièce à 4–5 mm (calcul : 2,25 de case + 1,75 jusqu'à l'axe de l'ampoule = 4,0 mm, plus le fond de puits et le feutre éventuel) ; garder les plus sensibles pour les 64 cases. Pattes pliées à 2–3 mm au moins du verre, pince plate tenue entre le verre et le coude.
3. **Essai d'une ampoule** sur une chute de ce contreplaqué 5 plis (rainure de 3 mm à la fraise Ø 3), sous une vraie case de 2,25 mm, avec une pièce Art déco et son aimant :
   - ferme au centre et avec la pièce désaxée de ±4 mm en x et en y ;
   - ne ferme pas avec la pièce sur la case voisine (51 mm) ;
   - rouvre au retrait de la pièce, aussi avec l'aimant 3 fois plus fort recherché (15/12) ;
   - ne reste pas collée après le passage de l'électroaimant dessous.
4. **Lecture réelle de la matrice** : testée en simulé seulement (atelier, page Cases). Valider 1 ou 2 ampoules reliées à l'ESP32 avant de câbler les 64.
5. **Les 64 cases testées avant de coller** (inaccessibles ensuite) : atelier, test des 64 cases et diagnostic de la matrice (rangée ou colonne coupée ou à la masse, fantômes).
6. Plateau fragile entre rainurage et collage : le manipuler posé à plat sur un support.
7. **Course** : 7 × 51 = 357 mm entre les rangées 1 et 8 (centres de cases 25,5 → 382,5) ; le firmware est calé sur 25 → 375 (350 mm). Appli et calibration à passer à 51.
8. **Perçages et rainures du dessous** (18/12) : essai sur la même chute : perçage Ø 2 au bout d'une rainure de 3 mm (foret neuf, cale de bois sous le contreplaqué contre l'éclatement du pli de dessous), puis rainure du dessous de 3 mm × 1,5 mm. Passer le fil nu Ø 0,5 par le perçage sans angle vif, et vérifier qu'il reste noyé (règle posée à plat sur le dessous : rien ne dépasse).

## Points ouverts
- **Après rainurage (19/12, d'après les photos)** : à contrôler avant de câbler : éclats sur les bords des rainures de rangées côté gauche (début en x = 5) ; bord haut des « L » f4 et g4 noirci (brûlure ou profondeur à vérifier) ; fissure du pli de face le long de la rangée 3 entre g et h ; planéité du dessus (les cases se collent dessus) ; profondeur réelle des rainures (≥ 3 mm pour l'ampoule Ø 2,8 max) ; perçages Ø 2 ouverts sur les 2 faces.
- Colle des cases : réglé, colle à bois D2.
- **Hors tout 650 × 500 maintenu** (décision de l’auteur, 18/12) avec des cases de 51 : 8 × 51 = 408 mm, donc 46 mm de chaque côté sur le petit côté (50 avant) et 242 mm au lieu de 250 sur le grand côté (calcul). Comment les 8 mm sont absorbés (zones d'attente, bordure, bande moteurs) reste à confirmer ; tubes (548 et 428) à recalculer si besoin (claude/dimensions_cases50_1312.md).
- Orientation du fil des cases en érable à vérifier sur les chants.
- **Face inférieure** (18/12) : vérifier sur la vue 3D que les rainures du dessous (collectrices en x −12 et y −10, départ vers le logo) ne rencontrent ni paroi ou feuillure, ni vis de fixation du plateau, ni pièce du CoreXY (poulies, rails, fils). Fixer la profondeur du dessous (1,5 mm pour les reprises, 2,5 mm pour les collectrices : propositions), la longueur du départ vers le logo et le connecteur vers l'ESP32. Nappe grise 28 AWG vue sur la photo du 18/12 : nombre de conducteurs et épaisseur à mesurer.
