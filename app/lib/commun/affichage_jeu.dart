import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../atelier/cerveau.dart';
import '../atelier/pendule.dart';
import '../atelier/reglages.dart';
import 'i18n.dart';

/// Les deux pendules (ou le temps du coup), le camp au trait en évidence.
class AffichagePendule extends StatelessWidget {
  const AffichagePendule({super.key, required this.cerveau});

  final Cerveau cerveau;

  @override
  Widget build(BuildContext context) {
    final p = cerveau.pendule;
    if (!cerveau.partieLancee || !p.active) return const SizedBox.shrink();
    Widget camp(bool blanc) {
      final auTrait = !cerveau.terminee && cerveau.traitAuxBlancs == blanc;
      final temps = !p.chronometre(blanc)
          ? '—'
          // En temps par coup, celui qui attend voit le temps plein.
          : Pendule.texte(p.cadence == Cadence.parCoup && !auTrait && p.tombe != blanc
              ? p.secondesParCoup * 1000
              : p.restant(blanc));
      return Expanded(
        child: Container(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: auTrait && p.critique(blanc) ? Colors.red.shade900 : Colors.white10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: auTrait ? Colors.lightGreenAccent : Colors.transparent, width: 2),
          ),
          child: Column(children: [
            Text(blanc ? 'Blancs' : 'Noirs', style: const TextStyle(fontSize: 12, color: Colors.white60)),
            Text(temps, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
        ),
      );
    }

    return Row(children: [camp(true), camp(false)]);
  }
}

/// Barre d'avantage de Stockfish : part des Blancs à gauche.
class BarreAvantage extends StatelessWidget {
  const BarreAvantage({super.key, required this.centipions});

  final int? centipions;

  @override
  Widget build(BuildContext context) {
    final cp = centipions;
    final part = cp == null ? 0.5 : 1 / (1 + math.exp(-cp / 400));
    final texte = cp == null
        ? 'Analyse…'
        : cp.abs() >= 100000
            ? 'Mat en vue pour les ${cp > 0 ? 'blancs' : 'noirs'}'
            : cp == 0
                ? 'Égalité'
                : 'Avantage ${cp > 0 ? 'blancs' : 'noirs'} : ${(cp.abs() / 100).toStringAsFixed(1).replaceAll('.', ',')}';
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(
          value: part.toDouble(),
          minHeight: 10,
          color: Colors.white,
          backgroundColor: const Color(0xFF303F9F),
        ),
      ),
      const SizedBox(height: 2),
      Text(texte, style: const TextStyle(fontSize: 12, color: Colors.white70)),
    ]);
  }
}
