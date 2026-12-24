import 'package:flutter/material.dart' hide Text;
import 'package:flutter/widgets.dart' as brut;

import '../atelier/reglages.dart';
import 'exemples_coups.dart';
import 'i18n.dart';

/// Les réglages de jeu : même liste sur le téléphone et dans l'atelier.
class PanneauReglages extends StatelessWidget {
  const PanneauReglages({super.key, required this.reglages});

  final Reglages reglages;

  Reglages get r => reglages;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: reglages,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _titre('Langue'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'auto', label: Text('Auto')),
              ButtonSegment(value: 'fr', label: Text('Français')),
              ButtonSegment(value: 'en', label: Text('English')),
              ButtonSegment(value: 'es', label: Text('Español')),
            ],
            selected: {r.langueChoisie},
            onSelectionChanged: (s) => r.changer(() => r.langueChoisie = s.first),
          ),
          _bascule('Annoncer à voix haute le coup du robot', r.annonceRobot, (v) => r.annonceRobot = v),
          const Text('Exemples de coups à dicter', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          // Texte brut : ces phrases sont déjà dans la langue de la dictée, à ne pas traduire.
          for (final facons in exemplesCoups(langue))
            brut.Text(facons.map((f) => '« $f »').join('  ·  '), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 4),
          const Text('Dites la forme longue ou la courte, selon la position.',
              style: TextStyle(fontSize: 12, color: Colors.white54)),
          _titre('Temps'),
          SegmentedButton<Cadence>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Cadence.aucune, label: Text('Aucun')),
              ButtonSegment(value: Cadence.parCoup, label: Text('Par coup')),
              ButtonSegment(value: Cadence.partie, label: Text('Pendule')),
            ],
            selected: {r.cadence},
            onSelectionChanged: (s) => r.changer(() => r.cadence = s.first),
          ),
          if (r.cadence == Cadence.parCoup) ...[
            _nombre('Secondes par coup', r.secondesParCoup, 3, 600, (v) => r.secondesParCoup = v),
            _choix([5, 10, 30, 60], (v) => '$v s', (v) => r.secondesParCoup = v),
          ],
          if (r.cadence == Cadence.partie) ...[
            Wrap(spacing: 8, children: [
              for (final (m, i) in const [(3, 2), (5, 0), (10, 0), (15, 10), (30, 0)])
                ChoiceChip(
                  label: Text('$m + $i'),
                  selected: r.minutes == m && r.increment == i,
                  onSelected: (_) => r.changer(() {
                    r.minutes = m;
                    r.increment = i;
                  }),
                ),
            ]),
            _nombre('Minutes par joueur', r.minutes, 1, 180, (v) => r.minutes = v),
            _nombre('Secondes ajoutées par coup', r.increment, 0, 60, (v) => r.increment = v),
          ],
          if (r.cadence != Cadence.aucune) ...[
            _bascule('Partie perdue au temps écoulé', r.perteAuTemps, (v) => r.perteAuTemps = v,
                detail: 'Sinon, simple signal'),
            _bascule('Vibration dans les dernières secondes', r.vibration, (v) => r.vibration = v),
            const Text('Contre l\'ordinateur, seul le joueur est chronométré. Un changement de temps vaut pour la partie suivante.',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
          ],
          _titre('Avantage (Stockfish)'),
          _bascule('Sur les LED 2 à 7', r.evaluationLeds, (v) => r.evaluationLeds = v),
          _bascule('Sur l\'écran', r.evaluationEcran, (v) => r.evaluationEcran = v),
          _titre('Aides'),
          _bascule('Annulation de coup permise', r.annulationPermise, (v) => r.annulationPermise = v),
          _bascule('Bouton « Indice »', r.indicePermis, (v) => r.indicePermis = v),
          _titre('LED pendant la partie'),
          _bascule('LED allumées', r.ledsJeu, (v) => r.ledsJeu = v),
          if (r.ledsJeu) ...[
            _bascule('Niveau de l\'adversaire au lancement', r.niveauLeds, (v) => r.niveauLeds = v),
            Row(children: [
              const Text('Luminosité'),
              Expanded(
                child: Slider(
                  value: r.luminosite.toDouble(),
                  min: 40,
                  max: 100,
                  divisions: 12,
                  label: '${r.luminosite} %',
                  onChanged: (v) => r.changer(() => r.luminosite = v.round()),
                ),
              ),
              Text('${r.luminosite} %'),
            ]),
            _couleur('À vous de jouer', r.couleurJouer, (v) => r.couleurJouer = v),
            _couleur('Le robot joue', r.couleurRobot, (v) => r.couleurRobot = v),
            _couleur('Échec et alertes', r.couleurAlerte, (v) => r.couleurAlerte = v),
            _couleur('Camp des Blancs', r.couleurBlancs, (v) => r.couleurBlancs = v),
            _couleur('Camp des Noirs', r.couleurNoirs, (v) => r.couleurNoirs = v),
          ],
        ]),
      );

  Widget _titre(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  Widget _bascule(String titre, bool valeur, void Function(bool) f, {String? detail}) => SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(titre),
        subtitle: detail == null ? null : Text(detail),
        value: valeur,
        onChanged: (v) => r.changer(() => f(v)),
      );

  Widget _nombre(String titre, int valeur, int min, int max, void Function(int) f) => Row(children: [
        Expanded(child: Text(titre)),
        IconButton(
          tooltip: tr('Moins'),
          onPressed: valeur > min ? () => r.changer(() => f(valeur - 1)) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(width: 36, child: Text('$valeur', textAlign: TextAlign.center)),
        IconButton(
          tooltip: tr('Plus'),
          onPressed: valeur < max ? () => r.changer(() => f(valeur + 1)) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ]);

  Widget _choix(List<int> valeurs, String Function(int) texte, void Function(int) f) => Wrap(spacing: 8, children: [
        for (final v in valeurs)
          ActionChip(label: Text(texte(v)), onPressed: () => r.changer(() => f(v))),
      ]);

  Widget _couleur(String titre, String choisie, void Function(String) f) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$titre : $choisie'),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in couleursLed.entries)
              Semantics(
                button: true,
                selected: e.key == choisie,
                label: tr('$titre : ${e.key}'),
                child: GestureDetector(
                  onTap: () => r.changer(() => f(e.key)),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.fromARGB(255, e.value.$1, e.value.$2, e.value.$3),
                      border: Border.all(
                          color: e.key == choisie ? Colors.white : Colors.white24, width: e.key == choisie ? 4 : 1),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      );
}
