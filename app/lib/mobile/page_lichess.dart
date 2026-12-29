import 'package:flutter/material.dart' hide Text;

import '../commun/panneau_lichess.dart';
import '../commun/i18n.dart';
import 'controleur.dart';
import 'navigateur_android.dart';
import 'page_partie.dart';

/// Jouer en ligne : compte Lichess, recherche, défis. La partie s'ouvre dès qu'elle commence.
class PageLichess extends StatefulWidget {
  const PageLichess({super.key, required this.controleur});

  final Controleur controleur;

  @override
  State<PageLichess> createState() => _PageLichessState();
}

class _PageLichessState extends State<PageLichess> {
  Controleur get c => widget.controleur;
  String? _montree;

  @override
  void initState() {
    super.initState();
    _montree = c.jeu.partie?.id;
    c.jeu.addListener(_surJeu);
    // Après la construction de l'écran : ces appels préviennent les autres écrans.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Une partie terminée et déjà vue n'a plus à être proposée.
      if (!c.jeu.partieEnCours) c.jeu.fermerPartie();
      c.jeu.ouvrirSalon();
      c.jeu.verifier();
    });
  }

  @override
  void dispose() {
    c.jeu.removeListener(_surJeu);
    c.jeu.quitterSalon();
    super.dispose();
  }

  void _surJeu() {
    final p = c.jeu.partie;
    if (p == null || !p.enCours || p.id == _montree) return;
    _montree = p.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) _ouvrir();
    });
  }

  void _ouvrir() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PagePartie(controleur: c)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Jouer en ligne (Lichess)')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([c, c.jeu]),
            builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
              if (!c.connecte)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.bluetooth_disabled),
                    title: Text(c.attente ?? 'Échiquier non connecté'),
                    trailing: FilledButton(onPressed: c.occupe ? null : c.connecter, child: const Text('Connecter')),
                  ),
                )
              else if (c.attente != null)
                Text(c.attente!, textAlign: TextAlign.center),
              if (c.jeu.partieEnCours)
                FilledButton.icon(
                  onPressed: _ouvrir,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Revenir à la partie'),
                ),
              PanneauLichess(jeu: c.jeu, navigateur: navigateurAndroid),
            ]),
          ),
        ),
      );
}
