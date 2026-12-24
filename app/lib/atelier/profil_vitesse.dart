/// Profil de vitesse d'une pièce glissée par l'électroaimant (Dart pur, sans Flutter).
///
/// Le trajet est une suite de segments droits. Chaque segment a une vitesse d'entrée, une vitesse de
/// pointe et une vitesse de sortie ; la sortie d'un segment est l'entrée du suivant, sans arrêt :
/// - départ en douceur : on part de [ReglagesVitesse.vDepart] avec l'accélération [ReglagesVitesse.accel],
///   ce qui laisse la pièce s'accrocher à l'aimant avant de prendre de la vitesse ;
/// - plus la ligne droite est longue, plus la pointe est haute : avec l'accélération limitée, la pointe d'un
///   segment de longueur L entre v0 et v1 est √((2·a·L + v0² + v1²) / 2), plafonnée à [ReglagesVitesse.vMax] ;
/// - avant un virage on ralentit, d'autant plus que le virage est serré : vitesse de passage donnée par la
///   « déviation de jonction » (la même idée que le $11 de GRBL), v² = a·δ·s / (1 − s), s = cos(φ / 2),
///   φ = angle de déviation (0° = tout droit, 180° = demi-tour). Ensuite le freinage est calculé pour y arriver
///   exactement, et l'élan de la pièce gomme les petites aspérités du plateau au lieu de s'y arrêter.
///
/// Le même algorithme existe en Python (firmware/essais/planificateur_ref.py) : il sert de référence aux essais.
library;

import 'dart:math' as math;

import '../commun/grille.dart';

class ReglagesVitesse {
  const ReglagesVitesse({
    this.vMax = 60,
    this.accel = 120,
    this.deviation = 0.8,
    this.vDepart = 5,
    this.paquet = 12,
  });

  /// Plafond de vitesse en ligne droite (mm/s).
  final double vMax;

  /// Accélération et freinage (mm/s²).
  final double accel;

  /// Tolérance de virage (mm) : plus elle est grande, plus on passe vite dans les virages.
  final double deviation;

  /// Vitesse de départ, d'arrivée et de demi-tour (mm/s) : doit valoir V_DEPART_MM_S du firmware.
  final double vDepart;

  /// Nombre de segments envoyés d'un coup (la file du firmware en tient 16) ; arrêt entre deux paquets.
  final int paquet;
}

class SegmentVitesse {
  const SegmentVitesse({
    required this.x,
    required this.y,
    required this.longueur,
    required this.entree,
    required this.pointe,
    required this.sortie,
  });

  /// Point d'arrivée (mm machine).
  final double x, y;

  /// Longueur du segment (mm).
  final double longueur;

  /// Vitesses d'entrée, de pointe et de sortie (mm/s).
  final double entree, pointe, sortie;

  /// Durée du segment (s) : accélération, plateau, freinage.
  double duree(double accel) {
    final dAcc = (pointe * pointe - entree * entree) / (2 * accel);
    final dFrein = (pointe * pointe - sortie * sortie) / (2 * accel);
    final plateau = math.max(0.0, longueur - dAcc - dFrein);
    return (pointe - entree) / accel + (pointe - sortie) / accel + plateau / pointe;
  }
}

class ProfilVitesse {
  /// Vitesse de passage (mm/s) d'un virage de [angleDeg] degrés de déviation.
  static double vitesseVirage(double angleDeg, ReglagesVitesse r) {
    final vMax = math.max(r.vMax, r.vDepart);
    if (angleDeg >= 175.0) return r.vDepart;
    final s = math.cos(angleDeg * math.pi / 180.0 / 2.0);
    if (s >= 0.9999) return vMax;
    final v = math.sqrt(r.accel * r.deviation * s / (1.0 - s));
    return v.clamp(r.vDepart, vMax).toDouble();
  }

  /// Segments du trajet [chemin] (mm machine ; le premier point est la position de départ).
  static List<SegmentVitesse> planifier(List<Pt> chemin, ReglagesVitesse r) {
    if (chemin.length < 2) return const [];
    final pts = <Pt>[chemin.first];
    for (final p in chemin.skip(1)) {
      if (_distance(p, pts.last) >= 0.5) pts.add(p);
    }
    if (pts.length < 2) return const [];
    final vMax = math.max(r.vMax, r.vDepart);
    final n = pts.length - 1;
    final l = <double>[for (var i = 0; i < n; i++) _distance(pts[i + 1], pts[i])];
    final u = <Pt>[
      for (var i = 0; i < n; i++) ((pts[i + 1].$1 - pts[i].$1) / l[i], (pts[i + 1].$2 - pts[i].$2) / l[i])
    ];
    // vitesse de passage à chaque point : départ, virages, arrivée
    final vj = <double>[r.vDepart];
    for (var i = 1; i < n; i++) {
      final d = (u[i - 1].$1 * u[i].$1 + u[i - 1].$2 * u[i].$2).clamp(-1.0, 1.0).toDouble();
      vj.add(vitesseVirage(math.acos(d) * 180.0 / math.pi, r));
    }
    vj.add(r.vDepart);
    final paquet = math.max(1, r.paquet);
    for (var i = paquet; i < n; i += paquet) {
      vj[i] = r.vDepart; // arrêt entre deux paquets
    }
    // la distance permet-elle de freiner (passe arrière) puis d'accélérer (passe avant) ?
    for (var i = n - 1; i >= 0; i--) {
      vj[i] = math.min(vj[i], math.sqrt(vj[i + 1] * vj[i + 1] + 2 * r.accel * l[i]));
    }
    for (var i = 0; i < n; i++) {
      vj[i + 1] = math.min(vj[i + 1], math.sqrt(vj[i] * vj[i] + 2 * r.accel * l[i]));
    }
    final segs = <SegmentVitesse>[];
    for (var i = 0; i < n; i++) {
      final v0 = vj[i], v1 = vj[i + 1];
      var pointe = math.sqrt((2 * r.accel * l[i] + v0 * v0 + v1 * v1) / 2.0);
      pointe = math.max(math.min(vMax, pointe), math.max(v0, v1));
      segs.add(SegmentVitesse(
        x: pts[i + 1].$1,
        y: pts[i + 1].$2,
        longueur: l[i],
        entree: v0,
        pointe: pointe,
        sortie: v1,
      ));
    }
    return segs;
  }

  /// Durée totale (s) des segments.
  static double dureeTotale(List<SegmentVitesse> segs, double accel) =>
      segs.fold<double>(0, (s, g) => s + g.duree(accel));

  /// Ordres MOVE du firmware : x y pointe sortie accélération. La sortie du dernier segment de chaque
  /// paquet vaut 0 (arrêt) ; ailleurs, une sortie au-dessus de 5 mm/s enchaîne sur le MOVE suivant.
  static List<String> ordres(List<SegmentVitesse> segs, ReglagesVitesse r) {
    final paquet = math.max(1, r.paquet);
    return [
      for (var i = 0; i < segs.length; i++)
        'MOVE ${segs[i].x.toStringAsFixed(1)} ${segs[i].y.toStringAsFixed(1)} '
            '${segs[i].pointe.toStringAsFixed(1)} '
            '${(i % paquet == paquet - 1 || i == segs.length - 1 ? 0.0 : segs[i].sortie).toStringAsFixed(1)} '
            '${r.accel.toStringAsFixed(0)}'
    ];
  }

  static double _distance(Pt a, Pt b) => math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));
}
