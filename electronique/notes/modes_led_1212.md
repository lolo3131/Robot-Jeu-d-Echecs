# Modes des 8 LED (validé par l’auteur le 12/12/2026), à coder

## Règle de partage (décision de l’auteur, 14/12)
- **Hors partie : LED 1 et 2 = statut, LED 3 à 8 = jauge de l'électroaimant.**
- Partie lancée : les 8 LED appartiennent aux modes de jeu ci-dessous.

## Modes de jeu (validés le 12/12)
- LED 1 (Blancs) et LED 8 (Noirs) : pulsation lente du côté concerné.
- Couleur de la pulsation :
  - vert : à moi de jouer ;
  - orange : la machine déplace une pièce, ne touche à rien ;
  - rouge : échec.
- LED 2 à 7 : barre d'évaluation de la position.
- Début de partie : niveau de l'adversaire affiché sur les LED.
- Application : options pour changer de mode.

## Statut et HOME (firmware 0.2.5, OTA le 14/12, validé par l’auteur)
- Sans origine (mise sous tension, HOME à faire ou perdu) : LED 1 et 2 respirent en orange (3 s).
- HOME : LED 1 respire en vert pendant X puis reste verte ; LED 2 de même pour Y (1 s).
- HOME réussi : vague verte sur les 8 LED, puis LED 1 et 2 vertes fixes.
- HOME raté : 2 pulsations rouges, puis retour à l'orange.
- Fondus entre états (300 ms), gamma 2,2, tramage à 200 images/s ; plafond 10 % inchangé.

## Jauge de l'électroaimant (firmware 0.2.6, OTA le 14/12, à vérifier par l’auteur)
- LED 3 à 8, en bleu : 0 à 6 LED selon la puissance demandée (`MAG p`, 0 à 100) ; la dernière LED allumée l'est en partie (ex. 65 % → 3 pleines + la 4e à 90 %). Remplissage de la LED 3 vers la LED 8 (à inverser si l’auteur préfère).
- Montée et descente fondues (6 LED en 0,4 s).
- Prise de main par l'appli : **tout** ordre `LED n r g b` donne les 8 LED à l'appli (partie lancée) ; **`LED STATUT`** les rend (fin de partie). Retour automatique aussi au HOME ou à la perte de liaison.
- Conséquence : l'étape Montage « LED » de l'atelier suspend le statut et la jauge jusqu'à `LED STATUT` ou HOME.
- Sauvegarde : `firmware/echecs_esp32_0.2.5.ino.sauve`.

## LED de partie : codé le 18/12 (firmware 0.2.8 compilé, pas encore téléversé ; appli non compilée)
Choix de l’auteur le 18/12 : bouton **Lancer / Arrêter la partie** (page Cerveau), pulsation faite par le firmware, barre blanc / noir, niveau en LED, fin par couleur.
- **Firmware 0.2.8** : `LEDJ r g b p` × 8 (32 nombres, p = période de pulsation en ms, 0 = fixe, sinon 400 à 10000) → `OK LEDJ`. Fondu de 300 ms en mode appli, pulsation calculée dans le firmware. `LED n r g b` arrête la pulsation de la LED n. Correction au passage : déclarations en avant `struct Seg; struct Cible;` (la 0.2.7 ne compilait pas avec arduino-cli).
- **Appli** (`lib/atelier/leds_jeu.dart`, `cerveau.dart`, `panneau_cerveau.dart`, `pilote.dart`) :
  - LED 1 (Blancs) ou LED 8 (Noirs), côté qui a le trait : pulsation lente verte (à lui de jouer), orange (le robot ou Stockfish prépare ou déplace un coup), rouge (échec) ;
  - LED 2 à 7 : barre d'évaluation Stockfish (pleine force, 400 ms par position), blanc côté Blancs, bleu côté Noirs, avec mélange sur la LED de frontière ; part des Blancs = 1 / (1 + e^(−cp/400)) ;
  - lancement contre Stockfish : niveau 0 à 20 sur 8 LED bleues pendant 3 s ;
  - fin : mat = les 8 LED de la couleur du vainqueur (blanc ou bleu), pulsation rapide ; nulle = les 8 LED blanches, pulsation lente ;
  - Arrêter la partie : `LED STATUT`. L'ordre est renvoyé à la reconnexion et après une séquence du robot (un HOME rend les LED au statut).
  - Options dans le panneau : barre d'évaluation, niveau au lancement. Pilote : `jeu_lancer {"evaluation"?, "niveau"?}`, `jeu_arreter`.
- Sauvegardes : `atelier/sauve_1812b/` (ancien firmware 0.2.7, simulateur, cerveau, panneau, pilote).

## Échec au roi / alerte capteur (23/12, demande de l’auteur)
- **Échec** : une seule LED (1 ou 8), pulsation rouge lente (1,6 s).
- **Alerte capteur** (mise en place incomplète : pièce absente ou case en trop ; pièce du robot non détectée à l'arrivée) : **deux LED** du camp (1 et 2, ou 7 et 8), clignotement rouge rapide (400 ms). Pièce en trop : les deux camps. La couleur suit le réglage « alerte ».
- L'urgence pendule reste une seule LED rouge à 500 ms. Une pièce adverse qui disparaît en cours de partie n'est pas signalée (indiscernable d'une prise en cours).
- Appli et atelier (`leds_jeu.dart`, `cerveau.dart`) ; 46 tests sur échiquier simulé réussis ; pas encore vu sur les vraies LED. Pas de changement de firmware.

## Atelier : page « LED » (ajoutée le 22/12, pas encore compilée)
- Tout allumer / Tout éteindre / LED 1 à 8 une par une, 5 couleurs, « Rendre au statut » (`LED STATUT`). Bloquée pendant une partie lancée.
- Ordres courts `LED n r g b` ; à la première prise en main d'une seule LED, `LED 0 0 0 0` d'abord.
- Fichiers : `lib/atelier/leds_atelier.dart`, `panneau_leds.dart` ; pilote : `led {"n", "allumer", "couleur"}`, `led_statut`, module `leds`.
- Anciens `atelier_app.dart` et `pilote.dart` : `atelier/sauve_2212_led/`.

## Autres modes proposés, pas encore validés
- Verdict du coup, pendule, coordonnées, réflexion (balayage), mat/victoire.

## À vérifier avant de coder
- Disposition physique des 8 LED et sens de numérotation.
- Appli concernée (echecs_app) et source de l'évaluation (Stockfish).
