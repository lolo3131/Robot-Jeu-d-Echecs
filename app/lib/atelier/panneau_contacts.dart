import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../commun/grille.dart';
import 'liaison.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Micro-rupteurs de fin de course X− et Y− : état en direct (FDC? et BRUT? sondés
/// toutes les 300 ms), niveau brut des broches, nombre d'appuis, chronologie des
/// 60 dernières secondes et position des contacts vue du joueur (moteurs à gauche).
class PanneauContacts extends StatefulWidget {
  const PanneauContacts({super.key, required this.liaison});

  final Liaison liaison;

  @override
  State<PanneauContacts> createState() => _PanneauContactsState();
}

class _Contact {
  _Contact(this.nom, this.axe, this.broche, this.emplacement);

  final String nom, axe;
  final int broche;
  final String emplacement; // vu du joueur, d'après le montage du 14/12/2026
  bool? declenche;
  int? brut;
  int appuis = 0;
  DateTime? depuis; // dernier changement d'état
  bool vuDeclenche = false;
}

class _PanneauContactsState extends State<PanneauContacts> {
  static const _sondageMs = 300;
  static const _memoire = 200; // 200 × 300 ms = 60 s

  final _x = _Contact('X−', 'X', 27, 'côté fond (loin du joueur)');
  final _y = _Contact('Y−', 'Y', 14, 'côté gauche (côté moteurs)');
  final List<(bool?, bool?)> _courbe = [];
  late final DateTime _ouverture = DateTime.now();
  Timer? _minuterie;
  bool _enVol = false;

  Liaison get liaison => widget.liaison;

  bool get _connecte => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;

  @override
  void initState() {
    super.initState();
    liaison.silenceContacts = true;
    liaison.addListener(_surLiaison);
    _minuterie = Timer.periodic(const Duration(milliseconds: _sondageMs), (_) => _sonder());
    _sonder();
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    liaison.removeListener(_surLiaison);
    liaison.silenceContacts = false;
    super.dispose();
  }

  Future<void> _sonder() async {
    if (!_connecte || _enVol || !mounted) return;
    _enVol = true;
    try {
      await liaison.envoyer('FDC?');
      await liaison.envoyer('BRUT?');
    } catch (_) {
      // Liaison coupée entre-temps : l'écran le dit déjà.
    } finally {
      _enVol = false;
    }
    if (!mounted) return;
    setState(() {
      _courbe.add((liaison.finCourseX, liaison.finCourseY));
      if (_courbe.length > _memoire) _courbe.removeAt(0);
    });
  }

  void _suivre(_Contact c, bool? declenche, int? brut) {
    c.brut = brut;
    if (declenche == null) return;
    if (c.declenche != declenche) {
      if (c.declenche != null || declenche) c.depuis = DateTime.now();
      if (declenche) {
        c.appuis++;
        c.vuDeclenche = true;
      }
    }
    c.declenche = declenche;
  }

  void _surLiaison() {
    if (!mounted) return;
    setState(() {
      _suivre(_x, liaison.finCourseX, liaison.brutX);
      _suivre(_y, liaison.finCourseY, liaison.brutY);
    });
  }

  void _remettreAZero() => setState(() {
        for (final c in [_x, _y]) {
          c.appuis = 0;
          c.vuDeclenche = false;
          c.depuis = null;
        }
        _courbe.clear();
      });

  /// Phrase de diagnostic d'après ce qui a été vu depuis l'ouverture de la page.
  String _diagnostic() {
    if (!_connecte) return 'Pas d\'échiquier connecté (module Liaison).';
    final h = liaison.finCourseHeure;
    if (h == null || DateTime.now().difference(h).inSeconds > 3) {
      return 'Pas de réponse de l\'échiquier à FDC? : firmware trop ancien (il faut la 0.1.7 ou plus) ou liaison saturée.';
    }
    if (_x.declenche == true && _y.declenche == true) {
      return 'Les deux contacts sont déclenchés : chariot en butée sur les deux, ou court-circuit vers la masse.';
    }
    if (_x.vuDeclenche && _y.vuDeclenche) return 'Les deux contacts répondent.';
    final attente = DateTime.now().difference(_ouverture).inSeconds;
    if (!_x.vuDeclenche && !_y.vuDeclenche) {
      return attente < 10
          ? 'Appuyer à la main sur chaque contact.'
          : 'Aucun appui vu depuis l\'ouverture de la page. Si les contacts cliquent mais que rien ne bouge ici : '
              'masse commune, fil ou connecteur (les deux lisent « repos » dès qu\'un fil est coupé).';
    }
    final manque = _x.vuDeclenche ? _y : _x;
    return '${manque.nom} jamais vu déclenché : vérifier son fil, sa broche GPIO ${manque.broche} et le contact lui-même.';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(children: [
        const Text('Micro-rupteurs', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(_diagnostic(), style: const TextStyle(color: C.texteFaible)),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _Carte(contact: _x)),
          const SizedBox(width: 16),
          Expanded(child: _Carte(contact: _y)),
        ]),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 300,
            height: 300,
            child: CustomPaint(
              painter: _PeintreSchema(
                x: _x.declenche,
                y: _y.declenche,
                chariot: liaison.xRecu == null || liaison.yRecu == null ? null : (liaison.xRecu!, liaison.yRecu!),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('60 dernières secondes', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: CustomPaint(size: const Size(double.infinity, 64), painter: _PeintreCourbe(List.of(_courbe))),
              ),
              const SizedBox(height: 4),
              const Text('Rouge = déclenché, gris = repos, vide = pas de réponse.',
                  style: TextStyle(fontSize: 11, color: C.texteFaible)),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: _remettreAZero, child: const Text('Remettre à zéro')),
              const SizedBox(height: 16),
              const Text(
                  'Contacts câblés en C + NO : au repos la broche est tirée à 1 ; un appui la relie à la masse (0). '
                  'Un fil coupé se lit comme « repos » : seul un appui vu ici prouve que le câblage est bon.',
                  style: TextStyle(fontSize: 12, color: C.texteFaible)),
            ]),
          ),
        ]),
      ]),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.contact});

  final _Contact contact;

  @override
  Widget build(BuildContext context) {
    final etat = contact.declenche;
    final couleur = etat == null ? C.bord : (etat ? C.ecart : const Color(0xFF3A3A3A));
    final depuis = contact.depuis;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: etat == true ? C.ecart : C.bord, width: etat == true ? 2 : 1),
      ),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: couleur,
            border: Border.all(color: Colors.white54),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${contact.nom}  ·  ${etat == null ? '—' : (etat ? 'DÉCLENCHÉ' : 'repos')}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Axe ${contact.axe}, ${contact.emplacement}',
                style: const TextStyle(fontSize: 12, color: C.texteFaible)),
            Text(
                'Broche GPIO ${contact.broche} : niveau ${contact.brut ?? '—'}'
                '${contact.brut == null ? '' : (contact.brut == 1 ? ' (haut)' : ' (bas, masse)')}',
                style: const TextStyle(fontFamily: 'Menlo', fontSize: 12)),
            Text(
                'Appuis vus : ${contact.appuis}'
                '${depuis == null ? '' : '  ·  changé il y a ${DateTime.now().difference(depuis).inSeconds} s'}',
                style: const TextStyle(fontSize: 12, color: C.texteFaible)),
          ]),
        ),
      ]),
    );
  }
}

/// Plateau vu du joueur (en bas) : moteurs à gauche, contact X− côté fond, contact Y− côté gauche.
class _PeintreSchema extends CustomPainter {
  _PeintreSchema({required this.x, required this.y, required this.chariot});

  final bool? x, y;
  final Pt? chariot;

  @override
  void paint(Canvas canvas, Size size) {
    const marge = 46.0;
    final cote = size.width - 2 * marge;
    final plateau = Rect.fromLTWH(marge, 30, cote, cote);
    canvas.drawRect(plateau, Paint()..color = C.surface2);
    canvas.drawRect(
        plateau,
        Paint()
          ..color = C.bord
          ..style = PaintingStyle.stroke);
    Color teinte(bool? v) => v == true ? C.ecart : const Color(0xFF6A6A6A);
    // Contact X− : bord du fond (haut). Contact Y− : bord gauche.
    canvas.drawLine(plateau.topLeft, plateau.topRight,
        Paint()
          ..color = teinte(x)
          ..strokeWidth = 8);
    canvas.drawLine(plateau.topLeft, plateau.bottomLeft,
        Paint()
          ..color = teinte(y)
          ..strokeWidth = 8);
    // Moteurs, à gauche du joueur.
    final moteurs = Rect.fromLTWH(2, plateau.center.dy - 30, marge - 12, 60);
    canvas.drawRect(moteurs, Paint()..color = const Color(0xFF262626));
    canvas.drawRect(
        moteurs,
        Paint()
          ..color = C.bord
          ..style = PaintingStyle.stroke);
    _texte(canvas, 'moteurs', moteurs.center, 9, C.texteFaible);
    _texte(canvas, 'X− (fond)', Offset(plateau.center.dx, 14), 11, teinte(x));
    _texte(canvas, 'Y−', Offset(plateau.left + 12, plateau.center.dy - 70), 11, teinte(y));
    _texte(canvas, 'joueur', Offset(plateau.center.dx, plateau.bottom + 16), 11, C.texteFaible);
    _texte(canvas, 'a1', Offset(plateau.left + 10, plateau.bottom - 8), 9, C.texteFaible);
    _texte(canvas, 'h8', Offset(plateau.right - 10, plateau.top + 12), 9, C.texteFaible);
    // Chariot : repère joueur (u vers la colonne h, v vers la rangée 8), en mm.
    final c = chariot;
    if (c != null) {
      final (u, v) = Repere.versJoueur(c);
      final px = plateau.left + u.clamp(-40.0, 440.0) / Repere.plateau * cote;
      final py = plateau.bottom - v.clamp(-40.0, 440.0) / Repere.plateau * cote;
      canvas.drawCircle(Offset(px, py), 7, Paint()..color = const Color(0xCCD32F2F));
      canvas.drawCircle(
          Offset(px, py),
          7,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke);
    }
  }

  void _texte(Canvas canvas, String t, Offset centre, double taille, Color couleur) {
    final tp = TextPainter(
      text: TextSpan(text: tr(t), style: TextStyle(fontSize: taille, color: couleur, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PeintreSchema old) => true;
}

/// Deux bandes (X− en haut, Y− en bas) : une case par relevé.
class _PeintreCourbe extends CustomPainter {
  _PeintreCourbe(this.releves);

  final List<(bool?, bool?)> releves;

  @override
  void paint(Canvas canvas, Size size) {
    const n = _PanneauContactsState._memoire;
    final l = size.width / n;
    for (var i = 0; i < releves.length; i++) {
      final gauche = size.width - (releves.length - i) * l;
      for (final (rang, v) in [(0, releves[i].$1), (1, releves[i].$2)]) {
        if (v == null) continue;
        canvas.drawRect(Rect.fromLTWH(gauche, rang * 34.0, l + 0.5, 28),
            Paint()..color = v ? C.ecart : const Color(0xFF3A3A3A));
      }
    }
    for (final (rang, nom) in [(0, 'X−'), (1, 'Y−')]) {
      final tp = TextPainter(
        text: TextSpan(text: tr(nom), style: const TextStyle(fontSize: 10, color: C.texteFaible)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, rang * 34.0 + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _PeintreCourbe old) => true;
}
