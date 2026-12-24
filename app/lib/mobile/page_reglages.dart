import 'package:flutter/material.dart' hide Text;

import '../atelier/reglages.dart';
import '../commun/panneau_reglages.dart';
import '../commun/i18n.dart';

class PageReglages extends StatelessWidget {
  const PageReglages({super.key, required this.reglages});

  final Reglages reglages;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Réglages')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [PanneauReglages(reglages: reglages)]),
        ),
      );
}
