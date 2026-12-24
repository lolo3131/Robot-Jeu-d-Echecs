# Atelier, page Mouvement : électroaimant et échiquier (13/12/2026)

## Ajouté le 13/12
- Interrupteur ON/OFF de l'électroaimant (ON = puissance de prise) ; allumé, il affiche appliqué, prise et maintien en %. Repasse à OFF si le firmware coupe après 30 s ou si la liaison tombe.
- Échiquier agrandi (cases 43 × 36). Clic : le chariot va sur la case. Clic long puis clic sur l'arrivée : la pièce est déplacée avec l'aimant (contournement seulement avec « Pièces simulées » ou capteurs).
- Fichiers : `lib/atelier/panneau_mouvement.dart`, `liaison.dart`, `itineraire.dart`. Sauvegardes : `atelier/sauve_1312b/`.

## 14/12 : trajectoire et « Pièces simulées » (constat de l’auteur : le trajet semble le même avec ou sans)
Analyse du journal :
1. Un clic dans la vue Trajectoire faisait suivre le trajet **sans toucher à l'aimant**. Laissé allumé à la main (MAG 90), il traînait la pièce **en ligne droite** jusqu'au départ du trajet suivant.
2. `Executeur.deplacerPiece` n'éteignait pas l'aimant avant d'aller chercher la pièce.
3. Avec des socles de Ø 20 et des cases de 50, une pièce passe entre deux voisines (25 mm d'entraxe, 5 mm de jeu) : le contournement donne presque toujours la ligne droite. Pas un bug, mais rien ne le montrait.
Corrections : `aimant(0)` au début de `deplacerPiece` et `faireTomber` ; clic dans la vue Trajectoire → pièce déplacée à l'aimant ; seuil « ne passe plus entre deux voisines » = demi-case. Sauvegardes : `atelier/sauve_1412b/`.

## 14/12 : déplacement automatique d'une vraie pièce (demande de l’auteur, pas encore compilé)
Vraies pièces à aimant posées sur l'échiquier. Séquence de `Executeur.deplacerPiece` :
1. aimant coupé, chariot sous la pièce (vitesse normale) ;
2. **prise** (`profil.prise`), attente `accroche_ms` (200) ;
3. **maintien** (`profil.maintien`, jamais au-dessus de la prise) ;
4. glissement le long du trajet à **`vitesse_charge`** (50 mm/s par défaut) ;
5. aimant coupé à l'arrivée, attente `lacher_ms` (150, aimantation rémanente).
- Étapes affichées (Prise / Glissement / Lâcher). Même séquence pour la petite grille (clic long → arrivée), la vue Trajectoire et le cerveau.
- `profil.dart` : champs `vitesse_charge`, `accroche_ms`, `lacher_ms` (profil.json). Page Mouvement : curseur « vitesse pièce » sous l'électroaimant.
- Contournement des vraies pièces : seulement si « Pièces simulées » est actif et reproduit le plateau réel (pas de capteurs).
- Sauvegardes : `atelier/sauve_1412c/`.
- Ouvert : vrai diamètre des socles ; marge contre l'attraction des voisines.

## À savoir
- `firmware/echecs_esp32_0.2.2.ino.sauve` a été écrasée par erreur puis **reconstruite** depuis la 0.2.3 (seules les valeurs de calibration et la version diffèrent).
