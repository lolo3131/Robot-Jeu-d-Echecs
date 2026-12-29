import 'package:flutter/material.dart' hide Text;

import '../atelier/cerveau.dart';
import '../commun/affichage_jeu.dart';
import '../commun/commande_vocale.dart';
import '../commun/panneau_lichess.dart';
import 'controleur.dart';
import 'page_partie_logique.dart';
import 'page_reglages.dart';
import 'plateau.dart';
import '../commun/i18n.dart';

/// La partie en cours : plateau, consigne du moment, commandes.
class PagePartie extends StatelessWidget {
  const PagePartie({super.key, required this.controleur});

  final Controleur controleur;

  Controleur get c => controleur;
  Cerveau get cerveau => c.cerveau;

  /// La consigne la plus utile au joueur, et sa couleur.
  (String, Color) _consigne() {
    final p = cerveau.partie;
    final trait = cerveau.traitAuxBlancs ? 'blancs' : 'noirs';
    final enLigne = c.enLigne ? c.jeu.partie : null;
    if (cerveau.fin != null) return (cerveau.fin!.texte, Colors.amber);
    if (enLigne != null && !enLigne.enCours) return (enLigne.texteFin, Colors.amber);
    if (!c.connecte) return ('Liaison perdue avec l\'échiquier', Colors.redAccent);
    if (c.attente != null) return (c.attente!, Colors.orangeAccent);
    if (enLigne != null && !enLigne.recue) return ('Connexion à la partie…', Colors.orangeAccent);
    if (cerveau.enPause) return ('Partie en pause', Colors.orangeAccent);
    if (c.executeur.enCours) return (c.executeur.etape ?? 'Le robot joue…', Colors.orangeAccent);
    if (cerveau.promotionsAChoisir.isNotEmpty) return ('Choisir la pièce de la promotion', Colors.orangeAccent);
    final aPoser = cerveau.promotionAPoser;
    if (aPoser != null) return ('Poser en ${aPoser.$2} : ${aPoser.$1}', Colors.redAccent);
    if (cerveau.miseEnPlaceAFaire) {
      return ('Placer les pièces : cases ${(cerveau.casesEnEcart.toList()..sort()).join(', ')}', Colors.redAccent);
    }
    if (cerveau.arriveeNonDetectee.isNotEmpty) {
      return ('Recentrer la pièce en ${cerveau.arriveeNonDetectee.join(', ')}', Colors.redAccent);
    }
    if (p.in_checkmate) {
      return ('Échec et mat : victoire des ${cerveau.traitAuxBlancs ? 'noirs' : 'blancs'}', Colors.amber);
    }
    if (p.game_over) return ('Partie nulle', Colors.amber);
    if (enLigne != null) {
      if (cerveau.traitAuxBlancs != enLigne.jeSuisBlanc) return ('En attente de l\'adversaire…', Colors.orangeAccent);
      if (p.in_check) return ('Échec ! À vous de jouer', Colors.redAccent);
      return ('À vous de jouer', Colors.lightGreenAccent);
    }
    if (cerveau.robotJoueBlanc != null) return ('L\'ordinateur réfléchit…', Colors.orangeAccent);
    if (cerveau.pendule.tombe == cerveau.traitAuxBlancs) return ('Temps dépassé : aux $trait de jouer', Colors.redAccent);
    if (p.in_check) return ('Échec ! Aux $trait de jouer', Colors.redAccent);
    return ('Aux $trait de jouer', Colors.lightGreenAccent);
  }

  Future<void> _confirmerAbandon(BuildContext context) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terminer la partie ?'),
        content: const Text('Elle ne pourra pas être reprise.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Terminer')),
        ],
      ),
    );
    if (oui != true || !context.mounted) return;
    await c.terminer();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _confirmerNulle(BuildContext context) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Partie nulle ?'),
        content: const Text('Les deux joueurs sont d\'accord.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Nulle')),
        ],
      ),
    );
    if (oui == true) cerveau.declarerNulle();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
          listenable: Listenable.merge([c, c.jeu]),
          builder: (context, _) {
            final enLigne = c.enLigne ? c.jeu.partie : null;
            final (texte, couleur) = _consigne();
            final fini = cerveau.terminee;
            final r = cerveau.reglages;
            final zones = cerveau.rangement.whereType<String>().length;
            return PopScope(
              // Pas de retour pendant que le robot bouge.
              canPop: !c.executeur.enCours,
              onPopInvokedWithResult: (parti, _) {
                if (parti && c.partieEnCours) c.quitter();
              },
              child: Scaffold(
              appBar: AppBar(
                title: Text(enLigne != null
                    ? 'Lichess : ${enLigne.adversaire}'
                    : cerveau.mode == ModeJeu.contreMoteur
                        ? 'Niveau ${cerveau.niveau}'
                        : 'Deux joueurs'),
                actions: [
                  IconButton(
                    tooltip: tr('Réglages'),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => PageReglages(reglages: r))),
                    icon: const Icon(Icons.tune),
                  ),
                  if (enLigne == null)
                    IconButton(
                      tooltip: tr('Terminer la partie'),
                      onPressed: c.occupe ? null : () => _confirmerAbandon(context),
                      icon: const Icon(Icons.flag),
                    ),
                ],
              ),
              body: SafeArea(
                child: ListView(padding: const EdgeInsets.all(12), children: [
                  Text(texte,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: couleur)),
                  const SizedBox(height: 10),
                  if (enLigne != null) PendulesLigne(jeu: c.jeu) else AffichagePendule(cerveau: cerveau),
                  if (r.evaluationEcran && cerveau.moteur.installe && !cerveau.partie.game_over && !cerveau.aidesInterdites && enLigne == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: BarreAvantage(centipions: cerveau.leds.evaluationCp),
                    ),
                  Plateau(
                    pieces: Cerveau.plateau(cerveau.fen),
                    alertes: {
                      if (cerveau.miseEnPlaceAFaire) ...cerveau.casesEnEcart,
                      ...cerveau.arriveeNonDetectee,
                    },
                    reperes: {
                      if (cerveau.dernierDe != null) cerveau.dernierDe!,
                      if (cerveau.dernierVers != null) cerveau.dernierVers!,
                      if (r.indicePermis && cerveau.indice != null) ...[cerveau.indice!.de, cerveau.indice!.vers],
                      if (cerveau.promotionAPoser != null) cerveau.promotionAPoser!.$2,
                    },
                    retourne: (cerveau.mode == ModeJeu.contreMoteur || enLigne != null) && !cerveau.moteurAvecLesNoirs,
                    // En démonstration, on joue en touchant le plateau.
                    auToucher: c.demonstration ? (nom) => _toucherDemo(context, nom) : null,
                  ),
                  if (cerveau.erreurRobot != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(cerveau.erreurRobot!, style: const TextStyle(color: Colors.redAccent)),
                    ),
                  if (c.message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(c.message!, style: const TextStyle(color: Colors.orangeAccent)),
                    ),
                  if (enLigne != null && c.jeu.message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(c.jeu.message!, style: const TextStyle(color: Colors.orangeAccent)),
                    ),
                  ChoixPromotion(cerveau: cerveau),
                  const SizedBox(height: 10),
                  if (!fini) ...[
                    CommandeVocale(cerveau: cerveau, refus: () => c.refusDictee, jouer: c.jouerDicte),
                    const SizedBox(height: 10),
                  ],
                  if (c.executeur.enCours)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                      onPressed: c.arretUrgence,
                      icon: const Icon(Icons.stop),
                      label: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('STOP')),
                    )
                  else if (enLigne != null)
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                      if (!c.connecte)
                        FilledButton(onPressed: c.occupe ? null : c.connecter, child: const Text('Reconnecter')),
                      if (enLigne.enCours && (cerveau.enPause || !c.origineFaite))
                        OutlinedButton.icon(
                          onPressed: c.occupe || !c.connecte ? null : c.reprendre,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Reprendre'),
                        ),
                      if (zones > 0)
                        OutlinedButton(
                          onPressed: c.occupe ? null : c.zonesVidees,
                          child: Text('Pièces prises retirées ($zones)'),
                        ),
                    ])
                  else
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                      if (!c.connecte)
                        FilledButton(onPressed: c.occupe ? null : c.connecter, child: const Text('Reconnecter')),
                      OutlinedButton.icon(
                        onPressed: c.occupe || fini || !c.connecte
                            ? null
                            : cerveau.enPause
                                ? c.reprendre
                                : c.pause,
                        icon: Icon(cerveau.enPause ? Icons.play_arrow : Icons.pause),
                        label: Text(cerveau.enPause ? 'Reprendre' : 'Pause'),
                      ),
                      if (r.annulationPermise)
                        OutlinedButton.icon(
                          onPressed: c.occupe || cerveau.coups.isEmpty || cerveau.enPause || cerveau.fin != null
                              ? null
                              : c.annuler,
                          icon: const Icon(Icons.undo),
                          label: const Text('Annuler'),
                        ),
                      if (r.indicePermis && cerveau.moteur.installe)
                        OutlinedButton.icon(
                          onPressed: c.occupe || fini || cerveau.enPause || c.tourOrdinateur
                              ? null
                              : () => c.essayer(cerveau.demanderIndice),
                          icon: const Icon(Icons.lightbulb_outline),
                          label: Text(cerveau.indice == null
                              ? 'Indice'
                              : 'Indice : ${cerveau.indice!.de} → ${cerveau.indice!.vers}'),
                        ),
                      if (cerveau.mode == ModeJeu.deuxJoueurs && !fini)
                        OutlinedButton.icon(
                          onPressed: c.occupe ? null : () => _confirmerNulle(context),
                          icon: const Icon(Icons.handshake),
                          label: const Text('Nulle'),
                        ),
                      if (c.tourOrdinateur && !c.occupe && !cerveau.enPause && !cerveau.miseEnPlaceAFaire)
                        FilledButton(onPressed: c.faireJouerOrdinateur, child: const Text('Faire jouer l\'ordinateur')),
                      if (zones > 0)
                        OutlinedButton(
                          onPressed: c.occupe ? null : c.zonesVidees,
                          child: Text('Pièces prises retirées ($zones)'),
                        ),
                    ]),
                  if (enLigne != null) ...[
                    const SizedBox(height: 8),
                    CommandesLigne(
                      jeu: c.jeu,
                      apresFermeture: () {
                        c.quitter();
                        Navigator.pop(context);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(_feuille(), style: const TextStyle(color: Colors.white70)),
                ]),
              ),
            ));
          },
      );

  String _feuille() => [
        for (var i = 0; i < cerveau.coups.length; i += 2)
          '${i ~/ 2 + 1}. ${cerveau.coups[i]}${i + 1 < cerveau.coups.length ? ' ${cerveau.coups[i + 1]}' : ''}'
      ].join('   ');

  /// Démonstration : toucher une case de départ, puis choisir le coup ; la pièce simulée est déplacée.
  Future<void> _toucherDemo(BuildContext context, String de) async {
    if (c.occupe || cerveau.enPause || c.tourOrdinateur) return;
    final admis = cerveau.coupMainAdmis;
    final coups = cerveau.coupsLegaux().where((x) => x.de == de && (admis == null || admis(x))).toList();
    if (coups.isEmpty) return;
    final choix = await showModalBottomSheet<CoupLegal>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(children: [
          for (final x in coups)
            Padding(
              padding: const EdgeInsets.all(6),
              child: ActionChip(label: Text(x.san), onPressed: () => Navigator.pop(context, x)),
            ),
        ]),
      ),
    );
    if (choix != null) jouerSurSimule(c, choix);
  }
}
