import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Axis;

import '../commun/commande_vocale.dart';
import '../commun/dictee.dart';
import 'cases.dart';
import 'cerveau.dart';
import 'chemins.dart';
import 'disposition.dart';
import 'executeur.dart';
import 'itineraire.dart';
import 'journal.dart';
import 'leds_atelier.dart';
import 'liaison.dart';
import 'montage.dart';
import 'outils_firmware.dart';
import 'panneau_aimant.dart';
import 'panneau_mouvement.dart';
import 'profil.dart';
import 'simulateur.dart';
import 'traducteur.dart';
import '../commun/i18n.dart' show langue;

/// Pilotage de l'atelier par Claude, par boîte aux lettres de fichiers :
///   - Claude dépose  ~/Jeux d'echec/atelier/pilote/commande-<id>.json
///   - l'atelier exécute, écrit reponse-<id>.json, renomme la commande en traitee-<id>.json
///   - l'atelier tient à jour ~/Jeux d'echec/atelier/etat.json chaque seconde.
///
/// Commandes (champ "cmd") :
///   etat                                  → état complet
///   rechercher  {"duree_s": 6}            → attend la fin, renvoie les appareils vus
///   arreter_recherche
///   connecter   {"id": "..."} ou {"nom": "ECHECS"}
///   deconnecter
///   rssi
///   ping        {"nombre": 5}             → mesures en ms
///   envoyer     {"ligne": "PING 1"}       → envoi brut sur l'UART
///   journal     {"lignes": 50}            → dernières lignes du journal
///   led {"n"?: 0..8, "allumer"?: bool, "couleur"?} / led_statut (page LED)
///   afficher    {"module": "liaison"|"simule"} → change l'écran de l'atelier
///   sim_etat                              → plateau simulé (vérité terrain)
///   sim_depart / sim_vider                → position de départ / plateau vide
///   sim_poser   {"case": "e4", "piece": "P"}  ;  sim_retirer {"case": "e4"}
///   sim_deplacer {"de": "e2", "vers": "e4"}   → comme un joueur, à la main
///   disposition {"axe": "vertical"|"horizontal", "inverse": bool, "ratio": 0.15..0.85}
///   fw_etat / fw_verifier / fw_ports       → chaîne de fabrication du firmware
///   fw_installer, fw_compiler, fw_televerser {"port"?}, fw_ota
///       → lancés en tâche de fond ; suivre avec fw_etat (champ "resultats")
///   mvt_home, mvt_stop, mvt_aller {"case": "e4"} ou {"x":…,"y":…}, mvt_pas {"dx":…,"dy":…},
///   mvt_vitesse {"v": 120}, mvt_profil_vitesse {"actif": true, "v_max": 60, "accel": 120, "deviation": 0.8} (profil de la pièce glissée), calib {"case": "a1"|"h8"|"h1"|"a8"} (position actuelle), calib_raz,
///   (mvt_pas : dx, dy en mm dans le repère machine ; moteurs à gauche, voir commun/grille.dart)
///   mvt_repetabilite {"n": 5} (fond)
///   chesslink {"actif": true} (trames du mode traducteur chess.com au journal, préfixe CL),
///   fdc_etat (interroge FDC? et BRUT?, renvoie l'état des 2 micro-rupteurs),
///   cases_etat, cases_relire, cases_test {"actif": true}, cases_raz,
///   montage_etat, montage_tester {"etape": "sens"} (fond), montage_repondre {"oui": true},
///   montage_valider {"etape", "ok", "note"}, montage_raz,
///   iti_activer {"actif": true}, iti_clic {"case": "b1", "parcourir": true} (comme un clic dans la vue),
///   iti_pieces {"cases": ["e4", …]} (pièces fictives), iti_depart, iti_vider,
///   iti_capteurs {"actif": true}, iti_socle {"mm": 28},
///   iti_calculer {"de": "b1", "vers": "c3"}, iti_executer {"de", "vers", "aimant": true} (fond)
///   mag {"p": 0..100}, mag_banc {"de": "e2", "vers": "e3", "piece": "P"} (fond)
///   jeu_lancer {"evaluation"?, "niveau"?} / jeu_arreter (LED de partie, firmware 0.2.8), jeu_etat, jeu_reglages {"cadence": "parCoup", "secondes_par_coup": 10…}, jeu_nulle, jeu_indice, jeu_nouvelle, jeu_zones_videes, jeu_fen {"fen"}, jeu_pgn {"pgn"}, jeu_coups (coups légaux),
///   jeu_jouer {"coup": "e4" | "g1f3" | "cavalier f3", "robot": true} (fond), jeu_dicter {"texte": "cavalier f trois"} (fond),
///   jeu_stockfish {"robot": true} (fond), jeu_mode {"mode": "contre_moteur"|"deux_joueurs",
///   "moteur_noirs": true, "niveau": 8}, stockfish_installer (fond)
class Pilote extends ChangeNotifier {
  Pilote(this.liaison, this.journal, this.outils, this.disposition);

  final Liaison liaison;
  final Journal journal;
  final OutilsFirmware outils;
  final Disposition disposition;
  late Executeur executeur;
  late Profil profil;
  late Cerveau cerveau;
  late EssaiItineraire essai;
  late CapteursCases capteurs;
  late Montage montage;
  late LedsAtelier leds;
  late TraducteurChessLink traducteur;

  static const List<String> modules = [
    'liaison', 'simule', 'firmware', 'mouvement', 'aimant', 'cerveau', 'cases', 'montage', 'contacts', 'leds', //
  ];

  /// Écran affiché (index dans [modules]).
  final ValueNotifier<int> module = ValueNotifier<int>(0);

  SimulateurEsp32 get sim => liaison.simulateur;

  DateTime? derniereCommande;
  String? derniereCommandeTexte;

  Timer? _sondage;
  Timer? _etat;
  bool _occupe = false;

  void demarrer() {
    try {
      Chemins.pilote.createSync(recursive: true);
    } catch (e) {
      journal.erreur('Dossier de pilotage impossible : $e');
      return;
    }
    _sondage = Timer.periodic(const Duration(milliseconds: 300), (_) => _sonder());
    _etat = Timer.periodic(const Duration(seconds: 1), (_) => _ecrireEtat());
    journal.info('Pilotage par Claude actif : ${Chemins.pilote.path}');
  }

  void arreter() {
    _sondage?.cancel();
    _etat?.cancel();
  }

  Future<void> _sonder() async {
    if (_occupe) return;
    _occupe = true;
    try {
      final commandes = Chemins.pilote
          .listSync()
          .whereType<File>()
          .where((f) {
        final nom = f.uri.pathSegments.last;
        return nom.startsWith('commande-') && nom.endsWith('.json');
      }).toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final f in commandes) {
        await _traiter(f);
      }
    } catch (e) {
      journal.erreur('Pilotage : $e');
    } finally {
      _occupe = false;
    }
  }

  Future<void> _traiter(File fichier) async {
    final nom = fichier.uri.pathSegments.last;
    final id = nom.substring('commande-'.length, nom.length - '.json'.length);
    Map<String, Object?> reponse;
    try {
      final contenu = jsonDecode(await fichier.readAsString());
      if (contenu is! Map<String, dynamic>) {
        throw const FormatException('La commande doit être un objet JSON');
      }
      final cmd = contenu['cmd'];
      if (cmd is! String) throw const FormatException('Champ "cmd" manquant');
      derniereCommande = DateTime.now();
      derniereCommandeTexte = cmd;
      journal.pilote('$cmd ${_argsTexte(contenu)}');
      notifyListeners();
      reponse = await executer(cmd, contenu);
      reponse['ok'] = true;
    } catch (e) {
      reponse = {'ok': false, 'erreur': e.toString()};
      journal.erreur('Commande $id : $e');
    }
    reponse['id'] = id;
    reponse['heure'] = DateTime.now().toIso8601String();
    final temp = File('${Chemins.pilote.path}/reponse-$id.json.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(reponse));
    await temp.rename('${Chemins.pilote.path}/reponse-$id.json');
    await fichier.rename('${Chemins.pilote.path}/traitee-$id.json');
  }

  String _argsTexte(Map<String, dynamic> c) {
    final args = Map<String, dynamic>.from(c)..remove('cmd');
    return args.isEmpty ? '' : jsonEncode(args);
  }

  int _entier(Map<String, dynamic> c, String cle, int defaut) {
    final v = c[cle];
    return v is num ? v.toInt() : defaut;
  }

  Future<Map<String, Object?>> executer(String cmd, Map<String, dynamic> c) async {
    switch (cmd) {
      case 'etat':
        return {'etat': liaison.versJson()};
      case 'rechercher':
        final duree = _entier(c, 'duree_s', 6);
        await liaison.rechercher(dureeS: duree);
        await Future<void>.delayed(Duration(milliseconds: duree * 1000 + 300));
        await liaison.arreterRecherche();
        return {'appareils': liaison.appareilsTries.map((a) => a.versJson()).toList()};
      case 'arreter_recherche':
        await liaison.arreterRecherche();
        return {};
      case 'connecter':
        String? id = c['id'] as String?;
        final nomCherche = c['nom'] as String?;
        if (id == null && nomCherche != null) {
          final trouve = liaison.appareilsTries.where(
              (a) => a.nom.toUpperCase().contains(nomCherche.toUpperCase()));
          if (trouve.isEmpty) throw StateError('Aucun appareil vu nommé "$nomCherche"');
          id = trouve.first.id;
        }
        if (id == null) throw const FormatException('Donner "id" ou "nom"');
        await liaison.connecter(id);
        return {'etat': liaison.versJson()};
      case 'deconnecter':
        await liaison.deconnecter();
        return {'etat': liaison.versJson()};
      case 'rssi':
        return {'rssi_dbm': await liaison.lireRssi()};
      case 'ping':
        final mesures = await liaison.mesurerLatence(nombre: _entier(c, 'nombre', 5));
        return {'mesures_ms': mesures, 'moyenne_ms': liaison.latenceMs};
      case 'envoyer':
        final ligne = c['ligne'];
        if (ligne is! String) throw const FormatException('Champ "ligne" manquant');
        await liaison.envoyer(ligne);
        return {};
      case 'journal':
        final n = _entier(c, 'lignes', 50);
        final l = journal.lignes;
        return {
          'lignes': l.sublist(l.length > n ? l.length - n : 0).map((x) => x.toString()).toList()
        };
      case 'afficher':
        final m = c['module'];
        final i = modules.indexOf('$m');
        if (i < 0) throw FormatException('Module inconnu : $m (${modules.join(', ')})');
        module.value = i;
        return {};
      case 'led':
        // n : 1 à 8, 0 = toutes.
        if (c['couleur'] != null) leds.choisirCouleur('${c['couleur']}');
        await leds.regler((c['n'] as num? ?? 0).toInt(), c['allumer'] != false);
        return {'leds': leds.versJson()};
      case 'led_statut':
        await leds.rendre();
        return {'leds': leds.versJson()};
      case 'sim_etat':
        return {'simulateur': sim.versJson()};
      case 'sim_depart':
        sim.positionDeDepart();
        return {'simulateur': sim.versJson()};
      case 'sim_vider':
        sim.vider();
        return {};
      case 'sim_poser':
        final casePose = c['case'];
        final piece = c['piece'];
        if (casePose is! String || piece is! String || piece.length != 1) {
          throw const FormatException('Donner "case" et "piece" (K Q R B N P ou k q r b n p)');
        }
        sim.poser(piece, casePose);
        return {};
      case 'sim_retirer':
        final caseRetrait = c['case'];
        if (caseRetrait is! String) throw const FormatException('Donner "case"');
        sim.retirer(caseRetrait);
        return {};
      case 'sim_deplacer':
        final de = c['de'], vers = c['vers'];
        if (de is! String || vers is! String) {
          throw const FormatException('Donner "de" et "vers"');
        }
        final deplacee = sim.pieceSur(de);
        if (deplacee == null) throw StateError('Aucune pièce en $de');
        sim.retirer(vers);
        sim.retirer(de);
        sim.poser(deplacee.symbole, vers);
        return {};
      case 'disposition':
        final axe = c['axe'];
        final ratio = c['ratio'];
        final inverse = c['inverse'];
        disposition.changer(
          axe: axe == 'horizontal'
              ? Axis.horizontal
              : axe == 'vertical'
                  ? Axis.vertical
                  : null,
          ratio: ratio is num ? ratio.toDouble() : null,
          inverse: inverse is bool ? inverse : null,
        );
        return {'disposition': disposition.versJson()};
      case 'mvt_home':
        await executeur.sequence('Origine', executeur.home);
        return {'position': [liaison.xRecu, liaison.yRecu]};
      case 'mvt_stop':
        await executeur.arreter();
        return {};
      case 'mvt_aller':
        final nomCase = c['case'];
        double x, y;
        if (nomCase is String) {
          final centre = profil.centreCase(nomCase);
          if (centre == null) throw FormatException('Case invalide : $nomCase');
          x = centre.$1;
          y = centre.$2;
        } else {
          final cx = c['x'], cy = c['y'];
          if (cx is! num || cy is! num) throw const FormatException('Donner "case" ou "x" et "y"');
          x = cx.toDouble();
          y = cy.toDouble();
        }
        await executeur.allerA(x, y);
        return {'position': [liaison.xRecu, liaison.yRecu]};
      case 'mvt_pas':
        final px = liaison.xRecu, py = liaison.yRecu;
        if (px == null || py == null) throw StateError('Position du chariot inconnue');
        final dx = c['dx'], dy = c['dy'];
        await executeur.allerA(px + (dx is num ? dx.toDouble() : 0), py + (dy is num ? dy.toDouble() : 0));
        return {'position': [liaison.xRecu, liaison.yRecu]};
      case 'mvt_vitesse':
        final v = c['v'];
        if (v is! num) throw const FormatException('Donner "v" en mm/s');
        profil.vitesse = v.toDouble().clamp(10.0, 300.0).toDouble();
        profil.sauver();
        return {'vitesse': profil.vitesse};
      case 'mvt_profil_vitesse':
        // Tout est facultatif : sans paramètre, rend les réglages actuels.
        final pvActif = c['actif'], pvMax = c['v_max'], pvAccel = c['accel'], pvDev = c['deviation'];
        if (pvActif is bool) profil.profilVitesse = pvActif;
        if (pvMax is num) profil.vitesseChargeMax = pvMax.toDouble().clamp(20.0, 150.0).toDouble();
        if (pvAccel is num) profil.accelCharge = pvAccel.toDouble().clamp(40.0, 400.0).toDouble();
        if (pvDev is num) profil.deviationVirage = pvDev.toDouble().clamp(0.2, 3.0).toDouble();
        profil.sauver();
        return {
          'profil_vitesse': profil.profilVitesse,
          'v_max': profil.vitesseChargeMax,
          'accel': profil.accelCharge,
          'deviation': profil.deviationVirage,
        };
      case 'calib':
        final qx = liaison.xRecu, qy = liaison.yRecu;
        if (qx == null || qy == null) throw StateError('Position du chariot inconnue');
        final coin = c['case'];
        final erreurGrille = coin == 'h1' || coin == 'a8'
            ? Profil.verifierCote(profil.a1, (qx, qy), coin as String)
            : coin == 'a1'
                ? Profil.verifierGrille((qx, qy), profil.h8)
                : Profil.verifierGrille(profil.a1, (qx, qy));
        if (erreurGrille != null) throw StateError('Calibration refusée : $erreurGrille');
        if (c['case'] == 'a1') {
          profil.a1 = (qx, qy);
        } else if (c['case'] == 'h8') {
          profil.h8 = (qx, qy);
        } else if (c['case'] == 'h1') {
          profil.h1 = (qx, qy);
        } else if (c['case'] == 'a8') {
          profil.a8 = (qx, qy);
        } else {
          throw const FormatException('"case" doit valoir a1, h1, a8 ou h8');
        }
        profil.sauver();
        return {'profil': profil.versJson()};
      case 'calib_raz':
        profil.theorique();
        profil.sauver();
        return {'profil': profil.versJson()};
      case 'mvt_repetabilite':
        _enFond('répétabilité', testRepetabilite(executeur, profil, _entier(c, 'n', 5)));
        return {'lance': true};
      case 'iti_pieces':
        final cases = c['cases'];
        if (cases is! List) throw const FormatException('Donner "cases"');
        essai.vider();
        for (final x in cases) {
          essai.basculer('$x');
        }
        return {'essai': essai.versJson()};
      case 'iti_depart':
        essai.positionDeDepart();
        return {'essai': essai.versJson()};
      case 'chesslink':
        if (c.containsKey('actif')) traducteur.activer(c['actif'] != false);
        return {'chesslink': traducteur.versJson()};
      case 'fdc_etat':
        final r1 = liaison.attendreLigne((l) => l.startsWith('FDC'), const Duration(seconds: 2));
        await liaison.envoyer('FDC?');
        await r1;
        final r2 = liaison.attendreLigne((l) => l.startsWith('BRUT') || l.startsWith('ERR'), const Duration(seconds: 2));
        await liaison.envoyer('BRUT?');
        await r2;
        return {'fins_de_course': liaison.versJson()['fins_de_course']};
      case 'cases_etat':
        return {'cases': capteurs.versJson()};
      case 'cases_relire':
        await capteurs.relire();
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return {'cases': capteurs.versJson()};
      case 'cases_test':
        c['actif'] == false ? capteurs.arreterTest() : capteurs.demarrerTest();
        return {'cases': capteurs.versJson()};
      case 'cases_raz':
        capteurs.remettreAZero();
        return {};
      case 'montage_etat':
        return {'montage': montage.versJson()};
      case 'montage_tester':
        _enFond('montage ${c['etape']}', montage.tester('${c['etape']}'));
        return {'lance': true};
      case 'montage_repondre':
        montage.repondre(c['oui'] == true);
        return {'montage': montage.versJson()};
      case 'montage_valider':
        montage.valider('${c['etape']}', c['ok'] != false, c['note'] as String?);
        return {'montage': montage.versJson()};
      case 'montage_raz':
        montage.remettreAZero();
        return {};
      case 'iti_activer':
        essai.activer(c['actif'] != false);
        return {'essai': essai.versJson()};
      case 'iti_clic':
        final coup = essai.cliquer('${c['case']}');
        if (coup != null && c['parcourir'] == true) _enFond('trajet', essai.parcourir());
        return {'coup': coup == null ? null : [coup.$1, coup.$2], 'essai': essai.versJson()};
      case 'iti_vider':
        essai.vider();
        return {};
      case 'iti_capteurs':
        essai.utiliserCapteurs(c['actif'] == true);
        return {'essai': essai.versJson()};
      case 'iti_socle':
        final mm = c['mm'];
        if (mm is! num) throw const FormatException('Donner "mm"');
        essai.reglerDiametre(mm.toDouble().clamp(10.0, 50.0).toDouble());
        return {'essai': essai.versJson()};
      case 'iti_calculer':
        essai.calculer('${c['de']}', '${c['vers']}');
        return {'essai': essai.versJson()};
      case 'iti_executer':
        _enFond('trajet ${c['de']}-${c['vers']}',
            essai.executer('${c['de']}', '${c['vers']}', avecAimant: c['aimant'] != false));
        return {'lance': true};
      case 'mag':
        await executeur.aimant(_entier(c, 'p', 0).clamp(0, 100).toInt());
        return {};
      case 'mag_banc':
        _enFond(
            'banc de force',
            bancDeForce(executeur, liaison, profil, (c['de'] as String?) ?? 'e2', (c['vers'] as String?) ?? 'e3',
                (c['piece'] as String?) ?? 'P'));
        return {'lance': true};
      case 'jeu_etat':
        return {'jeu': cerveau.versJson()};
      case 'jeu_coups':
        return {
          'coups': cerveau.coupsLegaux().map((x) => '${x.san} (${x.de}-${x.vers})').toList(),
        };
      case 'jeu_nouvelle':
        cerveau.nouvellePartie();
        return {'jeu': cerveau.versJson()};
      case 'jeu_lancer':
        cerveau.reglages.changer(() => cerveau.reglages.appliquer({
              if (c['evaluation'] is bool) 'evaluation_leds': c['evaluation'],
              if (c['niveau'] is bool) 'niveau_leds': c['niveau'],
            }));
        cerveau.lancerPartie();
        return {'jeu': cerveau.versJson()};
      case 'jeu_arreter':
        cerveau.arreterPartie();
        return {'jeu': cerveau.versJson()};
      case 'jeu_reglages':
        cerveau.reglages.changer(() => cerveau.reglages.appliquer(c));
        return {'jeu': cerveau.versJson()};
      case 'jeu_nulle':
        cerveau.declarerNulle();
        return {'jeu': cerveau.versJson()};
      case 'jeu_indice':
        await cerveau.demanderIndice();
        return {'indice': cerveau.indice?.san};
      case 'jeu_zones_videes':
        cerveau.viderZones();
        return {'jeu': cerveau.versJson()};
      case 'jeu_fen':
        if (!cerveau.chargerFen('${c['fen']}')) throw const FormatException('FEN invalide');
        return {'jeu': cerveau.versJson()};
      case 'jeu_pgn':
        if (!cerveau.chargerPgn('${c['pgn']}')) throw const FormatException('PGN invalide');
        return {'jeu': cerveau.versJson()};
      case 'jeu_jouer':
        final texte = c['coup'];
        if (texte is! String) throw const FormatException('Donner "coup"');
        final robot = c['robot'] != false && liaison.etat == EtatLiaison.connecte;
        _enFond('coup $texte', cerveau.jouer(texte, executer: robot).then((x) => x.san));
        return {'lance': true};
      case 'jeu_dicter':
        // Comme une phrase entendue au micro (sans le micro ni le délai d'annulation).
        final phrase = c['texte'];
        if (phrase is! String) throw const FormatException('Donner "texte"');
        final dictee = comprendre(phrase, coupsPourDictee(cerveau), langue: langue);
        if (dictee.san == null) throw FormatException(dictee.raison ?? 'Pas un coup : "$phrase"');
        final avecRobot = c['robot'] != false && liaison.etat == EtatLiaison.connecte;
        _enFond('coup dicté $phrase', cerveau.jouer(dictee.san!, executer: avecRobot).then((x) => x.san));
        return {'lance': true, 'compris': dictee.san};
      case 'jeu_stockfish':
        final robotSf = c['robot'] != false && liaison.etat == EtatLiaison.connecte;
        _enFond('coup de Stockfish', cerveau.coupDuMoteur(executer: robotSf).then((x) => x.san));
        return {'lance': true};
      case 'jeu_mode':
        final mode = c['mode'];
        if (mode == 'contre_moteur') cerveau.mode = ModeJeu.contreMoteur;
        if (mode == 'deux_joueurs') cerveau.mode = ModeJeu.deuxJoueurs;
        if (c['moteur_noirs'] is bool) cerveau.moteurAvecLesNoirs = c['moteur_noirs'] as bool;
        if (c['niveau'] is num) cerveau.niveau = (c['niveau'] as num).toInt().clamp(0, 20).toInt();
        return {'jeu': cerveau.versJson()};
      case 'stockfish_installer':
        _enFond('installation de Stockfish', cerveau.installerStockfish());
        return {'lance': true};
      case 'fw_etat':
        return {'outils': outils.versJson(), 'version_echiquier': liaison.versionEchiquier};
      case 'fw_verifier':
        return {'outils': await outils.verifier()};
      case 'fw_ports':
        return {'ports_usb': outils.listerPorts()};
      case 'fw_installer':
        _enFond('installation', outils.installer());
        return {'lance': true};
      case 'fw_compiler':
        _enFond('compilation', outils.compiler());
        return {'lance': true};
      case 'fw_televerser':
        _enFond('téléversement', outils.televerser(c['port'] as String?));
        return {'lance': true};
      case 'fw_ota':
        _enFond('mise à jour sans fil', liaison.mettreAJour(OutilsFirmware.binaire));
        return {'lance': true};
      default:
        throw FormatException('Commande inconnue : $cmd');
    }
  }

  void _enFond(String nom, Future<Object?> f) {
    f.then((r) {
      outils.resultats[nom] = {'resultat': r, 'fin': DateTime.now().toIso8601String()};
    }, onError: (Object e) {
      outils.resultats[nom] = {'erreur': '$e', 'fin': DateTime.now().toIso8601String()};
    });
  }

  Future<void> _ecrireEtat() async {
    try {
      final etat = {
        'heure': DateTime.now().toIso8601String(),
        'derniere_commande_claude': derniereCommande?.toIso8601String(),
        'module_affiche': modules[module.value],
        'jeu': cerveau.versJson(),
        'profil': profil.versJson(),
        'evitement': essai.versJson(),
        'cases': capteurs.versJson(),
        'montage': montage.versJson(),
        'chesslink': traducteur.versJson(),
        'firmware': outils.versJson(),
        'disposition': disposition.versJson(),
        ...liaison.versJson(),
        'simulateur': sim.versJson(),
      };
      final temp = File('${Chemins.etat.path}.tmp');
      await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(etat));
      await temp.rename(Chemins.etat.path);
    } catch (_) {
      // On réessaie à la seconde suivante.
    }
  }

  @override
  void dispose() {
    arreter();
    super.dispose();
  }
}
