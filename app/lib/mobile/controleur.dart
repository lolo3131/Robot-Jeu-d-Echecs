import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:universal_ble/universal_ble.dart';

import '../atelier/cerveau.dart';
import '../atelier/chemins.dart';
import '../atelier/executeur.dart';
import '../atelier/journal.dart';
import '../atelier/liaison.dart';
import '../atelier/outils_firmware.dart';
import '../atelier/profil.dart';
import '../atelier/simulateur.dart';
import '../lichess/api_lichess.dart';
import '../lichess/compte_lichess.dart';
import '../lichess/jeu_lichess.dart';

/// Chef d'orchestre de l'appli Android : réutilise le cerveau de l'atelier Mac
/// (règles, capteurs, robot, LED) et ajoute la connexion automatique, la mise à
/// l'origine, la pause, l'annulation et la reprise de partie.
class Controleur extends ChangeNotifier {
  /// [dossierPrive] : là où garder l'accès Lichess (hors des sauvegardes du téléphone).
  Controleur({String? dossierPrive, ApiLichess? api, Duration delaiReprise = const Duration(seconds: 2)}) {
    liaison = Liaison(journal, simulateur);
    executeur = Executeur(liaison, profil, journal);
    cerveau = Cerveau(liaison, executeur, profil, journal, OutilsFirmware(journal));
    // Calibrage des 4 coins : lu dans l'ESP32 à la connexion, enregistré après chaque coin.
    profil.versEchiquier = (l) => liaison.envoyer(l).catchError((Object e) {
          journal.erreur('Calibrage non enregistré dans l\'échiquier : $e');
        });
    liaison.surCoins = profil.recevoirCoins;
    liaison.addListener(_surChangement);
    executeur.addListener(_surChangement);
    cerveau.addListener(_surChangement);
    final compte = CompteLichess(
        api ?? ApiLichess(), File('${dossierPrive ?? Chemins.atelier.path}/lichess.json'));
    jeu = JeuLichess(
      cerveau,
      compte,
      fichierPartie: File('${Chemins.atelier.path}/lichess_partie.json'),
      empechement: () => !connecte
          ? 'Connecter d\'abord l\'échiquier'
          : occupe
              ? 'Patientez, le robot travaille'
              : null,
      robotPret: () => connecte && origineFaite,
      preparer: () async {
        if (origineFaite) return;
        try {
          await _origine();
        } finally {
          attente = null;
          notifyListeners();
        }
      },
      surDebut: () {
        _moteurAttendu = false;
        partieEnCours = true;
        message = null;
        notifyListeners();
        // Partie reprise à l'ouverture : le chariot n'a pas forcément été mis à l'origine.
        if (connecte && !origineFaite && !occupe) unawaited(origine());
      },
      surFermeture: () {
        partieEnCours = false;
        notifyListeners();
      },
      delaiReprise: delaiReprise,
    );
  }

  /// Le jeu en ligne sur Lichess.
  late final JeuLichess jeu;

  bool get enLigne => cerveau.mode == ModeJeu.enLigne;

  final Journal journal = Journal();
  final SimulateurEsp32 simulateur = SimulateurEsp32();
  final Profil profil = Profil();
  late final Liaison liaison;
  late final Executeur executeur;
  late final Cerveau cerveau;

  /// Dernier message à montrer au joueur (null : rien).
  String? message;

  /// Une connexion ou une mise à l'origine est en cours.
  String? attente;

  bool origineFaite = false;
  bool partieEnCours = false;

  /// L'ordinateur doit jouer dès que le plateau sera conforme.
  bool _moteurAttendu = false;

  /// Zones d'attente après chaque demi-coup, pour l'annulation.
  final Map<int, List<String?>> _zones = {};
  String? _dernierEnregistrement;

  static File get _fichierPartie => File('${Chemins.atelier.path}/partie.json');

  bool get connecte => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;
  bool get demonstration => liaison.appareil?.simule ?? false;
  bool get occupe => executeur.enCours || cerveau.robotJoueBlanc != null || attente != null;
  bool get partieAReprendre => !partieEnCours && _fichierPartie.existsSync();

  /// Prépare les dossiers et les réglages. [profilParDefaut] sert au premier lancement.
  Future<void> demarrer({String? profilParDefaut, bool bluetooth = true}) async {
    Chemins.atelier.createSync(recursive: true);
    final fichier = File('${Chemins.atelier.path}/profil.json');
    if (profilParDefaut != null && !fichier.existsSync()) fichier.writeAsStringSync(profilParDefaut);
    profil.charger();
    cerveau.reglages.charger();
    journal.demarrer();
    if (bluetooth) await liaison.demarrer();
    notifyListeners();
    unawaited(jeu.demarrer()); // sans attendre : pas d'Internet ne doit pas retarder l'appli
  }

  /// Exécute une action et transforme son échec en message pour le joueur.
  Future<bool> essayer(Future<void> Function() action) async {
    message = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      message = '$e'.replaceFirst('Bad state: ', '').replaceFirst('TimeoutException: ', '');
      journal.erreur(message!);
      return false;
    } finally {
      attente = null;
      notifyListeners();
    }
  }

  // ---------- Liaison ----------

  Future<bool> connecter() => essayer(() async {
        if (connecte) return;
        attente = 'Recherche de l\'échiquier…';
        notifyListeners();
        await UniversalBle.requestPermissions();
        await liaison.rechercher(dureeS: 8);
        final limite = DateTime.now().add(const Duration(seconds: 9));
        AppareilVu? trouve;
        while (trouve == null && DateTime.now().isBefore(limite)) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          trouve = liaison.appareils.values.where((a) => a.estEchecs && !a.simule).firstOrNull;
        }
        await liaison.arreterRecherche();
        if (trouve == null) throw StateError('Échiquier introuvable : est-il allumé ?');
        await _brancher(trouve.id);
      });

  /// Échiquier simulé, pour essayer l'appli sans le plateau.
  Future<bool> demonstrer() => essayer(() async {
        await _brancher(Liaison.idSimule);
        simulateur.positionDeDepart();
      });

  Future<void> _brancher(String id) async {
    attente = 'Connexion…';
    notifyListeners();
    await liaison.connecter(id);
    if (!connecte) throw StateError('Connexion impossible');
    final appareil = liaison.appareil!;
    if (!appareil.simule) {
      // Sans cela, Android coupe les messages à 20 octets (l'ordre des LED en fait une centaine).
      await UniversalBle.requestMtu(appareil.id, 247);
      await liaison.envoyer('CASES?');
      await liaison.envoyer('POS?');
    }
  }

  Future<bool> deconnecter() => essayer(() async {
        await liaison.deconnecter();
      });

  // ---------- Robot ----------

  Future<bool> origine() => essayer(_origine);

  Future<void> _origine() async {
    if (!connecte) throw StateError('Échiquier non connecté');
    attente = 'Mise à l\'origine du chariot…';
    notifyListeners();
    await executeur.home();
    origineFaite = true;
    attente = null;
  }

  /// Avant une partie sur place : s'assurer qu'aucune partie Lichess n'attend (pas d'aide de Stockfish).
  Future<void> _libererLEchiquier() async {
    if (cerveau.partieEnLigne) await jeu.verifier();
    if (cerveau.partieEnLigne) {
      throw StateError('Une partie Lichess est en cours : ouvrir « Jouer en ligne »');
    }
    jeu.fermerPartie();
  }

  /// Mode rangement : aimant coupé, chariot ramené aux micro-interrupteurs.
  Future<bool> ranger() => essayer(() async {
        if (jeu.partieEnCours) throw StateError('Une partie Lichess est en cours');
        if (!connecte) throw StateError('Échiquier non connecté');
        attente = 'Rangement du chariot…';
        notifyListeners();
        try {
          await executeur.ranger();
          origineFaite = true;
        } finally {
          attente = null;
        }
      });

  Future<void> arretUrgence() async {
    await executeur.arreter();
    _moteurAttendu = false;
    origineFaite = false;
    if (partieEnCours) cerveau.enPause = true;
    message = 'Robot arrêté. « Reprendre » quand tout est dégagé.';
    notifyListeners();
  }

  // ---------- Partie ----------

  Future<bool> nouvellePartie({required bool contreOrdinateur, bool joueurBlanc = true, int niveau = 5}) =>
      essayer(() async {
        await _libererLEchiquier();
        if (contreOrdinateur && !cerveau.moteur.installe) {
          throw StateError('Stockfish n\'est pas installé dans l\'appli');
        }
        if (!origineFaite) await _origine();
        cerveau.arreterPartie();
        cerveau.enPause = false;
        cerveau.mode = contreOrdinateur ? ModeJeu.contreMoteur : ModeJeu.deuxJoueurs;
        cerveau.moteurAvecLesNoirs = joueurBlanc;
        cerveau.niveau = niveau;
        _zones.clear();
        cerveau.nouvellePartie(synchroniserSimule: demonstration);
        await _lancer();
      });

  Future<bool> reprendrePartie() => essayer(() async {
        await _libererLEchiquier();
        final j = jsonDecode(_fichierPartie.readAsStringSync()) as Map<String, dynamic>;
        if (!origineFaite) await _origine();
        cerveau.arreterPartie();
        cerveau.enPause = false;
        cerveau.mode = j['contre_ordinateur'] == true ? ModeJeu.contreMoteur : ModeJeu.deuxJoueurs;
        cerveau.moteurAvecLesNoirs = j['ordinateur_noirs'] != false;
        cerveau.niveau = (j['niveau'] as num?)?.toInt() ?? 5;
        final sans = [for (final s in j['coups'] as List<dynamic>) '$s'];
        final zones = [for (final z in j['zones'] as List<dynamic>) z as String?];
        _zones.clear();
        _zones[sans.length] = zones;
        if (!cerveau.reprendre(sans, zones)) throw StateError('Partie enregistrée illisible');
        await _lancer();
        // La partie reprend avec sa pendule, pas avec le réglage choisi depuis.
        cerveau.reprendrePendule(j['pendule'] as Map<String, dynamic>?);
      });

  Future<void> _lancer() async {
    partieEnCours = true;
    // Capteurs à jour avant de décider si les pièces sont en place.
    await liaison.envoyer('CASES?');
    cerveau.lancerPartie();
    _demanderMoteur();
  }

  bool get tourOrdinateur =>
      partieEnCours &&
      cerveau.mode == ModeJeu.contreMoteur &&
      !cerveau.terminee &&
      (cerveau.moteurAvecLesNoirs ? !cerveau.traitAuxBlancs : cerveau.traitAuxBlancs);

  void _demanderMoteur() {
    _moteurAttendu = tourOrdinateur;
    _surChangement();
  }

  /// Après une erreur du robot ou du moteur, relance le coup de l'ordinateur.
  Future<bool> faireJouerOrdinateur() => essayer(() async {
        if (!origineFaite) await _origine();
        await cerveau.coupDuMoteur(executer: true);
      });

  /// Pourquoi un coup ne peut pas être dicté maintenant (null : il peut l'être).
  String? get refusDictee {
    if (!partieEnCours) return 'Aucune partie en cours';
    if (cerveau.terminee) return 'La partie est terminée';
    if (!connecte) return 'Échiquier non connecté';
    if (cerveau.enPause) return 'Partie en pause';
    if (occupe) return 'Patientez, le robot travaille';
    if (tourOrdinateur) return 'Ce n\'est pas votre tour';
    if (enLigne && (jeu.partie == null || cerveau.traitAuxBlancs != jeu.partie!.jeSuisBlanc)) {
      return 'Ce n\'est pas votre tour';
    }
    if (cerveau.miseEnPlaceAFaire) return 'Placez d\'abord les pièces';
    if (cerveau.casesEnEcart.isNotEmpty || cerveau.arriveeNonDetectee.isNotEmpty) {
      return 'Plateau non conforme : ${{...cerveau.casesEnEcart, ...cerveau.arriveeNonDetectee}.join(', ')}';
    }
    return null;
  }

  /// Coup dicté : le robot déplace la pièce du joueur, puis l'ordinateur répond.
  Future<bool> jouerDicte(CoupLegal coup) => essayer(() async {
        final refus = refusDictee;
        if (refus != null) throw StateError(refus);
        if (!origineFaite) await _origine();
        await cerveau.jouer(coup.san, executer: true);
        _demanderMoteur();
      });

  /// Pause : le chariot part en rangement, à côté des micro-interrupteurs.
  Future<void> pause() async {
    _moteurAttendu = false;
    cerveau.enPause = true;
    if (connecte && origineFaite && !executeur.enCours) await ranger();
  }

  Future<bool> reprendre() => essayer(() async {
        if (!origineFaite) await _origine();
        cerveau.enPause = false;
        _demanderMoteur();
      });

  /// Contre l'ordinateur, revient au dernier tour du joueur (deux demi-coups en général).
  void annuler() {
    if (occupe || cerveau.coups.isEmpty) return;
    var n = 1;
    if (cerveau.mode == ModeJeu.contreMoteur) {
      final auJoueur = cerveau.moteurAvecLesNoirs ? cerveau.traitAuxBlancs : !cerveau.traitAuxBlancs;
      if (auJoueur && cerveau.coups.length >= 2) n = 2;
    }
    _moteurAttendu = false;
    // À lire avant d'annuler : chaque annulation enregistre l'état courant des zones.
    final reste = cerveau.coups.length - n;
    final zones = List<String?>.of(_zones[reste] ?? List<String?>.filled(16, null));
    for (var i = 0; i < n; i++) {
      cerveau.annulerCoup();
    }
    cerveau.rangement.setAll(0, zones);
    _zones.removeWhere((k, _) => k > reste);
    _enregistrer();
    message = 'Coup annulé : replacer les pièces (cases indiquées).';
    _demanderMoteur();
    notifyListeners();
  }

  void zonesVidees() {
    cerveau.viderZones();
    _zones.clear();
    _enregistrer();
    jeu.reessayer();
  }

  /// Abandon : la partie s'arrête et n'est plus proposée à la reprise.
  Future<void> terminer() async {
    _moteurAttendu = false;
    partieEnCours = false;
    cerveau.arreterPartie();
    cerveau.enPause = false;
    if (_fichierPartie.existsSync()) _fichierPartie.deleteSync();
    _dernierEnregistrement = null;
    notifyListeners();
  }

  /// Quitte l'écran de jeu en gardant la partie pour plus tard.
  void quitter() {
    // La partie en ligne continue : la pendule de Lichess tourne et le robot reste prêt.
    if (jeu.partieEnCours) return;
    if (enLigne) {
      jeu.fermerPartie();
      partieEnCours = false;
      notifyListeners();
      return;
    }
    _moteurAttendu = false;
    _enregistrer(); // temps restant à jour
    partieEnCours = false;
    cerveau.arreterPartie();
    notifyListeners();
  }

  int _secondeVibree = -1;

  /// Une vibration par seconde en fin de temps.
  void _vibrer() {
    final blanc = cerveau.traitAuxBlancs;
    if (!cerveau.reglages.vibration || !cerveau.penduleTourne || !cerveau.pendule.critique(blanc)) return;
    final s = (cerveau.pendule.restant(blanc) + 999) ~/ 1000;
    if (s == _secondeVibree) return;
    _secondeVibree = s;
    HapticFeedback.heavyImpact();
  }

  void _surChangement() {
    if (liaison.etat == EtatLiaison.deconnecte) {
      origineFaite = false;
      // Liaison perdue en pleine partie : pause, pour ne rien jouer sans robot.
      if (partieEnCours && !cerveau.enPause) {
        _moteurAttendu = false;
        cerveau.enPause = true;
      }
    }
    if (partieEnCours && !executeur.enCours) {
      _vibrer();
      _enregistrer();
      if (_moteurAttendu &&
          cerveau.synchronise &&
          cerveau.arriveeNonDetectee.isEmpty &&
          !cerveau.enPause &&
          connecte &&
          origineFaite) {
        _moteurAttendu = false;
        scheduleMicrotask(cerveau.faireJouerMoteur);
      }
    }
    notifyListeners();
  }

  void _enregistrer() {
    // La partie en ligne a son propre fichier : elle n'écrase pas la partie locale à reprendre.
    if (!partieEnCours || enLigne) return;
    // Partie terminée à la pendule ou par accord : plus rien à reprendre.
    if (cerveau.fin != null) {
      if (_fichierPartie.existsSync()) _fichierPartie.deleteSync();
      _dernierEnregistrement = null;
      return;
    }
    _zones[cerveau.coups.length] = List<String?>.of(cerveau.rangement);
    final texte = jsonEncode({
      'coups': cerveau.coups,
      'zones': cerveau.rangement,
      'contre_ordinateur': cerveau.mode == ModeJeu.contreMoteur,
      'ordinateur_noirs': cerveau.moteurAvecLesNoirs,
      'niveau': cerveau.niveau,
      if (cerveau.pendule.active)
        'pendule': {
          'cadence': cerveau.pendule.cadence.name,
          'secondes_par_coup': cerveau.pendule.secondesParCoup,
          'minutes': cerveau.pendule.minutes,
          'increment': cerveau.pendule.increment,
          'blancs_ms': cerveau.pendule.blancs,
          'noirs_ms': cerveau.pendule.noirs,
          'historique': cerveau.pendule.historique,
        },
    });
    if (texte == _dernierEnregistrement) return;
    _dernierEnregistrement = texte;
    try {
      _fichierPartie.writeAsStringSync(texte);
    } catch (e) {
      debugPrint('Partie non enregistrée : $e');
    }
  }

  @override
  void dispose() {
    jeu.dispose();
    cerveau.dispose();
    liaison.dispose();
    simulateur.dispose();
    super.dispose();
  }
}
