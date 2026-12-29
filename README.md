<p align="center"><img src="logo/logo_ECHECS_complet.png" width="260" alt="Logo ÉCHECS"></p>

<p align="center"><strong>Français</strong> · <a href="README.en.md">English (US)</a></p>

# Robot-Jeu-d-Echecs : échiquier connecté « ÉCHECS »

> 🆕 **Dernière version : [V1.2](../../releases/tag/V1.2)** (29/12/2026). Jouez en ligne sur Lichess : le robot déplace les pièces de votre adversaire.

**Joyeux Noël !**

Tout est parti d’une idée simple : offrir un cadeau à un fils passionné d’échecs. Le bois, la soudure et les essais viennent de la main humaine ; les calculs, le code et les schémas, de l’intelligence artificielle. Chacun a corrigé l’autre, et en moins de deux mois, l’échiquier a pris vie. L’humain déteste les échecs, et c’est une réussite.

L’IA s’occupe du technique, du dépôt Git et des versions, et tempère les idées parfois risquées de l’humain, qui teste, corrige et valide chaque étape, après autant d’essais que nécessaire. Libéré du comment, il se concentre sur le quoi : c’est ce qui a rendu ce projet possible en si peu de temps. Et comme la technique va plus vite, il reste du temps pour le plaisir des mains : sentir le bois du bout des doigts, juger le grain, choisir le papier 800. Pendant que les doigts s’occupent, l’esprit vagabonde, et c’est là que naissent les idées.

> 📱 **Télécharger l'application sur son téléphone :** ouvrir la [dernière release](../../releases/latest) depuis le téléphone, puis toucher `ECHECS.apk` et autoriser l'installation. La release contient aussi l'atelier Mac et le firmware.

Un vrai échiquier en bois sur lequel **les pièces de l'adversaire se déplacent toutes seules**. Sous le plateau, un chariot motorisé portant un électroaimant va chercher chaque pièce et la fait glisser jusqu'à sa case. Des ampoules reed placées sous les 64 cases détectent les coups du joueur. Une application Android (et une application d'atelier sur Mac) pilote la partie en Bluetooth, avec le moteur d'échecs Stockfish.

Projet entièrement fait maison : bois, pièces imprimées en 3D, électronique autour d'un ESP32, firmware et applications.

<p align="center"><a href="docs/video/ECHECS_video.mp4"><img src="docs/video/ECHECS_apercu.gif" width="560" alt="Aperçu animé : l'échiquier en action"></a><br><a href="docs/video/ECHECS_video.mp4">▶ Voir la vidéo avec le son (18 s)</a></p>

![Une pièce Art déco sur l'échiquier](docs/images/echiquier_piece.jpg)

*État au 23/12/2026 : le code est fonctionnel. Ce dépôt ne contient que les dernières versions utilisées.*

**Sommaire :** [Les grandes parties](#les-grandes-parties) · [Schémas](#schémas) · [Réalisation et montage](#réalisation-et-montage) · [Lancer l'application](#lancer-lapplication) · [Contenu du dépôt](#contenu)

## Historique des versions

**📥 [Télécharger les fichiers](../../releases/latest)** : appli Android, atelier Mac et firmware de la dernière version.

| Version | Date | Contenu |
|---|---|---|
| [V1.2](../../releases/tag/V1.2) | 29/12/2026 | Jeu en ligne sur Lichess, choix de la pièce à la promotion, page « Cerveau du jeu » réorganisée dans l'atelier, échiquier à l'écran en bois. Firmware 0.2.19 inchangé. |
| [V1.1](../../releases/tag/V1.1) | 24/12/2026 | Commande vocale, trois langues (français, anglais, espagnol) et annonce des coups, dans l'appli Android et l'atelier Mac. Firmware 0.2.19 inchangé. |
| [V1.0](../../releases/tag/V1.0) | 24/12/2026 | Première version publiée : application Android (`ECHECS.apk`), application d'atelier Mac et firmware ESP32 0.2.19. |

## Les grandes parties

| Partie | Rôle | Principaux éléments |
|---|---|---|
| **Mécanique** | Amener l'électroaimant sous n'importe quelle case | chariot sur poutre mobile, CoreXY à fils et cabestans, 2 moteurs pas à pas, pièces en PETG |
| **Électrique** | Alimenter l'ensemble | bloc 19,5 V, fusible, interrupteur, bus ≈ 17 V, abaisseur 5 V |
| **Électronique** | Commander et mesurer | ESP32, CNC shield et 2 DRV8825, MOSFET de l'électroaimant, 8 LED |
| **Plateau et détection** | Savoir où sont les pièces | contreplaqué rainuré, 64 ampoules reed avec diodes, cases en bois de 51 mm |
| **Pièces et habillage** | Jouer et habiller | pièces Art déco « Arches » aimantées, coins et baguettes, bouton logo |
| **Logiciel** | Jouer | firmware ESP32 0.2.19, application Flutter Android et Mac, Stockfish |

## Schémas

### Mécanique

Deux moteurs fixes, à gauche du joueur, tirent des fils : selon qu'ils tournent dans le même sens ou en sens opposés, le chariot avance sur un axe ou sur l'autre. Détails : [`mecanique/notes/mecanique_revO11.md`](mecanique/notes/mecanique_revO11.md).

![Schéma mécanique](docs/schemas/mecanique.svg)

#### Deux moteurs, deux fils

La belle trouvaille (le principe « CoreXY ») : les deux moteurs restent fixes et le chariot va partout, seulement avec deux fils. Moteurs dans le même sens, le chariot glisse sur la poutre ; en sens opposés, la poutre avance ; un seul moteur qui tourne, il part en biais.

La tension se règle sur les moteurs : chaque cabestan est en deux parties, et il suffit de tourner la bague du haut puis de la bloquer par ses 2 vis M2.

![Parcours des fils et réglage de la tension](docs/schemas/fils_coreXY.svg)

### Électrique

![Schéma de l'alimentation](docs/schemas/electrique.svg)

### Électronique

![Brochage de l'ESP32](docs/schemas/electronique_brochage.svg)

![Matrice de détection](docs/schemas/detection.svg)

**Le dossier complet : [`electronique/electronique.pdf`](electronique/electronique.pdf)** : connectique, carte de jonction, alimentation, moteurs et fins de course, électroaimant, matrice des cases, LED, brochage, composants et montage. Voir aussi les [notes du câblage « 8 et 8 »](electronique/notes/cablage_8et8_2012.md).

## Réalisation et montage

Liste complète des composants, de la visserie et des pièces à imprimer : [nomenclature](docs/nomenclature.md).

### 1. Impression des pièces mécaniques
Plateaux P1 à P7 de `mecanique/impression_O11/` (PETG, sans support) : chariot, supports, blocs de la poutre, supports des moteurs, poulies et cabestans.

<p><img src="docs/images/meca_pieces_imprimees.jpg" width="600" alt="Premières pièces imprimées"><br><em>Premières pièces imprimées</em></p>
<p><img src="docs/images/meca_bloc_tubes.jpg" width="600" alt="Bloc de la poutre et ses tubes"><br><em>Bloc de la poutre et ses tubes</em></p>

### 2. Montage mécanique
1. Poser les roulements 693ZZ dans les galets et les poulies.
2. Assembler le chariot (galets, électroaimant, les deux moitiés vissées) **avant** de l'enfiler sur la poutre.
3. Monter les rails, la poutre, les supports, les moteurs et les cabestans dans le cadre.
4. Tendre les fils, poutre d'équerre contre les deux pieds avant.

<p><img src="docs/images/meca_assemblee.jpg" width="600" alt="Mécanique montée dans le cadre"><br><em>Mécanique montée dans le cadre</em></p>
<p><img src="docs/images/meca_chariot_aimant.jpg" width="600" alt="Chariot et électroaimant : contrôle de la hauteur sous le plateau"><br><em>Chariot et électroaimant : contrôle de la hauteur sous le plateau</em></p>

### 3. Électrique et électronique
1. Souder la carte de jonction (ESP32 sur barrettes, MOSFET, condensateurs, borniers).
2. Câbler l'alimentation : fusible, interrupteur, 3 diodes en série, module 5 V.
3. Monter les DRV8825 sur le shield et **régler Vref (0,35 V) avant de brancher les moteurs**. Ne jamais brancher un moteur sous tension.
4. Brancher moteurs, fins de course, électroaimant et LED, puis flasher le firmware (ensuite, mises à jour par Bluetooth).

<p><img src="docs/images/elec_carte.jpg" width="600" alt="Carte de jonction"><br><em>Carte de jonction. Sur cette photo, il manque les 4 résistances de tirage (pull-up) de 10 kΩ ajoutées par la suite entre le 3,3 V et les colonnes a à d.</em></p>
<p><img src="docs/images/elec_esp32_brochage.jpg" width="600" alt="Brochage de l’ESP32 et son câblage"><br><em>Brochage de l’ESP32 et son câblage</em></p>
<p><img src="docs/images/elec_diodes.jpg" width="600" alt="Les trois diodes en série"><br><em>Les trois diodes en série</em></p>
<p><img src="docs/images/elec_mp1584.jpg" width="600" alt="Module abaisseur 5 V MP1584EN"><br><em>Module abaisseur 5 V MP1584EN</em></p>
<p><img src="docs/images/elec_compartiment.jpg" width="600" alt="Compartiment électronique câblé"><br><em>Compartiment électronique câblé</em></p>

### 4. Rainurage et câblage du plateau
Le plateau (contreplaqué de 5 mm) est rainuré pour loger les ampoules reed, les diodes et les fils, avec des croix isolantes aux croisements. **Tester les 64 cases avant de coller**, elles sont inaccessibles ensuite. Détails : [`docs/rainurage_detection_1712.md`](docs/rainurage_detection_1712.md).

<p><img src="docs/images/rainurage_dessus_croix.jpg" width="600" alt="Dessus rainuré, croix isolantes posées"><br><em>Dessus rainuré, croix isolantes posées</em></p>
<p><img src="docs/images/rainurage_dessous.jpg" width="600" alt="Dessous : reprises et collectrices"><br><em>Dessous : reprises et collectrices</em></p>
<p><img src="docs/images/cablage_rainures.jpg" width="600" alt="Câblage dans les rainures"><br><em>Câblage dans les rainures</em></p>
<p><img src="docs/images/detail_case.jpg" width="600" alt="Détail d'une case : ampoule reed et diode"><br><em>Détail d'une case : ampoule reed et diode</em></p>

### 5. Pose des cases
64 cases de 51 × 51 × 2,25 mm (noyer et hêtre) : montage à blanc, collage à la colle à bois D2, ponçage, vitrificateur puis cire.

<p><img src="docs/images/montage_a_blanc_cases.jpg" width="600" alt="Montage à blanc"><br><em>Montage à blanc</em></p>
<p><img src="docs/images/cases_collees_vue_ensemble.jpg" width="600" alt="Cases collées"><br><em>Cases collées</em></p>
<p><img src="docs/images/cases_collees_rasant.jpg" width="600" alt="Cases collées, vue rasante"><br><em>Cases collées, vue rasante</em></p>
<p><img src="docs/images/cases_collees_detail.jpg" width="600" alt="Détail d'une case collée"><br><em>Détail d'une case collée</em></p>

### 6. Pièces et habillage
Pièces imprimées en PLA, chacune avec un aimant Ø 8 × 2 et un Ø 8 × 3 empilés. Puis coins, baguettes, bouton logo et LED. Voir [`docs/montage_2312.md`](docs/montage_2312.md).

<p><img src="docs/images/pieces_aimants.jpg" width="600" alt="Pièces et leurs aimants"><br><em>Pièces et leurs aimants</em></p>
<p><img src="docs/images/pieces_posees.jpg" width="600" alt="Pièces sur le plateau, avant les cases"><br><em>Pièces sur le plateau, avant les cases</em></p>

### 7. Mise au point
1. HOME (fins de course), sens des moteurs, électroaimant.
2. Test des 64 cases depuis l'application d'atelier.
3. **Calibrage des 4 coins, à faire très finement** : la pièce doit à la fois accrocher et partir avec l'électroaimant, et être détectée par les ampoules reed. Voir [`docs/calibrage_esp32_2312.md`](docs/calibrage_esp32_2312.md) et [`docs/aimants_calibrage_2312.md`](docs/aimants_calibrage_2312.md).

## Lancer l'application

- `Preparer APK.command` : fabrique `ECHECS.apk` (non versionné).

## Contenu

| Dossier | Contenu | Version courante |
|---|---|---|
| `mecanique/` | Mécanique du chariot, poutre, supports, moteurs, cabestans (`impression_O11/` : plateaux d'impression P1 à P7 en 3MF ; `sources/` : générateurs Python ; `notes/` : journal de conception) | rév. O.11 (cabestans O.11.22) |
| `coins_pinces_baguettes/` | Coins, pinces et baguettes d'angle de style Art déco qui protègent le plateau | v8 (17/12/2026) |
| `pieces_echecs/` | Pièces d'échecs Art déco « Arches » (STL de chaque pièce, plateau de 16 pièces, bagues d'adaptation d'aimant) | v10 |
| `bouton_logo/` | Bouton tournant en forme de logo (marche / arrêt, 34 mm), 2 pièces imprimées | version 2 pièces |
| `electronique/` | Dossier de câblage (PDF), boîtier de diodes, scripts et notes du câblage, alimentation, LED, dépannage | V1 |
| `firmware/` | Firmware ESP32 (`echecs_esp32.ino`), essais du planificateur de mouvement et de la matrice des cases | 0.2.19 |
| `app/` | Application Flutter (Mac pour l'atelier, Android pour l'application compagnon), script d'installation de Stockfish | 23/12, fonctionnelle |
| `atelier_config/` | Profil de calibration et disposition de l'application d'atelier | courant |
| `logo/` | Logo ÉCHECS (heaume « Q1f ») : SVG, PNG et fichiers d'impression | courant |
| `docs/` | `INDEX.md` (quel document fait foi, état au 18/12), `dossier_echiquier_2026-12-18.pdf` (dossier de réalisation consolidé, remplace les rév. E et F), rainurage du plateau et détection (mis à jour le 18/12 : cases de 51 × 51 × 2,25 mm, contreplaqué 5 plis), cases de 50 mm (à reprendre à 51), calibration, mouvement de l'aimant, profil de vitesse, application compagnon, identité visuelle, etc. | |

## Impression

- Imprimante : Bambu Lab A1 mini. Mécanique en PETG, sans support ; couche 0,12 ou 0,2 selon le plateau (indiquée dans le nom du fichier : `_012` / `_02`).
- Pièces d'échecs en PLA, debout sur le socle. `pieces_echecs/impression/Plateau 16 pieces v10.3mf` contient un jeu d'une couleur (16 pièces) ; à imprimer une fois par couleur.
- Chaque dossier `stl/` contient les pièces séparées, chaque dossier `impression/` les plateaux 3MF prêts à trancher.

## À savoir

- **Les fichiers 3MF et STL font foi.** Les scripts Python de `mecanique/sources/` documentent la conception, mais plusieurs lisent des fichiers de géométrie intermédiaires (`anciens/*.json`, `plt/geo/*.json`) qui ne sont pas dans ce dépôt : ils ne se relancent pas tels quels pour les pièces reprises des révisions précédentes.
- Les scripts des pièces d'échecs (`pieces_echecs/sources/`), des coins et baguettes et du bouton sont autonomes (numpy, manifold3d, trimesh, scikit-image selon le script). `bouton_logo/sources/bouton_v3.py` lit `logo/logo_final.stl` placé à côté.
- Les modèles de pièces « Organic » d'origine, les anciennes révisions mécaniques (O.3 à O.10, O.11.7 à O.11.19) et les anciens scripts sont archivés sur le Mac de l'auteur, hors du dépôt.

## Licence

© 2026 lolo3131. Tout le projet (applications, firmware, pièces, schémas, dossier et notes) est publié sous licence [GNU GPL version 3](LICENSE), sans aucune garantie. Chacun peut l'utiliser, le modifier et le partager, à condition de garder la même licence et de donner accès aux sources.

L'application Android contient [Stockfish](https://github.com/official-stockfish/Stockfish) (GPL version 3).
