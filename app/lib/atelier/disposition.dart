import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'chemins.dart';
import 'theme_atelier.dart';

/// Disposition des deux panneaux de droite (module et journal) :
/// empilés ou côte à côte, ordre, et part de place du premier.
/// Mémorisée dans ~/Jeux d'echec/atelier/disposition.json.
class Disposition extends ChangeNotifier {
  Axis axe = Axis.vertical;
  bool inverse = false;
  double ratio = 0.62;

  static File get _fichier => File('${Chemins.atelier.path}/disposition.json');

  void charger() {
    try {
      final j = jsonDecode(_fichier.readAsStringSync());
      if (j is Map<String, dynamic>) {
        axe = j['axe'] == 'horizontal' ? Axis.horizontal : Axis.vertical;
        inverse = j['inverse'] == true;
        final r = j['ratio'];
        if (r is num) ratio = r.toDouble().clamp(0.15, 0.85);
      }
    } catch (_) {
      // Pas encore de fichier : valeurs par défaut.
    }
  }

  void _sauver() {
    try {
      _fichier.writeAsStringSync(jsonEncode(versJson()));
    } catch (_) {}
  }

  void changer({Axis? axe, bool? inverse, double? ratio}) {
    if (axe != null) this.axe = axe;
    if (inverse != null) this.inverse = inverse;
    if (ratio != null) this.ratio = ratio.clamp(0.15, 0.85);
    notifyListeners();
    _sauver();
  }

  void basculerAxe() =>
      changer(axe: axe == Axis.vertical ? Axis.horizontal : Axis.vertical);

  void permuter() => changer(inverse: !inverse, ratio: 1 - ratio);

  Map<String, Object?> versJson() => {
        'axe': axe == Axis.vertical ? 'vertical' : 'horizontal',
        'inverse': inverse,
        'ratio': double.parse(ratio.toStringAsFixed(3)),
      };
}

/// Deux panneaux séparés par une barre qu'on fait glisser pour les redimensionner.
class Divise extends StatelessWidget {
  const Divise({
    super.key,
    required this.disposition,
    required this.module,
    required this.journal,
  });

  final Disposition disposition;
  final Widget module;
  final Widget journal;

  static const double epaisseur = 8;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: disposition,
      builder: (context, _) => LayoutBuilder(builder: (context, contraintes) {
        final vertical = disposition.axe == Axis.vertical;
        final total = (vertical ? contraintes.maxHeight : contraintes.maxWidth) - epaisseur;
        final premier = disposition.inverse ? journal : module;
        final second = disposition.inverse ? module : journal;
        final mini = total < 200 ? total / 2 : 80.0;
        final taille1 = (total * disposition.ratio).clamp(mini, total - mini);
        return Flex(
          direction: disposition.axe,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: vertical ? null : taille1,
              height: vertical ? taille1 : null,
              child: premier,
            ),
            MouseRegion(
              cursor: vertical ? SystemMouseCursors.resizeRow : SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) {
                  final delta = vertical ? d.delta.dy : d.delta.dx;
                  disposition.changer(ratio: disposition.ratio + delta / total);
                },
                onDoubleTap: () => disposition.changer(ratio: 0.62),
                child: Container(
                  width: vertical ? null : epaisseur,
                  height: vertical ? epaisseur : null,
                  color: C.bord,
                  alignment: Alignment.center,
                  child: Container(
                    width: vertical ? 40 : 2,
                    height: vertical ? 2 : 40,
                    color: C.texteFaible,
                  ),
                ),
              ),
            ),
            Expanded(child: second),
          ],
        );
      }),
    );
  }
}
