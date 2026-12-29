import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Le bois des échiquiers à l'écran : des cases découpées dans une photo du vrai plateau
/// (hêtre et noyer, fil du bois dans le sens des colonnes).
/// assets/bois.png : 8 cases claires sur la première ligne, 8 foncées sur la seconde.
class Bois {
  static const clair = Color(0xFFCDB494);
  static const fonce = Color(0xFF89735A);
  static const _cote = 128.0;

  /// Passe à vrai quand l'image est lue : les peintres se redessinent alors.
  static final ValueNotifier<bool> pret = ValueNotifier(false);
  static ui.Image? _image;
  static bool _demande = false;

  static Future<void> charger() async {
    if (_demande) return;
    _demande = true;
    try {
      final octets = await rootBundle.load('assets/bois.png');
      final codec = await ui.instantiateImageCodec(octets.buffer.asUint8List());
      _image = (await codec.getNextFrame()).image;
      pret.value = true;
    } catch (_) {
      // Sans l'image, les cases restent à la teinte unie du bois.
      _demande = false;
    }
  }

  /// Peint la case de colonne [f] et de rangée [r] (0 à 7 ; a1 est foncée).
  static void peindre(Canvas canvas, Rect rect, int f, int r) {
    charger();
    final claire = (f + r).isOdd;
    final image = _image;
    if (image == null) {
      canvas.drawRect(rect, Paint()..color = claire ? clair : fonce);
      return;
    }
    // Deux cases voisines de même couleur ne montrent pas le même morceau de bois.
    final i = (f * 3 + r) % 8;
    canvas.drawImageRect(image, Rect.fromLTWH(i * _cote, claire ? 0 : _cote, _cote, _cote), rect,
        Paint()..filterQuality = FilterQuality.medium);
  }

  /// Une pièce sur le bois : pleine, blanche ou noire comme les vraies ([piece] en lettre FEN).
  static void peindrePiece(Canvas canvas, String piece, Offset centre, double taille) {
    const glyphes = {'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞'};
    final blanche = piece == piece.toUpperCase();
    if (piece.toUpperCase() == 'P') {
      // Le pion est dessiné : son caractère s'affiche en emoji, toujours noir, sur Mac et téléphone.
      final pion = _pion(centre, taille * 0.62);
      canvas.drawPath(
          pion,
          Paint()
            ..color = Colors.black54
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8));
      canvas.drawPath(pion, Paint()..color = blanche ? Colors.white : Colors.black);
      return;
    }
    final tp = TextPainter(
      text: TextSpan(
        // U+FE0E : glyphe texte, pas l'emoji.
        text: '${glyphes[piece.toUpperCase()] ?? '?'}\uFE0E',
        style: TextStyle(
          fontSize: taille,
          height: 1,
          color: blanche ? Colors.white : Colors.black,
          shadows: const [Shadow(blurRadius: 3, color: Colors.black54)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  /// Silhouette d'un pion de hauteur [h] centrée en [c] : tête, col, corps évasé, socle.
  static Path _pion(Offset c, double h) {
    Offset p(double x, double y) => c + Offset(x * h, y * h);
    RRect bande(double demi, double haut, double bas) =>
        RRect.fromRectAndRadius(Rect.fromPoints(p(-demi, haut), p(demi, bas)), Radius.circular(0.04 * h));
    final corps = Path()
      ..moveTo(p(0.11, -0.10).dx, p(0.11, -0.10).dy)
      ..quadraticBezierTo(p(0.11, 0.16).dx, p(0.11, 0.16).dy, p(0.28, 0.34).dx, p(0.28, 0.34).dy)
      ..lineTo(p(-0.28, 0.34).dx, p(-0.28, 0.34).dy)
      ..quadraticBezierTo(p(-0.11, 0.16).dx, p(-0.11, 0.16).dy, p(-0.11, -0.10).dx, p(-0.11, -0.10).dy)
      ..close();
    // Contours tournant dans le même sens : les recouvrements restent pleins.
    return corps
      ..addOval(Rect.fromCircle(center: p(0, -0.31), radius: 0.18 * h))
      ..addRRect(bande(0.23, -0.17, -0.08))
      ..addRRect(bande(0.36, 0.33, 0.49));
  }
}

/// Fond d'une case posée dans un widget (échiquier du téléphone), [teinte] par-dessus le bois.
class PeintreCase extends CustomPainter {
  PeintreCase(this.f, this.r, [this.teinte, this.piece]) : super(repaint: Bois.pret);

  final int f;
  final int r;
  final Color? teinte;

  /// Pièce posée sur la case (lettre FEN), sinon null.
  final String? piece;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    Bois.peindre(canvas, rect, f, r);
    final t = teinte;
    if (t != null) canvas.drawRect(rect, Paint()..color = t);
    final p = piece;
    if (p != null) Bois.peindrePiece(canvas, p, rect.center, size.width * 0.74);
  }

  @override
  bool shouldRepaint(PeintreCase old) => old.f != f || old.r != r || old.teinte != teinte || old.piece != piece;
}
