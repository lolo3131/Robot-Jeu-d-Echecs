import 'package:flutter/material.dart' hide Text;
import '../commun/i18n.dart';

/// Échiquier affiché sur le téléphone, a1 en bas à gauche (retournable).
class Plateau extends StatelessWidget {
  const Plateau({
    super.key,
    this.pieces = const {},
    this.alertes = const {},
    this.reperes = const {},
    this.occupees = const {},
    this.retourne = false,
    this.etiquettes = const {},
    this.auToucher,
  });

  /// Case → lettre FEN (majuscule = blanc).
  final Map<String, String> pieces;

  /// Cases en rouge (à corriger).
  final Set<String> alertes;

  /// Cases du dernier coup.
  final Set<String> reperes;

  /// Cases où un capteur voit un aimant (page Entretien).
  final Set<String> occupees;
  final bool retourne;

  /// Cases dont le nom est écrit.
  final Set<String> etiquettes;
  final void Function(String nomCase)? auToucher;

  static const _glyphes = {'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞', 'P': '♟'};

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(builder: (context, contraintes) {
          final cote = contraintes.maxWidth / 8;
          return Column(children: [
            for (var l = 0; l < 8; l++)
              Row(children: [for (var c = 0; c < 8; c++) _case(retourne ? 7 - c : c, retourne ? l : 7 - l, cote)]),
          ]);
        }),
      );

  Widget _case(int f, int r, double cote) {
    final nom = '${'abcdefgh'[f]}${r + 1}';
    final piece = pieces[nom];
    var fond = (f + r).isOdd ? const Color(0xFFD9B98C) : const Color(0xFF8A5A3B);
    if (reperes.contains(nom)) fond = Color.alphaBlend(const Color(0x88FFD54F), fond);
    if (alertes.contains(nom)) fond = const Color(0xFFC62828);
    return GestureDetector(
      onTap: auToucher == null ? null : () => auToucher!(nom),
      child: Container(
        width: cote,
        height: cote,
        color: fond,
        alignment: Alignment.center,
        child: piece != null
            ? Text(
                // U+FE0E : glyphe texte, pas l'emoji.
                '${_glyphes[piece.toUpperCase()]}\uFE0E',
                style: TextStyle(
                  fontSize: cote * 0.74,
                  height: 1,
                  color: piece == piece.toUpperCase() ? Colors.white : Colors.black,
                  shadows: const [Shadow(blurRadius: 3, color: Colors.black54)],
                ),
              )
            : occupees.contains(nom)
                ? Icon(Icons.circle, size: cote * 0.5, color: Colors.lightGreenAccent)
                : etiquettes.contains(nom)
                    ? Text(nom,
                        style: TextStyle(color: Colors.white, fontSize: cote * 0.36, fontWeight: FontWeight.bold))
                    : null,
      ),
    );
  }
}
