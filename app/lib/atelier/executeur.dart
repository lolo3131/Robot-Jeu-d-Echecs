import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'journal.dart';
import 'liaison.dart';
import 'profil.dart';
import 'profil_vitesse.dart';
import 'simulateur.dart';

/// Exécute des ordres en attendant à chaque fois la réponse de l'échiquier
/// (OK MOVE, OK MAG, OK HOME), pour que l'aimant ne s'allume jamais trop tôt.
class Executeur extends ChangeNotifier {
  Executeur(this.liaison, this.profil, this.journal);

  final Liaison liaison;
  final Profil profil;
  final Journal journal;

  bool enCours = false;
  String? etape;
  bool _arret = false;

  void _etape(String e) {
    etape = e;
    notifyListeners();
  }

  void _verifierArret() {
    if (_arret) throw StateError('Arrêt demandé');
  }

  /// Interrompt une attente si « Arrêter » a été demandé pendant la séquence.
  void verifierArret() => _verifierArret();

  Future<void> home() async {
    final r = liaison.attendreLigne(
        (l) => l.startsWith('OK HOME') || l.startsWith('ERR'), const Duration(seconds: 60));
    await liaison.envoyer('HOME');
    final rep = await r;
    if (rep.startsWith('ERR')) throw StateError(rep);
  }

  /// Mode rangement : aimant coupé puis HOME, le chariot reste à côté des micro-interrupteurs
  /// (près de a8).
  Future<void> ranger() => sequence('Rangement', () async {
        await aimant(0);
        await home();
      });

  Future<void> allerA(double x, double y, {double? v}) async {
    _verifierArret();
    (x, y) = Geometrie.borner((x, y)); // protection du fin de course pour tous les déplacements
    final vitesse = v ?? profil.vitesse;
    final dx = x - (liaison.xRecu ?? x + 300), dy = y - (liaison.yRecu ?? y);
    final distance = math.sqrt(dx * dx + dy * dy);
    final delai = Duration(milliseconds: (distance / vitesse * 1000).round() + 5000);
    final r = liaison.attendreLigne(
        (l) => l.startsWith('OK MOVE') || l.startsWith('ERR') || l.startsWith('OK STOP'), delai);
    await liaison.envoyer(
        'MOVE ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} ${vitesse.toStringAsFixed(0)}');
    final rep = await r;
    if (!rep.startsWith('OK MOVE')) throw StateError(rep);
  }

  Future<void> aimant(int p) async {
    final r = liaison.attendreLigne(
        (l) => l.startsWith('OK MAG') || l.startsWith('ERR'), const Duration(seconds: 5));
    await liaison.envoyer('MAG $p');
    final rep = await r;
    if (rep.startsWith('ERR')) throw StateError(rep);
  }

  /// Va sous la pièce, aimant coupé. Si l'échiquier a perdu son origine, refait un HOME
  /// puis recommence : rien n'a encore bougé, c'est sans risque pour la position.
  Future<void> _rejoindre(Pt p) async {
    try {
      await allerA(p.$1, p.$2);
    } on StateError catch (e) {
      if (!e.message.contains('HOME requis')) rethrow;
      journal.erreur('HOME perdu (${e.message}) : nouvelle mise à l\'origine');
      _etape('Mise à l\'origine (HOME perdu)');
      await home();
      _verifierArret();
      await allerA(p.$1, p.$2);
    }
  }

  /// Déplace une pièce le long du chemin : aimant coupé pour aller sous la pièce,
  /// prise à [puissance], attente d'accroche, maintien pendant le glissement
  /// (vitesse en charge), coupure à l'arrivée puis attente du lâcher.
  Future<void> deplacerPiece(List<Pt> chemin, int puissance) async {
    if (chemin.isEmpty) return;
    await aimant(0); // sinon il traîne ce qu'il tient, en ligne droite, jusqu'au départ
    await _rejoindre(chemin.first);
    _etape('Prise ($puissance %)');
    await aimant(puissance);
    await Future<void>.delayed(Duration(milliseconds: profil.accrocheMs));
    final tenue = math.min(profil.maintien, puissance);
    if (tenue != puissance) await aimant(tenue);
    _etape('Glissement (maintien $tenue %)');
    if (profil.profilVitesse) {
      await _glisserAvecProfil(chemin);
    } else {
      for (final p in chemin.skip(1)) {
        await allerA(p.$1, p.$2, v: profil.vitesseCharge);
      }
    }
    _etape('Lâcher');
    await aimant(0);
    await Future<void>.delayed(Duration(milliseconds: profil.lacherMs));
  }

  /// Glissement avec profil de vitesse : tout le trajet part d'un coup (un MOVE par segment, avec sa vitesse de
  /// pointe, sa vitesse de sortie et l'accélération) ; le firmware enchaîne les segments sans s'arrêter et
  /// répond un OK MOVE par segment. Les trajets de plus de 12 segments partent par paquets de 12.
  Future<void> _glisserAvecProfil(List<Pt> chemin) async {
    final r = profil.reglagesVitesse;
    final segs = ProfilVitesse.planifier(chemin.map(Geometrie.borner).toList(), r);
    if (segs.isEmpty) return;
    final ordres = ProfilVitesse.ordres(segs, r);
    _avertirFirmwareAncien();
    journal.info('Profil de vitesse : ${segs.length} segment(s), '
        '${ProfilVitesse.dureeTotale(segs, r.accel).toStringAsFixed(1)} s prévues, '
        'pointe ${segs.map((s) => s.pointe).reduce(math.max).round()} mm/s');
    for (var debut = 0; debut < segs.length; debut += r.paquet) {
      _verifierArret();
      final fin = math.min(debut + r.paquet, segs.length);
      final attendus = fin - debut;
      final duree = ProfilVitesse.dureeTotale(segs.sublist(debut, fin), r.accel);
      var recus = 0;
      // un compteur dans le filtre : plusieurs OK MOVE peuvent arriver dans la même notification
      final attente = liaison.attendreLigne((l) {
        if (l.startsWith('ERR') || l.startsWith('OK STOP')) return true;
        if (l.startsWith('OK MOVE')) return ++recus >= attendus;
        return false;
      }, Duration(milliseconds: (duree * 1.3 * 1000).round() + 5000));
      attente.ignore(); // si l'envoi échoue, ce délai ne doit pas remonter seul
      try {
        for (var i = debut; i < fin; i++) {
          await liaison.envoyer(ordres[i]);
        }
        final rep = await attente;
        if (!rep.startsWith('OK MOVE')) throw StateError(rep);
      } catch (_) {
        // les segments déjà en file continueraient seuls : on arrête tout
        try {
          await liaison.envoyer('STOP');
        } catch (_) {}
        rethrow;
      }
    }
  }

  bool _firmwareAncienSignale = false;

  /// Avant le firmware 0.2.7, chaque MOVE finit à l'arrêt : le profil marche, mais sans passage fluide des virages.
  void _avertirFirmwareAncien() {
    final m = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(liaison.versionEchiquier ?? '');
    if (m == null || _firmwareAncienSignale) return;
    final v = [for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)];
    if (v[0] == 0 && (v[1] < 2 || (v[1] == 2 && v[2] < 7))) {
      _firmwareAncienSignale = true;
      journal.info('Firmware ${v.join('.')} : le profil de vitesse s\'applique avec un arrêt à chaque virage '
          '(le passage fluide demande la version 0.2.7).');
    }
  }

  /// Lance une séquence ; coupe l'aimant si elle échoue.
  Future<T> sequence<T>(String nom, Future<T> Function() f) async {
    if (enCours) throw StateError('Une séquence est déjà en cours : $etape');
    enCours = true;
    _arret = false;
    _etape(nom);
    journal.info('▶ $nom');
    try {
      final r = await f();
      journal.info('■ $nom : terminé');
      return r;
    } catch (e) {
      journal.erreur('$nom interrompu : $e');
      try {
        await liaison.envoyer('MAG 0');
      } catch (_) {}
      rethrow;
    } finally {
      enCours = false;
      etape = null;
      notifyListeners();
    }
  }

  void suivant(String e) => _etape(e);

  Future<void> arreter() async {
    // Le drapeau ne sert qu'à interrompre une séquence en cours ; sinon il bloquerait
    // les déplacements manuels suivants (« Arrêt demandé »).
    _arret = enCours;
    try {
      await liaison.envoyer('STOP');
      await liaison.envoyer('MAG 0');
    } catch (_) {}
  }
}
