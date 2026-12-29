import 'dart:math';

import 'package:flutter/material.dart' hide Text;

import 'controleur.dart';
import 'page_entretien.dart';
import 'page_lichess.dart';
import 'page_partie.dart';
import 'page_reglages.dart';
import '../commun/i18n.dart';

/// Accueil : liaison avec l'échiquier, nouvelle partie, reprise, entretien.
class PageAccueil extends StatefulWidget {
  const PageAccueil({super.key, required this.controleur});

  final Controleur controleur;

  @override
  State<PageAccueil> createState() => _PageAccueilState();
}

class _PageAccueilState extends State<PageAccueil> {
  bool contreOrdinateur = true;
  bool? joueurBlanc = true; // null : au hasard
  int niveau = 3;

  Controleur get c => widget.controleur;

  Future<void> _jouer(Future<bool> Function() lancer) async {
    if (!await lancer() || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PagePartie(controleur: c)));
  }

  /// Avant de couper la liaison : propose de ranger le chariot, en vue du débranchement.
  Future<void> _couper() async {
    if (c.demonstration) {
      await c.deconnecter();
      return;
    }
    final ranger = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ranger le chariot ?'),
        content: const Text('Range le chariot avant de débrancher l\'échiquier.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Couper sans ranger')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Ranger et couper')),
        ],
      ),
    );
    if (ranger == null || !mounted) return;
    if (ranger && !await c.ranger()) return; // rangement raté : on reste connecté, le message s'affiche
    await c.deconnecter();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([c, c.jeu]),
            builder: (context, _) {
              final enLigne = c.jeu.partieEnCours;
              final moteur = c.cerveau.moteur.installe;
              final ordinateur = contreOrdinateur && moteur;
              final pret = c.connecte && !c.occupe && !enLigne;
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: Image.asset('assets/heaume_blanc.png', height: 120, semanticLabel: tr('Heaume de roi, logo ECHECS')),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Image.asset('assets/titre_echecs.png', width: 260, semanticLabel: 'ECHECS'),
                  ),
                  const SizedBox(height: 10),
                  const Text('Esprit Calme, Humain, Endurant, Conquérant & Stratège',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 20),
                  Card(
                    child: ListTile(
                      leading: Icon(c.connecte ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                          color: c.connecte ? Colors.lightBlueAccent : Colors.white38),
                      title: Text(c.attente ??
                          (c.demonstration
                              ? 'Démonstration (sans échiquier)'
                              : c.connecte
                                  ? 'Échiquier connecté'
                                  : 'Échiquier non connecté')),
                      trailing: c.connecte
                          ? TextButton(onPressed: c.occupe ? null : _couper, child: const Text('Couper'))
                          : FilledButton(onPressed: c.occupe ? null : c.connecter, child: const Text('Connecter')),
                    ),
                  ),
                  if (!c.connecte)
                    TextButton(
                        onPressed: c.occupe ? null : c.demonstrer,
                        child: const Text('Essayer sans échiquier')),
                  if (c.message != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(c.message!, style: const TextStyle(color: Colors.orangeAccent)),
                    ),
                  const SizedBox(height: 12),
                  if (c.partieAReprendre)
                    OutlinedButton.icon(
                      onPressed: pret ? () => _jouer(c.reprendrePartie) : null,
                      icon: const Icon(Icons.history),
                      label: const Text('Reprendre la partie'),
                    ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: const Text('Ordinateur'), enabled: moteur),
                      const ButtonSegment(value: false, label: Text('Deux joueurs')),
                    ],
                    selected: {ordinateur},
                    onSelectionChanged: (s) => setState(() => contreOrdinateur = s.first),
                  ),
                  if (!moteur)
                    const Text('Stockfish n\'est pas encore installé dans l\'appli.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12)),
                  if (ordinateur) ...[
                    const SizedBox(height: 10),
                    SegmentedButton<bool?>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: true, label: Text('Les blancs')),
                        ButtonSegment(value: false, label: Text('Les noirs')),
                        ButtonSegment(value: null, label: Text('Au hasard')),
                      ],
                      selected: {joueurBlanc},
                      onSelectionChanged: (s) => setState(() => joueurBlanc = s.first),
                    ),
                    Row(children: [
                      const Text('Niveau'),
                      Expanded(
                        child: Slider(
                          value: niveau.toDouble(),
                          max: 20,
                          divisions: 20,
                          label: '$niveau',
                          onChanged: (v) => setState(() => niveau = v.round()),
                        ),
                      ),
                      Text('$niveau'),
                    ]),
                  ],
                  const SizedBox(height: 10),
                  ListenableBuilder(
                    listenable: c.cerveau.reglages,
                    builder: (context, _) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.tune),
                        title: const Text('Réglages'),
                        subtitle: Text(c.cerveau.reglages.resumeCadence),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => PageReglages(reglages: c.cerveau.reglages))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (enLigne)
                    const Text('Une partie Lichess est en cours.',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.orangeAccent)),
                  FilledButton.icon(
                    onPressed: pret
                        ? () => _jouer(() => c.nouvellePartie(
                            contreOrdinateur: ordinateur,
                            joueurBlanc: joueurBlanc ?? Random().nextBool(),
                            niveau: niveau))
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('Nouvelle partie', style: TextStyle(fontSize: 18))),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => PageLichess(controleur: c))),
                    icon: const Icon(Icons.public),
                    label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('Jouer en ligne (Lichess)', style: TextStyle(fontSize: 18))),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: pret ? () => c.ranger() : null,
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Mode rangement'),
                  ),
                  const Text('Range le chariot avant de débrancher l\'échiquier.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => PageEntretien(controleur: c))),
                    icon: const Icon(Icons.build),
                    label: const Text('Entretien'),
                  ),
                ],
              );
            },
          ),
        ),
      );
}
