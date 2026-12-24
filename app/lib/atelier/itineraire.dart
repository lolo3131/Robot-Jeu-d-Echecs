import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'executeur.dart';
import 'liaison.dart';
import 'profil.dart';
import 'simulateur.dart';

typedef Ix = (double, double); // position en indices de case (1 = une case)

/// Calcul d'un trajet qui évite les pièces : recherche A* sur un quadrillage
/// au demi-case (centres, milieux de bords et coins des cases), puis lissage
/// en lignes droites tant que la pièce portée reste à distance des autres.
class Itineraire {
  /// [degagement] : distance minimale entre le centre de la pièce portée et le
  /// centre de toute autre pièce, en cases (diamètre du socle / côté de case).
  static List<Ix>? calculer(Ix depart, Ix arrivee, List<Ix> obstacles, double degagement) {
    bool libre(Ix a, Ix b) {
      for (final o in obstacles) {
        if (_distanceAuSegment(o, a, b) < degagement - 1e-6) return false;
      }
      return true;
    }

    // Quadrillage au demi-case. Moteurs à gauche : le chariot atteint les zones d'attente
    // (colonnes -1 et 8) mais n'a aucune marge au-delà des rangées 1 et 8.
    const iMin = -2, iMax = 16, jMin = 0, jMax = 14;
    final di = (depart.$1 * 2).round(), dj = (depart.$2 * 2).round();
    final ai = (arrivee.$1 * 2).round(), aj = (arrivee.$2 * 2).round();
    const directions = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)];

    double h(int i, int j) => math.sqrt(math.pow(i - ai, 2) + math.pow(j - aj, 2)) / 2;
    final cout = <(int, int, int), double>{};
    final precedent = <(int, int, int), (int, int, int)>{};
    final file = SplayTreeMap<double, List<(int, int, int)>>();
    void pousser((int, int, int) e, double f) => file.putIfAbsent(f, () => []).add(e);

    final initial = (di, dj, -1);
    cout[initial] = 0;
    pousser(initial, h(di, dj));
    (int, int, int)? fin;
    while (file.isNotEmpty) {
      final premiere = file.firstKey()!;
      final liste = file[premiere]!;
      final e = liste.removeLast();
      if (liste.isEmpty) file.remove(premiere);
      final (i, j, d) = e;
      if (i == ai && j == aj) {
        fin = e;
        break;
      }
      final c = cout[e]!;
      for (var k = 0; k < directions.length; k++) {
        final (dx, dy) = directions[k];
        final ni = i + dx, nj = j + dy;
        if (ni < iMin || ni > iMax || nj < jMin || nj > jMax) continue;
        if (!libre((i / 2, j / 2), (ni / 2, nj / 2))) continue;
        final longueur = (dx != 0 && dy != 0) ? 0.7071 : 0.5;
        final virage = (d >= 0 && d != k) ? 0.25 : 0.0;
        final n = (ni, nj, k);
        final nc = c + longueur + virage;
        if (nc < (cout[n] ?? double.infinity)) {
          cout[n] = nc;
          precedent[n] = e;
          pousser(n, nc + h(ni, nj));
        }
      }
    }
    if (fin == null) return null;
    final brut = <Ix>[];
    (int, int, int)? curseur = fin;
    while (curseur != null) {
      brut.add((curseur.$1 / 2, curseur.$2 / 2));
      curseur = precedent[curseur];
    }
    final points = brut.reversed.toList();
    points[0] = depart;
    points[points.length - 1] = arrivee;

    // Lissage : on saute les points intermédiaires tant que la ligne droite reste libre.
    final lisse = <Ix>[points.first];
    var de = 0;
    while (de < points.length - 1) {
      var jusqua = points.length - 1;
      while (jusqua > de + 1 && !libre(points[de], points[jusqua])) {
        jusqua--;
      }
      lisse.add(points[jusqua]);
      de = jusqua;
    }
    return lisse;
  }

  static double _distanceAuSegment(Ix p, Ix a, Ix b) {
    final vx = b.$1 - a.$1, vy = b.$2 - a.$2;
    final l2 = vx * vx + vy * vy;
    var t = l2 == 0 ? 0.0 : ((p.$1 - a.$1) * vx + (p.$2 - a.$2) * vy) / l2;
    t = t.clamp(0.0, 1.0).toDouble();
    final dx = p.$1 - (a.$1 + t * vx), dy = p.$2 - (a.$2 + t * vy);
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// Essai d'évitement dans le module Mouvement : pièces fictives (ou capteurs
/// reçus), diamètre des socles, dernier trajet calculé.
class EssaiItineraire extends ChangeNotifier {
  EssaiItineraire(this.liaison, this.executeur, this.profil);

  final Liaison liaison;
  final Executeur executeur;
  final Profil profil;

  final Set<String> fictives = {};
  bool actif = false; // « Pièces simulées » activé dans la vue Trajectoire
  String? selection; // pièce choisie, en attente de sa case d'arrivée
  bool obstaclesDesCapteurs = false;
  double get diametreSocle => profil.diametreSocle;
  List<Pt> chemin = [];
  String? message;

  static String nomCase(int f, int r) => '${'abcdefgh'[f]}${r + 1}';

  Set<String> get occupees {
    if (!obstaclesDesCapteurs) return actif ? fictives : const {};
    final s = <String>{};
    for (var i = 0; i < 64; i++) {
      if (liaison.casesRecues[i]) s.add(nomCase(i % 8, i ~/ 8));
    }
    return s;
  }

  void activer(bool v) {
    actif = v;
    selection = null;
    chemin = [];
    message = null;
    if (v && fictives.isEmpty) positionDeDepart();
    notifyListeners();
  }

  void basculer(String c) {
    actif = true;
    if (!fictives.remove(c)) fictives.add(c);
    if (selection == c) selection = null;
    chemin = [];
    notifyListeners();
  }

  /// Clic sur une case : choisit une pièce, puis l'envoie sur la case suivante cliquée.
  /// Renvoie le coup (de, vers) quand un trajet vient d'être calculé.
  (String, String)? cliquer(String c) {
    final occupe = fictives.contains(c);
    final choisie = selection;
    if (choisie == null || choisie == c || occupe) {
      selection = (occupe && choisie != c) ? c : null;
      chemin = [];
      message = selection == null
          ? (occupe ? null : 'Pas de pièce en $c : clic droit pour en poser une')
          : 'Pièce $c choisie : cliquer sur sa case d\'arrivée';
      notifyListeners();
      return null;
    }
    selection = null;
    try {
      calculer(choisie, c);
    } catch (_) {
      return null; // message déjà renseigné
    }
    fictives
      ..remove(choisie)
      ..add(c);
    notifyListeners();
    return (choisie, c);
  }

  /// Fait suivre au chariot le dernier trajet calculé.
  Future<void> parcourir({bool avecAimant = false}) async {
    final c = List.of(chemin);
    if (c.length < 2) return;
    try {
      await executeur.sequence('Trajet évitant les pièces', () async {
        if (avecAimant) {
          await executeur.deplacerPiece(c, profil.prise);
        } else {
          for (final p in c) {
            await executeur.allerA(p.$1, p.$2);
          }
        }
      });
    } catch (e) {
      message = '$e'.contains('HOME') ? 'Faire « Origine » avant que le chariot puisse suivre le trajet' : '$e';
      notifyListeners();
    }
  }

  /// Une pièce a été déplacée pour de vrai : on suit dans les pièces simulées.
  void deplacee(String de, String vers) {
    if (fictives.remove(de)) fictives.add(vers);
    selection = null;
    notifyListeners();
  }

  void positionDeDepart() {
    actif = true;
    selection = null;
    fictives
      ..clear()
      ..addAll([
        for (var f = 0; f < 8; f++) ...[nomCase(f, 0), nomCase(f, 1), nomCase(f, 6), nomCase(f, 7)]
      ]);
    chemin = [];
    notifyListeners();
  }

  void vider() {
    selection = null;
    fictives.clear();
    chemin = [];
    notifyListeners();
  }

  void reglerDiametre(double d) {
    profil.diametreSocle = d;
    profil.sauver();
    chemin = [];
    notifyListeners();
  }

  void utiliserCapteurs(bool v) {
    obstaclesDesCapteurs = v;
    chemin = [];
    notifyListeners();
  }

  /// Calcule le trajet de la case [de] à la case [vers] en évitant les pièces.
  List<Pt> calculer(String de, String vers) {
    final a = Profil.indices(de), b = Profil.indices(vers);
    if (a == null || b == null) throw StateError('Cases invalides');
    final obstacles = <Ix>[
      for (final c in occupees)
        if (c != de && c != vers) (Profil.indices(c)!.$1.toDouble(), Profil.indices(c)!.$2.toDouble())
    ];
    final cote = profil.cote;
    final ix = Itineraire.calculer((a.$1.toDouble(), a.$2.toDouble()), (b.$1.toDouble(), b.$2.toDouble()), obstacles,
        diametreSocle / cote);
    if (ix == null) {
      chemin = [];
      message = 'Aucun passage assez large pour des socles de ${diametreSocle.round()} mm'
          '${diametreSocle > cote / 2 ? ' (au-delà de ${(cote / 2).toStringAsFixed(1)} mm, une pièce ne passe plus entre deux voisines)' : ''}';
      notifyListeners();
      throw StateError(message!);
    }
    chemin = ix.map((p) => Geometrie.borner(profil.centreIndices(p.$1, p.$2))).toList();
    final longueur = [
      for (var i = 0; i + 1 < chemin.length; i++)
        math.sqrt(math.pow(chemin[i + 1].$1 - chemin[i].$1, 2) + math.pow(chemin[i + 1].$2 - chemin[i].$2, 2))
    ].fold<double>(0, (s, x) => s + x);
    message = '$de → $vers : ${chemin.length - 1} segment(s), ${longueur.round()} mm';
    notifyListeners();
    return chemin;
  }

  Future<void> executer(String de, String vers, {required bool avecAimant}) async {
    final c = calculer(de, vers);
    await executeur.sequence('Trajet $de → $vers ${avecAimant ? 'avec' : 'sans'} aimant', () async {
      if (avecAimant) {
        await executeur.deplacerPiece(c, profil.prise);
      } else {
        for (final p in c) {
          await executeur.allerA(p.$1, p.$2);
        }
      }
    });
  }

  Map<String, Object?> versJson() => {
        'actif': actif,
        'selection': selection,
        'obstacles': obstaclesDesCapteurs ? 'capteurs' : 'pieces_fictives',
        'pieces_fictives': fictives.toList()..sort(),
        'diametre_socle_mm': diametreSocle,
        'chemin_mm': chemin.map((p) => [double.parse(p.$1.toStringAsFixed(1)), double.parse(p.$2.toStringAsFixed(1))]).toList(),
        'message': message,
      };
}
