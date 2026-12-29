import 'package:flutter/material.dart' hide Text;

import '../commun/bois.dart';
import '../commun/grille.dart';
import 'liaison.dart';
import 'simulateur.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

enum ModeClic { poser, retirer, deplacer, chariot }

/// Fonctions 6, 7 et cases simulées : l'ESP32 virtuel, la vue du plateau,
/// les pièces qu'on pose à la main et les capteurs tels que l'appli les reçoit.
class PanneauSimule extends StatefulWidget {
  const PanneauSimule({super.key, required this.liaison});

  final Liaison liaison;

  @override
  State<PanneauSimule> createState() => _PanneauSimuleState();
}

class _PanneauSimuleState extends State<PanneauSimule> {
  ModeClic mode = ModeClic.poser;
  String pieceChoisie = 'P';
  String? caseDepart;

  Liaison get liaison => widget.liaison;
  SimulateurEsp32 get sim => liaison.simulateur;
  bool get surSimule =>
      liaison.etat == EtatLiaison.connecte && (liaison.appareil?.simule ?? false);

  Future<void> _envoyer(String ligne) async {
    try {
      await liaison.envoyer(ligne);
    } catch (_) {
      // L'erreur est déjà dans le journal.
    }
  }

  void _clic(double xMm, double yMm) {
    final nom = Geometrie.caseEn(xMm, yMm);
    switch (mode) {
      case ModeClic.poser:
        if (nom != null) sim.poser(pieceChoisie, nom);
      case ModeClic.retirer:
        if (nom != null) sim.retirer(nom);
      case ModeClic.deplacer:
        if (nom == null) return;
        if (caseDepart == null) {
          if (sim.pieceSur(nom) != null) setState(() => caseDepart = nom);
        } else {
          final p = sim.pieceSur(caseDepart!);
          if (p != null && nom != caseDepart) {
            sim.retirer(nom);
            sim.retirer(caseDepart!);
            sim.poser(p.symbole, nom);
          }
          setState(() => caseDepart = null);
        }
      case ModeClic.chariot:
        if (!surSimule) return;
        final c = nom == null ? null : Geometrie.centre(nom);
        final cx = c?.$1 ?? xMm;
        final cy = c?.$2 ?? yMm;
        _envoyer('MOVE ${cx.toStringAsFixed(1)} ${cy.toStringAsFixed(1)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([sim, liaison]),
      builder: (context, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Échiquier simulé',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: LayoutBuilder(builder: (context, contraintes) {
                      final vue = _Vue(contraintes.biggest);
                      return GestureDetector(
                        onTapDown: (d) {
                          final (x, y) = vue.versMm(d.localPosition);
                          _clic(x, y);
                        },
                        child: CustomPaint(
                          size: contraintes.biggest,
                          painter: _PeintrePlateau(
                            vue: vue,
                            sim: sim,
                            casesRecues: surSimule ? liaison.casesRecues : null,
                            caseDepart: caseDepart,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Petit carré dans le coin d\'une case : capteur tel que l\'appli le reçoit '
                    '(plein = fermé). Cadre épais : désaccord entre le plateau et ce que reçoit l\'appli.',
                    style: TextStyle(fontSize: 11, color: C.texteFaible),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            SizedBox(width: 300, child: _commandes()),
          ],
        ),
      ),
    );
  }

  Widget _commandes() {
    const symboles = ['K', 'Q', 'R', 'B', 'N', 'P', 'k', 'q', 'r', 'b', 'n', 'p'];
    final recu = liaison.casesHexRecu;
    final accord = recu == null ? null : recu == sim.casesHex;
    return ListView(
      children: [
        const _Titre('Liaison'),
        if (!surSimule)
          FilledButton.icon(
            onPressed: () => liaison.connecter(Liaison.idSimule),
            icon: const Icon(Icons.link),
            label: const Text('Se connecter au simulé'),
          )
        else
          const Text('Connecté à l\'ESP32 simulé (même protocole que le vrai).'),
        const SizedBox(height: 16),
        const _Titre('Plateau, comme un joueur'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(onPressed: sim.positionDeDepart, child: const Text('Position de départ')),
          OutlinedButton(onPressed: sim.vider, child: const Text('Vider')),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in ModeClic.values)
            ChoiceChip(
              label: Text(switch (m) {
                ModeClic.poser => 'Poser',
                ModeClic.retirer => 'Retirer',
                ModeClic.deplacer => 'Déplacer',
                ModeClic.chariot => 'Envoyer le chariot',
              }),
              selected: mode == m,
              onSelected: (_) => setState(() {
                mode = m;
                caseDepart = null;
              }),
            ),
        ]),
        if (mode == ModeClic.poser) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final s in symboles)
              ChoiceChip(
                label: Text(PieceSim(s, 0, 0).glyphe, style: const TextStyle(fontSize: 20)),
                selected: pieceChoisie == s,
                onSelected: (_) => setState(() => pieceChoisie = s),
              ),
          ]),
        ],
        const SizedBox(height: 16),
        const _Titre('Ordres à l\'ESP32 simulé'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final cmd in ['HOME', 'MAG 100', 'MAG 0', 'CASES?', 'POS?', 'STOP'])
            OutlinedButton(
              onPressed: surSimule ? () => _envoyer(cmd) : null,
              child: Text(cmd),
            ),
        ]),
        const SizedBox(height: 16),
        const _Titre('Vérité du simulateur'),
        _ligne('Chariot', '${sim.x.toStringAsFixed(1)} ; ${sim.y.toStringAsFixed(1)} mm'),
        _ligne('Origine faite', sim.origineFaite ? 'oui' : 'non'),
        _ligne('Électroaimant', '${sim.aimant} %'),
        _ligne('Pièce portée', sim.portee?.glyphe ?? '—'),
        _ligne('Pièces', '${sim.pieces.length}'),
        _ligne('Capteurs', sim.casesHex),
        const SizedBox(height: 12),
        const _Titre('Vu par l\'appli'),
        _ligne('Capteurs reçus', recu ?? '—'),
        _ligne('Chariot reçu',
            liaison.xRecu == null ? '—' : '${liaison.xRecu} ; ${liaison.yRecu} mm'),
        _ligne('Concordance', accord == null ? '—' : (accord ? 'OK' : 'ÉCART')),
      ],
    );
  }

  Widget _ligne(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(width: 110, child: Text(a, style: const TextStyle(color: C.texteFaible))),
          Expanded(
            child: Text(b,
                style: const TextStyle(fontFamily: 'Menlo', fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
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

/// Conversion mm ↔ pixels, vu du joueur des Blancs (moteurs à sa gauche) : le plateau
/// et les deux zones d'attente tiennent dans la zone. (x, y) = mm machine ;
/// (u, v) = mm joueur, u vers la colonne h, v vers la rangée 8.
class _Vue {
  _Vue(Size taille) {
    const marge = 18.0;
    const largeurMm = Repere.plateau + 2 * Repere.cote + 2 * marge;
    const hauteurMm = Repere.plateau + 2 * marge;
    echelle = (taille.width / largeurMm) < (taille.height / hauteurMm)
        ? taille.width / largeurMm
        : taille.height / hauteurMm;
    final l = largeurMm * echelle, h = hauteurMm * echelle;
    origine = Offset((taille.width - l) / 2 + (marge + Repere.cote) * echelle,
        (taille.height - h) / 2 + (marge + Repere.plateau) * echelle);
  }

  late final double echelle;
  late final Offset origine;

  Offset joueurPx(double u, double v) => Offset(origine.dx + u * echelle, origine.dy - v * echelle);

  Offset versPx(double x, double y) {
    final (u, v) = Repere.versJoueur((x, y));
    return joueurPx(u, v);
  }

  (double, double) versMm(Offset p) =>
      Repere.versMachine(((p.dx - origine.dx) / echelle, (origine.dy - p.dy) / echelle));

  /// Carré donné par son coin (u, v) côté joueur.
  Rect carre(double u, double v, double cote) =>
      Rect.fromPoints(joueurPx(u, v), joueurPx(u + cote, v + cote));
}

class _PeintrePlateau extends CustomPainter {
  _PeintrePlateau({
    required this.vue,
    required this.sim,
    required this.casesRecues,
    required this.caseDepart,
  }) : super(repaint: Bois.pret);

  final _Vue vue;
  final SimulateurEsp32 sim;
  final List<bool>? casesRecues;
  final String? caseDepart;

  @override
  void paint(Canvas canvas, Size size) {
    const c = Geometrie.cote;
    final rangement = Paint()..color = C.surface2;
    final trait = Paint()
      ..color = C.bord
      ..style = PaintingStyle.stroke;

    // Zones d'attente des pièces prises, à gauche et à droite.
    for (final u in [-c, 8 * c]) {
      for (var r = 0; r < 8; r++) {
        final rect = vue.carre(u, r * c, c).deflate(2);
        canvas.drawRect(rect, rangement);
        canvas.drawRect(rect, trait);
      }
    }

    final verite = sim.capteurs;
    for (var r = 0; r < 8; r++) {
      for (var f = 0; f < 8; f++) {
        final rect = vue.carre(f * c, r * c, c);
        Bois.peindre(canvas, rect, f, r);
        final i = r * 8 + f;
        final recues = casesRecues;
        if (recues != null) {
          final cote = rect.width * 0.16;
          final temoin = Rect.fromLTWH(rect.left + 3, rect.top + 3, cote, cote);
          canvas.drawRect(
              temoin,
              Paint()
                ..color = Colors.black
                ..style = recues[i] ? PaintingStyle.fill : PaintingStyle.stroke
                ..strokeWidth = 1);
          if (recues[i] != verite[i]) {
            canvas.drawRect(
                rect.deflate(2),
                Paint()
                  ..color = C.ecart
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 4);
          }
        }
        if (caseDepart == '${Geometrie.colonnes[f]}${r + 1}') {
          canvas.drawRect(
              rect.deflate(3),
              Paint()
                ..color = Colors.black
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3);
        }
      }
    }
    canvas.drawRect(vue.carre(0, 0, 8 * c),
        Paint()
          ..color = C.texteFaible
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Lettres et chiffres.
    for (var f = 0; f < 8; f++) {
      _texte(canvas, Geometrie.colonnes[f], vue.joueurPx(c / 2 + f * c, -9), 12, C.texteFaible);
    }
    for (var r = 0; r < 8; r++) {
      _texte(canvas, '${r + 1}', vue.joueurPx(-c - 9, c / 2 + r * c), 12, C.texteFaible);
    }

    // Pièces.
    for (final p in sim.pieces) {
      final surPlateau = Geometrie.caseEn(p.x, p.y) != null;
      final taille = c * 0.72 * vue.echelle;
      if (surPlateau) {
        Bois.peindrePiece(canvas, p.symbole, vue.versPx(p.x, p.y), taille);
      } else {
        _texte(canvas, p.glyphe, vue.versPx(p.x, p.y), taille, C.texte);
      }
    }

    // Chariot et électroaimant (vus par transparence sous le plateau).
    final centre = vue.versPx(sim.x, sim.y);
    final rayon = 13 * vue.echelle;
    canvas.drawCircle(
        centre,
        rayon,
        Paint()
          ..color = sim.aimant >= SimulateurEsp32.seuilPrise
              ? const Color(0xCC000000)
              : const Color(0x33FFFFFF));
    canvas.drawCircle(
        centre,
        rayon,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    canvas.drawCircle(
        centre,
        rayon,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    final viseur = Paint()
      ..color = const Color(0xFF7A7A7A)
      ..strokeWidth = 1.5;
    canvas.drawLine(centre.translate(-rayon * 1.6, 0), centre.translate(rayon * 1.6, 0), viseur);
    canvas.drawLine(centre.translate(0, -rayon * 1.6), centre.translate(0, rayon * 1.6), viseur);
  }

  void _texte(Canvas canvas, String t, Offset centre, double taille, Color couleur) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: taille, color: couleur, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PeintrePlateau old) => true;
}
