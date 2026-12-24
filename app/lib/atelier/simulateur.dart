import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../commun/grille.dart';

/// Géométrie de l'échiquier. Les positions (x, y) sont en mm dans le repère MACHINE
/// (celui du firmware) ; les cases sont nommées du point de vue du joueur, moteurs à
/// sa gauche (voir commun/grille.dart). Plus de bac : les pièces prises vont dans les
/// zones d'attente, une colonne à gauche et une à droite de l'échiquier.
class Geometrie {
  static const double cote = Repere.cote;
  // Position donnée par le firmware 0.2 après HOME (ORIGINE) et course logicielle (COURSE).
  static const double origineX = 24.25, origineY = -25;
  static const double courseXMin = 25, courseXMax = 385, courseYMin = -25, courseYMax = 425;

  /// Ramène un point dans la course (le firmware refuse tout MOVE au-delà), à distance du fin de course Y−.
  static Pt borner(Pt p) => (
        p.$1.clamp(courseXMin, courseXMax).toDouble(),
        p.$2.clamp(yMinChariot, courseYMax).toDouble(),
      );

  static const String colonnes = 'abcdefgh';

  /// Centre d'une case « e4 », ou null si le nom est invalide.
  static (double, double)? centre(String nom) {
    final n = nom.trim().toLowerCase();
    if (n.length != 2) return null;
    final f = colonnes.indexOf(n[0]);
    final r = int.tryParse(n[1]);
    if (f < 0 || r == null || r < 1 || r > 8) return null;
    return Repere.versMachine((cote / 2 + f * cote, cote / 2 + (r - 1) * cote));
  }

  /// Nom de la case qui contient le point (x, y), ou null hors du plateau.
  static String? caseEn(double x, double y) {
    final i = indexEn(x, y);
    return i == null ? null : '${colonnes[i % 8]}${i ~/ 8 + 1}';
  }

  /// Index du capteur (0 = a1 … 63 = h8, rangée par rangée).
  static int? indexEn(double x, double y) {
    final (u, v) = Repere.versJoueur((x, y));
    if (u < 0 || v < 0 || u >= 8 * cote || v >= 8 * cote) return null;
    return (v / cote).floor() * 8 + (u / cote).floor();
  }

  /// 64 capteurs → 16 chiffres hexadécimaux, h8 en tête, a1 en dernier (bit 0).
  static String versHex(List<bool> cases) {
    final b = StringBuffer();
    for (var quartet = 15; quartet >= 0; quartet--) {
      var v = 0;
      for (var k = 3; k >= 0; k--) {
        v = (v << 1) | (cases[quartet * 4 + k] ? 1 : 0);
      }
      b.write(v.toRadixString(16).toUpperCase());
    }
    return b.toString();
  }

  static List<bool>? depuisHex(String hex) {
    final h = hex.trim();
    if (h.length != 16) return null;
    final cases = List<bool>.filled(64, false);
    for (var i = 0; i < 16; i++) {
      final v = int.tryParse(h[i], radix: 16);
      if (v == null) return null;
      final quartet = 15 - i;
      for (var k = 0; k < 4; k++) {
        cases[quartet * 4 + k] = (v >> k) & 1 == 1;
      }
    }
    return cases;
  }
}

/// Une pièce posée sur le plateau simulé. Symbole : K Q R B N P (blancs),
/// k q r b n p (noirs).
class PieceSim {
  PieceSim(this.symbole, this.x, this.y);

  final String symbole;
  double x;
  double y;

  bool get blanche => symbole == symbole.toUpperCase();

  String get glyphe => const {
        'K': '♔', 'Q': '♕', 'R': '♖', 'B': '♗', 'N': '♘', 'P': '♙',
        'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟',
      }[symbole] ??
      '?';
}

/// ESP32 simulé : il parle le même protocole texte que le vrai firmware.
///
/// Protocole v0 (une commande par ligne) :
///   PING n          → PONG n
///   ID?             → ID ECHECS-SIM 0.1
///   HOME            → OK HOME (chariot en 0,0 ; obligatoire avant MOVE)
///   MOVE x y [v]    → POS … pendant le trajet, puis OK MOVE x y (mm, v en mm/s)
///   MAG p           → OK MAG p (puissance 0 à 100 ; ≥ 50 : la pièce suit)
///   EN 0|1          → OK EN (moteurs)
///   PAS A|B ±n [µs] → OK PAS … (essai d'un moteur seul, sans effet sur le chariot)
///   POS?            → POS x y
///   CASES?          → CASES hhhhhhhhhhhhhhhh
///   FDC?            → FDC x y (fins de course X− et Y− : 1 = appuyé)
///   LED n r g b     → OK LED n r g b (8 LED WS2812B ; n = 0 : toutes)
///   LEDJ r g b p (x8) → OK LEDJ (firmware 0.2.8 : les 8 LED d'un coup, avec pulsation)
///   LEDS?           → LEDS 8 10 (nombre de LED, plafond de luminosité en %)
///   STOP            → OK STOP (arrêt immédiat, file vidée)
/// Événements spontanés : CASES … à chaque changement, POS … toutes les 100 ms
/// pendant un trajet, ERR … en cas de refus.
class SimulateurEsp32 extends ChangeNotifier {
  SimulateurEsp32() {
    _horloge = Timer.periodic(const Duration(milliseconds: 20), (_) => _pas(0.02));
  }

  static const double seuilPrise = 50;
  static const double rayonPrise = 14;

  /// Où envoyer les lignes émises (branché par la liaison quand on se connecte).
  void Function(String ligne)? emettre;

  String _coins = 'AUCUN'; // calibrage mémorisé (COINS)

  double x = 200;
  double y = 150;
  int aimant = 0;
  bool moteurs = false;
  bool origineFaite = false;
  double vitesse = 120;
  final List<PieceSim> pieces = [];
  PieceSim? portee;

  final List<(double, double, double)> _file = [];
  (double, double, double)? _enCours;
  double _depuisPos = 0;
  String _derniersCases = '';
  late final Timer _horloge;

  List<bool> get capteurs {
    final c = List<bool>.filled(64, false);
    for (final p in pieces) {
      final i = Geometrie.indexEn(p.x, p.y);
      if (i != null) c[i] = true;
    }
    // L'électroaimant allumé ferme aussi l'ampoule de la case au-dessus de lui.
    if (aimant >= seuilPrise) {
      final i = Geometrie.indexEn(x, y);
      if (i != null) c[i] = true;
    }
    return c;
  }

  String get casesHex => Geometrie.versHex(capteurs);
  bool get enMouvement => _enCours != null;

  void _dire(String ligne) => emettre?.call(ligne);

  String _mm(double v) => v.toStringAsFixed(1);

  /// Réception d'une ligne envoyée par l'appli.
  void recevoir(String ligne) {
    final m = ligne.trim().split(RegExp(r'\s+'));
    if (m.isEmpty || m[0].isEmpty) return;
    final cmd = m[0].toUpperCase();
    double? nb(int i) => i < m.length ? double.tryParse(m[i]) : null;
    switch (cmd) {
      case 'PING':
        _dire('PONG ${m.length > 1 ? m[1] : ''}'.trim());
      case 'ID?':
        _dire('ID ECHECS-SIM 0.1');
      case 'COINS?':
        _dire('COINS $_coins');
      case 'COINS':
        if (m.length == 9) {
          _coins = m.skip(1).join(' ');
          _dire('OK COINS');
        } else {
          _dire('ERR COINS a1x a1y h1x h1y a8x a8y h8x h8y');
        }
      case 'HOME':
        moteurs = true;
        _file.clear();
        _enCours = (Geometrie.origineX, Geometrie.origineY, 150);
        origineFaite = false;
      case 'MOVE':
        final cx = nb(1), cy = nb(2);
        if (!origineFaite) {
          _dire('ERR HOME requis avant MOVE');
        } else if (cx == null || cy == null) {
          _dire('ERR MOVE x y [v]');
        } else if (cx < Geometrie.courseXMin || cx > Geometrie.courseXMax || cy < Geometrie.courseYMin || cy > Geometrie.courseYMax) {
          _dire('ERR hors course');
        } else {
          moteurs = true;
          _file.add((cx, cy, nb(3) ?? vitesse));
        }
      case 'MAG':
        final puissance = nb(1);
        if (puissance == null || puissance < 0 || puissance > 100) {
          _dire('ERR MAG 0..100');
        } else {
          _changerAimant(puissance.round());
          _dire('OK MAG ${puissance.round()}');
        }
      case 'EN':
        moteurs = nb(1) == 1;
        _dire('OK EN ${moteurs ? 1 : 0}');
      case 'PAS':
        // Essai d'un moteur seul (Montage) : accepté sans bouger le chariot simulé.
        _dire('OK PAS ${m.skip(1).join(' ')}'.trim());
      case 'POS?':
        _dire('POS ${_mm(x)} ${_mm(y)}');
      case 'CASES?':
        _dire('CASES $casesHex');
      case 'FDC?':
        _dire('FDC ${x <= 0.5 ? 1 : 0} ${y <= 0.5 ? 1 : 0}');
      case 'BRUT?':
        _dire('BRUT ${x <= 0.5 ? 0 : 1} ${y <= 0.5 ? 0 : 1}');
      case 'LED':
        // LED de retour (Montage) : acceptées, rien à afficher dans le simulateur.
        _dire('OK LED ${m.skip(1).join(' ')}'.trim());
      case 'LEDJ':
        // LED de partie (firmware 0.2.8) : 8 x (r g b période), rien à afficher dans le simulateur.
        _dire(m.length == 33 ? 'OK LEDJ' : 'ERR LEDJ 8 x (r g b p)');
      case 'LEDS?':
        _dire('LEDS 8 10');
      case 'STOP':
        _file.clear();
        _enCours = null;
        _dire('OK STOP');
      default:
        _dire('ERR commande inconnue $cmd');
    }
    notifyListeners();
  }

  void _changerAimant(int p) {
    aimant = p;
    if (aimant >= seuilPrise) {
      portee ??= _pieceSous(x, y);
    } else {
      portee = null;
    }
  }

  PieceSim? _pieceSous(double px, double py) {
    PieceSim? meilleure;
    var dMin = rayonPrise;
    for (final p in pieces) {
      final d = math.sqrt(math.pow(p.x - px, 2) + math.pow(p.y - py, 2));
      if (d <= dMin) {
        dMin = d;
        meilleure = p;
      }
    }
    return meilleure;
  }

  void _pas(double dt) {
    var change = false;
    if (_enCours == null && _file.isNotEmpty) _enCours = _file.removeAt(0);
    final cible = _enCours;
    if (cible != null) {
      final (cx, cy, v) = cible;
      final dx = cx - x, dy = cy - y;
      final d = math.sqrt(dx * dx + dy * dy);
      final pas = v * dt;
      if (d <= pas) {
        x = cx;
        y = cy;
        _enCours = null;
        if (!origineFaite && cx == Geometrie.origineX && cy == Geometrie.origineY) {
          origineFaite = true;
          _dire('OK HOME');
        } else {
          _dire('OK MOVE ${_mm(x)} ${_mm(y)}');
        }
      } else {
        x += dx / d * pas;
        y += dy / d * pas;
        _depuisPos += dt;
        if (_depuisPos >= 0.1) {
          _depuisPos = 0;
          _dire('POS ${_mm(x)} ${_mm(y)}');
        }
      }
      final p = portee;
      if (p != null) {
        p.x = x;
        p.y = y;
      }
      change = true;
    }
    final hex = casesHex;
    if (hex != _derniersCases) {
      _derniersCases = hex;
      _dire('CASES $hex');
      change = true;
    }
    if (change) notifyListeners();
  }

  // ---- Actions « à la main » sur le plateau simulé (comme un joueur) ----

  void poser(String symbole, String nomCase) {
    final c = Geometrie.centre(nomCase);
    if (c == null) throw FormatException('Case invalide : $nomCase');
    retirer(nomCase);
    pieces.add(PieceSim(symbole, c.$1, c.$2));
    notifyListeners();
  }

  void retirer(String nomCase) {
    pieces.removeWhere((p) => Geometrie.caseEn(p.x, p.y) == nomCase.toLowerCase() && p != portee);
    notifyListeners();
  }

  /// Retire les pièces posées hors des 64 cases (zones d'attente vidées par le joueur).
  void retirerHorsPlateau() {
    pieces.removeWhere((p) => p != portee && Geometrie.caseEn(p.x, p.y) == null);
    notifyListeners();
  }

  PieceSim? pieceSur(String nomCase) {
    for (final p in pieces) {
      if (Geometrie.caseEn(p.x, p.y) == nomCase.toLowerCase()) return p;
    }
    return null;
  }

  void positionDeDepart() {
    pieces.clear();
    portee = null;
    const premiere = 'RNBQKBNR';
    for (var f = 0; f < 8; f++) {
      final col = Geometrie.colonnes[f];
      poser(premiere[f], '${col}1');
      poser('P', '${col}2');
      poser('p', '${col}7');
      poser(premiere[f].toLowerCase(), '${col}8');
    }
  }

  void vider() {
    pieces.clear();
    portee = null;
    notifyListeners();
  }

  Map<String, Object?> versJson() => {
        'chariot_mm': [double.parse(_mm(x)), double.parse(_mm(y))],
        'origine_faite': origineFaite,
        'en_mouvement': enMouvement,
        'file_mouvements': _file.length,
        'aimant': aimant,
        'moteurs': moteurs,
        'piece_portee': portee?.symbole,
        'cases_hex': casesHex,
        'pieces': {
          for (final p in pieces)
            (Geometrie.caseEn(p.x, p.y) ?? '${_mm(p.x)},${_mm(p.y)}'): p.symbole
        },
      };

  @override
  void dispose() {
    _horloge.cancel();
    super.dispose();
  }
}
