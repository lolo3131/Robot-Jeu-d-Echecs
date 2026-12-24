import 'package:flutter/material.dart' hide Text;

import 'cerveau.dart';
import 'executeur.dart';
import 'itineraire.dart';
import 'liaison.dart';
import 'portique.dart';
import 'profil.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Fonctions 14 à 19 : déplacement manuel, aller à une case, vitesse,
/// calibration de la grille, répétabilité, trajectoire prévue et réelle.
class PanneauMouvement extends StatefulWidget {
  const PanneauMouvement({
    super.key,
    required this.liaison,
    required this.executeur,
    required this.profil,
    required this.cerveau,
    required this.essai,
  });

  final Liaison liaison;
  final Executeur executeur;
  final Profil profil;
  final Cerveau cerveau;
  final EssaiItineraire essai;

  @override
  State<PanneauMouvement> createState() => _PanneauMouvementState();
}

/// Répétabilité : N allers-retours a1 ↔ h8, durée moyenne d'un trajet.
Future<Map<String, Object?>> testRepetabilite(Executeur ex, Profil profil, int n) =>
    ex.sequence('Répétabilité ($n allers-retours)', () async {
      final a = profil.centreCase('a1')!, b = profil.centreCase('h8')!;
      await ex.allerA(a.$1, a.$2);
      final durees = <double>[];
      for (var i = 0; i < n; i++) {
        ex.suivant('Aller-retour ${i + 1}/$n');
        final chrono = Stopwatch()..start();
        await ex.allerA(b.$1, b.$2);
        await ex.allerA(a.$1, a.$2);
        durees.add(chrono.elapsedMilliseconds / 2000);
      }
      final ecartX = (ex.liaison.xRecu ?? a.$1) - a.$1, ecartY = (ex.liaison.yRecu ?? a.$2) - a.$2;
      final moyenne = durees.reduce((x, y) => x + y) / durees.length;
      ex.journal.info('Répétabilité : trajet a1-h8 en ${moyenne.toStringAsFixed(2)} s en moyenne ; '
          'écart final ${ecartX.toStringAsFixed(2)} ; ${ecartY.toStringAsFixed(2)} mm '
          '(la vraie dérive se mesurera sur les fins de course avec le firmware 0.2)');
      return {
        'trajet_moyen_s': double.parse(moyenne.toStringAsFixed(3)),
        'ecart_final_mm': [ecartX, ecartY],
      };
    });

class _PanneauMouvementState extends State<PanneauMouvement> {
  double pas = 10;
  final TextEditingController _case = TextEditingController(text: 'e4');
  int nombreAllers = 5;
  String? _depart; // case d'une pièce prise par clic long, en attente de l'arrivée

  EssaiItineraire get essai => widget.essai;

  Liaison get liaison => widget.liaison;
  Executeur get ex => widget.executeur;
  Profil get profil => widget.profil;

  void _essayer(Future<Object?> Function() f) {
    f().catchError((Object _) => null);
  }

  /// Pas vu du joueur : vers la droite, vers le fond.
  void _pas(double droite, double fond) {
    final x = liaison.xRecu, y = liaison.yRecu;
    if (x == null || y == null) return;
    final (dx, dy) = Repere.deplacement(droite, fond);
    _essayer(() => ex.allerA(x + dx, y + dy));
  }

  void _allerCase(String c) {
    final p = profil.centreCase(c);
    if (p != null) _essayer(() => ex.allerA(p.$1, p.$2));
  }

  /// Clic sur l'échiquier : va sur la case, ou y dépose la pièce prise par clic long.
  void _clicCase(String c) {
    final de = _depart;
    if (de == null) return _allerCase(c);
    setState(() => _depart = null);
    if (de != c) _essayer(() => _deplacerPiece(de, c));
  }

  Future<void> _deplacerPiece(String de, String vers) async {
    try {
      if (essai.occupees.contains(vers)) throw StateError('$vers est occupée');
      final chemin = essai.calculer(de, vers);
      await ex.sequence('Pièce $de → $vers', () async {
        await ex.aimant(0); // aimant éteint pour aller chercher la pièce
        await ex.deplacerPiece(chemin, profil.prise);
      });
      essai.deplacee(de, vers);
    } catch (e) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([liaison, ex, profil, widget.cerveau, essai]),
      builder: (context, _) {
        final connecte = liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;
        final libre = connecte && !ex.enCours;
        final puissance = Portique.puissanceActuelle(liaison);
        final allume = connecte && puissance > 0;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 360,
                child: ListView(children: [
                  const Text('Mouvement', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                      connecte
                          ? 'Chariot : ${liaison.xRecu?.toStringAsFixed(1) ?? '?'} ; ${liaison.yRecu?.toStringAsFixed(1) ?? '?'} mm'
                              '${ex.etape == null ? '' : '\n${ex.etape}'}'
                          : 'Pas d\'échiquier connecté (module Liaison ou Échiquier simulé).',
                      style: const TextStyle(color: C.texteFaible)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton(
                        onPressed: libre ? () => _essayer(() => ex.sequence('Origine', ex.home)) : null,
                        child: const Text('HOME')),
                    FilledButton.tonal(
                        onPressed: libre ? () => _essayer(ex.ranger) : null, child: const Text('Rangement')),
                    OutlinedButton(onPressed: connecte ? ex.arreter : null, child: const Text('STOP')),
                  ]),
                  const SizedBox(height: 16),
                  const _Titre('Électroaimant'),
                  Row(children: [
                    Switch(
                      value: allume,
                      // Éteindre reste toujours possible, même pendant une séquence.
                      onChanged: connecte && (allume || !ex.enCours)
                          ? (v) => _essayer(() => ex.aimant(v ? profil.prise : 0))
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Text(allume ? 'ON' : 'OFF', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ]),
                  if (allume)
                    Text('Appliqué : $puissance %\nPrise ${profil.prise} %   ·   Maintien ${profil.maintien} %',
                        style: const TextStyle(fontFamily: 'Menlo', fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Switch(
                      value: profil.profilVitesse,
                      onChanged: (v) {
                        profil.profilVitesse = v;
                        profil.sauver();
                      },
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Profil de vitesse de la pièce : départ en douceur, vitesse selon la ligne, '
                          'virages ralentis selon l\'angle',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                  Text(
                      profil.profilVitesse
                          ? 'Pièce déplacée : prise ${profil.prise} %, maintien ${profil.maintien} %, '
                              'jusqu\'à ${profil.vitesseChargeMax.round()} mm/s en ligne droite'
                          : 'Pièce déplacée : prise ${profil.prise} %, maintien ${profil.maintien} %, '
                              '${profil.vitesseCharge.round()} mm/s constants',
                      style: const TextStyle(fontSize: 12, color: C.texteFaible)),
                  if (!profil.profilVitesse)
                    Slider(
                      value: profil.vitesseCharge.clamp(10.0, 150.0).toDouble(),
                      min: 10,
                      max: 150,
                      divisions: 28,
                      label: '${profil.vitesseCharge.round()} mm/s',
                      onChanged: (v) {
                        profil.vitesseCharge = v;
                        profil.sauver();
                      },
                    ),
                  if (profil.profilVitesse) ...[
                    const Text('Vitesse maxi en ligne droite',
                        style: TextStyle(fontSize: 12, color: C.texteFaible)),
                    Slider(
                      value: profil.vitesseChargeMax.clamp(20.0, 150.0).toDouble(),
                      min: 20,
                      max: 150,
                      divisions: 26,
                      label: '${profil.vitesseChargeMax.round()} mm/s',
                      onChanged: (v) {
                        profil.vitesseChargeMax = v;
                        profil.sauver();
                      },
                    ),
                    const Text('Accélération et freinage (douceur du départ)',
                        style: TextStyle(fontSize: 12, color: C.texteFaible)),
                    Slider(
                      value: profil.accelCharge.clamp(40.0, 400.0).toDouble(),
                      min: 40,
                      max: 400,
                      divisions: 36,
                      label: '${profil.accelCharge.round()} mm/s²',
                      onChanged: (v) {
                        profil.accelCharge = v;
                        profil.sauver();
                      },
                    ),
                    const Text('Vitesse dans les virages (tolérance)',
                        style: TextStyle(fontSize: 12, color: C.texteFaible)),
                    Slider(
                      value: profil.deviationVirage.clamp(0.2, 3.0).toDouble(),
                      min: 0.2,
                      max: 3.0,
                      divisions: 28,
                      label: '${profil.deviationVirage.toStringAsFixed(1)} mm',
                      onChanged: (v) {
                        profil.deviationVirage = v;
                        profil.sauver();
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  const _Titre('Déplacement manuel'),
                  Wrap(spacing: 6, children: [
                    for (final p in [0.1, 1.0, 10.0, 50.0])
                      ChoiceChip(
                        label: Text(p == 45 ? '1 case' : '${p.toString().replaceAll('.0', '')} mm'),
                        selected: pas == p,
                        onSelected: (_) => setState(() => pas = p),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  Center(
                    child: Column(children: [
                      IconButton.filledTonal(
                          onPressed: libre ? () => _pas(0, pas) : null, icon: const Icon(Icons.arrow_upward)),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton.filledTonal(
                            onPressed: libre ? () => _pas(-pas, 0) : null, icon: const Icon(Icons.arrow_back)),
                        const SizedBox(width: 48),
                        IconButton.filledTonal(
                            onPressed: libre ? () => _pas(pas, 0) : null, icon: const Icon(Icons.arrow_forward)),
                      ]),
                      IconButton.filledTonal(
                          onPressed: libre ? () => _pas(0, -pas) : null, icon: const Icon(Icons.arrow_downward)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  const _Titre('Aller à une case'),
                  Row(children: [
                    SizedBox(
                      width: 80,
                      child: TextField(controller: _case, decoration: const InputDecoration(isDense: true)),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(onPressed: libre ? () => _allerCase(_case.text) : null, child: const Text('Aller')),
                  ]),
                  const SizedBox(height: 8),
                  _GrilleCases(
                    actif: libre,
                    depart: _depart,
                    choisir: _clicCase,
                    prendre: (c) => setState(() => _depart = c),
                  ),
                  const SizedBox(height: 6),
                  Text(
                      _depart == null
                          ? 'Clic : le chariot y va. Clic long sur une pièce, puis clic sur l\'arrivée : elle est déplacée.'
                              '${essai.occupees.isEmpty ? '\nTrajet direct : activer « Pièces simulées » pour contourner les autres.' : ''}'
                          : 'Pièce en $_depart : cliquer sur l\'arrivée ($_depart pour annuler).',
                      style: const TextStyle(fontSize: 12, color: C.texteFaible)),
                  const SizedBox(height: 16),
                  _Titre('Vitesse : ${profil.vitesse.round()} mm/s'),
                  Slider(
                    value: profil.vitesse.clamp(10.0, 300.0).toDouble(),
                    min: 10,
                    max: 300,
                    divisions: 29,
                    onChanged: (v) {
                      profil.vitesse = v;
                      profil.sauver();
                    },
                  ),
                  const _Titre('Calibration de la grille'),
                  Text(
                      'a8 : ${_ptN(profil.a8)}    h8 : ${_pt(profil.h8)}\n'
                      'a1 : ${_pt(profil.a1)}    h1 : ${_ptN(profil.h1)}',
                      style: const TextStyle(fontFamily: 'Menlo', fontSize: 12)),
                  const SizedBox(height: 6),
                  const Text('Centrer l\'aimant sur la case à la main (flèches), puis enregistrer. '
                      'Ordre conseillé : a1, h8, puis h1 et a8 (grille corrigée sur les 4 coins).',
                      style: TextStyle(fontSize: 12, color: C.texteFaible)),
                  const SizedBox(height: 6),
                  // Boutons disposés comme les coins de l'échiquier vu du joueur des Blancs.
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in ['a8', 'h8'])
                      OutlinedButton(
                          onPressed: liaison.xRecu == null ? null : () => _calibrer(c),
                          child: Text('Ici = centre de $c')),
                  ]),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in ['a1', 'h1'])
                      OutlinedButton(
                          onPressed: liaison.xRecu == null ? null : () => _calibrer(c),
                          child: Text('Ici = centre de $c')),
                    TextButton(
                        onPressed: () {
                          profil.theorique(); // grille de 50 mm, moteurs à gauche
                          profil.sauver();
                        },
                        child: const Text('Valeurs théoriques')),
                  ]),
                  const SizedBox(height: 16),
                  const _Titre('Répétabilité'),
                  Row(children: [
                    DropdownButton<int>(
                      value: nombreAllers,
                      items: [for (final n in [3, 5, 10, 20]) DropdownMenuItem(value: n, child: Text('$n allers-retours'))],
                      onChanged: (v) => setState(() => nombreAllers = v ?? 5),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                        onPressed: libre ? () => _essayer(() => testRepetabilite(ex, profil, nombreAllers)) : null,
                        child: const Text('Lancer')),
                  ]),
                ]),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Text('Trajectoire', style: TextStyle(fontWeight: FontWeight.w800)),
                    const Spacer(),
                    TextButton(onPressed: liaison.effacerTrace, child: const Text('Effacer la trace')),
                  ]),
                  Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    FilterChip(
                      label: const Text('Pièces simulées'),
                      selected: essai.actif,
                      onSelected: essai.activer,
                    ),
                    if (essai.actif) ...[
                      const SizedBox(width: 8),
                      TextButton(onPressed: essai.positionDeDepart, child: const Text('Départ')),
                      TextButton(onPressed: essai.vider, child: const Text('Vider')),
                      Tooltip(
                        message: tr('Diamètre des socles : distance minimale gardée entre deux pièces'),
                        child: Text('Ø ${essai.diametreSocle.round()} mm',
                            style: const TextStyle(fontSize: 12, color: C.texteFaible)),
                      ),
                      SizedBox(
                        width: 120,
                        child: Slider(value: essai.diametreSocle, min: 15, max: 45, divisions: 30, onChanged: essai.reglerDiametre),
                      ),
                    ],
                  ]),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      essai.actif
                          ? (essai.message ??
                              'Cliquer sur une pièce, puis sur sa case d\'arrivée : elle est déplacée à l\'aimant en contournant les autres. '
                                  'Clic droit : poser ou retirer une pièce.')
                          : 'Activer « Pièces simulées » pour voir comment le robot contourne les pièces.',
                      style: const TextStyle(fontSize: 12, color: C.texteFaible),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(builder: (context, contraintes) {
                      final taille = contraintes.biggest;
                      String? caseSous(Offset o) {
                        final i = profil.indicesDe(Portique.vue(taille).versMm(o));
                        final f = i.$1.round(), r = i.$2.round();
                        return (f >= 0 && f < 8 && r >= 0 && r < 8) ? EssaiItineraire.nomCase(f, r) : null;
                      }

                      return GestureDetector(
                        onTapDown: (d) {
                          if (!essai.actif) return;
                          final c = caseSous(d.localPosition);
                          if (c == null) return;
                          final coup = essai.cliquer(c);
                          if (coup != null && libre) _essayer(() => essai.parcourir(avecAimant: true));
                        },
                        onSecondaryTapDown: (d) {
                          final c = caseSous(d.localPosition);
                          if (c != null) essai.basculer(c);
                        },
                        child: CustomPaint(
                          size: taille,
                          painter: _PeintreTrajectoire(
                            profil: profil,
                            trace: List.of(liaison.trace),
                            plan: widget.cerveau.dernierPlan,
                            chariot: liaison.xRecu == null ? null : (liaison.xRecu!, liaison.yRecu!),
                            pieces: essai.occupees,
                            diametre: essai.diametreSocle,
                            evitement: essai.chemin,
                            selection: essai.selection == null ? null : profil.centreCase(essai.selection!),
                            puissance: puissance,
                          ),
                        ),
                      );
                    }),
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }

  void _calibrer(String c) {
    final p = (liaison.xRecu!, liaison.yRecu!);
    final erreur = switch (c) {
      'a1' => Profil.verifierGrille(p, profil.h8),
      'h8' => Profil.verifierGrille(profil.a1, p),
      _ => Profil.verifierCote(profil.a1, p, c),
    };
    if (erreur != null) {
      final texte = 'Calibration $c refusée : $erreur. Placer d\'abord le chariot au centre de $c.';
      liaison.journal.erreur(texte);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(texte)));
      return;
    }
    switch (c) {
      case 'a1':
        profil.a1 = p;
      case 'h8':
        profil.h8 = p;
      case 'h1':
        profil.h1 = p;
      case 'a8':
        profil.a8 = p;
    }
    profil.sauver();
  }

  static String _ptN(Pt? p) => p == null ? '(non mesuré)' : _pt(p);

  static String _pt(Pt p) => '${p.$1.toStringAsFixed(1)} ; ${p.$2.toStringAsFixed(1)}';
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

/// Échiquier cliquable : clic = choisir la case, clic long = prendre la pièce.
class _GrilleCases extends StatelessWidget {
  const _GrilleCases({required this.actif, required this.depart, required this.choisir, required this.prendre});

  final bool actif;
  final String? depart;
  final ValueChanged<String> choisir;
  final ValueChanged<String> prendre;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var r = 8; r >= 1; r--)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var f = 0; f < 8; f++)
            InkWell(
              onTap: actif ? () => choisir('${'abcdefgh'[f]}$r') : null,
              onLongPress: actif ? () => prendre('${'abcdefgh'[f]}$r') : null,
              child: Container(
                width: 43,
                height: 36,
                alignment: Alignment.center,
                color: depart == '${'abcdefgh'[f]}$r'
                    ? const Color(0xFFFFE082)
                    : (f + r).isOdd
                        ? const Color(0xFF3A3A3A)
                        : const Color(0xFF262626),
                child: Text('${'abcdefgh'[f]}$r',
                    style: TextStyle(
                        fontSize: 12,
                        color: depart == '${'abcdefgh'[f]}$r'
                            ? Colors.black
                            : actif
                                ? C.texte
                                : C.texteFaible)),
              ),
            ),
        ]),
    ]);
  }
}

class _PeintreTrajectoire extends CustomPainter {
  _PeintreTrajectoire({
    required this.profil,
    required this.trace,
    required this.plan,
    required this.chariot,
    required this.pieces,
    required this.diametre,
    required this.evitement,
    required this.selection,
    required this.puissance,
  });

  final Profil profil;
  final List<Pt> trace;
  final List<Etape> plan;
  final Pt? chariot;
  final Set<String> pieces;
  final double diametre;
  final List<Pt> evitement;
  final Pt? selection;
  final int puissance;

  @override
  void paint(Canvas canvas, Size size) {
    final vue = Portique.vue(size);
    final e = vue.e, px = vue.px;
    // Cadre du plateau (400 × 400).
    canvas.drawRect(
        Rect.fromPoints(px(Repere.versMachine((0, 0))), px(Repere.versMachine((Repere.plateau, Repere.plateau)))),
        Paint()
          ..color = const Color(0xFF2E2E2E)
          ..style = PaintingStyle.stroke);
    Portique.dessinerGrille(canvas, px, profil);
    // Pièces (fictives ou capteurs), à la taille réelle de leur socle.
    for (final c in pieces) {
      final i = Profil.indices(c);
      if (i == null) continue;
      final centre = profil.centreIndices(i.$1.toDouble(), i.$2.toDouble());
      canvas.drawCircle(px(centre), diametre / 2 * e, Paint()..color = const Color(0xFF6E6E6E));
      canvas.drawCircle(
          px(centre),
          diametre / 2 * e,
          Paint()
            ..color = C.texte
            ..style = PaintingStyle.stroke);
    }
    if (selection != null) {
      canvas.drawCircle(
          px(selection!),
          diametre / 2 * e + 4,
          Paint()
            ..color = const Color(0xFFFFE082)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }
    // Trajet d'évitement calculé.
    if (evitement.length > 1) {
      final chemin = Path()..moveTo(px(evitement.first).dx, px(evitement.first).dy);
      for (final p in evitement.skip(1)) {
        chemin.lineTo(px(p).dx, px(p).dy);
      }
      canvas.drawPath(
          chemin,
          Paint()
            ..color = const Color(0xFFFFE082)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
      for (final p in evitement) {
        canvas.drawCircle(px(p), 3, Paint()..color = const Color(0xFFFFE082));
      }
      canvas.drawCircle(px(evitement.first), diametre / 2 * e,
          Paint()
            ..color = const Color(0xFFFFE082)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    // Trajet prévu (dernier plan du cerveau), en pointillés.
    final prevu = Paint()
      ..color = const Color(0xFF9EC9FF)
      ..strokeWidth = 2;
    for (final etape in plan) {
      for (var i = 0; i + 1 < etape.chemin.length; i++) {
        final a = px(etape.chemin[i]), b = px(etape.chemin[i + 1]);
        final d = (b - a).distance;
        if (d < 1) continue;
        final u = (b - a) / d;
        for (var t = 0.0; t < d; t += 8) {
          canvas.drawLine(a + u * t, a + u * (t + 4 < d ? t + 4 : d), prevu);
        }
      }
    }
    // Trajet réel (positions reçues).
    if (trace.length > 1) {
      final chemin = Path()..moveTo(px(trace.first).dx, px(trace.first).dy);
      for (final p in trace.skip(1)) {
        chemin.lineTo(px(p).dx, px(p).dy);
      }
      canvas.drawPath(
          chemin,
          Paint()
            ..color = C.texte
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
    // Mécanique : rails X, poutre Y et chariot portant l'électroaimant.
    Portique.dessiner(canvas, px, e, chariot, puissance);
    // Point de rangement : position après HOME, à côté des micro-interrupteurs (réglage ORIGINE).
    final rangement = px((27.25, -22));
    final repere = Paint()
      ..color = const Color(0xFF6FE08A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(rangement, 9, repere);
    canvas.drawLine(rangement - const Offset(13, 0), rangement + const Offset(13, 0), repere);
    canvas.drawLine(rangement - const Offset(0, 13), rangement + const Offset(0, 13), repere);
    final nom = TextPainter(
        text: TextSpan(text: tr('rangement'), style: TextStyle(fontSize: 11, color: Color(0xFF6FE08A))),
        textDirection: TextDirection.ltr)
      ..layout();
    nom.paint(canvas, rangement + const Offset(-20, -30));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
