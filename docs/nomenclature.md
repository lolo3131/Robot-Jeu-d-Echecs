# Nomenclature (V1)

**Français** · [English (US)](nomenclature.en.md)

Ce qu'il faut réunir pour refaire l'échiquier. Repères électroniques : ceux du [dossier électronique](../electronique/electronique.pdf).

## Électronique

| Repère | Désignation | Qté |
|---|---|---|
| PS1 | Bloc secteur Dell HA90PM180, 19,5 V 4,62 A | 1 |
| J1 | Prise femelle Dell Ø 14 | 1 |
| F1 | Fusible 5 × 20 T 4 A et porte-fusible de ligne | 1 |
| S1 | Interrupteur à bascule KCD1 | 1 |
| U1 | ESP32 WROOM-32D, 30 broches, sur 2 barrettes femelles 1 × 15 | 1 |
| U4 | Abaisseur MP1584EN, 5 V fixe | 1 |
| U5 | CNC shield V3 | 1 |
| U2, U3 | Drivers DRV8825 | 2 |
| MA, MB | Moteurs NEMA17 plats | 2 |
| S2, S3 | Micro-rupteurs à levier | 2 |
| L1 | Électroaimant P25/20 12 V | 1 |
| LED | Ruban WS2812B, 8 LED | 1 |
| RS | Ampoules reed (verre Ø 2,8 maxi, ≈ 14 mm) | 64 |
| DS, D2 | Diodes 1N4148 (64 de la matrice, 1 pour les LED) | 65 |
| D1 | Diode SB5100 | 1 |
| D3, D4, D5 | Diodes P600K en série | 3 |
| Q1 | MOSFET IRLZ44N | 1 |
| R30 à R37, R2 | Résistances 10 kΩ | 9 |
| R1 | Résistance 220 Ω | 1 |
| R3 | Résistance 330 Ω | 1 |
| C1 | Condensateur 330 µF 25 V | 1 |
| C2 | Condensateur 100 µF 25 V | 1 |
| J2, J6 | Borniers à vis 2 pôles, pas de 5,08 | 2 |
| JG, JD | Barrettes mâles coudées | 2 |
| Carte | Plaque à trous, 16 × 28 trous | 1 |

Câblage du plateau : fil de cuivre nu Ø 0,5 mm, nappes 8 conducteurs au pas de 1,27 mm (2).

## Mécanique

| Désignation | Qté |
|---|---|
| Tube carré alu 10 × 10 × 1, rails, 548 mm | 2 |
| Tube carré alu 10 × 10 × 1, poutre, 428 mm | 2 |
| Roulements 693ZZ (3 × 8 × 4) : chariot 5, blocs 6, poulies 14 | 25 |
| Fil tressé Ø 0,13 mm (CoreXY) | 2 fils |

### Visserie

| Vis ou écrou | Emploi | Qté |
|---|---|---|
| M3 × 16 | galets du chariot 5, poulies des blocs 2, bride J1 2 | 9 |
| M3 × 12 | galets des blocs 6, coins 4, berceaux 2, pression de l'aimant 1 | 13 |
| M3 × 10 | assemblage du chariot 2, brides moteur 2 | 4 |
| M3 sans tête × 4 | cabestans | 2 |
| Écrous M3 | | 23 |
| M3 | fixation des moteurs (4 par moteur) | 8 |
| M4 × 8 | cale au dos de l'électroaimant | 1 |
| M2 × 10 | fins de course | 4 |
| M2 × 8 | attaches des fils sur le chariot 4, cabestans 4 | 8 |

## Pièces imprimées

| Fichier | Contenu |
|---|---|
| `mecanique/impression_O11/P1` à `P6` | chariot, supports, blocs de la poutre, moteurs, poulies, cabestans et leurs petites pièces |
| `mecanique/impression_O11/P7` | platine électronique, bouton de trappe, outils de pose des roulements |
| `mecanique/stl/cale_aimant_vissee_M4.stl` | 1 cale d'aimant |
| `electronique/stl/bride_J1_v3_ecrou_M3.stl` | 1 bride de la prise (remplace celle de P7) |
| `electronique/bdiodes.stl` | boîtier des diodes |
| `electronique/stl/Grappe 8 croix isolation.stl` | 8 grappes, soit 64 croix |
| `pieces_echecs/` | 2 plateaux de 16 pièces (un par couleur), bagues d'aimant au besoin |
| `coins_pinces_baguettes/stl/coin art deco x4.stl` | 4 coins |
| `coins_pinces_baguettes/stl/pince art deco x8.stl` | 8 pinces |
| `coins_pinces_baguettes/stl/baguette art deco pince a pince 138 mm x4.stl` | 4 baguettes |
| `coins_pinces_baguettes/stl/baguette art deco pince a pince 152.5 mm x2.stl` | 2 baguettes |
| `coins_pinces_baguettes/stl/coins ronds liseré filament x4.stl` | 4 coins du liseré |
| `bouton_logo/` | bouton logo, 2 pièces |

## Pièces d'échecs et plateau

| Désignation | Qté |
|---|---|
| Aimants Ø 8 × 2 (un par pièce) | 32 |
| Aimants Ø 8 × 3 (un par pièce) | 32 |
| Cases 51 × 51 × 2,25 mm, noyer et hêtre | 64 |
| Contreplaqué 5 plis de 5 mm (plateau) | 1 |
| Cadre en bois, hors tout 650 × 500 | 1 |

Fournitures : colle à bois D2, colle cyanoacrylate gel, vitrificateur, cire.
