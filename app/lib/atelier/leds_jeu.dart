import 'dart:async';
import 'dart:math' as math;

import 'cerveau.dart';
import 'liaison.dart';
import 'reglages.dart';

/// Une LED de partie : couleur et période de pulsation (0 = fixe).
class LedJeu {
  const LedJeu(this.r, this.g, this.b, [this.periode = 0]);

  static const LedJeu eteinte = LedJeu(0, 0, 0);

  final int r, g, b;
  final int periode; // ms

  LedJeu avecPeriode(int p) => LedJeu(r, g, b, p);

  /// Mélange de deux couleurs : [part] de [a], le reste de [b].
  static LedJeu melange(LedJeu a, LedJeu b, double part) => LedJeu(
        (a.r * part + b.r * (1 - part)).round(),
        (a.g * part + b.g * (1 - part)).round(),
        (a.b * part + b.b * (1 - part)).round(),
      );
}

/// Modes des 8 LED quand la partie est lancée (notes du 12 et du 14/12, choix du 18/12) :
/// - LED 1 (Blancs) et LED 8 (Noirs) : pulsation lente du côté qui a le trait, verte (à lui de jouer),
///   orange (une pièce se déplace : la machine joue ou le joueur en a levé une), rouge (échec) ;
/// - échec au roi : une seule LED, pulsation rouge lente ; alerte capteur (pièce absente, en trop ou
///   non détectée) : deux LED du camp (1 et 2, ou 7 et 8), clignotement rouge rapide ;
/// - LED 2 à 7 : barre d'évaluation de Stockfish, blanche côté Blancs, bleue côté Noirs ;
/// - début de partie contre Stockfish : niveau de l'adversaire sur les LED pendant 3 s ;
/// - fin de partie : mat = les 8 LED de la couleur du vainqueur, nulle = les 8 en blanc.
/// Les 8 LED partent en un seul ordre `LEDJ` aux changements d'état ; la pulsation est faite par le firmware 0.2.8.
class LedsJeu {
  LedsJeu(this.cerveau) {
    cerveau.addListener(_maj);
    cerveau.executeur.addListener(_maj);
    cerveau.liaison.addListener(_maj);
  }

  final Cerveau cerveau;

  Reglages get _r => cerveau.reglages;

  /// Couleur choisie, atténuée selon la luminosité.
  LedJeu couleur(String nom) {
    final (r, g, b) = couleursLed[nom]!;
    int f(int v) => (v * _r.luminosite / 100).round();
    return LedJeu(f(r), f(g), f(b));
  }

  LedJeu get blanc => couleur(_r.couleurBlancs);
  LedJeu get noir => couleur(_r.couleurNoirs);
  LedJeu get vert => couleur(_r.couleurJouer);
  LedJeu get orange => couleur(_r.couleurRobot);
  LedJeu get rouge => couleur(_r.couleurAlerte);
  LedJeu get niveauCouleur => couleur('bleu');

  static const int periodeLente = 2400; // ms : pulsation du trait
  static const int periodeEchec = 1600;
  static const int periodeMat = 1000;
  static const int periodeNulle = 3000;
  static const int periodeUrgence = 500;
  static const int periodeCapteur = 400; // le plus rapide accepté par le firmware
  static const Duration dureeNiveau = Duration(seconds: 3);

  bool actif = false;

  /// Évaluation de la position courante, en centipions du point de vue des Blancs (±100000 = mat).
  int? evaluationCp;
  String? _fenEvaluee;
  bool _evaluationEnCours = false;

  DateTime? _niveauJusqua;
  Timer? _finNiveau;
  String? _dernierEnvoi;
  bool _envoiEnCours = false;
  bool _renvoyer = false;
  bool _etaitRelie = false;
  bool _executeurEnCours = false;

  bool get _relie => cerveau.liaison.etat == EtatLiaison.connecte && cerveau.liaison.uartDisponible;

  void lancer() {
    actif = true;
    evaluationCp = null;
    _fenEvaluee = null;
    _dernierEnvoi = null;
    if (_r.niveauLeds && cerveau.mode == ModeJeu.contreMoteur) {
      _niveauJusqua = DateTime.now().add(dureeNiveau);
      _finNiveau?.cancel();
      _finNiveau = Timer(dureeNiveau + const Duration(milliseconds: 100), _maj);
    } else {
      _niveauJusqua = null;
    }
    cerveau.journal.info('Partie lancée : LED de jeu');
    _maj();
  }

  void arreter() {
    if (!actif) return;
    actif = false;
    _niveauJusqua = null;
    _finNiveau?.cancel();
    _dernierEnvoi = null;
    cerveau.journal.info('Partie arrêtée : LED au statut');
    if (_relie) {
      cerveau.liaison.envoyer('LED STATUT').catchError((Object _) {});
    }
  }

  /// Après un changement d'option dans le panneau.
  void optionsChangees() {
    _dernierEnvoi = null;
    _maj();
  }

  void dispose() {
    _finNiveau?.cancel();
    cerveau.removeListener(_maj);
    cerveau.executeur.removeListener(_maj);
    cerveau.liaison.removeListener(_maj);
  }

  // ---------- Affichage ----------

  /// Les 8 LED (indice 0 = LED 1, côté Blancs) pour l'état courant de la partie.
  List<LedJeu> motif({DateTime? maintenant}) {
    final t = maintenant ?? DateTime.now();
    final p = cerveau.partie;
    final leds = List<LedJeu>.filled(8, LedJeu.eteinte);
    if (!_r.ledsJeu) return leds; // toutes éteintes pendant la partie

    final fin = cerveau.fin;
    if (fin != null) {
      final v = fin.vainqueurBlanc;
      return List<LedJeu>.filled(
          8, v == null ? couleur('blanc').avecPeriode(periodeNulle) : (v ? blanc : noir).avecPeriode(periodeMat));
    }

    if (p.game_over) {
      if (p.in_checkmate) {
        final vainqueurBlanc = !cerveau.traitAuxBlancs; // le camp au trait est mat
        return List<LedJeu>.filled(8, (vainqueurBlanc ? blanc : noir).avecPeriode(periodeMat));
      }
      return List<LedJeu>.filled(8, couleur('blanc').avecPeriode(periodeNulle));
    }

    if (_niveauJusqua != null && t.isBefore(_niveauJusqua!)) {
      // Niveau 0 à 20 sur 8 LED (au moins une LED dès le niveau 1).
      final n = cerveau.niveau == 0 ? 0 : math.max(1, (cerveau.niveau * 8 / 20).round());
      for (var i = 0; i < n; i++) {
        leds[i] = niveauCouleur;
      }
      return leds;
    }

    // Barre d'évaluation : LED 2 à 7, du côté des Blancs vers les Noirs.
    final cp = evaluationCp;
    if (_r.evaluationLeds && cp != null) {
      final f = 1 / (1 + math.exp(-cp / 400)); // part des Blancs, 0 à 1
      for (var k = 0; k < 6; k++) {
        final partBlanc = (f * 6 - k).clamp(0.0, 1.0).toDouble();
        leds[1 + k] = LedJeu.melange(blanc, noir, partBlanc);
      }
    }

    // Mise en place incomplète : alerte capteur du ou des camps concernés.
    if (cerveau.miseEnPlaceAFaire && cerveau.robotJoueBlanc == null) {
      _alerteCapteur(leds, cerveau.campsAPlacer);
      return leds;
    }

    // Pulsation du trait : LED 1 pour les Blancs, LED 8 pour les Noirs.
    final moveurBlanc = cerveau.robotJoueBlanc;
    final LedJeu signal;
    final bool coteBlanc;
    if (moveurBlanc != null) {
      signal = orange.avecPeriode(periodeLente);
      coteBlanc = moveurBlanc;
    } else if (cerveau.pieceLevee) {
      signal = orange.avecPeriode(periodeLente);
      coteBlanc = cerveau.traitAuxBlancs;
    } else {
      coteBlanc = cerveau.traitAuxBlancs;
      signal = cerveau.pendule.critique(coteBlanc)
          ? rouge.avecPeriode(periodeUrgence)
          : p.in_check
              ? rouge.avecPeriode(periodeEchec)
              : vert.avecPeriode(periodeLente);
    }
    leds[coteBlanc ? 0 : 7] = signal;
    // Pièce posée par le robot mais non détectée.
    _alerteCapteur(leds, cerveau.campsNonDetectes);
    return leds;
  }

  /// Deux LED qui clignotent vite : à ne pas confondre avec l'échec (une LED, pulsation lente).
  void _alerteCapteur(List<LedJeu> leds, Set<bool> camps) {
    for (final blancs in camps) {
      final alerte = rouge.avecPeriode(periodeCapteur);
      leds[blancs ? 0 : 7] = alerte;
      leds[blancs ? 1 : 6] = alerte;
    }
  }

  String _ordre(List<LedJeu> l) => 'LEDJ ${[for (final x in l) '${x.r} ${x.g} ${x.b} ${x.periode}'].join(' ')}';

  void _maj() {
    if (!actif) return;
    final relie = _relie;
    if (relie && !_etaitRelie) _dernierEnvoi = null; // le firmware rend les LED au statut à la reconnexion
    _etaitRelie = relie;
    final enCours = cerveau.executeur.enCours;
    if (_executeurEnCours && !enCours) _dernierEnvoi = null; // un HOME a pu rendre les LED au statut
    _executeurEnCours = enCours;

    _evaluerSiBesoin();

    if (!relie) return;
    final ordre = _ordre(motif());
    if (ordre == _dernierEnvoi) return;
    if (_envoiEnCours) {
      _renvoyer = true;
      return;
    }
    _envoiEnCours = true;
    _dernierEnvoi = ordre;
    cerveau.liaison.envoyer(ordre).catchError((Object e) {
      _dernierEnvoi = null;
      cerveau.journal.erreur('LED de jeu : $e');
    }).whenComplete(() {
      _envoiEnCours = false;
      if (_renvoyer) {
        _renvoyer = false;
        _maj();
      }
    });
  }

  /// Lance l'analyse de la position si elle a changé (une seule à la fois, jamais pendant la réflexion du moteur).
  void _evaluerSiBesoin() {
    if (cerveau.aidesInterdites) {
      evaluationCp = null;
      _fenEvaluee = null;
      return;
    }
    if (!(_r.evaluationLeds || _r.evaluationEcran) || _evaluationEnCours || !cerveau.moteur.installe) return;
    if (cerveau.partie.game_over) return;
    final fen = cerveau.fen;
    if (fen == _fenEvaluee) return;
    _evaluationEnCours = true;
    cerveau.moteur.evaluation(fen).then((cp) {
      _fenEvaluee = fen;
      if (actif && cerveau.fen == fen && !cerveau.aidesInterdites) evaluationCp = cp;
    }).catchError((Object e) {
      _fenEvaluee = fen; // pas de nouvelle tentative sur la même position
      cerveau.journal.erreur('Évaluation Stockfish : $e');
    }).whenComplete(() {
      _evaluationEnCours = false;
      cerveau.signaler(); // barre d'évaluation de l'écran
      _maj(); // affiche le résultat, ou analyse la position jouée entre-temps
    });
  }
}
