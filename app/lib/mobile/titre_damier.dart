import 'package:flutter/material.dart';

/// Le mot « ECHECS » en damier : chaque lettre est un petit échiquier de 4 × 4,
/// en érable sur la lettre et en noyer autour ; la lettre se devine par contraste.
class TitreDamier extends StatelessWidget {
  const TitreDamier({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'ECHECS',
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const AspectRatio(
            aspectRatio: _PeintreTitre.largeur / 4,
            child: CustomPaint(painter: _PeintreTitre()),
          ),
        ),
      );
}

class _PeintreTitre extends CustomPainter {
  const _PeintreTitre();

  static const _mot = 'ECHECS';
  // Le côté gauche du E a les mêmes coins coupés que le C.
  static const _lettres = {
    'E': ['0111', '1110', '1110', '0111'],
    'C': ['0111', '1000', '1000', '0111'],
    'H': ['1001', '1111', '1111', '1001'],
    'S': ['0111', '1100', '0011', '1110'],
  };

  static const double _ecart = 0.8; // entre deux lettres, en cases
  static const double largeur = 6 * 4 + 5 * _ecart;

  // [case claire, case foncée] du damier.
  static const _erable = [Color(0xFFF0D9B5), Color(0xFFB58863)];
  static const _noyer = [Color(0xFF2A1A10), Color(0xFF150C07)];

  @override
  void paint(Canvas canvas, Size size) {
    final cote = size.width / largeur;
    final pinceau = Paint()..isAntiAlias = false; // pas de liseré entre les cases
    for (var i = 0; i < _mot.length; i++) {
      final dessin = _lettres[_mot[i]]!;
      final x = i * (4 + _ecart) * cote;
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 4; c++) {
          pinceau.color = (dessin[r][c] == '1' ? _erable : _noyer)[(r + c) % 2];
          canvas.drawRect(Rect.fromLTWH(x + c * cote, r * cote, cote, cote), pinceau);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PeintreTitre oldDelegate) => false;
}
