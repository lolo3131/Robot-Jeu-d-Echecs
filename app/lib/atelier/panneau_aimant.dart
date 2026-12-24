import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import 'executeur.dart';
import 'liaison.dart';
import 'portique.dart';
import 'profil.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Banc de force (fonction 22) : on augmente la puissance par pas de 5 %
/// jusqu'à ce que la pièce suive l'aimant de [de] à [vers] ; les capteurs disent
/// si elle est arrivée. Le minimum trouvé est enregistré pour ce type de pièce.
Future<int?> bancDeForce(Executeur ex, Liaison liaison, Profil profil, String de, String vers, String piece) =>
    ex.sequence('Banc de force : ${piece.toUpperCase()} de $de à $vers', () async {
      final a = profil.centreCase(de), b = profil.centreCase(vers);
      if (a == null || b == null) throw StateError('Cases invalides');
      bool occupee(String c) {
        final i = Profil.indices(c)!;
        return liaison.casesRecues[i.$2 * 8 + i.$1];
      }

      if (!occupee(de)) throw StateError('Aucune pièce en $de');
      if (occupee(vers)) throw StateError('$vers doit être vide');
      for (var p = 20; p <= 100; p += 5) {
        ex.suivant('Essai à $p %');
        await ex.allerA(a.$1, a.$2);
        await ex.aimant(p);
        await ex.allerA(b.$1, b.$2);
        await ex.aimant(0);
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (!occupee(de) && occupee(vers)) {
          ex.journal.info('La pièce a suivi l\'aimant à $p % : '
              'puissance conseillée ${(p * 1.15 / 5).ceil() * 5 > 100 ? 100 : (p * 1.15 / 5).ceil() * 5} %');
          profil.forces[piece.toUpperCase()] = p;
          profil.sauver();
          ex.suivant('Retour de la pièce en $de');
          await ex.allerA(b.$1, b.$2);
          await ex.aimant(100);
          await ex.allerA(a.$1, a.$2);
          await ex.aimant(0);
          return p;
        }
        if (!occupee(de)) {
          throw StateError('La pièce a quitté $de sans arriver en $vers : à replacer à la main');
        }
      }
      ex.journal.erreur('Même à 100 %, la pièce ne suit pas');
      return null;
    });

/// Fonctions 21 à 23 : commande de l'électroaimant, banc de force, échauffement.
class PanneauAimant extends StatefulWidget {
  const PanneauAimant({super.key, required this.liaison, required this.executeur, required this.profil});

  final Liaison liaison;
  final Executeur executeur;
  final Profil profil;

  @override
  State<PanneauAimant> createState() => _PanneauAimantState();
}

class _PanneauAimantState extends State<PanneauAimant> {
  double puissance = 0;
  int impulsionMs = 300;
  final TextEditingController _de = TextEditingController(text: 'e2');
  final TextEditingController _vers = TextEditingController(text: 'e3');
  String piece = 'P';
  Timer? _rafraichir;

  Liaison get liaison => widget.liaison;
  Executeur get ex => widget.executeur;
  Profil get profil => widget.profil;

  @override
  void initState() {
    super.initState();
    // L'échauffement évolue avec le temps : on redessine chaque seconde.
    _rafraichir = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _rafraichir?.cancel();
    super.dispose();
  }

  void _essayer(Future<Object?> Function() f) {
    f().catchError((Object _) => null);
  }

  Future<void> _impulsion() => ex.sequence('Impulsion $impulsionMs ms', () async {
        await ex.aimant(profil.prise);
        await Future<void>.delayed(Duration(milliseconds: impulsionMs));
        await ex.aimant(0);
      });

  Future<void> _cycle() => ex.sequence('Cycle prise / maintien / lâcher', () async {
        ex.suivant('Prise ${profil.prise} %');
        await ex.aimant(profil.prise);
        await Future<void>.delayed(const Duration(milliseconds: 500));
        ex.suivant('Maintien ${profil.maintien} %');
        await ex.aimant(profil.maintien);
        await Future<void>.delayed(const Duration(seconds: 2));
        ex.suivant('Lâcher');
        await ex.aimant(0);
      });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([liaison, ex, profil]),
      builder: (context, _) {
        final connecte = liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;
        final libre = connecte && !ex.enCours;
        final chaud = liaison.secondesPleinePuissance;
        final derniere = liaison.historiqueAimant.isEmpty ? 0 : liaison.historiqueAimant.last.$2;
        return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 460,
            child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Électroaimant', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                connecte
                    ? 'Puissance actuelle : $derniere %${ex.etape == null ? '' : '   ·   ${ex.etape}'}'
                    : 'Pas d\'échiquier connecté.',
                style: const TextStyle(color: C.texteFaible)),
            const SizedBox(height: 16),
            const _Titre('Commande'),
            Row(children: [
              Expanded(
                child: Slider(
                  value: puissance,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '${puissance.round()} %',
                  onChanged: (v) => setState(() => puissance = v),
                ),
              ),
              SizedBox(width: 56, child: Text('${puissance.round()} %')),
              FilledButton(
                  onPressed: libre ? () => _essayer(() => ex.aimant(puissance.round())) : null,
                  child: const Text('Appliquer')),
            ]),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              OutlinedButton(
                  onPressed: libre ? () => _essayer(() => ex.aimant(profil.prise)) : null,
                  child: Text('Prise ${profil.prise} %')),
              OutlinedButton(
                  onPressed: libre ? () => _essayer(() => ex.aimant(profil.maintien)) : null,
                  child: Text('Maintien ${profil.maintien} %')),
              OutlinedButton(onPressed: connecte ? () => _essayer(() => ex.aimant(0)) : null, child: const Text('Lâcher')),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: impulsionMs,
                items: [for (final ms in [100, 300, 500, 1000]) DropdownMenuItem(value: ms, child: Text('$ms ms'))],
                onChanged: (v) => setState(() => impulsionMs = v ?? 300),
              ),
              OutlinedButton(onPressed: libre ? () => _essayer(_impulsion) : null, child: const Text('Impulsion')),
              OutlinedButton(onPressed: libre ? () => _essayer(_cycle) : null, child: const Text('Cycle complet')),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Text('Prise'),
              Expanded(
                child: Slider(
                  value: profil.prise.toDouble(),
                  min: 30,
                  max: 100,
                  divisions: 14,
                  label: '${profil.prise} %',
                  onChanged: (v) {
                    profil.prise = v.round();
                    profil.sauver();
                  },
                ),
              ),
              const Text('Maintien'),
              Expanded(
                child: Slider(
                  value: profil.maintien.toDouble(),
                  min: 20,
                  max: 100,
                  divisions: 16,
                  label: '${profil.maintien} %',
                  onChanged: (v) {
                    profil.maintien = v.round();
                    profil.sauver();
                  },
                ),
              ),
            ]),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Force par pièce pour les coups du cerveau'),
              subtitle: const Text(
                  'Désactivé : le cerveau utilise la prise réglée ci-dessus. Activé : minimum mesuré au banc + 15 % par type de pièce.',
                  style: TextStyle(fontSize: 12, color: C.texteFaible)),
              value: profil.forceParPiece,
              onChanged: (v) => setState(() {
                profil.forceParPiece = v;
                profil.sauver();
              }),
            ),
            const SizedBox(height: 16),
            const _Titre('Banc de force'),
            const Text(
                'Poser une pièce sur la case de départ, laisser la case d\'arrivée vide. '
                'La puissance monte de 5 % en 5 % jusqu\'à ce que la pièce suive l\'aimant.',
                style: TextStyle(fontSize: 12, color: C.texteFaible)),
            const SizedBox(height: 8),
            Row(children: [
              const Text('De '),
              SizedBox(width: 50, child: TextField(controller: _de, decoration: const InputDecoration(isDense: true))),
              const Text('  vers '),
              SizedBox(width: 50, child: TextField(controller: _vers, decoration: const InputDecoration(isDense: true))),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: piece,
                items: [
                  for (final p in const {'P': 'pion', 'N': 'cavalier', 'B': 'fou', 'R': 'tour', 'Q': 'dame', 'K': 'roi'}.entries)
                    DropdownMenuItem(value: p.key, child: Text(p.value)),
                ],
                onChanged: (v) => setState(() => piece = v ?? 'P'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                  onPressed: libre
                      ? () => _essayer(() => bancDeForce(ex, liaison, profil, _de.text.trim(), _vers.text.trim(), piece))
                      : null,
                  child: const Text('Lancer')),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final p in const {'P': 'pion', 'N': 'cavalier', 'B': 'fou', 'R': 'tour', 'Q': 'dame', 'K': 'roi'}.entries)
                Chip(
                  label: Text(profil.forces[p.key] == null
                      ? '${p.value} : non mesuré'
                      : '${p.value} : min ${profil.forces[p.key]} % → ${profil.puissancePour(p.key)} %'),
                ),
            ]),
            const SizedBox(height: 16),
            const _Titre('Échauffement de la bobine'),
            Text('${chaud.toStringAsFixed(0)} s à pleine puissance (≥ 90 %) sur la dernière minute',
                style: TextStyle(color: chaud > 30 ? C.ecart : C.texte)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (chaud / 60).clamp(0.0, 1.0).toDouble(),
              color: chaud > 30 ? C.ecart : C.texte,
              backgroundColor: C.bord,
            ),
            if (chaud > 30)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Plus de 30 s : passer en maintien ou laisser refroidir.',
                    style: TextStyle(color: C.ecart)),
              ),
          ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Mécanique vue de dessus', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                    liaison.xRecu == null
                        ? 'Position du chariot inconnue : faire « Origine » dans Mouvement.'
                        : 'Électroaimant en ${liaison.xRecu!.toStringAsFixed(1)} ; ${liaison.yRecu!.toStringAsFixed(1)} mm'
                            '${profil.casePlusProche(liaison.xRecu!, liaison.yRecu!) ?? ''}',
                    style: const TextStyle(fontSize: 12, color: C.texteFaible)),
                const SizedBox(height: 8),
                Expanded(child: VueMachine(liaison: liaison, profil: profil)),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.w800)),
      );
}
