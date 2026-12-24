import 'package:flutter/material.dart' hide Text;

import '../commun/affichage_jeu.dart';
import '../commun/commande_vocale.dart';
import '../commun/panneau_reglages.dart';
import 'cerveau.dart';
import 'executeur.dart';
import 'liaison.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Fonctions 24 à 28 : partie, capteurs → coups, trajets, Stockfish, coup dicté.
class PanneauCerveau extends StatefulWidget {
  const PanneauCerveau({super.key, required this.cerveau, required this.liaison, required this.executeur});

  final Cerveau cerveau;
  final Liaison liaison;
  final Executeur executeur;

  @override
  State<PanneauCerveau> createState() => _PanneauCerveauState();
}

class _PanneauCerveauState extends State<PanneauCerveau> {
  final TextEditingController _coup = TextEditingController();
  final TextEditingController _fen = TextEditingController();
  String? message;

  Cerveau get cerveau => widget.cerveau;

  Future<void> _faire(Future<Object?> Function() f) async {
    setState(() => message = null);
    try {
      await f();
    } catch (e) {
      setState(() => message = '$e'.replaceFirst('Bad state: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([cerveau, widget.liaison, widget.executeur]),
      builder: (context, _) {
        final relie = widget.liaison.etat == EtatLiaison.connecte && widget.liaison.uartDisponible;
        final occupe = widget.executeur.enCours;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Cerveau du jeu', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  '${tr('Trait aux ${cerveau.traitAuxBlancs ? 'blancs' : 'noirs'}')}'
                  '${tr(cerveau.partie.in_checkmate ? ' — échec et mat' : cerveau.partie.in_check ? ' — échec' : '')}'
                  '${tr(cerveau.partie.game_over && !cerveau.partie.in_checkmate ? ' — partie nulle' : '')}'
                  '   ·   ${tr('capteurs : ${cerveau.etatCapteurs}')}',
                  style: const TextStyle(color: C.texteFaible),
                ),
                if (cerveau.erreurRobot != null)
                  Text(cerveau.erreurRobot!, style: const TextStyle(color: Colors.redAccent)),
                if (cerveau.fin != null) Text(cerveau.fin!.texte, style: const TextStyle(color: Colors.amber)),
                const SizedBox(height: 10),
                AffichagePendule(cerveau: cerveau),
                if (cerveau.reglages.evaluationEcran && cerveau.partieLancee)
                  BarreAvantage(centipions: cerveau.leds.evaluationCp),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(painter: _PeintrePartie(cerveau)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 20),
            SizedBox(
              width: 340,
              child: ListView(children: [
                const _Titre('Partie'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(onPressed: occupe ? null : cerveau.nouvellePartie, child: const Text('Nouvelle partie')),
                  OutlinedButton(
                    onPressed: occupe || cerveau.rangement.every((p) => p == null) ? null : cerveau.viderZones,
                    child: const Text('Zones d\'attente vidées'),
                  ),
                ]),
                const SizedBox(height: 8),
                cerveau.partieLancee
                    ? FilledButton.tonal(onPressed: cerveau.arreterPartie, child: const Text('Arrêter la partie (LED au statut)'))
                    : FilledButton(onPressed: cerveau.lancerPartie, child: const Text('Lancer la partie (LED de jeu)')),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Réglages de jeu'),
                  subtitle: Text(cerveau.reglages.resumeCadence),
                  children: [PanneauReglages(reglages: cerveau.reglages)],
                ),
                if (cerveau.partieLancee && cerveau.mode == ModeJeu.deuxJoueurs && !cerveau.terminee)
                  OutlinedButton(onPressed: occupe ? null : cerveau.declarerNulle, child: const Text('Nulle par accord')),
                const SizedBox(height: 8),
                TextField(
                  controller: _fen,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(isDense: true, hintText: tr('FEN ou PGN à charger')),
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  onPressed: occupe
                      ? null
                      : () => _faire(() async {
                            final t = _fen.text.trim();
                            final ok = t.contains('/') && !t.contains('1.') ? cerveau.chargerFen(t) : cerveau.chargerPgn(t);
                            if (!ok) throw StateError('FEN ou PGN non reconnu');
                          }),
                  child: const Text('Charger'),
                ),
                const SizedBox(height: 16),
                const _Titre('Jouer un coup'),
                const Text('« e4 », « Nf3 », « g1f3 », « cavalier en f trois », « petit roque »…',
                    style: TextStyle(fontSize: 12, color: C.texteFaible)),
                const SizedBox(height: 6),
                TextField(
                  controller: _coup,
                  decoration: InputDecoration(isDense: true, hintText: tr('coup')),
                  onSubmitted: (_) => _jouer(relie),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: cerveau.robotJoueLesCoupsDictes,
                  onChanged: (v) {
                    cerveau.robotJoueLesCoupsDictes = v ?? true;
                    setState(() {});
                  },
                  title: const Text('Le robot déplace les pièces'),
                ),
                FilledButton(onPressed: occupe ? null : () => _jouer(relie), child: const Text('Jouer')),
                const SizedBox(height: 8),
                CommandeVocale(
                  cerveau: cerveau,
                  refus: _refusDictee,
                  jouer: (coup) async {
                    await cerveau.jouer(coup.san, executer: relie && cerveau.robotJoueLesCoupsDictes);
                    // Contre Stockfish, il répond comme après un coup joué à la main.
                    if (cerveau.partieLancee && cerveau.arriveeNonDetectee.isEmpty) cerveau.faireJouerMoteur();
                  },
                ),
                const SizedBox(height: 16),
                const _Titre('Stockfish'),
                if (!cerveau.moteur.installe)
                  OutlinedButton(
                    onPressed: () => _faire(cerveau.installerStockfish),
                    child: const Text('Installer Stockfish (Homebrew)'),
                  )
                else ...[
                  Row(children: [
                    const Text('Niveau'),
                    Expanded(
                      child: Slider(
                        value: cerveau.niveau.toDouble(),
                        min: 0,
                        max: 20,
                        divisions: 20,
                        label: '${cerveau.niveau}',
                        onChanged: (v) {
                          cerveau.niveau = v.round();
                          setState(() {});
                        },
                      ),
                    ),
                    Text('${cerveau.niveau}'),
                  ]),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: cerveau.mode == ModeJeu.contreMoteur,
                    onChanged: (v) {
                      cerveau.mode = v ? ModeJeu.contreMoteur : ModeJeu.deuxJoueurs;
                      setState(() {});
                    },
                    title: Text('Stockfish joue les ${cerveau.moteurAvecLesNoirs ? 'noirs' : 'blancs'}'),
                  ),
                  Wrap(spacing: 8, children: [
                    OutlinedButton(
                      onPressed: () {
                        cerveau.moteurAvecLesNoirs = !cerveau.moteurAvecLesNoirs;
                        setState(() {});
                      },
                      child: const Text('Changer de couleur'),
                    ),
                    FilledButton(
                      onPressed: occupe ? null : () => _faire(() => cerveau.coupDuMoteur(executer: relie)),
                      child: const Text('Coup de Stockfish'),
                    ),
                  ]),
                ],
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(message!, style: const TextStyle(color: C.ecart)),
                  ),
                const SizedBox(height: 16),
                const _Titre('Coups'),
                Text(_partieTexte(cerveau.coups), style: const TextStyle(fontFamily: 'Menlo', fontSize: 12)),
                const SizedBox(height: 16),
                const _Titre('Dernier plan du robot'),
                if (cerveau.dernierPlan.isEmpty)
                  const Text('—', style: TextStyle(color: C.texteFaible))
                else
                  for (final e in cerveau.dernierPlan)
                    Text('• ${e.description}${e.chemin.isEmpty ? '' : ' (${e.chemin.length} points, ${e.puissance} %)'}',
                        style: const TextStyle(fontSize: 12)),
                if (widget.executeur.etape != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('En cours : ${widget.executeur.etape}', style: const TextStyle(color: C.texteFaible)),
                  ),
              ]),
            ),
          ]),
        );
      },
    );
  }

  String? _refusDictee() {
    if (cerveau.terminee) return 'La partie est terminée';
    if (widget.executeur.enCours || cerveau.robotJoueBlanc != null) return 'Patientez, le robot travaille';
    if (cerveau.partieLancee) {
      if (cerveau.mode == ModeJeu.contreMoteur && cerveau.traitAuxBlancs != cerveau.moteurAvecLesNoirs) {
        return 'Ce n\'est pas votre tour';
      }
      if (cerveau.miseEnPlaceAFaire || cerveau.casesEnEcart.isNotEmpty) {
        return 'Plateau non conforme : ${cerveau.casesEnEcart.join(', ')}';
      }
    }
    return null;
  }

  void _jouer(bool relie) {
    final t = _coup.text.trim();
    if (t.isEmpty) return;
    _faire(() async {
      await cerveau.jouer(t, executer: relie && cerveau.robotJoueLesCoupsDictes);
      _coup.clear();
    });
  }

  static String _partieTexte(List<String> coups) {
    if (coups.isEmpty) return '—';
    final b = StringBuffer();
    for (var i = 0; i < coups.length; i += 2) {
      b.write('${i ~/ 2 + 1}. ${coups[i]}${i + 1 < coups.length ? ' ${coups[i + 1]}' : ''}  ');
    }
    return b.toString();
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

/// La partie telle que l'appli la connaît ; cadre rouge sur les cases où les
/// capteurs ne correspondent pas ; dernier coup surligné.
class _PeintrePartie extends CustomPainter {
  _PeintrePartie(this.cerveau);

  final Cerveau cerveau;

  @override
  void paint(Canvas canvas, Size size) {
    final marge = size.width * 0.05;
    final cote = (size.width - marge) / 8;
    final plateau = Cerveau.plateau(cerveau.fen);
    for (var r = 0; r < 8; r++) {
      for (var f = 0; f < 8; f++) {
        final nom = '${'abcdefgh'[f]}${r + 1}';
        final rect = Rect.fromLTWH(marge + f * cote, (7 - r) * cote, cote, cote);
        canvas.drawRect(rect, Paint()..color = (f + r).isEven ? const Color(0xFF8C8C8C) : const Color(0xFFD9D9D9));
        if (nom == cerveau.dernierDe || nom == cerveau.dernierVers) {
          canvas.drawRect(rect, Paint()..color = const Color(0x559EC9FF));
        }
        final p = plateau[nom];
        if (p != null) {
          final tp = TextPainter(
            text: TextSpan(text: glyphe(p), style: TextStyle(fontSize: cote * 0.75, color: Colors.black, height: 1)),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
        }
        if (cerveau.casesEnEcart.contains(nom)) {
          canvas.drawRect(
              rect.deflate(2),
              Paint()
                ..color = C.ecart
                ..style = PaintingStyle.stroke
                ..strokeWidth = 4);
        }
      }
    }
    for (var i = 0; i < 8; i++) {
      _texte(canvas, 'abcdefgh'[i], Offset(marge + (i + 0.5) * cote, 8 * cote + marge * 0.5), marge * 0.6);
      _texte(canvas, '${i + 1}', Offset(marge * 0.5, (7 - i + 0.5) * cote), marge * 0.6);
    }
  }

  void _texte(Canvas canvas, String t, Offset centre, double taille) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: taille, color: C.texteFaible)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
