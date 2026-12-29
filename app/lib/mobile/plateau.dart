import 'package:flutter/material.dart' hide Text;
import '../commun/bois.dart';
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
    // Teinte posée sur le bois : alerte, sinon dernier coup.
    final teinte = alertes.contains(nom)
        ? const Color(0xFFC62828)
        : reperes.contains(nom)
            ? const Color(0x99FFD54F)
            : null;
    return GestureDetector(
      onTap: auToucher == null ? null : () => auToucher!(nom),
      child: CustomPaint(
        painter: PeintreCase(f, r, teinte, piece),
        child: SizedBox(
          width: cote,
          height: cote,
          child: Center(
            child: piece != null
              ? null
              : occupees.contains(nom)
                  ? Icon(Icons.circle, size: cote * 0.5, color: Colors.lightGreenAccent)
                  : etiquettes.contains(nom)
                      ? Text(nom,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: cote * 0.36,
                            fontWeight: FontWeight.bold,
                            shadows: const [Shadow(blurRadius: 4, color: Colors.black)]))
                      : null,
          ),
        ),
      ),
    );
  }
}
