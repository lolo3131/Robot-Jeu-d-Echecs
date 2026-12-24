import 'package:flutter/foundation.dart';

import 'cerveau.dart';
import 'executeur.dart';
import 'journal.dart';
import 'liaison.dart';

/// Mode « traducteur » (fonctions 29–30) joué dans l'atelier : l'ESP32 se fait passer
/// pour un échiquier Millennium auprès de chess.com (protocole ChessLink). Ici, chess.com
/// est simulé et chaque trame qui passerait entre chess.com et l'ESP32 est écrite au
/// journal (préfixe « CL »), avec sa somme de contrôle.
///
/// ChessLink : messages ASCII, dernier champ = XOR de tous les caractères en 2 chiffres hexa.
///   V → v + version (2 × 2 hexa)        S → s + 64 cases (a8…h8, a7…h7, …, a1…h1)
///   W aa dd → w aa dd (registre E2ROM ; 02 = 03 : rapport à chaque changement)
///   L tt + 81 × 2 hexa (LED aux coins des cases, LED 1 = coin a8, 9 = a1, 73 = h8, 81 = h1) → l
///   X → x (éteindre les LED)
/// Pièces : K Q R B N P blancs, minuscules noirs, « . » case vide.
class TraducteurChessLink extends ChangeNotifier {
  TraducteurChessLink(this.liaison, this.cerveau, this.executeur, this.journal) {
    liaison.addListener(_surLiaison);
    cerveau.addListener(_surCerveau);
    executeur.addListener(_surCerveau);
  }

  final Liaison liaison;
  final Cerveau cerveau;
  final Executeur executeur;
  final Journal journal;

  bool actif = true;
  bool _ouvert = false; // poignée de main avec chess.com faite
  String? _dernierPlateau;
  String? _dernierFen;
  Object? _dernierPlanVu;
  bool _ledsAllumees = false;
  int trames = 0;
  final List<String> derniers = [];

  static String controle(String m) {
    var x = 0;
    for (final c in m.codeUnits) {
      x ^= c;
    }
    return x.toRadixString(16).toUpperCase().padLeft(2, '0');
  }

  static String hex2(int v) => v.toRadixString(16).toUpperCase().padLeft(2, '0');

  bool get _connecte => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;

  void activer(bool v) {
    actif = v;
    _ouvert = false;
    _dernierPlateau = null;
    journal.info('Traducteur ChessLink ${v ? 'affiché' : 'masqué'} dans le journal');
    if (v) _surLiaison();
    notifyListeners();
  }

  /// Écrit une trame au journal : [deChessCom] = chess.com → ESP32, sinon ESP32 → chess.com.
  void _trame(String corps, {required bool deChessCom, String? sens, String? affiche}) {
    final message = '$corps${controle(corps)}';
    final fleche = deChessCom ? 'chess.com → ESP32' : 'ESP32 → chess.com';
    final ligne = '$fleche  ${affiche ?? message}${sens == null ? '' : '   · $sens'}';
    journal.ajouter(Niveau.chessLink, ligne);
    trames++;
    derniers.add(ligne);
    if (derniers.length > 30) derniers.removeAt(0);
  }

  /// Plateau vu par chess.com : la position de la partie, corrigée par les capteurs
  /// (pièce soulevée → case vide ; pièce posée ailleurs → la pièce soulevée).
  String plateau() {
    final pos = Cerveau.plateau(cerveau.fen);
    final capteurs = liaison.casesHexRecu == null ? null : liaison.casesRecues;
    final reel = Map<String, String>.from(pos);
    if (capteurs != null) {
      final soulevees = <String>[];
      for (final c in pos.keys) {
        final i = 'abcdefgh'.indexOf(c[0]) + (int.parse(c[1]) - 1) * 8;
        if (!capteurs[i]) {
          soulevees.add(pos[c]!);
          reel.remove(c);
        }
      }
      for (var i = 0; i < 64; i++) {
        final c = '${'abcdefgh'[i % 8]}${i ~/ 8 + 1}';
        if (capteurs[i] && !reel.containsKey(c)) {
          reel[c] = soulevees.isNotEmpty ? soulevees.removeAt(0) : 'P';
        }
      }
    }
    final b = StringBuffer();
    for (var r = 8; r >= 1; r--) {
      for (final f in 'abcdefgh'.split('')) {
        b.write(reel['$f$r'] ?? '.');
      }
    }
    return b.toString();
  }

  static String _lisible(String p) => [for (var i = 0; i < 8; i++) p.substring(i * 8, i * 8 + 8)].join('/');

  /// LED des 4 coins de chaque case donnée.
  static String leds(List<String> cases) {
    final l = List<int>.filled(81, 0);
    for (final c in cases) {
      final f = 'abcdefgh'.indexOf(c[0]), r = int.parse(c[1]) - 1;
      for (final col in [f, f + 1]) {
        for (final lig in [7 - r, 8 - r]) {
          l[col * 9 + lig] = 0xFF;
        }
      }
    }
    return l.map(hex2).join();
  }

  void _poigneeDeMain() {
    _ouvert = true;
    _dernierFen = cerveau.fen;
    _dernierPlanVu = cerveau.dernierPlan;
    journal.info('Traducteur ChessLink : chess.com (simulé) se connecte à l\'échiquier');
    _trame('V', deChessCom: true, sens: 'version ?');
    _trame('v0100', deChessCom: false, sens: 'version 1.0');
    _trame('W0203', deChessCom: true, sens: 'registre 02 = 03 : rapport à chaque changement');
    _trame('w0203', deChessCom: false, sens: 'accusé');
    _trame('S', deChessCom: true, sens: 'état du plateau ?');
    _envoyerPlateau(force: true);
  }

  void _envoyerPlateau({bool force = false}) {
    final p = plateau();
    if (!force && p == _dernierPlateau) return;
    _dernierPlateau = p;
    _trame('s$p', deChessCom: false, sens: _lisible(p));
  }

  void _surLiaison() {
    if (!actif) return;
    if (!_connecte) {
      if (_ouvert) journal.info('Traducteur ChessLink : liaison perdue, chess.com déconnecté');
      _ouvert = false;
      _dernierPlateau = null;
      return;
    }
    if (liaison.casesHexRecu == null) return;
    if (!_ouvert) {
      _poigneeDeMain();
      return;
    }
    _envoyerPlateau();
  }

  void _surCerveau() {
    if (!actif || !_ouvert) return;
    final fen = cerveau.fen;
    final plan = cerveau.dernierPlan;
    if (fen != _dernierFen) {
      final premier = _dernierFen == null;
      _dernierFen = fen;
      // Coup joué par le robot = coup de l'adversaire chess.com : chess.com l'annonce par les LED.
      if (!premier && plan.isNotEmpty && !identical(plan, _dernierPlanVu) && cerveau.dernierDe != null) {
        _dernierPlanVu = plan;
        final de = cerveau.dernierDe!, vers = cerveau.dernierVers!;
        final corps = 'L0A${leds([de, vers])}';
        _trame(corps,
            deChessCom: true,
            affiche: 'L0A…(162 car.)…${controle(corps)}',
            sens: 'LED de $de et $vers : coup de l\'adversaire à reproduire');
        _trame('l', deChessCom: false, sens: 'accusé ; le robot joue $de-$vers');
        _ledsAllumees = true;
      }
      _envoyerPlateau();
    }
    // Robot arrêté et plateau conforme : chess.com éteint les LED.
    if (_ledsAllumees && !executeur.enCours && plateau() == _plateauDeLaPartie()) {
      _ledsAllumees = false;
      _trame('X', deChessCom: true, sens: 'éteindre les LED');
      _trame('x', deChessCom: false, sens: 'accusé');
    }
  }

  String _plateauDeLaPartie() {
    final pos = Cerveau.plateau(cerveau.fen);
    final b = StringBuffer();
    for (var r = 8; r >= 1; r--) {
      for (final f in 'abcdefgh'.split('')) {
        b.write(pos['$f$r'] ?? '.');
      }
    }
    return b.toString();
  }

  Map<String, Object?> versJson() => {
        'actif': actif,
        'chess_com_connecte': _ouvert,
        'trames': trames,
        'plateau': _dernierPlateau == null ? null : _lisible(_dernierPlateau!),
        'dernieres_trames': derniers.reversed.take(12).toList(),
      };

  @override
  void dispose() {
    liaison.removeListener(_surLiaison);
    cerveau.removeListener(_surCerveau);
    executeur.removeListener(_surCerveau);
    super.dispose();
  }
}
