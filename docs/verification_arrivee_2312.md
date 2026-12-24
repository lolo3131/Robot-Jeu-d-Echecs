# Cerveau du jeu : vérification de l'arrivée après un coup du robot (23/12/2026)

**État : en service sur la machine le 23/12, messages présents au journal.**

## Avant
Après le déplacement, `cerveau.dart` comparait les 64 cases à la partie avec la dernière trame reçue, sans relire les capteurs ni dire que la case d'arrivée était vide (seulement « en cours ou anomalie »).

## Ajouté (`echecs_app/lib/atelier/cerveau.dart`)
- Fin de la séquence du robot : attente 400 ms, envoi de `CASES?`, contrôle de chaque case d'arrivée (roque : roi et tour ; promotion exclue).
- Journal : « Arrivée vérifiée : pièce détectée en e4 » ou erreur « Pièce NON détectée… ».
- En-tête capteurs : « pièce du robot non détectée en … : la recentrer » jusqu'à détection.
- `jeu_etat` : champ `arrivee_non_detectee`.
- Pas de correction automatique par le robot. Le clic long de la page Mouvement n'est pas concerné.

Original : `atelier/sauve_2312_arrivee/cerveau.dart`.

## Fin de course Y− touché vers la zone d'attente gauche (23/12)
- Cause : prise en c6, cible y = −21,8 (calculé jusqu'à −24), contact vers y = −26.
- Correction (écrite, pas compilée) : `yMinChariot = -17` dans `commun/grille.dart`, appliqué par `Geometrie.borner`, `Executeur.allerA`, le profil de vitesse et l'appli mobile. Firmware inchangé.
- Originaux : `atelier/sauve_2312_fdc/`.
- À voir : arrivées non détectées en d5, f6, f1, g1 le même jour ; coins a1 (y = 33) et a8 (y = 25) à recalibrer.

## Tolérance de calibration : ± 5 mm (23/12)
h8 refusé (« cases non carrées : 48,0 × 50,9 mm »). `commun/grille.dart` : côté 45 à 55 mm, écart entre les 2 côtés 5 mm au plus, même plage pour h1 et a8 (avant : ± 6 % et carrées à 4 %). Écrit, pas compilé. Original : `atelier/sauve_2312_tol/`.

## Course X+ portée à 385 (23/12)
- H1 impossible à centrer : « ERR hors course » au-delà de x = 375.
- ESP32 : `COURSE 25 385 -25 425` (mémorisé, confirmé) ; atelier : `courseXMax = 385` (`atelier/simulateur.dart`, original dans `atelier/sauve_2312_xmax/`). Pas de contact X+ : vérifier qu'aucune butée mécanique n'est atteinte.
- a1 était aussi enregistré à x = 375 (la limite) : à recentrer.

## Firmware 0.2.11 : Bluetooth perdu (23/12)
Annonce relancée toutes les 3 s tant que rien n'est connecté ; LED 1 et 2 en respiration orange. Téléversé par Bluetooth. Original : `atelier/sauve_2312_ble/`.

## Firmware 0.2.12 : chenillard pendant la mise à jour
Point bleu qui parcourt les 8 LED pendant une mise à jour par Bluetooth (pas en USB). Visible à partir de la mise à jour suivant l'installation de la 0.2.12. Téléversé. Original : `atelier/sauve_2312_chenillard/`.

## Firmware 0.2.13 : non connecté = pulsation bleue
LED 1 et 2 en pulsation bleue lente (4 s) tant que rien n'est connecté, à la place de l'orange. Compilé, pas téléversé. Original : `atelier/sauve_2312_bleu/`.

## Lancement d'une partie : mise en place vérifiée (23/12)
Au lancement, le plateau doit correspondre à la position (sinon : coups refusés, LED 1 et/ou 8 rouges, cases listées) ; la partie démarre dès qu'il est conforme. Écrit, pas compilé ni essayé. Originaux : `atelier/sauve_2312_depart/`.

## Prise : case libre vérifiée avant d'amener la pièce prenante (23/12)
Après la mise en attente, lecture des capteurs de la case de la pièce prise (en passant compris). Encore occupée : le robot attend son retrait à la main (2 min, « Arrêter » interrompt), puis continue. Écrit, pas compilé ni essayé. Originaux : `atelier/sauve_2312_prise/`.

## Pièce levée = LED orange (23/12)
- Partie lancée : quand le joueur au trait lève une de ses pièces, sa LED (1 ou 8) pulse en orange, comme pendant un coup du robot (`leds_jeu.dart`, `cerveau.pieceLevee`).
- Défaut corrigé au passage (`cerveau.dart`) : lever une pièce pouvant prendre validait aussitôt la prise. La case d'arrivée d'une prise doit maintenant avoir été vidée.
- Écrit, pas compilé ni essayé. Originaux : `atelier/sauve_2312_levee/`.

## Pas de bleu après « R » (23/12)
La carte (0.2.13) ne s'annonçait plus alors que l'atelier était déconnecté : très probablement la connexion macOS restée ouverte après le redémarrage à chaud. `liaison.dart` la ferme au démarrage et avant chaque recherche. Écrit, pas essayé. Original : `atelier/sauve_2312_orphelin/`.

## Décollage de la pièce : abandonné le 23/12
Impulsions puis secousses du chariot retirées à la demande de l’auteur ; `executeur.dart` et `profil.dart` revenus à l'état d'avant. Ce qui suit est l'historique.

## Vibration de décollage : essayée, sans effet, retirée le 23/12
Remplacée par des secousses du chariot, aimant allumé, après la prise : 2 allers-retours de ± 3 mm à 100 mm/s dans l'axe du premier segment (`profil.json` : `secousses`, `secousse_mm`, `secousse_vitesse`). Écrit, pas essayé. Ancienne version (abandonnée) :
- `executeur.dart`, `deplacerPiece` : une fois sous la pièce, 2 impulsions (MAG prise / MAG 0, 20 ms + réponse BLE), puis prise et glissement. Vaut pour tous les déplacements de pièce de l'atelier (pas l'appli mobile).
- Réglages dans `atelier/profil.json` : `vibrations` (0 = aucune), `vibration_ms`.
- Écrit, pas compilé ni essayé. Originaux : `atelier/sauve_2312_vibre/`.
