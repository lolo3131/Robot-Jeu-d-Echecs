import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../commun/grille.dart';
import 'chemins.dart';
import 'profil_vitesse.dart';

export '../commun/grille.dart';

/// Réglages de l'échiquier (fonction 35 en germe) : vitesse, calibration de la
/// grille, puissances de l'électroaimant. Mémorisés dans atelier/profil.json.
class Profil extends ChangeNotifier {
  double vitesse = 120; // mm/s
  Pt a1 = Grille.theorique.a1; // centre de a1 mesuré (mm machine), cases de 50
  Pt h8 = Grille.theorique.h8; // centre de h8 mesuré (mm machine)
  Pt? h1, a8; // centres mesurés de h1 et a8 (facultatifs) : grille bilinéaire, corrige équerrage et parallaxe
  int prise = 100; // puissance pour saisir une pièce (%)
  int maintien = 65; // puissance de maintien (%)
  double vitesseCharge = 50; // mm/s, pièce accrochée (glissement) quand le profil de vitesse est désactivé
  // Profil de vitesse de la pièce glissée (firmware ≥ 0.2.7) : départ en douceur, pointe d'autant plus haute que
  // la ligne droite est longue, ralentissement avant chaque virage selon son angle (voir profil_vitesse.dart).
  bool profilVitesse = true;
  double vitesseChargeMax = 60; // mm/s, plafond en ligne droite
  double accelCharge = 120; // mm/s², accélération et freinage
  double deviationVirage = 0.8; // mm, tolérance de virage : plus elle est grande, plus on passe vite
  int accrocheMs = 200; // attente après la prise, avant de bouger
  int lacherMs = 150; // attente après la coupure, avant de repartir (aimantation rémanente)
  final Map<String, int> forces = {}; // puissance minimale mesurée par type de pièce
  bool forceParPiece = false; // false : le cerveau applique la prise réglée ; true : minimum mesuré + 15 % par type de pièce
  double diametreSocle = 22; // mm : au-delà de 22,5 mm, une pièce ne passe plus entre deux voisines

  // Calibrage des 4 coins partagé avec l'échiquier (firmware ≥ 0.2.14) : l'ESP32 fait foi.
  /// Envoi d'une ligne à l'échiquier (branché par l'appli).
  void Function(String ligne)? versEchiquier;
  String? _coinsConnus; // derniers coins envoyés, reçus ou lus dans profil.json

  /// Commande qui enregistre les 4 coins dans l'échiquier.
  String commandeCoins() {
    String f(Pt? p) => p == null ? '- -' : '${p.$1.toStringAsFixed(1)} ${p.$2.toStringAsFixed(1)}';
    return 'COINS ${f(a1)} ${f(h1)} ${f(a8)} ${f(h8)}';
  }

  /// Envoie le calibrage local à un échiquier qui n'en a pas encore (4 coins mesurés seulement).
  void envoyerCoinsSiComplets() {
    if (h1 != null && a8 != null) versEchiquier?.call(commandeCoins());
  }

  /// Prend le calibrage lu dans l'échiquier (« COINS … »).
  void recevoirCoins(String ligne) {
    final m = ligne.trim().split(RegExp(r'\s+'));
    if (m.length != 9 || m[0] != 'COINS') return;
    Pt? pt(int i) {
      final x = double.tryParse(m[i]), y = double.tryParse(m[i + 1]);
      return x == null || y == null ? null : (x, y);
    }

    final na1 = pt(1), nh8 = pt(7);
    if (na1 == null || nh8 == null || verifierGrille(na1, nh8) != null) return;
    a1 = na1;
    h1 = pt(3);
    a8 = pt(5);
    h8 = nh8;
    _coinsConnus = commandeCoins();
    _ecrire();
    notifyListeners();
  }

  static File get _fichier => File('${Chemins.atelier.path}/profil.json');

  void charger() {
    try {
      final j = jsonDecode(_fichier.readAsStringSync()) as Map<String, dynamic>;
      vitesse = (j['vitesse'] as num?)?.toDouble() ?? vitesse;
      a1 = _pt(j['a1']) ?? a1;
      h8 = _pt(j['h8']) ?? h8;
      h1 = _pt(j['h1']);
      a8 = _pt(j['a8']);
      prise = (j['prise'] as num?)?.toInt() ?? prise;
      maintien = (j['maintien'] as num?)?.toInt() ?? maintien;
      vitesseCharge = (j['vitesse_charge'] as num?)?.toDouble() ?? vitesseCharge;
      profilVitesse = (j['profil_vitesse'] as bool?) ?? profilVitesse;
      vitesseChargeMax = (j['vitesse_charge_max'] as num?)?.toDouble() ?? vitesseChargeMax;
      accelCharge = (j['accel_charge'] as num?)?.toDouble() ?? accelCharge;
      deviationVirage = (j['deviation_virage'] as num?)?.toDouble() ?? deviationVirage;
      accrocheMs = (j['accroche_ms'] as num?)?.toInt() ?? accrocheMs;
      lacherMs = (j['lacher_ms'] as num?)?.toInt() ?? lacherMs;
      diametreSocle = (j['diametre_socle'] as num?)?.toDouble() ?? diametreSocle;
      forceParPiece = (j['force_par_piece'] as bool?) ?? forceParPiece;
      if (j['repere'] != _repere) {
        // Calibration faite avec les moteurs devant le joueur : mêmes points, noms tournés.
        if (j['a1'] != null && j['h8'] != null) {
          _prendre(Grille.depuisAncienne(a1, h8, h1: h1, a8: a8));
        } else {
          theorique();
        }
      }
      if (verifierGrille(a1, h8) != null) {
        // Calibration incohérente (ex. « a1 ici » cliqué au mauvais endroit) : grille par défaut.
        theorique();
      }
      final f = j['forces'];
      if (f is Map) {
        forces
          ..clear()
          ..addAll(f.map((k, v) => MapEntry('$k', (v as num).toInt())));
      }
    } catch (_) {
      // Pas encore de profil : valeurs par défaut.
    }
    _coinsConnus = commandeCoins();
  }

  static const String _repere = 'moteurs_gauche';

  void _prendre(Grille g) {
    a1 = g.a1;
    h1 = g.h1;
    a8 = g.a8;
    h8 = g.h8;
  }

  /// Revient à la grille théorique de 50 mm (4 coins).
  void theorique() => _prendre(Grille.theorique);

  /// Grille des 4 coins (h1 et a8 déduits s'ils ne sont pas mesurés).
  Grille get grille => Grille.depuis(a1, h8, h1: h1, a8: a8);

  /// Côté moyen d'une case (mm).
  double get cote => grille.cote;

  /// Réglages du planificateur de vitesse de la pièce glissée.
  ReglagesVitesse get reglagesVitesse =>
      ReglagesVitesse(vMax: vitesseChargeMax, accel: accelCharge, deviation: deviationVirage);

  static Pt? _pt(Object? v) =>
      v is List && v.length == 2 ? ((v[0] as num).toDouble(), (v[1] as num).toDouble()) : null;

  void _ecrire() {
    try {
      _fichier.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(versJson()));
    } catch (_) {}
  }

  void sauver() {
    _ecrire();
    // Seulement si les coins ont changé : un autre réglage ne doit pas écraser le calibrage de l'échiquier.
    final coins = commandeCoins();
    if (coins != _coinsConnus) {
      _coinsConnus = coins;
      versEchiquier?.call(coins);
    }
    notifyListeners();
  }

  /// Voir [Grille.verifierDiagonale].
  static String? verifierGrille(Pt a1, Pt h8) => Grille.verifierDiagonale(a1, h8);

  /// Voir [Grille.verifierCote].
  static String? verifierCote(Pt a1, Pt p, String coin) => Grille.verifierCote(a1, p, coin);

  /// Centre (mm machine) d'une position en indices : f = 0 (a) … 7 (h),
  /// r = 0 (rangée 1) … 7 ; f = −1 et 8 : zones d'attente.
  Pt centreIndices(double f, double r) => grille.centre(f, r);

  /// Indices (f, r), fractionnaires, du point (mm machine).
  Pt indicesDe(Pt mm) => grille.indices(mm);

  static (int, int)? indices(String nom) {
    final n = nom.trim().toLowerCase();
    if (n.length != 2) return null;
    final f = 'abcdefgh'.indexOf(n[0]);
    final r = int.tryParse(n[1]);
    if (f < 0 || r == null || r < 1 || r > 8) return null;
    return (f, r - 1);
  }

  /// « · sous e4 » si (x, y) est à moins d'un quart de case du centre d'une case, sinon null.
  String? casePlusProche(double x, double y) {
    final i = indicesDe((x, y));
    final f = i.$1.round(), r = i.$2.round();
    if (f < 0 || f > 7 || r < 0 || r > 7) return null;
    final c = centreIndices(f.toDouble(), r.toDouble());
    final ecart = math.sqrt(math.pow(c.$1 - x, 2) + math.pow(c.$2 - y, 2));
    return ecart <= cote / 4 ? '  ·  sous ${'abcdefgh'[f]}${r + 1}' : null;
  }

  Pt? centreCase(String nom) {
    final i = indices(nom);
    return i == null ? null : centreIndices(i.$1.toDouble(), i.$2.toDouble());
  }

  /// Puissance de prise appliquée à une pièce : la prise réglée (page Électroaimant), sauf si « force par pièce »
  /// est activé : alors minimum mesuré au banc + 15 %, arrondi à 5.
  int puissancePour(String lettre) {
    final m = forces[lettre.toUpperCase()];
    if (!forceParPiece || m == null) return prise;
    return math.min(100, ((m * 1.15) / 5).ceil() * 5);
  }

  Map<String, Object?> versJson() => {
        'repere': _repere,
        'vitesse': vitesse,
        'a1': [a1.$1, a1.$2],
        'h8': [h8.$1, h8.$2],
        if (h1 != null) 'h1': [h1!.$1, h1!.$2],
        if (a8 != null) 'a8': [a8!.$1, a8!.$2],
        'prise': prise,
        'maintien': maintien,
        'vitesse_charge': vitesseCharge,
        'profil_vitesse': profilVitesse,
        'vitesse_charge_max': vitesseChargeMax,
        'accel_charge': accelCharge,
        'deviation_virage': deviationVirage,
        'accroche_ms': accrocheMs,
        'lacher_ms': lacherMs,
        'forces': forces,
        'force_par_piece': forceParPiece,
        'diametre_socle': diametreSocle,
      };
}
