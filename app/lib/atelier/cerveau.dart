import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chess/chess.dart' as ch;
import 'package:flutter/foundation.dart';

import 'executeur.dart';
import 'itineraire.dart';
import 'journal.dart';
import 'leds_jeu.dart';
import 'liaison.dart';
import 'outils_firmware.dart';
import 'pendule.dart';
import 'profil.dart';
import 'reglages.dart';
import 'simulateur.dart';
import '../commun/annonce.dart';
import '../commun/dictee.dart';
import '../commun/i18n.dart' show Langue, langue;

/// Un coup légal, avec ses cases de départ et d'arrivée (déduites du plateau).
class CoupLegal {
  CoupLegal(this.san, this.de, this.vers, this.piece, this.fenApres);

  final String san;
  final String de;
  final String vers;
  final String piece; // K Q R B N P
  final String fenApres;
}

/// Une étape physique : un trajet de l'aimant avec une pièce.
class Etape {
  Etape(this.description, this.chemin, this.puissance, {this.caseAVider});

  /// Case qui doit être vide avant de passer à l'étape suivante (pièce prise).
  final String? caseAVider;

  final String description;
  final List<Pt> chemin; // vide = à faire à la main
  final int puissance;

  Map<String, Object?> versJson() => {
        'description': description,
        'chemin_mm': chemin.map((p) => [double.parse(p.$1.toStringAsFixed(1)), double.parse(p.$2.toStringAsFixed(1))]).toList(),
        'puissance': puissance,
      };
}

enum ModeJeu { deuxJoueurs, contreMoteur, enLigne }

/// Fin de partie que les règles du plateau ne voient pas : temps écoulé ou nulle convenue.
class FinPartie {
  const FinPartie(this.texte, this.vainqueurBlanc);

  final String texte;
  final bool? vainqueurBlanc; // null : nulle
}

/// Stockfish en local, Mac ou Android (protocole UCI).
class Moteur {
  static String chemin = '/opt/homebrew/bin/stockfish';

  Process? _p;
  final StreamController<String> _lignes = StreamController<String>.broadcast();

  bool get installe => File(chemin).existsSync();

  Future<void> _file = Future<void>.value();

  /// Une seule demande à la fois : le moteur n'a qu'un flux de lignes.
  Future<T> _serie<T>(Future<T> Function() f) {
    final c = Completer<T>();
    _file = _file.then((_) async {
      try {
        c.complete(await f());
      } catch (e, s) {
        c.completeError(e, s);
      }
    });
    return c.future;
  }

  Future<String> _attendre(String debut, Duration delai) =>
      _lignes.stream.firstWhere((l) => l.startsWith(debut)).timeout(delai);

  Future<void> _demarrer() async {
    if (_p != null) return;
    final p = await Process.start(chemin, []);
    _p = p;
    p.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(_lignes.add);
    final ok = _attendre('uciok', const Duration(seconds: 10));
    p.stdin.writeln('uci');
    await ok;
  }

  /// Renvoie le meilleur coup au format UCI (ex. « e2e4 », « e7e8q »).
  Future<String> meilleurCoup(String fen, {int niveau = 10, int dureeMs = 800}) =>
      _serie(() => _meilleurCoup(fen, niveau, dureeMs));

  Future<String> _meilleurCoup(String fen, int niveau, int dureeMs) async {
    await _demarrer();
    final p = _p!;
    p.stdin.writeln('setoption name Skill Level value $niveau');
    final pret = _attendre('readyok', const Duration(seconds: 10));
    p.stdin.writeln('isready');
    await pret;
    final meilleur = _attendre('bestmove', Duration(milliseconds: dureeMs + 15000));
    p.stdin.writeln('position fen $fen');
    p.stdin.writeln('go movetime $dureeMs');
    return (await meilleur).split(' ')[1];
  }

  /// Évaluation de la position à pleine force, en centipions du point de vue des Blancs
  /// (±100000 = mat forcé). Null si le moteur n'a donné aucun score.
  Future<int?> evaluation(String fen, {int dureeMs = 400}) => _serie(() async {
        await _demarrer();
        final p = _p!;
        p.stdin.writeln('setoption name Skill Level value 20');
        final pret = _attendre('readyok', const Duration(seconds: 10));
        p.stdin.writeln('isready');
        await pret;
        int? score;
        final abonnement = _lignes.stream.listen((l) {
          if (!l.startsWith('info') || l.contains('lowerbound') || l.contains('upperbound')) return;
          final m = RegExp(r'score (cp|mate) (-?\d+)').firstMatch(l);
          if (m == null) return;
          final v = int.parse(m.group(2)!);
          score = m.group(1) == 'cp' ? v : (v > 0 ? 100000 : -100000);
        });
        try {
          final meilleur = _attendre('bestmove', Duration(milliseconds: dureeMs + 15000));
          p.stdin.writeln('position fen $fen');
          p.stdin.writeln('go movetime $dureeMs');
          await meilleur;
        } finally {
          await abonnement.cancel();
        }
        final s = score;
        if (s == null) return null;
        return fen.split(' ')[1] == 'w' ? s : -s; // Stockfish donne le score du camp au trait
      });

  void arreter() {
    _p?.kill();
    _p = null;
  }
}

/// Fonctions 24 à 28 : la partie, l'interprétation des capteurs, le planificateur
/// de trajets, Stockfish et l'analyse d'un coup dicté en français.
class Cerveau extends ChangeNotifier {
  Cerveau(this.liaison, this.executeur, this.profil, this.journal, this.outils) {
    liaison.addListener(_surLiaison);
    leds = LedsJeu(this);
    addListener(_suivreCoups);
    reglages.addListener(_surReglages);
  }

  final Reglages reglages = Reglages();
  final Pendule pendule = Pendule();
  FinPartie? fin;

  /// Coup conseillé par Stockfish pour la position [_indiceFen].
  CoupLegal? _indice;
  String? _indiceFen;
  CoupLegal? get indice => _indiceFen == fen && !aidesInterdites ? _indice : null;

  /// Une partie en ligne est en cours : aucune aide de Stockfish (règle de Lichess contre la triche),
  /// ni évaluation sur les LED ou l'écran, ni indice, ni coup du moteur.
  bool get aidesInterdites => _partieEnLigne;
  bool _partieEnLigne = false;
  bool get partieEnLigne => _partieEnLigne;

  set partieEnLigne(bool v) {
    if (v == _partieEnLigne) return;
    _partieEnLigne = v;
    if (v) {
      _indice = null;
      _indiceFen = null;
      leds.evaluationCp = null;
    }
    leds.optionsChangees();
    notifyListeners();
  }

  /// Limite les coups lus à la main (en ligne : pas ceux de l'adversaire, sauf celui qu'il a joué).
  bool Function(CoupLegal coup)? coupMainAdmis;

  /// Un pion posé à la main sur la dernière rangée : au joueur de dire quelle pièce il prend.
  List<CoupLegal> promotionsAChoisir = const [];

  /// Choix de la pièce de promotion après un coup lu sur les capteurs.
  void choisirPromotion(CoupLegal coup) {
    if (!promotionsAChoisir.any((c) => c.san == coup.san)) return;
    promotionsAChoisir = const [];
    _appliquerCoupMain(coup);
  }

  /// Après une promotion jouée par le robot : la pièce que le joueur doit poser, et sa case.
  (String, String)? get promotionAPoser {
    final vers = dernierVers;
    if (coups.isEmpty || vers == null || !coups.last.contains('=') || !casesEnEcart.contains(vers)) return null;
    final p = plateau(fen)[vers];
    return p == null ? null : (_nom(p), vers);
  }

  /// Fin décidée ailleurs (partie en ligne : abandon, temps, nulle acceptée…).
  void terminerPartie(FinPartie f) {
    fin = f;
    promotionsAChoisir = const [];
    journal.info(f.texte);
    notifyListeners();
  }

  /// Un coup joué à la main attend la confirmation des capteurs.
  bool get enConfirmation => _confirmation != null;

  /// La partie est finie, par les règles ou par la pendule.
  bool get terminee => partie.game_over || fin != null;

  Timer? _tic;
  DateTime _dernierTic = DateTime.now();
  int _affiche = -1;

  /// Horloge remplaçable par les essais.
  DateTime Function() maintenant = DateTime.now;

  /// Le temps du joueur au trait s'écoule : partie lancée, plateau conforme, et c'est à lui d'agir.
  bool get penduleTourne =>
      partieLancee &&
      pendule.active &&
      !terminee &&
      !_pause &&
      liaison.etat == EtatLiaison.connecte &&
      liaison.uartDisponible &&
      (_capteursSynchronises || liaison.casesHexRecu == null) &&
      !executeur.enCours &&
      robotJoueBlanc == null &&
      arriveeNonDetectee.isEmpty &&
      pendule.chronometre(traitAuxBlancs);

  void _suivreCoups() {
    if (partieLancee) pendule.suivre(coups.length);
  }

  void _surReglages() {
    leds.optionsChangees();
    notifyListeners();
  }

  /// Signale un changement venu des LED de jeu (évaluation reçue).
  void signaler() => notifyListeners();

  /// Un pas de pendule : décompte le temps passé depuis le précédent.
  void tic() {
    final t = maintenant();
    final ms = t.difference(_dernierTic).inMilliseconds;
    _dernierTic = t;
    _suivreCoups();
    if (!penduleTourne) return;
    final camp = traitAuxBlancs;
    // Une pièce posée dont le coup est en cours de confirmation est jouée à temps.
    if (_confirmation != null && pendule.restant(camp) <= ms) return;
    if (pendule.ecouler(ms, traitBlancs: camp)) _auTemps(camp);
    final secondes = (pendule.restant(camp) + 999) ~/ 1000;
    if (secondes != _affiche) {
      _affiche = secondes;
      notifyListeners();
    }
  }

  void _auTemps(bool campBlanc) {
    final nom = campBlanc ? 'blancs' : 'noirs';
    journal.info('Temps écoulé pour les $nom');
    if (!reglages.perteAuTemps) return;
    // Un adversaire réduit à son roi ne peut pas mater : partie nulle.
    final seulRoi = plateau(fen).values.where((p) => (p == p.toUpperCase()) != campBlanc).length == 1;
    fin = seulRoi
        ? FinPartie('Temps écoulé pour les $nom : nulle (roi seul en face)', null)
        : FinPartie('Temps écoulé : victoire des ${campBlanc ? 'noirs' : 'blancs'}', !campBlanc);
    _affiche = -1;
    notifyListeners();
  }

  void declarerNulle() {
    if (terminee) return;
    fin = const FinPartie('Partie nulle par accord', null);
    journal.info(fin!.texte);
    notifyListeners();
  }

  Future<void> demanderIndice() async {
    if (terminee || !moteur.installe || aidesInterdites) return;
    final f = fen;
    final uci = await moteur.meilleurCoup(f, niveau: 20);
    if (fen != f || aidesInterdites) return;
    _indice = trouverCoup(uci);
    _indiceFen = f;
    notifyListeners();
  }

  final Liaison liaison;
  final Executeur executeur;
  final Profil profil;
  final Journal journal;
  final OutilsFirmware outils;
  final Moteur moteur = Moteur();
  late final LedsJeu leds;

  /// Cause du dernier coup de robot inachevé, à afficher au joueur.
  String? erreurRobot;

  /// Le robot (ou Stockfish) prépare ou déplace un coup : true = les Blancs jouent, null = personne.
  /// Sert aux LED de partie (pulsation orange du côté qui joue).
  bool? robotJoueBlanc;

  bool get partieLancee => leds.actif;

  void lancerPartie() {
    erreurRobot = null;
    // Au lancement, le plateau doit de nouveau correspondre à la position : tant que ce n'est pas le cas,
    // aucun coup n'est accepté et les LED de trait restent rouges.
    _capteursSynchronises = false;
    _casesLevees.clear();
    arriveeNonDetectee = {};
    fin = null;
    _indice = null;
    _evaluerCapteurs(force: true);
    _penduleDesReglages();
    leds.lancer();
    if (miseEnPlaceAFaire) journal.erreur('Placer les pièces avant de jouer : ${casesEnEcart.join(', ')}');
    notifyListeners();
  }

  /// Des capteurs sont reçus mais le plateau ne correspond pas encore à la position.
  bool get miseEnPlaceAFaire => liaison.casesHexRecu != null && !_capteursSynchronises;

  /// Camps (true = Blancs) à signaler pendant la mise en place : pièce absente ou case occupée en trop.
  Set<bool> get campsAPlacer {
    final attendues = plateau(fen), capteurs = _occupation(liaison.casesRecues);
    final camps = <bool>{
      for (final e in attendues.entries)
        if (!capteurs.contains(e.key)) e.value == e.value.toUpperCase()
    };
    // Une pièce en trop n'a pas de couleur connue : les deux camps sont signalés.
    if (capteurs.difference(attendues.keys.toSet()).isNotEmpty) camps.addAll([true, false]);
    return camps;
  }

  /// Camps des pièces que le robot a posées sans que leur case les détecte.
  Set<bool> get campsNonDetectes {
    if (arriveeNonDetectee.isEmpty) return const {};
    final pieces = plateau(fen);
    return {
      for (final s in arriveeNonDetectee)
        if (pieces[s] != null) pieces[s] == pieces[s]!.toUpperCase()
    };
  }

  /// En ligne, les temps sont ceux de Lichess : la pendule locale reste arrêtée.
  void _penduleDesReglages() => _demarrerPendule(aidesInterdites ? Cadence.aucune : reglages.cadence,
      reglages.secondesParCoup, reglages.minutes, reglages.increment);

  void _demarrerPendule(Cadence cadence, int secondes, int minutes, int increment) {
    pendule.demarrer(
      cadence: cadence,
      secondesParCoup: secondes,
      minutes: minutes,
      increment: increment,
      ply: coups.length,
      // Contre l'ordinateur, seul le joueur est chronométré.
      chronoBlancs: mode != ModeJeu.contreMoteur || moteurAvecLesNoirs,
      chronoNoirs: mode != ModeJeu.contreMoteur || !moteurAvecLesNoirs,
    );
    _affiche = -1;
    _dernierTic = maintenant();
    _tic?.cancel();
    _tic = pendule.active ? Timer.periodic(const Duration(milliseconds: 200), (_) => tic()) : null;
  }

  /// Reprise d'une partie : sa propre cadence et les temps restants, sans toucher aux réglages.
  void reprendrePendule(Map<String, dynamic>? j) {
    final r = Reglages()..appliquer(j ?? {'cadence': 'aucune'});
    _demarrerPendule(r.cadence, r.secondesParCoup, r.minutes, r.increment);
    if (j != null && pendule.active) {
      pendule.restaurer((j['blancs_ms'] as num).toInt(), (j['noirs_ms'] as num).toInt(),
          j['historique'] as Map<String, dynamic>?);
    }
    leds.optionsChangees();
    notifyListeners();
  }

  void arreterPartie() {
    _tic?.cancel();
    _tic = null;
    fin = null;
    leds.arreter();
    notifyListeners();
  }

  ch.Chess partie = ch.Chess();
  final List<String> coups = [];
  String? dernierDe;
  String? dernierVers;

  ModeJeu mode = ModeJeu.deuxJoueurs;
  bool moteurAvecLesNoirs = true;
  int niveau = 8;
  bool robotJoueLesCoupsDictes = true;

  /// Zones d'attente des pièces prises : places 0 à 7 à gauche (rangées 1 à 8),
  /// 8 à 15 à droite.
  final List<String?> rangement = List<String?>.filled(16, null);

  String etatCapteurs = '—';
  Set<String> casesEnEcart = {};
  List<Etape> dernierPlan = [];
  String? _dernierHex;
  /// Cases d'arrivée du dernier coup du robot où la pièce n'a pas été détectée.
  Set<String> arriveeNonDetectee = {};
  /// Attente avant de relire les capteurs : lâcher de la pièce + anti-rebond du firmware (3 × 50 ms).
  static const _stabilisationCases = Duration(milliseconds: 400);
  // Après un chargement de position, les capteurs doivent d'abord correspondre à la
  // partie avant qu'un écart soit lu comme un coup joué à la main.
  bool _capteursSynchronises = false;
  /// Cases vues vides depuis le dernier état conforme : une prise n'est validée que si sa case d'arrivée
  /// en fait partie (sinon, lever la pièce qui prend suffirait à jouer la prise).
  final Set<String> _casesLevees = {};

  /// Le joueur au trait tient une de ses pièces en l'air.
  bool get pieceLevee {
    if (!_capteursSynchronises || liaison.casesHexRecu == null || executeur.enCours || terminee) return false;
    final capteurs = _occupation(liaison.casesRecues);
    return plateau(fen).entries.any((e) =>
        (e.value == e.value.toUpperCase()) == traitAuxBlancs &&
        !capteurs.contains(e.key) &&
        !arriveeNonDetectee.contains(e.key));
  }

  String get fen => partie.fen;
  bool get traitAuxBlancs => fen.split(' ')[1] == 'w';

  // ---------- Plateau et coups ----------

  static Map<String, String> plateau(String fen) {
    final cases = <String, String>{};
    final rangees = fen.split(' ').first.split('/');
    for (var i = 0; i < 8; i++) {
      var f = 0;
      for (final c in rangees[i].split('')) {
        final n = int.tryParse(c);
        if (n != null) {
          f += n;
        } else {
          cases['${'abcdefgh'[f]}${8 - i}'] = c;
          f++;
        }
      }
    }
    return cases;
  }

  List<CoupLegal> coupsLegaux() {
    final avant = plateau(fen);
    final liste = <CoupLegal>[];
    for (final m in partie.moves()) {
      final san = '$m';
      final copie = ch.Chess.fromFEN(fen);
      if (!copie.move(san)) continue;
      final apres = plateau(copie.fen);
      final blanc = traitAuxBlancs;
      String? de, vers, piece;
      // Case quittée par une pièce du camp qui joue ; case où elle arrive.
      for (final s in avant.keys) {
        final p = avant[s]!;
        if ((p == p.toUpperCase()) == blanc && apres[s] != p) {
          if (p.toUpperCase() == 'K' || de == null) {
            de = s;
            piece = p.toUpperCase();
          }
        }
      }
      for (final s in apres.keys) {
        final p = apres[s]!;
        if ((p == p.toUpperCase()) == blanc && avant[s] != p) {
          if (p.toUpperCase() == 'K' || vers == null) vers = s;
        }
      }
      if (de != null && vers != null && piece != null) {
        liste.add(CoupLegal(san, de, vers, piece, copie.fen));
      }
    }
    return liste;
  }

  /// Une position posée sur place après une partie en ligne redevient une partie ordinaire.
  void _quitterModeEnLigne() {
    if (partieEnLigne || mode != ModeJeu.enLigne) return;
    mode = ModeJeu.deuxJoueurs;
    coupMainAdmis = null;
  }

  void nouvellePartie({bool synchroniserSimule = true}) {
    _quitterModeEnLigne();
    partie = ch.Chess();
    _apresChangement();
    if (partieLancee) _penduleDesReglages();
    if (synchroniserSimule) _synchroniserSimule();
    journal.info('Nouvelle partie');
  }

  bool chargerFen(String f, {bool synchroniserSimule = true}) {
    final p = ch.Chess();
    if (!p.load(f.trim())) return false;
    _quitterModeEnLigne();
    partie = p;
    _apresChangement();
    if (synchroniserSimule) _synchroniserSimule();
    journal.info('Position chargée : ${partie.fen}');
    return true;
  }

  bool chargerPgn(String pgn, {bool synchroniserSimule = true}) {
    final p = ch.Chess();
    if (!p.load_pgn(pgn)) return false;
    _quitterModeEnLigne();
    partie = p;
    _apresChangement();
    // san_moves() rend des lignes « 1. e4 e5 » : on ne garde que les coups, un par un.
    coups.addAll([
      for (final ligne in partie.san_moves().whereType<String>())
        for (final m in ligne.split(' '))
          if (m.isNotEmpty && !m.endsWith('.')) m,
    ]);
    if (synchroniserSimule) _synchroniserSimule();
    journal.info('Partie chargée : ${coups.length} demi-coups');
    return true;
  }

  void _apresChangement() {
    fin = null;
    coups.clear();
    dernierDe = null;
    dernierVers = null;
    dernierPlan = [];
    rangement.fillRange(0, rangement.length, null);
    promotionsAChoisir = const [];
    _capteursSynchronises = false;
    arriveeNonDetectee = {};
    _casesLevees.clear();
    _evaluerCapteurs(force: true);
    notifyListeners();
  }

  /// Si l'appli est reliée au simulé, on y place les pièces de la position.
  void _synchroniserSimule() {
    if (!(liaison.appareil?.simule ?? false)) return;
    final sim = liaison.simulateur;
    sim.vider();
    plateau(fen).forEach((c, p) => sim.poser(p, c));
  }

  /// Trouve le coup voulu : SAN (« Nf3 »), UCI (« g1f3 ») ou français (« cavalier f3 »).
  CoupLegal? trouverCoup(String texte) {
    final legaux = coupsLegaux();
    final t = texte.trim();
    final uci = RegExp(r'^([a-h][1-8])([a-h][1-8])([qrbn])?$').firstMatch(t.toLowerCase());
    if (uci != null) {
      final promo = uci.group(3)?.toUpperCase();
      final candidats = legaux.where((c) =>
          c.de == uci.group(1) &&
          c.vers == uci.group(2) &&
          (promo == null ? !c.san.contains('=') || c.san.contains('=Q') : c.san.contains('=$promo')));
      if (candidats.isNotEmpty) return candidats.first;
    }
    if (langue != Langue.fr) {
      final dit = comprendre(t, [for (final c in legaux) (san: c.san, de: c.de, vers: c.vers, piece: c.piece)], langue: langue);
      if (dit.san != null) return legaux.firstWhere((c) => c.san == dit.san);
    }
    for (final c in legaux) {
      if (c.san == t || c.san.replaceAll(RegExp(r'[+#]'), '') == t.replaceAll(RegExp(r'[+#]'), '')) return c;
    }
    return _depuisFrancais(t, legaux);
  }

  static String _sansAccents(String s) {
    const de = 'àâäéèêëîïôöùûüç';
    const vers = 'aaaeeeeiioouuuc';
    final b = StringBuffer();
    for (final c in s.split('')) {
      final i = de.indexOf(c);
      b.write(i >= 0 ? vers[i] : c);
    }
    return b.toString();
  }

  CoupLegal? _depuisFrancais(String texte, List<CoupLegal> legaux) {
    var t = _sansAccents(texte.toLowerCase());
    const nombres = {'un': '1', 'deux': '2', 'trois': '3', 'quatre': '4', 'cinq': '5', 'six': '6', 'sept': '7', 'huit': '8'};
    nombres.forEach((mot, chiffre) => t = t.replaceAll(RegExp('\\b$mot\\b'), chiffre));
    t = t.replaceAllMapped(RegExp(r'\b([a-h])\s+([1-8])\b'), (m) => '${m[1]}${m[2]}');
    if (t.contains('petit roque')) return legaux.where((c) => c.san.startsWith('O-O') && !c.san.startsWith('O-O-O')).firstOrNull;
    if (t.contains('grand roque')) return legaux.where((c) => c.san.startsWith('O-O-O')).firstOrNull;
    const pieces = {'roi': 'K', 'dame': 'Q', 'reine': 'Q', 'tour': 'R', 'fou': 'B', 'cavalier': 'N', 'pion': 'P'};
    String? piece;
    String? promotion;
    final mots = t.split(RegExp(r'[^a-z0-9]+'));
    for (var i = 0; i < mots.length; i++) {
      final p = pieces[mots[i]];
      if (p == null) continue;
      if (i > 0 && (mots[i - 1] == 'promotion' || mots[i - 1] == 'en' && t.contains('promu'))) {
        promotion = p;
      } else {
        piece ??= p;
      }
    }
    final cases = RegExp(r'\b[a-h][1-8]\b').allMatches(t).map((m) => m[0]!).toList();
    if (cases.isEmpty) return null;
    final vers = cases.last;
    final de = cases.length >= 2 ? cases.first : null;
    final candidats = legaux.where((c) =>
        c.vers == vers &&
        (piece == null || c.piece == piece) &&
        (de == null || c.de == de) &&
        (promotion == null || c.san.contains('=$promotion'))).toList();
    if (candidats.isEmpty) return null;
    if (candidats.length > 1) {
      final dames = candidats.where((c) => c.san.contains('=Q')).toList();
      if (dames.length == 1) return dames.first;
      if (candidats.every((c) => c.de == candidats.first.de)) return candidats.first;
      return null; // ambigu : préciser la case de départ
    }
    return candidats.first;
  }

  // ---------- Jouer un coup ----------

  /// Joue un coup dans la partie ; si [executer], le robot déplace les pièces.
  Future<CoupLegal> jouer(String texte, {required bool executer, bool annoncer = false}) async {
    final c = trouverCoup(texte);
    if (c == null) throw StateError('Coup non reconnu ou illégal : « $texte »');
    if (fin != null) throw StateError('Partie terminée : ${fin!.texte}');
    if (partieLancee && miseEnPlaceAFaire) {
      throw StateError('Placer d\'abord les pièces : ${casesEnEcart.join(', ')}');
    }
    // Prise ou promotion : le robot a besoin d'une place libre avant de commencer.
    final besoin = (c.san.contains('x') ? 1 : 0) + (c.san.contains('=') ? 1 : 0);
    if (executer && rangement.where((p) => p == null).length < besoin) {
      throw StateError('Zones d\'attente pleines : retirer les pièces prises, puis « Zones d\'attente vidées »');
    }
    final avant = fen;
    if (!partie.move(c.san)) throw StateError('Coup refusé : ${c.san}');
    promotionsAChoisir = const [];
    coups.add(c.san);
    dernierDe = c.de;
    dernierVers = c.vers;
    journal.info('Coup ${coups.length} : ${c.san} (${c.de}-${c.vers})');
    if (partie.in_checkmate) journal.info('Échec et mat !');
    arriveeNonDetectee = {};
    notifyListeners();
    // Dit au moment où le robot part ; il ne l'attend pas.
    if (annoncer && reglages.annonceRobot) {
      unawaited(annoncerCoup(san: c.san, piece: c.piece, de: c.de, vers: c.vers).then((erreur) => erreur == null
          ? journal.info('Coup annoncé : ${c.san}')
          : journal.erreur('Annonce vocale impossible : $erreur')));
    }
    if (executer) {
      // Cases où le robot doit avoir posé une pièce (pas la promotion, posée à la main ensuite).
      final avantCases = plateau(avant), apresCases = plateau(fen);
      final arrivees = <String>{
        for (final e in apresCases.entries)
          if (avantCases[e.key] != e.value && !(c.san.contains('=') && e.key == c.vers)) e.key
      };
      erreurRobot = null;
      dernierPlan = planifier(avant, fen);
      robotJoueBlanc = !traitAuxBlancs; // le coup est joué : le trait est passé à l'autre camp
      notifyListeners();
      try {
        await executerPlan(dernierPlan, arrivees: arrivees);
      } catch (e) {
        erreurRobot = 'Le robot n\'a pas fini son coup : ${'$e'.replaceFirst('Bad state: ', '')}';
        // Coup inachevé : le plateau doit être remis conforme avant de continuer.
        resynchroniser();
        rethrow;
      } finally {
        robotJoueBlanc = null;
        notifyListeners();
      }
    }
    _evaluerCapteurs(force: true);
    return c;
  }

  Future<void> executerPlan(List<Etape> plan, {Set<String> arrivees = const {}}) =>
      executeur.sequence('Coup du robot', () async {
        for (final e in plan) {
          executeur.suivant(e.description);
          if (e.chemin.isEmpty) {
            journal.info('À faire à la main : ${e.description}');
          } else {
            await executeur.deplacerPiece(e.chemin, e.puissance);
          }
          final aVider = e.caseAVider;
          if (aVider != null) await _verifierCaseVide(aVider);
        }
        await _verifierArrivee(arrivees);
      });

  /// Attend les capteurs stabilisés et les relit. Null s'ils sont absents ou muets.
  Future<Set<String>?> _relireCases() async {
    if (liaison.casesHexRecu == null) return null;
    await Future<void>.delayed(_stabilisationCases);
    try {
      final reponse = liaison.attendreLigne((l) => l.startsWith('CASES '), const Duration(seconds: 2));
      reponse.ignore();
      await liaison.envoyer('CASES?');
      await reponse;
    } catch (e) {
      journal.erreur('Les capteurs ne répondent pas ($e)');
      return null;
    }
    return _occupation(liaison.casesRecues);
  }

  /// La pièce prise doit avoir quitté sa case avant que la pièce qui prend arrive. Si elle y est encore,
  /// le robot attend que le joueur la retire (2 minutes au plus, « Arrêter » interrompt).
  Future<void> _verifierCaseVide(String s) async {
    executeur.suivant('Vérification : $s libre');
    final capteurs = await _relireCases();
    if (capteurs == null) {
      journal.info('Retrait de la pièce en $s non vérifié : pas de capteurs');
      return;
    }
    if (!capteurs.contains(s)) {
      journal.info('Pièce prise retirée : $s est libre');
      return;
    }
    journal.erreur('La pièce prise est encore en $s : la retirer à la main pour que le robot continue');
    executeur.suivant('En attente : retirer la pièce en $s');
    etatCapteurs = 'retirer la pièce restée en $s';
    casesEnEcart = {s};
    notifyListeners();
    final limite = DateTime.now().add(const Duration(minutes: 2));
    while (true) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      executeur.verifierArret();
      if (!_occupation(liaison.casesRecues).contains(s)) {
        // Confirmation : la case doit rester vide.
        final apres = await _relireCases();
        if (apres != null && !apres.contains(s)) break;
      }
      if (DateTime.now().isAfter(limite)) throw StateError('La pièce prise est restée en $s');
    }
    executeur.verifierArret();
    casesEnEcart = {};
    journal.info('$s est libre : le robot continue');
    notifyListeners();
  }

  /// Après le déplacement, relit les capteurs et contrôle que chaque pièce posée par le robot est détectée.
  Future<void> _verifierArrivee(Set<String> arrivees) async {
    if (arrivees.isEmpty) return;
    if (liaison.casesHexRecu == null) {
      journal.info('Arrivée non vérifiée : pas de capteurs reçus');
      return;
    }
    executeur.suivant('Vérification de l\'arrivée');
    final capteurs = await _relireCases();
    if (capteurs == null) {
      journal.erreur('Arrivée non vérifiée');
      return;
    }
    arriveeNonDetectee = arrivees.difference(capteurs);
    notifyListeners();
    for (final s in arrivees) {
      if (capteurs.contains(s)) {
        journal.info('Arrivée vérifiée : pièce détectée en $s');
      } else {
        journal.erreur('Pièce NON détectée à l\'arrivée en $s : la recentrer sur la case');
      }
    }
  }

  Future<CoupLegal> coupDuMoteur({required bool executer}) async {
    if (aidesInterdites) throw StateError('Pas de Stockfish pendant une partie en ligne');
    if (!moteur.installe) throw StateError('Stockfish non installé');
    journal.info('Stockfish réfléchit (niveau $niveau)…');
    robotJoueBlanc = traitAuxBlancs;
    notifyListeners();
    try {
      final uci = await moteur.meilleurCoup(fen, niveau: niveau);
      if (aidesInterdites) throw StateError('Pas de Stockfish pendant une partie en ligne');
      journal.info('Stockfish propose $uci');
      return await jouer(uci, executer: executer, annoncer: true);
    } finally {
      robotJoueBlanc = null;
      notifyListeners();
    }
  }

  Future<bool> installerStockfish() async {
    final r = await outils.lancer(OutilsFirmware.brew, ['install', 'stockfish']);
    notifyListeners();
    return r.$1 == 0;
  }

  // ---------- Planificateur de trajets (fonction 25) ----------

  /// Position (indices de case) d'une place d'attente : colonne −1 ou 8.
  static Ix _ixPlace(int place) => (place < 8 ? -1.0 : 8.0, (place % 8).toDouble());

  /// Place d'attente libre la plus proche de la case [de], ou null si tout est plein.
  int? _placeLibre(Ix de) {
    int? meilleure;
    var dMin = double.infinity;
    for (var i = 0; i < rangement.length; i++) {
      if (rangement[i] != null) continue;
      final p = _ixPlace(i);
      final dx = p.$1 - de.$1, dy = p.$2 - de.$2;
      final d = dx * dx + dy * dy;
      if (d < dMin) {
        dMin = d;
        meilleure = i;
      }
    }
    return meilleure;
  }

  /// Le joueur a retiré les pièces prises des zones d'attente.
  void viderZones() {
    rangement.fillRange(0, rangement.length, null);
    if (liaison.appareil?.simule ?? false) liaison.simulateur.retirerHorsPlateau();
    journal.info('Zones d\'attente vidées');
    notifyListeners();
  }

  Ix _ixCase(String c) {
    final i = Profil.indices(c)!;
    return (i.$1.toDouble(), i.$2.toDouble());
  }

  /// Trajet qui évite les pièces présentes ([occupees], en indices de case).
  List<Pt> _evitant(Ix de, Ix vers, Set<Ix> occupees) {
    final obstacles = occupees.where((o) => o != de && o != vers).toList();
    final ix = Itineraire.calculer(de, vers, obstacles, profil.diametreSocle / profil.cote);
    if (ix == null) {
      journal.erreur('Pas de passage assez large : trajet par les lignes sans garantie');
      return _parLesLignes(profil.centreIndices(de.$1, de.$2), profil.centreIndices(vers.$1, vers.$2));
    }
    return ix.map((p) => Geometrie.borner(profil.centreIndices(p.$1, p.$2))).toList();
  }

  /// Trajet le long des lignes de la grille (entre les pièces), de centre à centre.
  List<Pt> _parLesLignes(Pt depart, Pt arrivee) {
    final (f1, r1) = profil.indicesDe(depart);
    final (f2, r2) = profil.indicesDe(arrivee);
    final sx = f2 >= f1 ? 1 : -1;
    final sy = r2 >= r1 ? 1 : -1;
    final cx1 = f1 + 0.5 * sx;
    final cx2 = (f2 - f1).abs() < 0.01 ? cx1 : f2 - 0.5 * sx;
    final cy1 = r1 + 0.5 * sy;
    final cy2 = (r2 - r1).abs() < 0.01 ? cy1 : r2 - 0.5 * sy;
    final pts = <Pt>[
      depart,
      profil.centreIndices(cx1, cy1),
      profil.centreIndices(cx2, cy1),
      profil.centreIndices(cx2, cy2),
      arrivee,
    ].map(Geometrie.borner).toList();
    final net = <Pt>[];
    for (final p in pts) {
      if (net.isEmpty || (net.last.$1 - p.$1).abs() > 0.05 || (net.last.$2 - p.$2).abs() > 0.05) net.add(p);
    }
    return net;
  }

  List<Etape> planifier(String fenAvant, String fenApres) {
    final av = plateau(fenAvant), ap = plateau(fenApres);
    final changees = {...av.keys, ...ap.keys}.where((s) => av[s] != ap[s]).toList();
    final arrivees = changees.where((s) => ap[s] != null).toList();
    final departs = changees.where((s) => av[s] != null).toList();
    final utilises = <String>{};
    final deplacements = <(String, String, String)>[]; // (de, vers, pièce)
    final promotions = <(String, String)>[]; // (vers, pièce)

    // Les rois d'abord (roque), puis les autres pièces.
    arrivees.sort((a, b) => (ap[a]!.toUpperCase() == 'K' ? 0 : 1) - (ap[b]!.toUpperCase() == 'K' ? 0 : 1));
    for (final vers in arrivees) {
      final p = ap[vers]!;
      final de = departs.where((s) => av[s] == p && !utilises.contains(s) && ap[s] != p).firstOrNull;
      if (de != null) {
        utilises.add(de);
        deplacements.add((de, vers, p));
      } else {
        promotions.add((vers, p));
      }
    }
    final prises = departs.where((s) => !utilises.contains(s)).toList();

    // Pièces présentes sur le plateau, mises à jour à chaque étape.
    final occupees = <Ix>{
      for (final c in av.keys) _ixCase(c),
      for (var i = 0; i < rangement.length; i++)
        if (rangement[i] != null) _ixPlace(i),
    };

    final etapes = <Etape>[];
    // 1. Les pièces prises (et le pion promu) vont dans la zone d'attente la plus proche.
    for (final s in prises) {
      final p = av[s]!;
      final place = _placeLibre(_ixCase(s));
      if (place == null) {
        etapes.add(Etape('Retirer ${_nom(p)} de $s à la main', [], 0, caseAVider: s));
      } else {
        final arrivee = _ixPlace(place);
        etapes.add(Etape('${_nom(p)} $s → attente ${place < 8 ? 'gauche' : 'droite'} ${place % 8 + 1}',
            _evitant(_ixCase(s), arrivee, occupees), profil.puissancePour(p), caseAVider: s));
        rangement[place] = p;
        occupees.add(arrivee);
      }
      occupees.remove(_ixCase(s));
    }
    // 2. Les pièces qui se déplacent (roi avant tour pour le roque).
    for (final (de, vers, p) in deplacements) {
      etapes.add(Etape('${_nom(p)} $de → $vers', _evitant(_ixCase(de), _ixCase(vers), occupees),
          profil.puissancePour(p)));
      occupees
        ..remove(_ixCase(de))
        ..add(_ixCase(vers));
    }
    // 3. Promotion : le joueur pose lui-même la pièce choisie (il peut la prendre en attente).
    for (final (vers, p) in promotions) {
      etapes.add(Etape('Promotion : poser ${_nom(p)} en $vers à la main', [], 0));
    }
    return etapes;
  }

  static String _nom(String p) {
    const noms = {'K': 'roi', 'Q': 'dame', 'R': 'tour', 'B': 'fou', 'N': 'cavalier', 'P': 'pion'};
    final couleur = p == p.toUpperCase() ? 'blanc' : 'noir';
    final n = noms[p.toUpperCase()] ?? p;
    return '$n ${n == 'dame' || n == 'tour' ? (couleur == 'blanc' ? 'blanche' : 'noire') : couleur}';
  }

  // ---------- Pause, annulation, reprise (appli Android) ----------

  /// En pause, les pièces peuvent être touchées : aucun coup n'est lu sur les capteurs.
  bool get enPause => _pause;
  bool _pause = false;

  set enPause(bool p) {
    _pause = p;
    if (p) {
      etatCapteurs = 'pause';
      casesEnEcart = {};
      notifyListeners();
    } else {
      resynchroniser();
    }
  }

  /// Le plateau correspond à la partie : les coups joués à la main sont lus.
  bool get synchronise => _capteursSynchronises;

  /// Le plateau doit de nouveau correspondre à la position avant d'accepter un coup.
  void resynchroniser() {
    promotionsAChoisir = const [];
    _capteursSynchronises = false;
    _casesLevees.clear();
    arriveeNonDetectee = {};
    _evaluerCapteurs(force: true);
    notifyListeners();
  }

  /// Annule le dernier demi-coup ; le joueur replace les pièces à la main.
  bool annulerCoup() {
    if (coups.isEmpty || executeur.enCours) return false;
    final san = coups.removeLast();
    partie.undo_move();
    dernierDe = null;
    dernierVers = null;
    dernierPlan = [];
    journal.info('Coup annulé : $san');
    fin = null;
    resynchroniser();
    return true;
  }

  /// Reprend une partie enregistrée : coups et pièces en zones d'attente.
  bool reprendre(List<String> sans, List<String?> zones) {
    final p = ch.Chess();
    for (final s in sans) {
      if (!p.move(s)) return false;
    }
    partie = p;
    _apresChangement();
    coups.addAll(sans);
    for (var i = 0; i < rangement.length && i < zones.length; i++) {
      rangement[i] = zones[i];
    }
    _synchroniserSimule();
    resynchroniser();
    return true;
  }

  /// Fait jouer l'ordinateur si c'est son tour (début de partie avec les noirs, reprise).
  void faireJouerMoteur() => _peutEtreAuMoteur();

  // ---------- Capteurs → coups (fonction 24) ----------

  // Confirmation d'un coup joué à la main : la pièce peut être vue par une case voisine
  // avant d'atteindre sa destination. Les capteurs doivent rester identiques 4 × 100 ms.
  static const _lecturesConfirmation = 4;
  static const _pasConfirmation = Duration(milliseconds: 100);
  Timer? _confirmation;

  void _annulerConfirmation() {
    _confirmation?.cancel();
    _confirmation = null;
  }

  void _confirmer() {
    if (_confirmation != null) return;
    final hex = liaison.casesHexRecu;
    var lectures = 0;
    _confirmation = Timer.periodic(_pasConfirmation, (_) {
      if (liaison.casesHexRecu != hex || _pause || executeur.enCours) {
        _annulerConfirmation();
      } else if (++lectures >= _lecturesConfirmation) {
        _annulerConfirmation();
        _evaluerCapteurs(confirme: true);
      } else {
        liaison.envoyer('CASES?').catchError((Object _) {}); // relecture fraîche
      }
    });
  }

  void _surLiaison() {
    final hex = liaison.casesHexRecu;
    if (hex == null || hex == _dernierHex) return;
    _dernierHex = hex;
    _annulerConfirmation(); // tout changement relance le décompte
    _evaluerCapteurs();
  }

  Set<String> _occupation(List<bool> c) {
    final s = <String>{};
    for (var i = 0; i < 64; i++) {
      if (c[i]) s.add('${'abcdefgh'[i % 8]}${i ~/ 8 + 1}');
    }
    return s;
  }

  void _evaluerCapteurs({bool force = false, bool confirme = false}) {
    if (liaison.casesHexRecu == null) {
      etatCapteurs = 'pas de capteurs reçus';
      casesEnEcart = {};
      return;
    }
    if (executeur.enCours) return; // le robot bouge : on attend la fin
    if (_pause || fin != null) return;
    final capteurs = _occupation(liaison.casesRecues);
    final attendues = plateau(fen).keys.toSet();
    if (promotionsAChoisir.isNotEmpty) {
      // Tant que le pion reste posé, on attend le choix ; sinon le coup est abandonné.
      final apres = plateau(promotionsAChoisir.first.fenApres).keys.toSet();
      if (apres.length == capteurs.length && apres.containsAll(capteurs)) return;
      promotionsAChoisir = const [];
    }
    // La pièce recentrée (ou jouée ensuite) efface l'alerte d'arrivée.
    arriveeNonDetectee = arriveeNonDetectee.difference(capteurs);
    if (capteurs.length == attendues.length && capteurs.containsAll(attendues)) {
      _capteursSynchronises = true;
      arriveeNonDetectee = {};
      _casesLevees.clear();
      etatCapteurs = 'conforme à la partie';
      casesEnEcart = {};
      notifyListeners();
      return;
    }
    if (!_capteursSynchronises) {
      casesEnEcart = {...capteurs.difference(attendues), ...attendues.difference(capteurs)};
      etatCapteurs = 'placer les pièces comme la partie : ${casesEnEcart.join(', ')}';
      notifyListeners();
      return;
    }
    // Un coup joué à la main donne-t-il exactement ces capteurs ?
    _casesLevees.addAll(attendues.difference(capteurs));
    final admis = coupMainAdmis;
    final legaux = [
      for (final c in coupsLegaux())
        if (admis == null || admis(c)) c
    ];
    for (final c in legaux) {
      // Prise : la pièce prise doit d'abord avoir été retirée de la case d'arrivée.
      if (attendues.contains(c.vers) && !_casesLevees.contains(c.vers)) continue;
      final apres = plateau(c.fenApres).keys.toSet();
      if (apres.length == capteurs.length && apres.containsAll(capteurs)) {
        if (!confirme) {
          etatCapteurs = 'vérification de la case d\'arrivée…';
          casesEnEcart = {};
          notifyListeners();
          _confirmer();
          return;
        }
        final choix = [
          for (final x in legaux)
            if (x.de == c.de && x.vers == c.vers) x
        ];
        if (choix.length > 1) {
          promotionsAChoisir = choix;
          etatCapteurs = 'choisir la pièce de la promotion';
          casesEnEcart = {};
          notifyListeners();
          return;
        }
        _appliquerCoupMain(c);
        return;
      }
    }
    casesEnEcart = {...capteurs.difference(attendues), ...attendues.difference(capteurs)};
    etatCapteurs = arriveeNonDetectee.isNotEmpty
        ? 'pièce du robot non détectée en ${arriveeNonDetectee.join(', ')} : la recentrer'
        : 'en cours ou anomalie : ${casesEnEcart.join(', ')}';
    notifyListeners();
  }

  void _appliquerCoupMain(CoupLegal c) {
    journal.info('Coup joué à la main détecté : ${c.san}');
    _casesLevees.clear();
    partie.move(c.san);
    coups.add(c.san);
    dernierDe = c.de;
    dernierVers = c.vers;
    etatCapteurs = 'conforme à la partie';
    casesEnEcart = {};
    notifyListeners();
    _peutEtreAuMoteur();
  }

  void _peutEtreAuMoteur() {
    if (mode != ModeJeu.contreMoteur || terminee) return;
    final auMoteur = moteurAvecLesNoirs ? !traitAuxBlancs : traitAuxBlancs;
    if (!auMoteur) return;
    coupDuMoteur(executer: true).catchError((Object e) {
      journal.erreur('Coup du moteur : $e');
      erreurRobot ??= 'Coup de l\'ordinateur impossible : ${'$e'.replaceFirst('Bad state: ', '')}';
      notifyListeners();
      return CoupLegal('', '', '', '', fen);
    });
  }

  Map<String, Object?> versJson() => {
        'fen': fen,
        'trait': traitAuxBlancs ? 'blancs' : 'noirs',
        'coups': coups,
        'echec': partie.in_check,
        'mat': partie.in_checkmate,
        'fin_de_partie': terminee,
        'fin': fin?.texte,
        'pendule': {
          'cadence': pendule.cadence.name,
          'blancs_ms': pendule.blancs,
          'noirs_ms': pendule.noirs,
          'tourne': penduleTourne,
        },
        'reglages': reglages.versJson(),
        'mode': switch (mode) {
          ModeJeu.contreMoteur => 'contre_moteur',
          ModeJeu.enLigne => 'en_ligne',
          ModeJeu.deuxJoueurs => 'deux_joueurs',
        },
        'promotion_a_choisir': [for (final c in promotionsAChoisir) c.san],
        'moteur_avec_les_noirs': moteurAvecLesNoirs,
        'niveau': niveau,
        'stockfish_installe': moteur.installe,
        'capteurs': etatCapteurs,
        'arrivee_non_detectee': arriveeNonDetectee.toList(),
        'zones_attente': {
          'gauche': rangement.sublist(0, 8),
          'droite': rangement.sublist(8),
        },
        'dernier_plan': dernierPlan.map((e) => e.versJson()).toList(),
        'partie_lancee': partieLancee,
        'leds_jeu': {
          'evaluation_affichee': reglages.evaluationLeds,
          'niveau_affiche': reglages.niveauLeds,
          'evaluation_cp_blancs': leds.evaluationCp,
        },
        'robot_occupe': executeur.enCours,
        'etape_robot': executeur.etape,
      };

  @override
  void dispose() {
    _annulerConfirmation();
    liaison.removeListener(_surLiaison);
    _tic?.cancel();
    removeListener(_suivreCoups);
    reglages.removeListener(_surReglages);
    leds.dispose();
    moteur.arreter();
    super.dispose();
  }
}

/// Raccourci pour les pièces du simulateur (utilisé par le panneau).
String glyphe(String p) => PieceSim(p, 0, 0).glyphe;
