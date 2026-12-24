import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'liaison.dart';
import 'profil.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Dessin vu de dessus de la mécanique rév. O.1 (compacte, CoreXY à fils) :
/// 2 rails fixes, poutre à 2 tubes portée par 2 blocs d'extrémité, chariot de
/// l'électroaimant entre les 2 tubes, moteurs plats fixes. Cotes en mm dans le repère
/// MACHINE ; à l'écran, moteurs à gauche et joueur des Blancs en bas (voir [vue]).
/// Voir claude/mecanique_revO_compacte.md.
class Portique {
  static const railGaucheX = -21.0, railDroitX = 381.0;
  static const railYMin = -55.0, railYMax = 380.0;
  static const poutreXMin = -12.0, poutreXMax = 372.0;
  static const largeurTube = 14.0; // tube 10 × 10 posé sur l'arête
  static const ecartTubes = 28.0; // demi-entraxe des 2 tubes de la poutre
  static const diametreMoyeu = 40.0, diametreAimant = 25.0;

  /// Zone à prévoir autour de la course : mécanique et zones d'attente (machine y).
  static const xMin = -45.0, xMax = 405.0, yMin = -145.0, yMax = 455.0;

  /// Cadrage commun des vues de dessus : machine +y vers la droite de l'écran,
  /// machine +x vers le bas. [e] = pixels par mm.
  static ({double e, Offset Function(Pt) px, Pt Function(Offset) versMm}) vue(Size size) {
    const largeur = yMax - yMin, hauteur = xMax - xMin;
    final e = math.min(size.width / largeur, size.height / hauteur);
    final d = Offset((size.width - largeur * e) / 2, (size.height - hauteur * e) / 2);
    return (
      e: e,
      px: (Pt p) => Offset(d.dx + (p.$2 - yMin) * e, d.dy + (p.$1 - xMin) * e),
      versMm: (Offset o) => ((o.dy - d.dy) / e + xMin, (o.dx - d.dx) / e + yMin),
    );
  }

  /// Cases, zones d'attente (colonnes -1 et 8) et noms des 4 coins.
  static void dessinerGrille(Canvas canvas, Offset Function(Pt) px, Profil profil) {
    final demi = profil.cote / 2;
    final grille = Paint()
      ..color = C.bord
      ..style = PaintingStyle.stroke;
    for (var f = -1; f <= 8; f++) {
      for (var r = 0; r < 8; r++) {
        final c = profil.centreIndices(f.toDouble(), r.toDouble());
        final rect = Rect.fromPoints(px((c.$1 - demi, c.$2 - demi)), px((c.$1 + demi, c.$2 + demi)));
        final zone = f < 0 || f > 7;
        if (!zone && (f + r).isEven) canvas.drawRect(rect, Paint()..color = const Color(0xFF2A2A2A));
        canvas.drawRect(zone ? rect.deflate(3) : rect, grille);
      }
    }
    for (final (nom, f, r) in const [('a1', 0, 0), ('h1', 7, 0), ('a8', 0, 7), ('h8', 7, 7)]) {
      final tp = TextPainter(
        text: TextSpan(text: tr(nom), style: const TextStyle(fontSize: 11, color: C.texteFaible)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, px(profil.centreIndices(f.toDouble(), r.toDouble())) - Offset(tp.width / 2, tp.height / 2));
    }
  }

  static int puissanceActuelle(Liaison l) => l.historiqueAimant.isEmpty ? 0 : l.historiqueAimant.last.$2;

  /// [px] convertit un point mm en pixels, [e] = pixels par mm.
  /// [chariot] = position de l'électroaimant (null : inconnue, dessin estompé à l'origine).
  static void dessiner(Canvas canvas, Offset Function(Pt) px, double e, Pt? chariot, int puissance) {
    final connu = chariot != null;
    final (cx, cy) = chariot ?? (21.0, 21.0);
    final opacite = connu ? 1.0 : 0.45;
    Color teinte(int c) => Color(c).withValues(alpha: opacite);
    Rect rect(double x0, double y0, double x1, double y1) => Rect.fromPoints(px((x0, y0)), px((x1, y1)));
    final trait = Paint()
      ..color = teinte(0xFFBDBDBD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Caisson.
    canvas.drawRect(rect(-39, -140, 399, 450), trait);

    // Moteurs plats fixes, à gauche du joueur.
    for (final mx in [-10.0, 370.0]) {
      final m = rect(mx - 21, -126, mx + 21, -84);
      canvas.drawRect(m, Paint()..color = teinte(0xFF262626));
      canvas.drawRect(m, trait);
      canvas.drawCircle(px((mx, -105)), 9.7 * e, Paint()..color = teinte(0xFFEF9F27));
    }

    // Rails Y (fixes).
    for (final x in [railGaucheX, railDroitX]) {
      final r = rect(x - largeurTube / 2, railYMin, x + largeurTube / 2, railYMax);
      canvas.drawRect(r, Paint()..color = teinte(0xFF4A4A4A));
      canvas.drawLine(px((x, railYMin)), px((x, railYMax)), Paint()..color = teinte(0xFF8A8A8A));
      canvas.drawRect(r, trait);
    }

    // Poutre X : 2 tubes qui se déplacent avec y.
    for (final dy in [-ecartTubes, ecartTubes]) {
      final y = cy + dy;
      final r = rect(poutreXMin, y - largeurTube / 2, poutreXMax, y + largeurTube / 2);
      canvas.drawRect(r, Paint()..color = teinte(0xFF5E5E5E));
      canvas.drawLine(px((poutreXMin, y)), px((poutreXMax, y)), Paint()..color = teinte(0xFF9A9A9A));
      canvas.drawRect(r, trait);
    }

    // Blocs d'extrémité de la poutre (poulies empilées au-dessus des rails).
    for (final x in [railGaucheX, railDroitX]) {
      final b = rect(x - 9, cy - 36, x + 9, cy + 36);
      canvas.drawRRect(RRect.fromRectAndRadius(b, Radius.circular(3 * e)), Paint()..color = teinte(0xFFEF9F27));
      canvas.drawRRect(RRect.fromRectAndRadius(b, Radius.circular(3 * e)), trait);
      canvas.drawCircle(px((x, cy)), 8 * e, Paint()..color = teinte(0xFFF1EFE8));
    }

    // Chariot, moyeu et godet de l'électroaimant.
    final chariotR = rect(cx - 24, cy - ecartTubes - 9, cx + 24, cy + ecartTubes + 9);
    canvas.drawRRect(RRect.fromRectAndRadius(chariotR, Radius.circular(5 * e)), Paint()..color = teinte(0xFF2F2F2F));
    canvas.drawRRect(RRect.fromRectAndRadius(chariotR, Radius.circular(5 * e)), trait);
    canvas.drawCircle(px((cx, cy)), diametreMoyeu / 2 * e, Paint()..color = teinte(0xFF505050));
    canvas.drawCircle(px((cx, cy)), diametreMoyeu / 2 * e, trait);

    // Électroaimant : rouge d'autant plus vif que la puissance est forte, halo du champ.
    final p = puissance.clamp(0, 100).toInt() / 100.0;
    if (p > 0) {
      canvas.drawCircle(
          px((cx, cy)),
          (diametreAimant / 2 + 14 * p) * e,
          Paint()
            ..color = C.ecart.withValues(alpha: 0.25 * p * opacite)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * e));
    }
    canvas.drawCircle(px((cx, cy)), diametreAimant / 2 * e,
        Paint()..color = Color.lerp(const Color(0xFF7A7A7A), C.ecart, p)!.withValues(alpha: opacite));
    canvas.drawCircle(px((cx, cy)), 2.5 * e, Paint()..color = teinte(0xFF1E1E1E));

    // Repères.
    void etiquette(String t, Offset o) {
      final tp = TextPainter(
        text: TextSpan(text: tr(t), style: TextStyle(fontSize: 11, color: C.texteFaible.withValues(alpha: opacite))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    etiquette('axe X', px((poutreXMax - 40, cy + ecartTubes + 16)));
    etiquette('axe Y', px((railDroitX - 26, railYMax - 30)));
    if (connu && p > 0) etiquette('${puissance.clamp(0, 100)} %', px((cx - 46, cy)));
  }
}

/// Vue de dessus autonome (module Électroaimant) : plateau, zones d'attente et mécanique.
class VueMachine extends StatelessWidget {
  const VueMachine({super.key, required this.liaison, required this.profil});

  final Liaison liaison;
  final Profil profil;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _PeintreMachine(
          profil: profil,
          chariot: liaison.xRecu == null ? null : (liaison.xRecu!, liaison.yRecu!),
          puissance: Portique.puissanceActuelle(liaison),
        ),
      );
}

class _PeintreMachine extends CustomPainter {
  _PeintreMachine({required this.profil, required this.chariot, required this.puissance});

  final Profil profil;
  final Pt? chariot;
  final int puissance;

  @override
  void paint(Canvas canvas, Size size) {
    final vue = Portique.vue(size);
    Portique.dessinerGrille(canvas, vue.px, profil);
    Portique.dessiner(canvas, vue.px, vue.e, chariot, puissance);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
