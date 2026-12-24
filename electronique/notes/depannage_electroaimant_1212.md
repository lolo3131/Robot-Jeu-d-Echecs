# Dépannage électroaimant (12/12/2026) : résolu

Confirmé par l’auteur : « tout marche ».

## Constaté par mesure
- Source S de Q1 non reliée à la masse : fil isolé jaune ajouté sous la carte, de S au fil de masse du bord.
- Résistance d'environ 330 Ω entre la grille G et la masse au lieu de 10 kΩ (R2) : G = 1,27 V au lieu d'environ 2,2 V à 100 %, 3 V seulement aux bornes de l'aimant. Remplacement par une 10 kΩ conseillé.
- Arrivée +17 V sur L1+ correcte.

## Non expliqué
- L'aimant alimenté en permanence et brûlant au premier essai.

## Firmware
- 0.2.2 chargé par OTA : `MAG p` (GPIO 12, PWM 20 kHz, plafond 68 %, coupure après 30 s). Sauvegarde de la version précédente : firmware/echecs_esp32_0.2.1.ino.sauve.
