import 'reglages.dart';

/// Pendule d'échecs. Ne mesure rien elle-même : [ecouler] reçoit le temps passé
/// pendant que le joueur au trait peut réellement jouer.
class Pendule {
  Cadence cadence = Cadence.aucune;
  /// Valeurs de la partie en cours (un réglage changé depuis ne la modifie pas).
  int secondesParCoup = 10, minutes = 10, increment = 0;

  int get _parCoupMs => secondesParCoup * 1000;

  /// Temps restant, en millisecondes. En « temps par coup », les deux sont remis au complet à chaque coup.
  int blancs = 0, noirs = 0;

  /// Camp dont le temps est arrivé à zéro (true = Blancs), null tant que personne.
  bool? tombe;

  bool _chronoBlancs = true, _chronoNoirs = true;
  int _ply = 0;

  /// Temps au début de chaque demi-coup, pour l'annulation et la reprise.
  final Map<int, (int, int)> _historique = {};

  bool get active => cadence != Cadence.aucune;

  /// Le robot n'a pas de pendule.
  bool chronometre(bool campBlanc) => active && (campBlanc ? _chronoBlancs : _chronoNoirs);

  int restant(bool campBlanc) => campBlanc ? blancs : noirs;

  void demarrer({
    required Cadence cadence,
    int secondesParCoup = 10,
    int minutes = 10,
    int increment = 0,
    int ply = 0,
    bool chronoBlancs = true,
    bool chronoNoirs = true,
  }) {
    this.cadence = cadence;
    this.secondesParCoup = secondesParCoup;
    this.minutes = minutes;
    this.increment = increment;
    final initial = cadence == Cadence.parCoup ? _parCoupMs : minutes * 60000;
    blancs = noirs = cadence == Cadence.aucune ? 0 : initial;
    _chronoBlancs = chronoBlancs;
    _chronoNoirs = chronoNoirs;
    _ply = ply;
    tombe = null;
    _historique
      ..clear()
      ..[ply] = (blancs, noirs);
  }

  /// L'historique, pour l'enregistrer avec la partie.
  Map<String, List<int>> get historique => {for (final e in _historique.entries) '${e.key}': [e.value.$1, e.value.$2]};

  /// Reprise d'une partie enregistrée.
  void restaurer(int b, int n, [Map<String, dynamic>? passe]) {
    passe?.forEach((p, v) {
      final t = v as List<dynamic>;
      _historique[int.parse(p)] = ((t[0] as num).toInt(), (t[1] as num).toInt());
    });
    blancs = b;
    noirs = n;
    _historique[_ply] = (b, n);
  }

  /// À appeler quand le nombre de demi-coups joués change (les Blancs jouent les demi-coups impairs).
  void suivre(int ply) {
    if (!active || ply == _ply) return;
    if (ply > _ply) {
      for (var p = _ply + 1; p <= ply; p++) {
        final joueurBlanc = p.isOdd;
        if (cadence == Cadence.parCoup) {
          blancs = noirs = _parCoupMs;
          tombe = null;
        } else if (chronometre(joueurBlanc)) {
          if (joueurBlanc) {
            blancs += increment * 1000;
          } else {
            noirs += increment * 1000;
          }
        }
        _historique[p] = (blancs, noirs);
      }
    } else {
      final avant = _historique[ply];
      if (avant != null) {
        blancs = avant.$1;
        noirs = avant.$2;
      }
      _historique.removeWhere((p, _) => p > ply);
      tombe = null;
    }
    _ply = ply;
  }

  /// Décompte [ms] au camp au trait. Renvoie true au moment où il tombe.
  bool ecouler(int ms, {required bool traitBlancs}) {
    if (!chronometre(traitBlancs) || ms <= 0) return false;
    final avant = restant(traitBlancs);
    if (avant <= 0) return false;
    final apres = avant - ms < 0 ? 0 : avant - ms;
    if (traitBlancs) {
      blancs = apres;
    } else {
      noirs = apres;
    }
    if (apres > 0) return false;
    tombe = traitBlancs;
    return true;
  }

  /// Dernières secondes : à signaler au joueur.
  bool critique(bool traitBlancs) {
    if (!chronometre(traitBlancs)) return false;
    final seuil = cadence == Cadence.parCoup ? (_parCoupMs ~/ 2 < 5000 ? _parCoupMs ~/ 2 : 5000) : 10000;
    return restant(traitBlancs) <= seuil;
  }

  /// « 4:05 », ou les secondes seules en temps par coup.
  static String texte(int ms) {
    final s = (ms + 999) ~/ 1000;
    return s < 60 ? '$s s' : '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}
