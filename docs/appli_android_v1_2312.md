# Application Android V1 — état au 23/12

## Contenu (echecs_app, lib/mobile)
- Écrans Accueil, Partie, Entretien. « Le cerveau dans l'appli » : réutilise Cerveau, Liaison, Executeur, Profil de l'atelier.
- Partie contre Stockfish (niveau, couleur) ou à deux ; mise en place guidée ; coups joués par le robot avec contrôle ; pause, arrêt d'urgence, annulation, abandon, reprise de partie ; mode « Essayer sans échiquier ».
- Entretien : test des 64 cases, calibrage des 4 coins, force de l'aimant, journal.
- Nouveaux : assets/profil_defaut.json (copie du profil atelier), outils/installer_stockfish.sh.
- Sauvegarde avant modification : atelier/sauve_2312_mobile/avant.tar.

## Ajouts (23/12)
- Entretien > Chariot : interrupteur électroaimant (force de maintien, coupure après 1 min, coupé par STOP et en quittant) ; coins a1/h1/h8/a8 sur un petit damier.
- Stockfish : outils/installer_stockfish.sh le télécharge (Stockfish 19, GitHub officiel, empreinte vérifiée) s'il n'est pas déjà là. Pas d'installation depuis le téléphone : Android refuse d'exécuter un programme téléchargé par l'appli (binaire officiel lié statiquement).

## Retouches (23/12)
- Accueil : heaume sur fond noir (assets/heaume_fond_noir.png, liseré blanc).
- Entretien > Chariot : damier de 64 cases (toucher = aller à la case ; calibrage sur les 4 coins nommés).
- Après ces retouches, ECHECS.apk est à refabriquer (« Preparer APK.command »).

## Règle (l’auteur, 23/12)
Les modifications logicielles sont désormais à apporter à l'application Android **et** à l'atelier Mac.

## Réglages de jeu (23/12, demande de l’auteur)
- Écran Réglages (accueil et icône en partie), même panneau dans l'atelier (page Cerveau > « Réglages de jeu ») ; enregistrés dans reglages.json. Pilote : `jeu_reglages {…}`, `jeu_nulle`, `jeu_indice`.
- Temps : aucun (défaut), par coup (3 à 600 s), pendule (1 à 180 min + 0 à 60 s ; 3+2, 5+0, 10+0, 15+10, 30+0). Partie perdue au temps (désactivable ; nulle si l'adversaire n'a que son roi). Vibration et pulsation rapide en fin de temps.
- Contre l'ordinateur, seul le joueur est chronométré ; la pendule part dès que le plateau est conforme et s'arrête pendant le robot, la pause et la perte de liaison.
- Avantage Stockfish : LED 2 à 7 (activé) et/ou barre à l'écran (désactivé par défaut).
- Aides : annulation (permise), indice (désactivé), nulle par accord (deux joueurs), couleur au hasard.
- LED : extinction, niveau au lancement, luminosité 40 à 100 %, couleurs « à vous », « robot », « alerte », camp des Blancs, camp des Noirs. Les couleurs de statut/HOME (firmware) ne sont pas réglables.
- Fichiers : `atelier/reglages.dart`, `atelier/pendule.dart`, `commun/panneau_reglages.dart`, `commun/affichage_jeu.dart`, `mobile/page_reglages.dart` + cerveau, leds_jeu, pilote, controleur, pages. Originaux : `atelier/sauve_2312_options/avant.tar`.
- Vérifié : analyse Dart sans erreur nouvelle, 42 essais de logique sur plateau simulé (Stockfish réel, Flutter et Bluetooth remplacés). Non vérifié : compilation Android et Mac, affichage des écrans, vrai échiquier.

## Accueil (23/12, choix de l’auteur)
- Fond noir ; heaume réduit à ses parties blanches, sans liseré (`assets/heaume_blanc.png`).
- Titre : texte « ECHECS » d'origine (retour demandé le 23/12). Les essais de lettres en damier (5 × 5 puis 4 × 4) ne sont pas retenus ; `lib/mobile/titre_damier.dart` reste sur le disque mais n'est plus utilisé.

## Confirmation d'arrivée (23/12)
- Coup à la main validé seulement si les capteurs restent identiques pendant 400 ms (4 × 100 ms, relecture CASES? à chaque pas) ; tout changement relance le décompte. Dans lib/atelier/cerveau.dart, commun aux deux applis. 28 essais simulés réussis, non essayé sur l'échiquier.

## HOME perdu en cours de partie (23/12, constaté par l’auteur)
- Correctif : avant de prendre une pièce, si le firmware répond « HOME requis », l'appli refait un HOME et reprend (executeur.dart, _rejoindre). La cause d'un coup inachevé s'affiche en rouge (app et atelier). 30 essais simulés réussis, non essayé sur l'échiquier.
- Cause de la perte non établie : voir dans le journal « ERR FDC » (fin de course touché pendant un trajet) ou « ERR HOME requis avant MOVE » sans ERR FDC (redémarrage probable de l'ESP32).

## APK à offrir
- « Jeux d'echec/ECHECS.apk » (85 Mo, arm64, avec Stockfish et le calibrage actuel), issu de la compilation release du 23/12.
- Versions suivantes : double-cliquer « Preparer APK.command ».
- Signé avec la clé de développement du Mac (~/.android/debug.keystore) : la conserver pour pouvoir mettre à jour sans désinstaller.

## Vérifié / non vérifié
- Vérifié : 25 essais de bout en bout sur plateau simulé, moteur et Bluetooth factices ; analyse Dart sans erreur nouvelle.
- Non vérifié : compilation Android, écrans à l'exécution, vrai Bluetooth, vrai Stockfish, script d'installation, échiquier réel.

## Limites
- Promotion faite à la main lue comme une dame.
- Mise à jour du firmware depuis le téléphone : pas encore faite.
- Un calibrage fait ensuite sur le Mac n'est pas reporté sur le téléphone.

## Mise en route
Le profil par défaut a été resynchronisé avec l'atelier avant installation.
1. Télécharger Stockfish « Android ARMv8 » (stockfishchess.org/download).
2. ./outils/installer_stockfish.sh
3. Fermer l'atelier sur le Mac, puis flutter run -d <id-du-téléphone> --release
