/// Géométrie commune à l'atelier Mac et à l'appli Android (Dart pur).
///
/// Depuis le 14/12/2026, la partie moteurs est à GAUCHE du joueur (les Blancs) :
/// la machine a tourné d'un quart de tour horaire, vue de dessus.
/// - Repère machine (celui du firmware) : x, y en mm, inchangé.
/// - Repère joueur : u vers la colonne h, v vers la rangée 8, origine au coin de a1.
/// Passage : x = 400 − v, y = u.
library;

typedef Pt = (double, double);

/// Protection du fin de course Y− (côté colonne a, zone d'attente gauche) : aucun MOVE en dessous.
/// Le contact se déclenche vers y = −26 (HOME = −25, 1 mm après le point de bascule) : −17 laisse 9 mm.
const double yMinChariot = -17;

class Repere {
  static const double cote = 50; // case théorique (mm)
  static const double plateau = 8 * cote;

  static Pt versMachine(Pt joueur) => (plateau - joueur.$2, joueur.$1);
  static Pt versJoueur(Pt mm) => (mm.$2, plateau - mm.$1);

  /// Déplacement vu du joueur (vers la droite, vers le fond) → déplacement machine.
  static Pt deplacement(double droite, double fond) => (-fond, droite);
}

/// Centres réels des 4 coins, en mm machine, nommés d'après les cases du joueur.
class Grille {
  const Grille(this.a1, this.h1, this.a8, this.h8);

  final Pt a1, h1, a8, h8;

  static const Grille theorique = Grille((375, 25), (375, 375), (25, 25), (25, 375));

  /// Coins manquants déduits de a1 et h8 (grille alignée sur les axes).
  factory Grille.depuis(Pt a1, Pt h8, {Pt? h1, Pt? a8}) =>
      Grille(a1, h1 ?? (a1.$1, h8.$2), a8 ?? (h8.$1, a1.$2), h8);

  /// Calibration enregistrée avec les moteurs devant le joueur : la position
  /// physique des coins ne change pas, seul leur nom change (quart de tour).
  factory Grille.depuisAncienne(Pt a1, Pt h8, {Pt? h1, Pt? a8}) {
    final ancienH1 = h1 ?? (h8.$1, a1.$2), ancienA8 = a8 ?? (a1.$1, h8.$2);
    return Grille(ancienH1, h8, a1, ancienA8);
  }

  /// Centre (mm) d'une position en indices : f = 0 (a) … 7 (h), r = 0 (rangée 1) … 7.
  /// f = −1 et f = 8 : zones d'attente à gauche et à droite.
  Pt centre(double f, double r) {
    final u = f / 7, v = r / 7;
    double c(double p1, double p2, double p3, double p4) =>
        p1 * (1 - u) * (1 - v) + p2 * u * (1 - v) + p3 * (1 - u) * v + p4 * u * v;
    return (c(a1.$1, h1.$1, a8.$1, h8.$1), c(a1.$2, h1.$2, a8.$2, h8.$2));
  }

  /// Inverse de [centre] : indices (f, r) du point (mm), par la méthode de Newton.
  Pt indices(Pt mm) {
    var f = 3.5, r = 3.5;
    for (var i = 0; i < 8; i++) {
      final p = centre(f, r), pf = centre(f + 1, r), pr = centre(f, r + 1);
      final ax = pf.$1 - p.$1, ay = pf.$2 - p.$2, bx = pr.$1 - p.$1, by = pr.$2 - p.$2;
      final det = ax * by - bx * ay;
      if (det.abs() < 1e-9) break;
      final ex = mm.$1 - p.$1, ey = mm.$2 - p.$2;
      f += (ex * by - bx * ey) / det;
      r += (ax * ey - ex * ay) / det;
    }
    return (f, r);
  }

  /// Côté moyen d'une case (mm), mesuré sur la diagonale a1-h8.
  double get cote {
    final a = Repere.versJoueur(a1), b = Repere.versJoueur(h8);
    return ((b.$1 - a.$1) + (b.$2 - a.$2)) / 14;
  }

  /// Contrôle qu'une calibration donne des cases plausibles (50 mm ± 5 mm, carrées à 5 mm près).
  /// ± 5 mm refuse par exemple « a1 ici » cliqué au coin de a1 au lieu de son centre.
  /// Renvoie null si correcte, sinon la raison.
  static String? verifierDiagonale(Pt a1, Pt h8) {
    final a = Repere.versJoueur(a1), b = Repere.versJoueur(h8);
    final cu = (b.$1 - a.$1) / 7, cv = (b.$2 - a.$2) / 7;
    if (cu < 45 || cu > 55 || cv < 45 || cv > 55) {
      return 'cases de ${cu.toStringAsFixed(1)} × ${cv.toStringAsFixed(1)} mm (attendu ≈ 50 mm)';
    }
    if ((cu - cv).abs() > 5) {
      return 'cases non carrées : ${cu.toStringAsFixed(1)} × ${cv.toStringAsFixed(1)} mm';
    }
    return null;
  }

  /// Contrôle d'un coin latéral (h1 depuis a1 : vers la droite ; a8 depuis a1 : vers le fond) :
  /// 7 cases de 50 mm ± 5 mm dans le bon sens, moins de 10 mm de travers (équerrage).
  static String? verifierCote(Pt a1, Pt p, String coin) {
    final a = Repere.versJoueur(a1), b = Repere.versJoueur(p);
    final du = b.$1 - a.$1, dv = b.$2 - a.$2;
    final long = coin == 'h1' ? du : dv;
    final trav = coin == 'h1' ? dv : du;
    final c = long / 7;
    if (c < 45 || c > 55) return 'a1 → $coin : cases de ${c.toStringAsFixed(1)} mm (attendu ≈ 50 mm)';
    if (trav.abs() > 10) return 'a1 → $coin : ${trav.toStringAsFixed(1)} mm de travers (10 mm au plus)';
    return null;
  }
}
