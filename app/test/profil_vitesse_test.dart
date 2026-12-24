// Essais du planificateur de vitesse. Valeurs de référence calculées par firmware/essais/planificateur_ref.py
// (même algorithme en Python) : lancer avec `flutter test test/profil_vitesse_test.dart`.
import 'dart:math' as math;

import 'package:echecs/atelier/profil_vitesse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const r = ReglagesVitesse(); // 60 mm/s, 120 mm/s², déviation 0,8 mm, départ 5 mm/s, paquets de 12

  group('vitesse de passage d\'un virage', () {
    test('tout droit : plafond ; virage serré : lent ; demi-tour : arrêt', () {
      expect(ProfilVitesse.vitesseVirage(0, r), closeTo(60, 1e-9));
      expect(ProfilVitesse.vitesseVirage(10, r), closeTo(60, 1e-9));
      expect(ProfilVitesse.vitesseVirage(20, r), closeTo(60, 1e-9));
      expect(ProfilVitesse.vitesseVirage(45, r), closeTo(34.134, 0.01));
      expect(ProfilVitesse.vitesseVirage(90, r), closeTo(15.224, 0.01));
      expect(ProfilVitesse.vitesseVirage(135, r), closeTo(7.714, 0.01));
      expect(ProfilVitesse.vitesseVirage(175, r), closeTo(5, 1e-9));
      expect(ProfilVitesse.vitesseVirage(180, r), closeTo(5, 1e-9));
    });

    test('plus l\'angle est grand, plus on ralentit', () {
      var prec = double.infinity;
      for (var a = 0.0; a <= 180; a += 5) {
        final v = ProfilVitesse.vitesseVirage(a, r);
        expect(v, lessThanOrEqualTo(prec + 1e-9), reason: 'angle $a°');
        prec = v;
      }
    });

    test('une tolérance plus grande laisse passer plus vite', () {
      const vif = ReglagesVitesse(deviation: 2.0);
      expect(ProfilVitesse.vitesseVirage(90, vif), greaterThan(ProfilVitesse.vitesseVirage(90, r)));
    });
  });

  group('segments', () {
    test('ligne droite de 100 mm : départ doux, pointe au plafond, arrêt à l\'arrivée', () {
      final s = ProfilVitesse.planifier([(100, 100), (200, 100)], r);
      expect(s, hasLength(1));
      expect(s[0].entree, closeTo(5, 1e-9));
      expect(s[0].pointe, closeTo(60, 1e-9));
      expect(s[0].sortie, closeTo(5, 1e-9));
      expect(s[0].longueur, closeTo(100, 1e-9));
      expect(ProfilVitesse.dureeTotale(s, r.accel), closeTo(2.087, 0.005));
    });

    test('plus la ligne est courte, plus la pointe est basse (accélération limitée)', () {
      final courte = ProfilVitesse.planifier([(0, 0), (10, 0)], r);
      final moyenne = ProfilVitesse.planifier([(0, 0), (20, 0)], r);
      final longue = ProfilVitesse.planifier([(0, 0), (300, 0)], r);
      expect(courte[0].pointe, closeTo(35, 0.01)); // √((2·120·10 + 5² + 5²) / 2)
      expect(moyenne[0].pointe, closeTo(49.24, 0.01)); // √((2·120·20 + 5² + 5²) / 2)
      expect(courte[0].pointe, lessThan(moyenne[0].pointe));
      expect(moyenne[0].pointe, lessThan(longue[0].pointe));
      expect(longue[0].pointe, closeTo(60, 1e-9));
    });

    test('virage à 90° : on y passe à 15,2 mm/s, freinage avant, accélération après', () {
      final s = ProfilVitesse.planifier([(100, 100), (200, 100), (200, 200)], r);
      expect(s, hasLength(2));
      expect(s[0].sortie, closeTo(15.224, 0.01));
      expect(s[1].entree, closeTo(15.224, 0.01));
      expect(s[0].pointe, closeTo(60, 1e-9));
      expect(s[1].sortie, closeTo(5, 1e-9));
      expect(ProfilVitesse.dureeTotale(s, r.accel), closeTo(4.032, 0.005));
    });

    test('contournement (virages à 45°) : 34,1 mm/s à chaque virage, sans arrêt', () {
      final s = ProfilVitesse.planifier(
          [(100, 100), (150, 100), (175, 125), (175, 175), (200, 200), (250, 200)], r);
      expect(s, hasLength(5));
      for (var i = 0; i < 4; i++) {
        expect(s[i].sortie, closeTo(34.134, 0.01), reason: 'virage ${i + 1}');
      }
      expect(s.last.sortie, closeTo(5, 1e-9));
      expect(ProfilVitesse.dureeTotale(s, r.accel), closeTo(4.47, 0.01));
    });

    test('demi-tour : arrêt au point de rebroussement', () {
      final s = ProfilVitesse.planifier([(100, 100), (160, 100), (100, 100)], r);
      expect(s[0].sortie, closeTo(5, 1e-9));
    });

    test('points confondus ou presque : ignorés', () {
      final s = ProfilVitesse.planifier([(0, 0), (0.2, 0), (100, 0), (100, 0.1)], r);
      expect(s, hasLength(1));
      expect(s[0].longueur, closeTo(100, 0.01));
      expect(ProfilVitesse.planifier([(0, 0)], r), isEmpty);
      expect(ProfilVitesse.planifier([(0, 0), (0.1, 0.1)], r), isEmpty);
    });

    test('plafond et accélération réglables', () {
      const doux = ReglagesVitesse(vMax: 40, accel: 60, deviation: 0.5);
      final s = ProfilVitesse.planifier([(100, 100), (200, 100), (200, 200)], doux);
      expect(s[0].pointe, closeTo(40, 1e-9));
      expect(s[0].sortie, closeTo(8.51, 0.01));
      expect(ProfilVitesse.dureeTotale(s, doux.accel), closeTo(5.924, 0.01));
    });

    test('arrêt entre deux paquets de 12 segments', () {
      final zigzag = [for (var i = 0; i < 15; i++) (60.0 + 25 * i, 100.0 + (i.isOdd ? 25.0 : 0.0))];
      final s = ProfilVitesse.planifier(zigzag, r);
      expect(s, hasLength(14));
      expect(s[10].sortie, closeTo(15.224, 0.01));
      expect(s[11].sortie, closeTo(5, 1e-9)); // fin du 1er paquet
      expect(s[12].sortie, closeTo(15.224, 0.01));
      expect(s[13].sortie, closeTo(5, 1e-9));
    });
  });

  group('cohérence sur des trajets au hasard', () {
    test('la distance permet toujours d\'accélérer et de freiner ; entrée = sortie du précédent', () {
      final alea = math.Random(42);
      for (var essai = 0; essai < 300; essai++) {
        final n = 2 + alea.nextInt(14);
        final chemin = [for (var i = 0; i < n; i++) (alea.nextDouble() * 350, alea.nextDouble() * 350)];
        final reg = ReglagesVitesse(
          vMax: 20 + alea.nextDouble() * 130,
          accel: 40 + alea.nextDouble() * 360,
          deviation: 0.2 + alea.nextDouble() * 2.8,
        );
        final s = ProfilVitesse.planifier(chemin, reg);
        if (s.isEmpty) continue;
        final vMax = math.max(reg.vMax, reg.vDepart);
        expect(s.first.entree, closeTo(reg.vDepart, 1e-9));
        expect(s.last.sortie, closeTo(reg.vDepart, 1e-9));
        for (var i = 0; i < s.length; i++) {
          final g = s[i];
          expect(g.pointe, lessThanOrEqualTo(vMax + 1e-9));
          expect(g.pointe, greaterThanOrEqualTo(math.max(g.entree, g.sortie) - 1e-9));
          expect(g.sortie * g.sortie, lessThanOrEqualTo(g.entree * g.entree + 2 * reg.accel * g.longueur + 1e-6));
          expect(g.entree * g.entree, lessThanOrEqualTo(g.sortie * g.sortie + 2 * reg.accel * g.longueur + 1e-6));
          expect(g.entree, greaterThanOrEqualTo(reg.vDepart - 1e-9));
          if (i > 0) expect(g.entree, closeTo(s[i - 1].sortie, 1e-9));
          expect(g.duree(reg.accel), greaterThan(0));
        }
        if (s.length > 12) expect(s[11].sortie, closeTo(reg.vDepart, 1e-9));
      }
    });
  });

  group('ordres MOVE', () {
    test('x y pointe sortie accélération ; arrêt (0) sur le dernier', () {
      final s = ProfilVitesse.planifier(
          [(100, 100), (150, 100), (175, 125), (175, 175), (200, 200), (250, 200)], r);
      expect(ProfilVitesse.ordres(s, r), [
        'MOVE 150.0 100.0 60.0 34.1 120',
        'MOVE 175.0 125.0 60.0 34.1 120',
        'MOVE 175.0 175.0 60.0 34.1 120',
        'MOVE 200.0 200.0 60.0 34.1 120',
        'MOVE 250.0 200.0 60.0 0.0 120',
      ]);
    });

    test('arrêt (0) à la fin de chaque paquet de 12', () {
      final zigzag = [for (var i = 0; i < 15; i++) (60.0 + 25 * i, 100.0 + (i.isOdd ? 25.0 : 0.0))];
      final o = ProfilVitesse.ordres(ProfilVitesse.planifier(zigzag, r), r);
      expect(o, hasLength(14));
      expect(o[11].split(' ')[4], '0.0');
      expect(o[13].split(' ')[4], '0.0');
      expect(o[10].split(' ')[4], '15.2');
    });
  });
}
