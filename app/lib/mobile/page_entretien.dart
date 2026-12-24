import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../atelier/profil.dart';
import 'controleur.dart';
import 'plateau.dart';
import '../commun/i18n.dart';

/// Entretien sans le Mac : capteurs, calibration des 4 coins, force de l'aimant, journal.
class PageEntretien extends StatefulWidget {
  const PageEntretien({super.key, required this.controleur});

  final Controleur controleur;

  @override
  State<PageEntretien> createState() => _PageEntretienState();
}

class _PageEntretienState extends State<PageEntretien> {
  Controleur get c => widget.controleur;
  Profil get profil => c.profil;

  static const _coins = {'a1', 'h1', 'h8', 'a8'};

  double pas = 1; // mm
  String coin = 'a1';

  bool aimant = false;
  Timer? _coupure;

  /// Allume à la force de maintien ; coupure automatique pour éviter l'échauffement.
  Future<void> _basculerAimant(bool allume) async {
    _coupure?.cancel();
    final ok = await c.essayer(() => c.executeur.aimant(allume ? profil.maintien : 0));
    if (!mounted) return;
    setState(() => aimant = allume && ok);
    if (allume) _coupure = Timer(const Duration(seconds: 60), () => _basculerAimant(false));
  }

  void _oublierAimant() {
    _coupure?.cancel();
    aimant = false;
  }

  @override
  void dispose() {
    _coupure?.cancel();
    if (aimant && c.connecte) unawaited(c.liaison.envoyer('MAG 0'));
    super.dispose();
  }

  /// Cases déjà détectées depuis le début du test.
  final Set<String> testees = {};

  Set<String> get _occupees {
    final l = c.liaison.casesRecues;
    return {
      for (var i = 0; i < 64; i++)
        if (l[i]) '${'abcdefgh'[i % 8]}${i ~/ 8 + 1}'
    };
  }

  Future<void> _aller(double x, double y) => c.essayer(() => c.executeur.allerA(x, y));

  /// Déplacement vu du joueur : vers la droite, vers le fond.
  void _pousser(double droite, double fond) {
    final x = c.liaison.xRecu, y = c.liaison.yRecu;
    if (x == null || y == null) return;
    final d = Repere.deplacement(droite * pas, fond * pas);
    _aller(x + d.$1, y + d.$2);
  }

  void _versCase(String nom) {
    setState(() => coin = nom);
    final p = profil.centreCase(nom)!;
    _aller(p.$1, p.$2);
  }

  void _enregistrerCoin() {
    final x = c.liaison.xRecu, y = c.liaison.yRecu;
    if (x == null || y == null) return;
    final p = (x, y);
    final erreur = switch (coin) {
      'a1' => Profil.verifierGrille(p, profil.h8),
      'h8' => Profil.verifierGrille(profil.a1, p),
      _ => Profil.verifierCote(profil.a1, p, coin),
    };
    if (erreur != null) {
      c.message = 'Calibration refusée : $erreur';
    } else {
      switch (coin) {
        case 'a1':
          profil.a1 = p;
        case 'h1':
          profil.h1 = p;
        case 'a8':
          profil.a8 = p;
        default:
          profil.h8 = p;
      }
      profil.sauver();
      c.message = 'Coin $coin enregistré';
    }
    setState(() {});
  }

  Widget _fleche(IconData icone, double droite, double fond) => IconButton.filledTonal(
        onPressed: c.origineFaite && !c.occupe ? () => _pousser(droite, fond) : null,
        icon: Icon(icone),
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Entretien'),
            bottom: const TabBar(tabs: [Tab(text: 'Cases'), Tab(text: 'Chariot'), Tab(text: 'Journal')]),
          ),
          body: SafeArea(
            child: ListenableBuilder(
              listenable: c,
              builder: (context, _) {
                if (!c.connecte && aimant) _oublierAimant();
                final occupees = _occupees;
                if (c.connecte) testees.addAll(occupees);
                return TabBarView(children: [
                  ListView(padding: const EdgeInsets.all(12), children: [
                    const Text('Poser un aimant sur chaque case : le point vert confirme le capteur.'),
                    const SizedBox(height: 10),
                    Plateau(occupees: occupees, reperes: testees),
                    const SizedBox(height: 10),
                    Text('${testees.length} / 64 cases testées', textAlign: TextAlign.center),
                    TextButton(onPressed: () => setState(testees.clear), child: const Text('Recommencer le test')),
                  ]),
                  ListView(padding: const EdgeInsets.all(16), children: [
                    if (c.message != null) Text(c.message!, style: const TextStyle(color: Colors.orangeAccent)),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                      FilledButton(
                          onPressed: c.connecte && !c.occupe ? c.origine : null,
                          child: const Text('Mise à l\'origine')),
                      FilledButton.tonal(
                          onPressed: c.connecte && !c.occupe
                              ? () {
                                  setState(_oublierAimant);
                                  c.ranger();
                                }
                              : null,
                          child: const Text('Rangement')),
                      FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                          onPressed: c.connecte
                              ? () {
                                  setState(_oublierAimant);
                                  c.arretUrgence();
                                }
                              : null,
                          child: const Text('STOP')),
                    ]),
                    SwitchListTile(
                      title: const Text('Électroaimant'),
                      subtitle: Text(aimant ? 'Allumé à ${profil.maintien} % (coupure dans 1 min)' : 'Éteint'),
                      value: aimant,
                      onChanged: c.connecte && !c.occupe ? _basculerAimant : null,
                    ),
                    const Divider(height: 28),
                    const Text('Toucher une case pour y aller. Calibration : aller à un coin, centrer l\'aimant, enregistrer.'),
                    const SizedBox(height: 8),
                    Plateau(
                      etiquettes: _coins,
                      reperes: {coin},
                      auToucher: c.origineFaite && !c.occupe ? _versCase : null,
                    ),
                    const SizedBox(height: 8),
                    Center(child: _fleche(Icons.keyboard_arrow_up, 0, 1)),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _fleche(Icons.keyboard_arrow_left, -1, 0),
                      const SizedBox(width: 48),
                      _fleche(Icons.keyboard_arrow_right, 1, 0),
                    ]),
                    Center(child: _fleche(Icons.keyboard_arrow_down, 0, -1)),
                    Center(
                      child: SegmentedButton<double>(
                        segments: const [
                          ButtonSegment(value: 0.5, label: Text('0,5 mm')),
                          ButtonSegment(value: 1, label: Text('1 mm')),
                          ButtonSegment(value: 10, label: Text('10 mm')),
                        ],
                        selected: {pas},
                        onSelectionChanged: (s) => setState(() => pas = s.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: c.origineFaite && !c.occupe && _coins.contains(coin) ? _enregistrerCoin : null,
                      child: Text(_coins.contains(coin) ? 'Ici, c\'est $coin' : 'Choisir un coin pour calibrer'),
                    ),
                    const Divider(height: 28),
                    _force('Force de prise', profil.prise, (v) => profil.prise = v),
                    _force('Force de maintien', profil.maintien, (v) => profil.maintien = v),
                  ]),
                  ListView(padding: const EdgeInsets.all(12), children: [
                    Text('Firmware : ${c.liaison.versionEchiquier ?? 'inconnu'}'),
                    const SizedBox(height: 8),
                    for (final l in c.journal.lignes.reversed.take(150))
                      Text('$l', style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                  ]),
                ]);
              },
            ),
          ),
        ),
      );

  Widget _force(String titre, int valeur, void Function(int) changer) => Row(children: [
        SizedBox(width: 130, child: Text(titre)),
        Expanded(
          child: Slider(
            value: valeur.toDouble(),
            min: 50,
            max: 100,
            divisions: 10,
            label: '$valeur %',
            onChanged: (v) => setState(() => changer(v.round())),
            onChangeEnd: (_) => profil.sauver(),
          ),
        ),
        Text('$valeur %'),
      ]);
}
