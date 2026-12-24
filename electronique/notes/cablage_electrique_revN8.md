# Échiquier connecté ECHECS : électronique rév. N.8 (04/12/2026)

**Rév. N.8 = N.6 + N.7 (condensateurs du stock) + montage réel de l’auteur.** Schémas : artifact « Électronique rév. N.8 » (slug 09aca2dd-19d0-4e21-87be-bc1cd5293e5b, ex-N.6). Générateur : claude/n8_gen.py, n8_board.py, n8_sheets.py, n8_svg.py, n8_verify.py (renommer en gen.py, board.py, sheets.py, svg.py, verify.py, puis `python3 gen.py`). Vérification : 64 contrôles, 58 conformes, 2 alertes, 4 échecs (tous d'intégration mécanique, inchangés depuis la N.6).

## Changements
- **C1** 330 µF 25 V (Ø 8, diagonale (11, 20) / (12, 21)), **C2** 100 µF 25 V (voir claude/cablage_electrique_revN7.md).
- **J8 et J5 supprimés** : fils du module CPT soudés dans leurs trous (entrée en (6, 27) / (8, 27), sortie 1 en (2, 27) / (4, 27)). Anti-arrachement : fil passé par un trou libre ou collier.
- **LED** alimentées par la **2e sortie 5 V du CPT** (W13 : + via D2 1N4148, − direct) ; données toujours sur JD 3. Masse commune par le CPT non isolé, à vérifier à l'ohmmètre.
- **D3, D4, D5 = P600K** (redressement 6 A 800 V, boîtier R-6, stock de l’auteur) en série sur le + de W2, **après S1, avant J2**, bague vers J2. Bus ≈ 17 V (16,8 à 17,6 V ; 18,6 V au plus). C1 à ≈ 70 à 74 % de 25 V, CPT 1,4 à 2,4 V sous sa limite de 20 V, protection contre l'inversion. Dissipation ≈ 0,7 W par diode en moyenne, ≈ 1,6 W en crête : large marge ; pattes longues, à l'air, loin du PLA.
- **D1 = SB5100** (Schottky 5 A 100 V, stock), déjà montée par l’auteur : remplace la 1N5819 prévue, plus besoin d'en acheter.
- Stock de diodes vu le 04/12 : 4 × P600K, ≈ 5 × SB5100, 1 × 10A.. en sachet.
- **Firmware** : plafond de PWM de l'électroaimant 61 % → **68 %** (12 / 17,6).

## Montage réel (photos du 04/12) : écarts au plan
- Résistances R30–R33, R1, R2 **debout** entre les barrettes, sous l'ESP32 (≈ 10–11 mm contre 8,5 mm de barrette) : poser l'ESP32 à blanc, coucher si contact.
- D1 (SB5100) **couchée côté soudures** : vérifier le sens (bague au + du bus / L1+, anode au drain / L1−). Ajoute ≈ 5 mm sous la carte.
- Implantation et routage différents du plan : le plan n8_board.py reste la référence des liaisons, pas des trous.
