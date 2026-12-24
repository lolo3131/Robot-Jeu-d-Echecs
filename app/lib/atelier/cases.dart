import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import 'journal.dart';
import 'liaison.dart';
import 'portique.dart';
import 'profil.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

String nomCase(int i) => '${'abcdefgh'[i % 8]}${i ~/ 8 + 1}';

/// Suivi des 64 ampoules reed (fonctions 10 à 13) : état en direct, journal des
/// changements, compteurs et rebonds, test des 64 cases, diagnostic de la matrice.
class CapteursCases extends ChangeNotifier {
  CapteursCases(this.liaison, this.profil, this.journal) {
    _precedent = List.of(liaison.casesRecues);
    liaison.addListener(_surLiaison);
  }

  final Liaison liaison;
  final Profil profil;
  final Journal journal;

  static const rebondMs = 80; // ré-ouverture plus rapide : rebond de l'ampoule
  static const simultaneMs = 30; // fermetures « en même temps » : suspicion de fantôme

  late List<bool> _precedent;
  final List<int> changements = List.filled(64, 0);
  final List<int> rebonds = List.filled(64, 0);
  final List<DateTime?> _dernier = List.filled(64, null);
  final List<(DateTime, int, bool)> evenements = []; // (heure, case, fermée)
  final Set<String> fantomes = {}; // paires de cases fermées ensemble

  // Test des 64 cases : une case est validée quand elle a été vue fermée puis ouverte.
  bool testEnCours = false;
  final Set<int> vuesFermees = {};
  final Set<int> validees = {};

  List<bool> get etat => liaison.casesRecues;
  int get nombreFermees => etat.where((c) => c).length;

  /// Case sous l'électroaimant allumé (elle se ferme toute seule).
  int? get caseSousAimant {
    final x = liaison.xRecu, y = liaison.yRecu;
    if (x == null || y == null || Portique.puissanceActuelle(liaison) <= 0) return null;
    final i = profil.indicesDe((x, y));
    final f = i.$1.round(), r = i.$2.round();
    return (f >= 0 && f < 8 && r >= 0 && r < 8) ? r * 8 + f : null;
  }

  void _surLiaison() {
    final c = liaison.casesRecues;
    if (identical(c, _precedent)) return;
    final maintenant = DateTime.now();
    final fermeesIci = <int>[];
    var change = false;
    for (var i = 0; i < 64; i++) {
      if (c[i] == _precedent[i]) continue;
      change = true;
      final d = _dernier[i];
      if (d != null && maintenant.difference(d).inMilliseconds < rebondMs) rebonds[i]++;
      _dernier[i] = maintenant;
      changements[i]++;
      evenements.add((maintenant, i, c[i]));
      if (c[i]) {
        fermeesIci.add(i);
        if (testEnCours) vuesFermees.add(i);
      } else if (testEnCours && vuesFermees.contains(i)) {
        validees.add(i);
      }
    }
    if (!change) {
      _precedent = List.of(c);
      return;
    }
    // Fermetures simultanées sans aimant : pièce posée sur une seule case → possible fantôme.
    final recentes = [
      for (var i = 0; i < 64; i++)
        if (c[i] && _dernier[i] != null && maintenant.difference(_dernier[i]!).inMilliseconds <= simultaneMs) i
    ]..remove(caseSousAimant);
    if (recentes.length >= 2 && recentes.length <= 3 && fermeesIci.isNotEmpty) {
      final paire = recentes.map(nomCase).join(' + ');
      if (fantomes.add(paire)) journal.erreur('Cases fermées en même temps : $paire (diode ou court-circuit ?)');
    }
    if (evenements.length > 400) evenements.removeRange(0, 100);
    _precedent = List.of(c);
    if (testEnCours && validees.length == 64) {
      testEnCours = false;
      journal.info('Test des 64 cases réussi');
    }
    notifyListeners();
  }

  Future<void> relire() => liaison.envoyer('CASES?');

  void demarrerTest() {
    testEnCours = true;
    vuesFermees.clear();
    validees.clear();
    // Une case déjà fermée au départ compte comme « vue fermée ».
    for (var i = 0; i < 64; i++) {
      if (etat[i]) vuesFermees.add(i);
    }
    journal.info('Test des cases : poser puis retirer une pièce sur chaque case');
    notifyListeners();
  }

  void arreterTest() {
    testEnCours = false;
    notifyListeners();
  }

  void remettreAZero() {
    changements.fillRange(0, 64, 0);
    rebonds.fillRange(0, 64, 0);
    evenements.clear();
    fantomes.clear();
    notifyListeners();
  }

  /// Lecture de la matrice : rangées ou colonnes entièrement fermées ou jamais vues.
  List<String> diagnostic() {
    final d = <String>[];
    final e = etat;
    final sousAimant = caseSousAimant;
    for (var r = 0; r < 8; r++) {
      final n = [for (var f = 0; f < 8; f++) e[r * 8 + f]].where((x) => x).length;
      if (n == 8 && nombreFermees <= 16 && r != 0 && r != 1 && r != 6 && r != 7) {
        d.add('Rangée ${r + 1} entièrement fermée : fil de rangée à la masse ?');
      }
    }
    for (var f = 0; f < 8; f++) {
      final n = [for (var r = 0; r < 8; r++) e[r * 8 + f]].where((x) => x).length;
      if (n == 8) d.add('Colonne ${'abcdefgh'[f]} entièrement fermée : fil de colonne à la masse ?');
    }
    if (testEnCours || validees.isNotEmpty) {
      final jamais = [for (var i = 0; i < 64; i++) if (!vuesFermees.contains(i)) i];
      for (var r = 0; r < 8; r++) {
        if ([for (var f = 0; f < 8; f++) r * 8 + f].every(jamais.contains)) {
          d.add('Rangée ${r + 1} jamais vue fermée : fil de rangée coupé ?');
        }
      }
      for (var f = 0; f < 8; f++) {
        if ([for (var r = 0; r < 8; r++) r * 8 + f].every(jamais.contains)) {
          d.add('Colonne ${'abcdefgh'[f]} jamais vue fermée : fil de colonne coupé ?');
        }
      }
    }
    for (var i = 0; i < 64; i++) {
      if (rebonds[i] >= 3) d.add('${nomCase(i)} rebondit (${rebonds[i]} fois) : ampoule mal orientée ou trop loin de l\'aimant');
    }
    for (final p in fantomes) {
      d.add('$p fermées ensemble : diode manquante ou inversée, ou court-circuit');
    }
    if (sousAimant != null) d.add('${nomCase(sousAimant)} est sous l\'électroaimant allumé : fermeture normale');
    return d;
  }

  Map<String, Object?> versJson() => {
        'fermees': [for (var i = 0; i < 64; i++) if (etat[i]) nomCase(i)],
        'hex': liaison.casesHexRecu,
        'test': {
          'en_cours': testEnCours,
          'validees': validees.length,
          'restantes': [for (var i = 0; i < 64; i++) if (!validees.contains(i)) nomCase(i)],
        },
        'rebonds': {for (var i = 0; i < 64; i++) if (rebonds[i] > 0) nomCase(i): rebonds[i]},
        'diagnostic': diagnostic(),
        'derniers_evenements': [
          for (final (t, i, f) in evenements.reversed.take(20))
            '${t.toIso8601String().substring(11, 23)} ${nomCase(i)} ${f ? 'posée' : 'retirée'}'
        ],
      };

  @override
  void dispose() {
    liaison.removeListener(_surLiaison);
    super.dispose();
  }
}

/// Écran « Cases » de l'atelier.
class PanneauCases extends StatelessWidget {
  const PanneauCases({super.key, required this.capteurs, required this.liaison});

  final CapteursCases capteurs;
  final Liaison liaison;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([capteurs, liaison]),
      builder: (context, _) {
        final connecte = liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;
        final diag = capteurs.diagnostic();
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 3,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Cases', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                    connecte
                        ? '${capteurs.nombreFermees} case(s) fermée(s)   ·   ${liaison.casesHexRecu ?? 'pas encore lu'}'
                        : 'Pas d\'échiquier connecté (le simulé convient pour essayer).',
                    style: const TextStyle(color: C.texteFaible)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: connecte ? capteurs.relire : null, child: const Text('Relire')),
                  capteurs.testEnCours
                      ? FilledButton(
                          onPressed: capteurs.arreterTest,
                          child: Text('Arrêter le test (${capteurs.validees.length}/64)'))
                      : FilledButton(onPressed: connecte ? capteurs.demarrerTest : null, child: const Text('Tester les 64 cases')),
                  TextButton(onPressed: capteurs.remettreAZero, child: const Text('Compteurs à zéro')),
                ]),
                if (capteurs.testEnCours || capteurs.validees.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      capteurs.testEnCours
                          ? 'Poser puis retirer une pièce sur chaque case. Bordure verte = case validée.'
                          : 'Dernier test : ${capteurs.validees.length}/64 cases validées.',
                      style: const TextStyle(fontSize: 12, color: C.texteFaible),
                    ),
                  ),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _PeintreCases.largeur / _PeintreCases.hauteur,
                      child: LayoutBuilder(builder: (context, k) {
                        final c = k.maxWidth / _PeintreCases.largeur;
                        final logo = _PeintreCases.logo(c);
                        return Stack(children: [
                          Positioned.fill(child: CustomPaint(painter: _PeintreCases(capteurs))),
                          // Plaque claire derrière le logo : sa partie noire se perdrait sur le fond sombre.
                          Positioned.fromRect(
                            rect: logo.inflate(c * 0.07),
                            child: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: const Color(0xFFB8B8B8), borderRadius: BorderRadius.circular(c * 0.12))),
                          ),
                          Positioned.fromRect(
                            rect: logo,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Image.asset('assets/heaume.png',
                                  fit: BoxFit.contain, semanticLabel: tr('Logo ECHECS, bouton marche / arrêt, bord gauche')),
                            ),
                          ),
                        ]);
                      }),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 20),
            SizedBox(
              width: 330,
              child: ListView(children: [
                const Text('Diagnostic', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (diag.isEmpty)
                  const Text('Rien d\'anormal.', style: TextStyle(color: C.texteFaible))
                else
                  for (final l in diag)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $l',
                          style: TextStyle(fontSize: 12, color: l.contains('normale') ? C.texteFaible : C.ecart)),
                    ),
                const SizedBox(height: 16),
                const Text('Derniers changements', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (capteurs.evenements.isEmpty)
                  const Text('Aucun pour l\'instant.', style: TextStyle(color: C.texteFaible)),
                for (final (t, i, f) in capteurs.evenements.reversed.take(40))
                  Text(
                    '${t.toIso8601String().substring(11, 23)}   ${nomCase(i).toUpperCase()}   ${f ? 'fermée' : 'ouverte'}'
                    '${capteurs.rebonds[i] > 0 ? '   (rebonds ${capteurs.rebonds[i]})' : ''}',
                    style: const TextStyle(fontSize: 12, fontFamily: 'Menlo'),
                  ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}

class _PeintreCases extends CustomPainter {
  _PeintreCases(this.capteurs);

  final CapteursCases capteurs;

  // Vue du joueur (Blancs en bas), dimensions en largeurs de case (relevées sur la photo du plateau, 20/12) :
  // 8 trous de LED à 2,7 cases à gauche du bord de l'échiquier, serrés (pas ≈ 0,14 case) et centrés à mi-hauteur
  // (un peu côté Noirs), LED 1 côté Blancs, LED 8 côté Noirs ; logo à 1,8 case du bord, au milieu, posé en
  // « marche » (quart de tour, menton vers l'échiquier, couronne vers la gauche).
  static const double largeur = 11.6;
  static const double hauteur = 9.15; // marge haute 0,55 · échiquier 8 · lettres des colonnes 0,6
  static const double gauche = 3.6;
  static const double haut = 0.55;
  static const double ledX = 0.9;
  static const double ledPas = 0.143;
  static const double ledMilieu = 3.81; // hauteur du milieu du ruban sous le haut de l'échiquier
  static const double logoCentreX = 1.79;
  static const double logoCentreY = 3.95;
  static const double logoLarg = 0.68; // 34 mm de haut sur des cases de 50 mm, couché
  static const double logoHaut = 0.456;

  /// Cadre du logo couché, pour une case de [c] pixels.
  static Rect logo(double c) =>
      Rect.fromCenter(center: Offset(logoCentreX * c, (haut + logoCentreY) * c), width: logoLarg * c, height: logoHaut * c);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / largeur;
    final gx = gauche * c, gy = haut * c;
    final e = capteurs.etat;
    final sousAimant = capteurs.caseSousAimant;
    final maxChang = capteurs.changements.fold<int>(1, (m, x) => x > m ? x : m);
    void texte(String t, Offset o, double taille, Color couleur, {bool gras = false}) {
      final tp = TextPainter(
        text: TextSpan(
            text: tr(t),
            style: TextStyle(fontSize: taille, color: couleur, fontWeight: gras ? FontWeight.w700 : FontWeight.w400)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    // 8 trous de LED : LED n+1 à l'indice n, du bas (Blancs) vers le haut (Noirs).
    double ledY(int k) => gy + (ledMilieu - (k - 3.5) * ledPas) * c;
    for (var k = 0; k < 8; k++) {
      final o = Offset(ledX * c, ledY(k));
      canvas.drawCircle(o, c * 0.06, Paint()..color = const Color(0xFF3A3A3A));
      canvas.drawCircle(
          o,
          c * 0.06,
          Paint()
            ..color = k == 0 ? const Color(0xFFFFFFFF) : (k == 7 ? const Color(0xFF4D7CFF) : const Color(0xFF8A8A8A))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
    texte('LED 8', Offset(ledX * c, ledY(7) - 0.25 * c), c * 0.14, C.texteFaible);
    texte('Noirs', Offset(ledX * c, ledY(7) - 0.45 * c), c * 0.14, C.texteFaible);
    texte('LED 1', Offset(ledX * c, ledY(0) + 0.25 * c), c * 0.14, C.texteFaible);
    texte('Blancs', Offset(ledX * c, ledY(0) + 0.45 * c), c * 0.14, C.texteFaible);

    for (var i = 0; i < 64; i++) {
      final f = i % 8, r = i ~/ 8;
      final rect = Rect.fromLTWH(gx + f * c, gy + (7 - r) * c, c, c);
      canvas.drawRect(rect, Paint()..color = (f + r).isEven ? const Color(0xFF2A2A2A) : const Color(0xFF3A3A3A));
      // Activité : fond plus clair selon le nombre de changements.
      if (capteurs.changements[i] > 0) {
        canvas.drawRect(rect.deflate(1),
            Paint()..color = const Color(0xFF9EC9FF).withValues(alpha: 0.08 + 0.25 * capteurs.changements[i] / maxChang));
      }
      if (e[i]) {
        canvas.drawCircle(rect.center, c * 0.3, Paint()..color = i == sousAimant ? C.ecart : C.texte);
      }
      if (capteurs.validees.contains(i)) {
        canvas.drawRect(
            rect.deflate(2),
            Paint()
              ..color = const Color(0xFF69F0AE)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3);
      } else if (capteurs.testEnCours && capteurs.vuesFermees.contains(i)) {
        canvas.drawRect(
            rect.deflate(2),
            Paint()
              ..color = const Color(0xFFFFE082)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
      if (capteurs.rebonds[i] > 0) {
        texte('${capteurs.rebonds[i]}', rect.topRight + Offset(-c * 0.15, c * 0.15), c * 0.18, C.ecart);
      }
      // Nom de la case (A1 en bas à gauche pour les Blancs, H8 en haut à droite).
      texte(nomCase(i).toUpperCase(), rect.bottomLeft + Offset(c * 0.22, -c * 0.15), c * 0.18, C.texteFaible, gras: true);
    }
    for (var f = 0; f < 8; f++) {
      texte('ABCDEFGH'[f], Offset(gx + (f + 0.5) * c, gy + 8.3 * c), c * 0.22, C.texteFaible);
    }
    for (var r = 0; r < 8; r++) {
      texte('${r + 1}', Offset(gx - 0.3 * c, gy + (7.5 - r) * c), c * 0.22, C.texteFaible);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
