import 'package:flutter/material.dart' hide Text;

import '../commun/grille.dart';
import 'echiquier_tactile.dart';
import 'liaison_mobile.dart';
import '../commun/i18n.dart';

/// Course du chariot réglée dans le firmware 0.2.x (mm, repère du plateau).
const double _xMin = 25, _xMax = 375, _yMin = -25, _yMax = 425;

/// Centres des coins, moteurs à gauche du joueur : repris de atelier/profil.json le 14/12
/// (mêmes points qu'avant, noms tournés d'un quart de tour), même grille que l'atelier Mac.
const Grille _grille = Grille((375.0, 25.0), (375.0, 380.0), (30.0, 25.0), (25.0, 375.0));

(double, double) centreCase(int f, int r) => _grille.centre(f.toDouble(), r.toDouble());

/// Équivalent mobile du module « Mouvement » de l'atelier : liaison, HOME, STOP,
/// vitesse, déplacement manuel, aller à une case ou à un coin.
class PageMouvement extends StatefulWidget {
  const PageMouvement({super.key});

  @override
  State<PageMouvement> createState() => _PageMouvementState();
}

class _PageMouvementState extends State<PageMouvement> {
  final liaison = LiaisonMobile();
  double vitesse = 40;
  double pas = 1;
  (int, int)? cible; // dernière case touchée

  @override
  void initState() {
    super.initState();
    liaison.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    liaison.dispose();
    super.dispose();
  }

  bool get _pret => liaison.etat == Etat.connecte;
  bool get _peutBouger => _pret && liaison.homeFait;

  void _erreur(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
  }

  Future<void> _lancer(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      _erreur(e);
    }
  }

  Future<void> _home() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Origine (HOME)'),
        content: const Text('Le chariot va chercher les fins de course au fond à gauche. '
            'Main prête sur l\'interrupteur ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Lancer')),
        ],
      ),
    );
    if (ok == true) await _lancer(liaison.home);
  }

  /// Pas vu du joueur : vers la droite, vers le fond.
  Future<void> _deplacer(double droite, double fond) async {
    final x = liaison.x, y = liaison.y;
    if (x == null || y == null) return _erreur('Position inconnue : fais d\'abord HOME');
    final (dx, dy) = Repere.deplacement(droite, fond);
    final nx = (x + dx).clamp(_xMin, _xMax).toDouble();
    final ny = (y + dy).clamp(_yMin, _yMax).toDouble();
    await _lancer(() => liaison.aller(nx, ny, vitesse));
  }

  /// Position du chariot en cases (colonne, rangée).
  (double, double)? _chariotEnCases() {
    final x = liaison.x, y = liaison.y;
    if (x == null || y == null) return null;
    return _grille.indices((x, y));
  }

  String _nomCase(int f, int r) => '${'abcdefgh'[f]}${r + 1}';

  @override
  Widget build(BuildContext context) {
    final x = liaison.x, y = liaison.y;
    final pos = x == null || y == null ? '—' : 'x ${x.toStringAsFixed(1)}   y ${y.toStringAsFixed(1)} mm';
    final etat = switch (liaison.etat) {
      Etat.deconnecte => 'Déconnecté',
      Etat.recherche => 'Recherche…',
      Etat.connexion => 'Connexion…',
      Etat.connecte => 'Connecté${liaison.version != null ? ' · firmware ${liaison.version}' : ''}',
    };
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: const Color(0xFFF5F0E6), borderRadius: BorderRadius.circular(6)),
            child: Image.asset('assets/heaume.png', height: 26),
          ),
          const SizedBox(width: 10),
          const Text('Mouvement'),
        ]),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: ListTile(
                title: Text(etat),
                subtitle: Text(liaison.homeFait ? 'Origine faite · $pos' : 'Origine à faire · $pos'),
                trailing: liaison.etat == Etat.connecte
                    ? OutlinedButton(onPressed: liaison.deconnecter, child: const Text('Déconnecter'))
                    : FilledButton(
                        onPressed: liaison.etat == Etat.deconnecte ? () => _lancer(liaison.connecter) : null,
                        child: const Text('Connecter')),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: FilledButton.tonal(
                      onPressed: _pret ? _home : null,
                      child: const Padding(padding: EdgeInsets.all(14), child: Text('HOME')))),
              const SizedBox(width: 8),
              Expanded(
                  child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                      onPressed: _pret ? () => _lancer(liaison.stop) : null,
                      child: const Padding(padding: EdgeInsets.all(14), child: Text('STOP')))),
            ]),
            const SizedBox(height: 12),
            Text('Vitesse : ${vitesse.round()} mm/s'),
            Slider(value: vitesse, min: 5, max: 150, divisions: 29, onChanged: (v) => setState(() => vitesse = v)),
            const Text('Déplacement manuel'),
            Wrap(spacing: 8, children: [
              for (final p in const [0.1, 1.0, 10.0, 50.0])
                ChoiceChip(label: Text('$p mm'), selected: pas == p, onSelected: (_) => setState(() => pas = p)),
            ]),
            const SizedBox(height: 8),
            _croix(),
            const Divider(height: 28),
            const Text('Aller à une case : touche l\'échiquier'),
            const SizedBox(height: 8),
            EchiquierTactile(
              actif: _peutBouger,
              cible: cible,
              chariot: _chariotEnCases(),
              surCase: (f, r) {
                setState(() => cible = (f, r));
                final c = centreCase(f, r);
                _lancer(() => liaison.aller(c.$1, c.$2, vitesse));
              },
            ),
            if (!_peutBouger)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Connecte-toi et fais HOME pour activer l\'échiquier.', style: TextStyle(color: Colors.white54)),
              )
            else if (cible != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Dernière case : ${_nomCase(cible!.$1, cible!.$2)}', style: const TextStyle(color: Colors.white70)),
              ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final (nom, f, r) in const [('a1', 0, 0), ('h1', 7, 0), ('h8', 7, 7), ('a8', 0, 7), ('e4', 4, 3)])
                OutlinedButton(
                  onPressed: _peutBouger
                      ? () {
                          final c = centreCase(f, r);
                          setState(() => cible = (f, r));
                          _lancer(() => liaison.aller(c.$1, c.$2, vitesse));
                        }
                      : null,
                  child: Text(nom),
                ),
            ]),
            const Divider(height: 28),
            const Text('Journal'),
            Container(
              height: 180,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(6)),
              child: ListView(
                reverse: true,
                children: [
                  for (final l in liaison.journal.reversed.take(60))
                    Text(l, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _croix() {
    Widget b(IconData i, double dx, double dy) => IconButton.filledTonal(
          iconSize: 32,
          onPressed: _peutBouger ? () => _deplacer(dx, dy) : null,
          icon: Icon(i),
        );
    // Vu du joueur : haut de l'écran = fond du plateau (rangée 8).
    return Column(children: [
      b(Icons.arrow_upward, 0, pas),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        b(Icons.arrow_back, -pas, 0),
        const SizedBox(width: 56),
        b(Icons.arrow_forward, pas, 0),
      ]),
      b(Icons.arrow_downward, 0, -pas),
    ]);
  }
}
