/// Écrans Lichess communs à l'appli Android et à l'atelier Mac.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../atelier/cerveau.dart';
import '../atelier/pendule.dart';
import '../lichess/compte_lichess.dart';
import '../lichess/jeu_lichess.dart';
import 'i18n.dart';

/// Compte, partie à reprendre, défis reçus et les trois façons de lancer une partie.
class PanneauLichess extends StatefulWidget {
  const PanneauLichess({super.key, required this.jeu, required this.navigateur});

  final JeuLichess jeu;
  final Navigateur navigateur;

  @override
  State<PanneauLichess> createState() => _PanneauLichessState();
}

class _PanneauLichessState extends State<PanneauLichess> {
  final TextEditingController _ami = TextEditingController();
  (int, int) _recherche = (10, 5);
  (int, int) _defi = (10, 5);
  (int, int) _ordinateur = (10, 5);
  String _couleur = 'random';
  int _niveau = 2;

  JeuLichess get jeu => widget.jeu;

  @override
  void dispose() {
    _ami.dispose();
    super.dispose();
  }

  static String _texte((int, int) c) => '${c.$1} + ${c.$2}';

  Widget _cadences(List<(int, int)> liste, (int, int) choix, void Function((int, int)) choisir) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final c in liste)
            ChoiceChip(label: Text(_texte(c)), selected: c == choix, onSelected: (_) => setState(() => choisir(c))),
        ],
      );

  Widget _titre(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  static const _petit = TextStyle(color: Colors.white60, fontSize: 12);

  Widget _choixCouleur() => SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'white', label: Text('Les blancs')),
          ButtonSegment(value: 'black', label: Text('Les noirs')),
          ButtonSegment(value: 'random', label: Text('Au hasard')),
        ],
        selected: {_couleur},
        onSelectionChanged: (s) => setState(() => _couleur = s.first),
      );

  Widget _message() => jeu.message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(jeu.message!, style: const TextStyle(color: Colors.orangeAccent)),
        );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: jeu,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _contenu()),
      );

  List<Widget> _contenu() {
    if (jeu.connexionEnCours) {
      return [
        const LinearProgressIndicator(),
        const SizedBox(height: 10),
        const Text('Terminer la connexion sur la page Lichess qui vient de s\'ouvrir.', textAlign: TextAlign.center),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: jeu.annulerConnexion, child: const Text('Annuler')),
      ];
    }
    if (!jeu.connecte) {
      return [
        const Text('Jouez sur l\'échiquier contre un adversaire en ligne. La connexion se fait sur la page de Lichess : '
            'l\'appli ne voit pas votre mot de passe.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => jeu.connecterCompte(widget.navigateur),
          icon: const Icon(Icons.login),
          label: const Text('Se connecter à Lichess'),
        ),
        _message(),
      ];
    }
    final occupe = jeu.attente != null || jeu.partieEnCours;
    return [
      Row(children: [
        const Icon(Icons.account_circle),
        const SizedBox(width: 8),
        Expanded(child: Text(jeu.pseudo ?? '')),
        TextButton(
          onPressed: jeu.partieEnCours ? null : jeu.deconnecterCompte,
          child: const Text('Se déconnecter'),
        ),
      ]),
      _message(),
      if (jeu.aReprendre != null)
        FilledButton.icon(
          onPressed: jeu.reprendre,
          icon: const Icon(Icons.history),
          label: Text('Reprendre la partie contre ${(jeu.aReprendre!['opponent'] as Map?)?['username'] ?? '?'}'),
        ),
      if (jeu.attente != null) ...[
        const LinearProgressIndicator(),
        const SizedBox(height: 6),
        Text(jeu.attente!, textAlign: TextAlign.center),
        OutlinedButton(onPressed: jeu.annulerAttente, child: const Text('Annuler')),
      ],
      for (final d in jeu.defis)
        Card(
          child: ListTile(
            leading: const Icon(Icons.sports_kabaddi),
            title: Text('Défi de ${d.joueur}${d.classement == null ? '' : ' (${d.classement})'}'),
            subtitle: Text(d.classee
                ? '${d.cadence} · classée : non acceptée pour l\'instant'
                : d.tempsReel
                    ? '${d.cadence} · amicale'
                    : 'Sans pendule : non jouable sur l\'échiquier'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: tr('Refuser'), onPressed: () => jeu.refuser(d), icon: const Icon(Icons.close)),
              if (!d.classee && d.tempsReel)
                IconButton.filled(
                    tooltip: tr('Accepter'),
                    // Sans cette couleur, la ligne de liste impose la sienne : coche invisible.
                    style: IconButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onPrimary),
                    onPressed: () => jeu.accepter(d),
                    icon: const Icon(Icons.check)),
            ]),
          ),
        ),
      const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
            'Parties amicales. Le temps que met le robot à jouer le coup adverse compte sur votre pendule : '
            'préférez une cadence avec ajout. Les aides de Stockfish sont coupées pendant la partie.',
            style: _petit),
      ),
      _titre('Adversaire au hasard'),
      _cadences(cadencesRecherche, _recherche, (c) => _recherche = c),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: occupe ? null : () => jeu.chercher(_recherche.$1, _recherche.$2),
        icon: const Icon(Icons.search),
        label: const Text('Chercher un adversaire'),
      ),
      _titre('Couleur (défi et ordinateur)'),
      _choixCouleur(),
      _titre('Défier un ami'),
      TextField(
        controller: _ami,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(isDense: true, labelText: tr('Pseudo Lichess de l\'ami')),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 8),
      _cadences(cadencesDefi, _defi, (c) => _defi = c),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: occupe || _ami.text.trim().isEmpty
            ? null
            : () => jeu.defier(_ami.text, _defi.$1, _defi.$2, couleur: _couleur),
        icon: const Icon(Icons.send),
        label: const Text('Envoyer le défi'),
      ),
      _titre('Ordinateur de Lichess'),
      Row(children: [
        const Text('Niveau'),
        Expanded(
          child: Slider(
            value: _niveau.toDouble(),
            min: 1,
            max: 8,
            divisions: 7,
            label: '$_niveau',
            onChanged: (v) => setState(() => _niveau = v.round()),
          ),
        ),
        Text('$_niveau'),
      ]),
      _cadences(cadencesDefi, _ordinateur, (c) => _ordinateur = c),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: occupe
            ? null
            : () => jeu.defierOrdinateur(_niveau, _ordinateur.$1, _ordinateur.$2, couleur: _couleur),
        icon: const Icon(Icons.smart_toy_outlined),
        label: const Text('Jouer contre l\'ordinateur'),
      ),
    ];
  }
}

/// Les deux pendules de Lichess, le joueur au trait en évidence.
class PendulesLigne extends StatelessWidget {
  const PendulesLigne({super.key, required this.jeu});

  final JeuLichess jeu;

  @override
  Widget build(BuildContext context) {
    final p = jeu.partie;
    if (p == null || !p.recue) return const SizedBox.shrink();
    Widget camp(bool blanc) {
      final auTrait = p.enCours && p.uci.length.isEven == blanc;
      final moi = p.jeSuisBlanc == blanc;
      final reste = p.temps(blanc);
      return Expanded(
        child: Container(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: auTrait && reste <= 20000 ? Colors.red.shade900 : Colors.white10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: auTrait ? Colors.lightGreenAccent : Colors.transparent, width: 2),
          ),
          child: Column(children: [
            Text(moi ? (blanc ? 'Vous (blancs)' : 'Vous (noirs)') : p.adversaire,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white60)),
            Text(Pendule.texte(reste), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
        ),
      );
    }

    return Row(children: [camp(true), camp(false)]);
  }
}

/// Nulle, abandon, victoire à réclamer, partie à ranger.
class CommandesLigne extends StatelessWidget {
  const CommandesLigne({super.key, required this.jeu, this.apresFermeture});

  final JeuLichess jeu;
  final VoidCallback? apresFermeture;

  static Future<void> confirmerAbandon(BuildContext context, JeuLichess jeu) async {
    final annulation = jeu.annulable;
    final oui = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(annulation ? 'Annuler la partie ?' : 'Abandonner la partie ?'),
        content: Text(annulation ? 'Personne ne perd : les deux camps n\'ont pas encore joué.' : 'La partie sera perdue.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Non')),
          FilledButton(
              onPressed: () => Navigator.pop(d, true), child: Text(annulation ? 'Annuler la partie' : 'Abandonner')),
        ],
      ),
    );
    if (oui == true) await jeu.abandonner();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: jeu,
        builder: (context, _) {
          final p = jeu.partie;
          if (p == null) return const SizedBox.shrink();
          final attente = p.victoireReclamableDans;
          return Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            if (p.enCours && p.nulleProposeeParAdversaire) ...[
              const Text('L\'adversaire propose la nulle'),
              FilledButton(onPressed: () => jeu.nulle(true), child: const Text('Accepter la nulle')),
              OutlinedButton(onPressed: () => jeu.nulle(false), child: const Text('Refuser')),
            ] else if (p.enCours && !jeu.annulable)
              OutlinedButton.icon(
                onPressed: p.nulleProposeeParMoi ? null : () => jeu.nulle(true),
                icon: const Icon(Icons.handshake),
                label: Text(p.nulleProposeeParMoi ? 'Nulle proposée' : 'Proposer la nulle'),
              ),
            if (p.enCours)
              OutlinedButton.icon(
                onPressed: () => confirmerAbandon(context, jeu),
                icon: const Icon(Icons.flag),
                label: Text(jeu.annulable ? 'Annuler la partie' : 'Abandonner'),
              ),
            if (p.enCours && attente != null)
              FilledButton(
                onPressed: attente == 0 ? jeu.reclamerVictoire : null,
                child: Text(attente == 0 ? 'Réclamer la victoire' : 'Adversaire parti : victoire dans $attente s'),
              ),
            if (jeu.robotBloque) FilledButton(onPressed: jeu.reessayer, child: const Text('Réessayer le coup du robot')),
            if (!p.enCours)
              FilledButton(
                onPressed: jeu.cerveau.executeur.enCours
                    ? null
                    : () {
                        jeu.fermerPartie();
                        apresFermeture?.call();
                      },
                child: const Text('Fermer la partie'),
              ),
          ]);
        },
      );
}

/// Un pion est arrivé au bout : quelle pièce devient-il ?
class ChoixPromotion extends StatelessWidget {
  const ChoixPromotion({super.key, required this.cerveau});

  final Cerveau cerveau;

  static const _noms = {'Q': 'Dame', 'R': 'Tour', 'B': 'Fou', 'N': 'Cavalier'};

  @override
  Widget build(BuildContext context) {
    final choix = cerveau.promotionsAChoisir;
    if (choix.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          const Text('Remplacer le pion par la pièce choisie, puis toucher son nom.', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (final c in choix)
              FilledButton(
                onPressed: () => cerveau.choisirPromotion(c),
                child: Text(_noms[RegExp(r'=([QRBN])').firstMatch(c.san)?[1]] ?? c.san),
              ),
          ]),
        ]),
      ),
    );
  }
}
