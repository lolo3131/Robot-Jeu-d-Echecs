import 'package:flutter/material.dart';

/// Petit échiquier tactile, vu des blancs (a1 en bas à gauche, rangée 8 en haut).
/// Un appui sur une case appelle [surCase] (colonne 0..7, rangée 0..7).
/// [chariot] = position du chariot en cases (colonne, rangée, fractionnaires), null si inconnue.
class EchiquierTactile extends StatelessWidget {
  const EchiquierTactile({
    super.key,
    required this.surCase,
    this.actif = true,
    this.cible,
    this.chariot,
  });

  final void Function(int colonne, int rangee) surCase;
  final bool actif;
  final (int, int)? cible;
  final (double, double)? chariot;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final cote = c.maxWidth / 8;
        return GestureDetector(
          onTapUp: actif
              ? (d) {
                  final f = (d.localPosition.dx / cote).floor().clamp(0, 7);
                  final r = 7 - (d.localPosition.dy / cote).floor().clamp(0, 7);
                  surCase(f, r);
                }
              : null,
          child: Opacity(
            opacity: actif ? 1 : 0.45,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CustomPaint(
                size: Size(c.maxWidth, c.maxWidth),
                painter: _Peintre(cible, chariot),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _Peintre extends CustomPainter {
  _Peintre(this.cible, this.chariot);

  final (int, int)? cible;
  final (double, double)? chariot;

  @override
  void paint(Canvas canvas, Size size) {
    final cote = size.width / 8;
    final clair = Paint()..color = const Color(0xFFE8D5B0);
    final fonce = Paint()..color = const Color(0xFFA67B5B);
    for (var f = 0; f < 8; f++) {
      for (var r = 0; r < 8; r++) {
        // a1 est une case foncée.
        final p = (f + r) % 2 == 0 ? fonce : clair;
        canvas.drawRect(Rect.fromLTWH(f * cote, (7 - r) * cote, cote, cote), p);
      }
    }
    final cb = cible;
    if (cb != null) {
      final rect = Rect.fromLTWH(cb.$1 * cote, (7 - cb.$2) * cote, cote, cote);
      canvas.drawRect(rect, Paint()..color = const Color(0x6642A5F5));
      canvas.drawRect(
          rect.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFF42A5F5));
    }
    // Repères de coordonnées.
    for (var i = 0; i < 8; i++) {
      _texte(canvas, 'abcdefgh'[i], Offset(i * cote + cote - 11, 8 * cote - 13), cote * 0.22);
      _texte(canvas, '${i + 1}', Offset(3, (7 - i) * cote + 2), cote * 0.22);
    }
    final ch = chariot;
    if (ch != null) {
      final cx = (ch.$1 + 0.5) * cote;
      final cy = (7 - ch.$2 + 0.5) * cote;
      if (cx > -cote && cx < size.width + cote && cy > -cote && cy < size.height + cote) {
        final centre = Offset(cx.clamp(0.0, size.width), cy.clamp(0.0, size.height));
        canvas.drawCircle(centre, cote * 0.28, Paint()..color = const Color(0xCCD32F2F));
        canvas.drawCircle(
            centre,
            cote * 0.28,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = Colors.white);
      }
    }
  }

  void _texte(Canvas canvas, String t, Offset o, double taille) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: taille, color: Colors.black54, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o);
  }

  @override
  bool shouldRepaint(covariant _Peintre old) => old.cible != cible || old.chariot != chariot;
}
