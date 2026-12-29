import 'package:flutter/material.dart' hide Text;

import '../commun/affichage_jeu.dart';
import '../commun/bois.dart';
import '../commun/commande_vocale.dart';
import '../commun/panneau_lichess.dart';
import '../commun/panneau_reglages.dart';
import '../lichess/compte_lichess.dart';
import '../lichess/jeu_lichess.dart';
import 'cerveau.dart';
import 'executeur.dart';
import 'liaison.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

enum _Onglet { partie, enLigne, reglages, outils }

/// Fonctions 24 à 28 : partie, capteurs → coups, trajets, Stockfish, coup dicté.
class PanneauCerveau extends StatefulWidget {
  const PanneauCerveau(
      {super.key, required this.cerveau, required this.liaison, required this.executeur, required this.jeu});

  final Cerveau cerveau;
  final Liaison liaison;
  final Executeur executeur;
  final JeuLichess jeu;

  @override
  State<PanneauCerveau> createState() => _PanneauCerveauState();
}

class _PanneauCerveauState extends State<PanneauCerveau> {
  final TextEditingController _coup = TextEditingController();
  final TextEditingController _fen = TextEditingController();
  String? message;

  Cerveau get cerveau => widget.cerveau;
  JeuLichess get jeu => widget.jeu;

  @override
  void dispose() {
    jeu.quitterSalon(); // changement de module : la recherche en attente est retirée
    _coup.dispose();
    _fen.dispose();
    super.dispose();
  }

  Future<void> _faire(Future<Object?> Function() f) async {
    setState(() => message = null);
    try {
      await f();
    } catch (e) {
      setState(() => message = '$e'.replaceFirst('Bad state: ', ''));
    }
  }

  /// Onglet de droite, retenu quand on change de module puis qu'on revient.
  static _Onglet _onglet = _Onglet.partie;

  @override
  void initState() {
    super.initState();
    // Une partie en ligne en cours s'affiche dans son onglet.
    if (jeu.partieEnCours) _onglet = _Onglet.enLigne;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _onglet == _Onglet.enLigne) _ouvrirEnLigne();
    });
  }

  void _ouvrirEnLigne() {
    jeu.ouvrirSalon();
    jeu.verifier();
  }

  void _choisir(_Onglet o) {
    if (o == _onglet) return;
    final avant = _onglet;
    setState(() => _onglet = o);
    if (o == _Onglet.enLigne) _ouvrirEnLigne();
    if (avant == _Onglet.enLigne) jeu.quitterSalon();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([cerveau, widget.liaison, widget.executeur, jeu]),
      builder: (context, _) {
        final relie = widget.liaison.etat == EtatLiaison.connecte && widget.liaison.uartDisponible;
        final occupe = widget.executeur.enCours;
        // Pendant une partie en ligne, rien ne doit changer la position ni aider le joueur.
        final enLigne = jeu.partieEnCours;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: LayoutBuilder(
            builder: (context, c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _bandeau(occupe, enLigne),
              const SizedBox(height: 12),
              Expanded(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: _zonePlateau(relie, occupe)),
                  const SizedBox(width: 18),
                  SizedBox(width: (c.maxWidth * 0.36).clamp(300, 380), child: _cote(relie, occupe, enLigne)),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  // ----- Bandeau : où en est la partie, et les actions principales -----

  Widget _bandeau(bool occupe, bool enLigne) {
    final p = cerveau.partie;
    final etat = cerveau.etatCapteurs;
    final conforme = etat == 'conforme à la partie';
    final sansCapteurs = etat == '—' || etat == 'pas de capteurs reçus';
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Text('Cerveau du jeu', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(width: 4),
          _Pastille(
            couleur: cerveau.traitAuxBlancs ? Colors.white : Colors.black,
            texte: 'Trait aux ${cerveau.traitAuxBlancs ? 'blancs' : 'noirs'}',
          ),
          if (p.in_checkmate)
            const _Pastille(couleur: C.ecart, texte: 'Échec et mat')
          else if (p.game_over)
            const _Pastille(couleur: Colors.amber, texte: 'Partie nulle')
          else if (p.in_check)
            const _Pastille(couleur: C.ecart, texte: 'Échec'),
          _Pastille(
            couleur: conforme ? Colors.lightGreenAccent : sansCapteurs ? C.texteFaible : Colors.orangeAccent,
            texte: 'capteurs : $etat',
          ),
        ]),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (cerveau.partieLancee && cerveau.mode == ModeJeu.deuxJoueurs && !cerveau.terminee)
            OutlinedButton(onPressed: occupe ? null : cerveau.declarerNulle, child: const Text('Nulle par accord')),
          OutlinedButton.icon(
            onPressed: occupe || enLigne
                ? null
                : () {
                    jeu.fermerPartie();
                    cerveau.nouvellePartie();
                  },
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Nouvelle partie'),
          ),
          Tooltip(
            message: tr(cerveau.partieLancee ? 'Les LED reviennent au statut' : 'Les LED passent en mode jeu'),
            child: cerveau.partieLancee
                ? FilledButton.tonalIcon(
                    onPressed: enLigne ? null : cerveau.arreterPartie,
                    icon: const Icon(Icons.stop, size: 18),
                    label: const Text('Arrêter la partie'),
                  )
                : FilledButton.icon(
                    onPressed: enLigne ? null : cerveau.lancerPartie,
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Lancer la partie'),
                  ),
          ),
        ]),
      ],
    );
  }

  // ----- Plateau, avec dessous tout ce qui sert à jouer -----

  Widget _zonePlateau(bool relie, bool occupe) => LayoutBuilder(builder: (context, c) {
        final hauteur = c.maxHeight;
        final petit = hauteur < 460;
        final plateau = Center(
          child: AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _PeintrePartie(cerveau))),
        );
        final contenu = <Widget>[
          if (cerveau.erreurRobot != null)
            Text(cerveau.erreurRobot!, textAlign: TextAlign.center, style: const TextStyle(color: C.ecart)),
          if (cerveau.fin != null)
            Text(cerveau.fin!.texte,
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w700)),
          if (cerveau.mode == ModeJeu.enLigne) PendulesLigne(jeu: jeu) else AffichagePendule(cerveau: cerveau),
          if (cerveau.reglages.evaluationEcran && cerveau.partieLancee && !cerveau.aidesInterdites)
            BarreAvantage(centipions: cerveau.leds.evaluationCp),
          const SizedBox(height: 6),
          if (petit) SizedBox(height: c.maxWidth.clamp(200, 300), child: plateau) else Expanded(child: plateau),
          const SizedBox(height: 10),
          if (widget.executeur.etape != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('En cours : ${widget.executeur.etape}',
                  textAlign: TextAlign.center, style: const TextStyle(color: C.texteFaible)),
            ),
          if (cerveau.mode == ModeJeu.enLigne) ...[
            if (jeu.message != null && _onglet != _Onglet.enLigne)
              Text(jeu.message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.orangeAccent)),
            CommandesLigne(jeu: jeu),
            const SizedBox(height: 8),
          ],
          ChoixPromotion(cerveau: cerveau),
          _saisie(relie, occupe),
        ];
        final colonne = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: contenu);
        return Center(
          child: ConstrainedBox(
            // Pendules et saisie restent à la largeur du plateau.
            constraints: BoxConstraints(maxWidth: (hauteur - 90).clamp(520, double.infinity)),
            child: petit ? SingleChildScrollView(child: colonne) : colonne,
          ),
        );
      });

  Widget _saisie(bool relie, bool occupe) => LayoutBuilder(builder: (context, c) {
        // Plateau étroit : la dictée passe sous la saisie.
        final etroit = c.maxWidth < 470;
        final champ = Row(children: [
          Expanded(
            child: TextField(
              controller: _coup,
              decoration: InputDecoration(isDense: true, hintText: tr('Votre coup : e4, Nf3, petit roque…')),
              onSubmitted: (_) => _jouer(relie),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: occupe ? null : () => _jouer(relie), child: const Text('Jouer')),
        ]);
        final dictee = CommandeVocale(
          cerveau: cerveau,
          refus: _refusDictee,
          jouer: (coup) async {
            await cerveau.jouer(coup.san, executer: relie && cerveau.robotJoueLesCoupsDictes);
            // Contre Stockfish, il répond comme après un coup joué à la main.
            if (cerveau.partieLancee && cerveau.arriveeNonDetectee.isEmpty) cerveau.faireJouerMoteur();
          },
        );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (etroit) ...[champ, const SizedBox(height: 6), dictee] else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: champ),
              const SizedBox(width: 8),
              SizedBox(width: 190, child: dictee),
            ]),
          Row(children: [
            Checkbox(
              value: cerveau.robotJoueLesCoupsDictes,
              visualDensity: VisualDensity.compact,
              onChanged: (v) => setState(() => cerveau.robotJoueLesCoupsDictes = v ?? true),
            ),
            const Flexible(child: Text('Le robot déplace les pièces', style: TextStyle(fontSize: 13))),
          ]),
          if (message != null && _onglet != _Onglet.outils)
            Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: C.ecart)),
        ]);
      });

  // ----- Colonne de droite : un sujet à la fois -----

  Widget _cote(bool relie, bool occupe, bool enLigne) => Container(
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              for (final (o, icone, nom) in const [
                (_Onglet.partie, Icons.sports_esports, 'Partie'),
                (_Onglet.enLigne, Icons.public, 'En ligne'),
                (_Onglet.reglages, Icons.tune, 'Réglages'),
                (_Onglet.outils, Icons.build_outlined, 'Outils'),
              ])
                Expanded(
                  child: InkWell(
                    onTap: () => _choisir(o),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
                      decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(color: o == _onglet ? Colors.white : C.bord, width: o == _onglet ? 3 : 1)),
                      ),
                      child: Column(children: [
                        Icon(icone, size: 20, color: o == _onglet ? Colors.white : C.texteFaible),
                        const SizedBox(height: 3),
                        Text(nom,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: o == _onglet ? FontWeight.w800 : FontWeight.w500,
                                color: o == _onglet ? Colors.white : C.texteFaible)),
                      ]),
                    ),
                  ),
                ),
            ]),
            Expanded(
              child: ListView(
                key: ValueKey(_onglet),
                padding: const EdgeInsets.all(14),
                children: switch (_onglet) {
                  _Onglet.partie => _ongletPartie(relie, occupe, enLigne),
                  _Onglet.enLigne => [PanneauLichess(jeu: jeu, navigateur: navigateurDeBureau)],
                  _Onglet.reglages => [PanneauReglages(reglages: cerveau.reglages)],
                  _Onglet.outils => _ongletOutils(occupe, enLigne),
                },
              ),
            ),
          ]),
        ),
      );

  List<Widget> _ongletPartie(bool relie, bool occupe, bool enLigne) => [
        const _Titre('Adversaire'),
        if (enLigne) ...[
          Text('Lichess : ${jeu.partie!.adversaire}'),
          const SizedBox(height: 4),
          const Text('Les aides de Stockfish sont coupées pendant la partie en ligne.',
              style: TextStyle(fontSize: 12, color: C.texteFaible)),
        ] else if (!cerveau.moteur.installe)
          OutlinedButton(
            onPressed: () => _faire(cerveau.installerStockfish),
            child: const Text('Installer Stockfish (Homebrew)'),
          )
        else ...[
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Deux joueurs')),
              ButtonSegment(value: true, label: Text('Stockfish')),
            ],
            selected: {cerveau.mode == ModeJeu.contreMoteur},
            onSelectionChanged: (s) => setState(() => cerveau.mode = s.first ? ModeJeu.contreMoteur : ModeJeu.deuxJoueurs),
          ),
          if (cerveau.mode == ModeJeu.contreMoteur) ...[
            const SizedBox(height: 10),
            const Text('Stockfish joue', style: TextStyle(fontSize: 12, color: C.texteFaible)),
            const SizedBox(height: 4),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Les blancs')),
                ButtonSegment(value: true, label: Text('Les noirs')),
              ],
              selected: {cerveau.moteurAvecLesNoirs},
              onSelectionChanged: (s) => setState(() => cerveau.moteurAvecLesNoirs = s.first),
            ),
          ],
          const SizedBox(height: 6),
          Row(children: [
            const Text('Niveau'),
            Expanded(
              child: Slider(
                value: cerveau.niveau.toDouble(),
                min: 0,
                max: 20,
                divisions: 20,
                label: '${cerveau.niveau}',
                onChanged: (v) => setState(() => cerveau.niveau = v.round()),
              ),
            ),
            Text('${cerveau.niveau}'),
          ]),
          OutlinedButton.icon(
            onPressed: occupe ? null : () => _faire(() => cerveau.coupDuMoteur(executer: relie)),
            icon: const Icon(Icons.lightbulb_outline, size: 18),
            label: const Text('Coup de Stockfish'),
          ),
        ],
        const SizedBox(height: 18),
        const _Titre('Coups'),
        if (cerveau.coups.isEmpty)
          const Text('Aucun coup joué', style: TextStyle(color: C.texteFaible))
        else
          for (var i = 0; i < cerveau.coups.length; i += 2) _ligneCoups(i),
        if (cerveau.rangement.any((p) => p != null)) ...[
          const SizedBox(height: 18),
          const _Titre('Pièces prises'),
          OutlinedButton(
            onPressed: occupe ? null : cerveau.viderZones,
            child: const Text('Zones d\'attente vidées'),
          ),
        ],
      ];

  Widget _ligneCoups(int i) {
    const style = TextStyle(fontFamily: 'Menlo', fontSize: 13);
    return Container(
      color: (i ~/ 2).isEven ? Colors.white10 : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(children: [
        SizedBox(width: 38, child: Text('${i ~/ 2 + 1}.', style: style.copyWith(color: C.texteFaible))),
        Expanded(child: Text(cerveau.coups[i], style: style)),
        Expanded(child: Text(i + 1 < cerveau.coups.length ? cerveau.coups[i + 1] : '', style: style)),
      ]),
    );
  }

  List<Widget> _ongletOutils(bool occupe, bool enLigne) => [
        const _Titre('Charger une position'),
        TextField(
          controller: _fen,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(isDense: true, hintText: tr('FEN ou PGN à charger')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: occupe || enLigne
              ? null
              : () => _faire(() async {
                    jeu.fermerPartie();
                    final t = _fen.text.trim();
                    final ok = t.contains('/') && !t.contains('1.') ? cerveau.chargerFen(t) : cerveau.chargerPgn(t);
                    if (!ok) throw StateError('FEN ou PGN non reconnu');
                  }),
          child: const Text('Charger'),
        ),
        if (message != null)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(message!, style: const TextStyle(color: C.ecart))),
        const SizedBox(height: 18),
        const _Titre('Dernier plan du robot'),
        if (cerveau.dernierPlan.isEmpty)
          const Text('—', style: TextStyle(color: C.texteFaible))
        else
          for (final e in cerveau.dernierPlan)
            Text('• ${e.description}${e.chemin.isEmpty ? '' : ' (${e.chemin.length} points, ${e.puissance} %)'}',
                style: const TextStyle(fontSize: 12)),
      ];

  String? _refusDictee() {
    if (cerveau.terminee) return 'La partie est terminée';
    if (widget.executeur.enCours || cerveau.robotJoueBlanc != null) return 'Patientez, le robot travaille';
    final p = jeu.partie;
    if (cerveau.mode == ModeJeu.enLigne && (p == null || !p.enCours || cerveau.traitAuxBlancs != p.jeSuisBlanc)) {
      return 'Ce n\'est pas votre tour';
    }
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
      if (cerveau.mode == ModeJeu.enLigne) {
        final refus = _refusDictee();
        if (refus != null) throw StateError(refus);
      }
      await cerveau.jouer(t, executer: relie && cerveau.robotJoueLesCoupsDictes);
      _coup.clear();
    });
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

class _Pastille extends StatelessWidget {
  const _Pastille({required this.couleur, required this.texte});

  final Color couleur;
  final String texte;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: couleur, shape: BoxShape.circle, border: Border.all(color: C.texteFaible)),
          ),
          const SizedBox(width: 6),
          Flexible(child: Text(texte, style: const TextStyle(fontSize: 12))),
        ]),
      );
}

/// La partie telle que l'appli la connaît ; cadre rouge sur les cases où les
/// capteurs ne correspondent pas ; dernier coup surligné.
class _PeintrePartie extends CustomPainter {
  _PeintrePartie(this.cerveau) : super(repaint: Bois.pret);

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
        Bois.peindre(canvas, rect, f, r);
        if (nom == cerveau.dernierDe || nom == cerveau.dernierVers) {
          canvas.drawRect(rect, Paint()..color = const Color(0x66FFD54F));
        }
        final p = plateau[nom];
        if (p != null) Bois.peindrePiece(canvas, p, rect.center, cote * 0.75);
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
