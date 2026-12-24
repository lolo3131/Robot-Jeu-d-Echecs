# Moteurs à gauche du joueur (14/12/2026)

**État : installé sur le Mac le 14/12** (14 fichiers dans `echecs_app/lib/`), testé en simulation seulement. Originaux dans `atelier/sauve_1412d/`.

Joueur = Blancs. La machine a tourné d'un quart de tour horaire vue de dessus.

## Confirmé par l’auteur
- Couleurs des cases correctes.
- Ruban LED à gauche, LED 1 côté joueur : firmware inchangé (LED 1 = Blancs, LED 8 = Noirs).

## Correspondance
- Repère machine et firmware 0.2.6 inchangés.
- Colonnes a→h = machine +y ; rangées 1→8 = machine −x.
- HOME au fond à gauche. Moteur A (embase X) côté joueur, moteur B côté Noirs.
- Coins renommés sans remesure : a1 = (375 ; 25), h1 = (375 ; 380), a8 = (30 ; 25), h8 = (25 ; 375). e4 ≈ (225,9 ; 226,6).

## Code
- Nouveau `lib/commun/grille.dart` (atelier + mobile) : repères, grille 4 coins, contrôles de calibration.
- `profil.json` : conversion automatique au chargement (champ `repere: moteurs_gauche`), rien à éditer à la main.
- Flèches, trajectoire, vue Électroaimant, plateau simulé, textes et tests du Montage : vus du joueur.
- Pièces prises : zones d'attente à gauche et à droite (2 × 8), bac supprimé du code. Cibles bornées à la course (au plus 6 mm d'écart). Bouton « Zones d'attente vidées » dans Cerveau (pilote : `jeu_zones_videes`). Coup refusé si les zones sont pleines.
- Corrigé au passage : `calib_raz` et le test « grille par défaut » utilisaient encore la grille de 55 mm.

## Suivi du 15/12 : HOME bloqué, micro-rupteurs
- Constat : au HOME, le chariot part bien vers le fond (X−, conforme au quart de tour) mais bute sans que X− se déclenche. `FDC?` = 0 0 et `BRUT?` = 1 1 au repos ; un clic net à la main sur les 2 contacts n'est pas lu (test du Montage, 30 s : « Pas vu : X−, Y− »). Cause probable : masse commune ou fils des contacts, pas le code. Le firmware cherche 420 mm sans autre garde-fou que le contact.
- Prévu, pas fait : réduire `COURSE_RECHERCHE_X/Y` à ~150 mm dans le firmware.
- Ajouté dans l'atelier : module « Contacts » (`panneau_contacts.dart`, index 8, pilote `fdc_etat`) : état des 2 contacts en direct, niveau brut des broches, appuis, chronologie 60 s, schéma vu du joueur. `BRUT?` ajouté au simulateur. Originaux dans `atelier/sauve_1512a/`.

## Tests
- `dart analyze lib` : aucune erreur.
- Simulation hors Flutter (fausse liaison + simulateur) : 360 coups avec prises, aucune cible hors course, plateau simulé conforme à la partie après chaque coup.
- **Non faits** : compilation Flutter, affichage des écrans, essai sur la machine.

## À essayer sur la machine
1. Relancer l'atelier avec `R` (pas `r`), puis HOME, a1, h1, h8, a8, e4.
2. Une prise à gauche et une à droite : vérifier la place physique et que l'aimant atteint bien les zones.
3. Téléphone : `flutter run -d <id-du-téléphone> --release`. Les coins de l'appli mobile sont écrits en dur : après une recalibration, les reporter.
4. Les pièces prises à la main par un joueur ne doivent pas être posées dans les zones : le robot ne les voit pas.
