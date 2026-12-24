import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Text;

import 'cases.dart';
import 'cerveau.dart';
import 'chemins.dart';
import 'executeur.dart';
import 'journal.dart';
import 'liaison.dart';
import 'simulateur.dart';
import 'profil.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

enum Statut { aFaire, enCours, ok, probleme }

class EtapeMontage {
  const EtapeMontage(this.id, this.titre, this.consignes, this.test);

  final String id;
  final String titre;
  final List<String> consignes;
  final String test; // ce que fait le bouton « Tester »
}

/// Mode montage (fonction 33) : les étapes de mise en service, dans l'ordre, avec un
/// test par étape. Les tests qui demandent un œil humain posent une question Oui / Non.
/// Avancement mémorisé dans atelier/montage.json.
class Montage extends ChangeNotifier {
  Montage(this.liaison, this.executeur, this.profil, this.capteurs, this.cerveau, this.journal) {
    _charger();
  }

  final Liaison liaison;
  final Executeur executeur;
  final Profil profil;
  final CapteursCases capteurs;
  final Cerveau cerveau;
  final Journal journal;

  static const etapes = [
    EtapeMontage('firmware', 'ESP32 et firmware', [
      'ESP32 seul, branché en USB sur le Mac (rien d\'autre de câblé).',
      'Module Firmware : compiler puis téléverser par USB.',
      'Module Liaison : rechercher « ECHECS » et se connecter.',
    ], 'Vérifie la liaison : identité du firmware et 5 PING (temps de réponse).'),
    EtapeMontage('alimentation', 'Alimentation et drivers', [
      'Tout hors tension (bloc débranché ou S1 sur arrêt). Moteurs débranchés des embases X et Y du shield.',
      'Sur chaque DRV8825 : bon sens dans son support (broche EN du driver sur la broche EN du support), '
          'radiateur collé, un seul cavalier sous le driver, en M2 (1/16 de pas). Cavalier EN–GND en place sur le shield.',
      'Brancher le bloc, S1 sur marche. Au multimètre, pointe noire sur un GND du shield : '
          'bornier 12–36 V du shield = tension du bus (≈ 17 V avec le bloc Dell, 8,2 V minimum) ; '
          '« 5V » du shield = 3,3 V. Après 30 s, rien ne doit chauffer ni sentir.',
      'Régler le Vref de chaque DRV8825, sous tension et SANS moteur : pointe rouge sur le dessus métallique du potentiomètre, '
          'noire sur GND. Tourner par petits coups (tournevis isolé) jusqu\'à 0,35 V (≈ 0,7 A par bobine, I = 2 × Vref). '
          'Ne jamais dépasser 0,5 V.',
      'Couper (S1 sur arrêt) et attendre 10 s. Brancher le moteur A (côté joueur) sur l\'embase X et le moteur B (côté Noirs) sur l\'embase Y. '
          'Ne jamais brancher ni débrancher un moteur sous tension : le DRV8825 grille.',
      'Courroies montées : amener le chariot à la main vers le milieu du plateau (l\'essai le déplace de quelques millimètres).',
      'Remettre sous tension. Module Liaison : se reconnecter à ECHECS. Il faut le firmware 0.1.3 ou plus '
          '(sinon : module Firmware, compiler puis mise à jour sans fil).',
      'Lancer le test, en regardant les moteurs et en gardant la main près de S1.',
    ], 'Contrôle le firmware, le maintien des 2 moteurs, un quart de tour aller-retour de chaque moteur '
        '(800 pas, 1 000 pas/s), puis l\'échauffement des drivers.'),
    EtapeMontage('fins_de_course', 'Fins de course', [
      'Hors tension. Micro-rupteur de X : bornes C et NC (contact fermé au repos) sur l\'embase X− du shield, '
          'une borne sur le signal, l\'autre sur GND. Même chose pour Y sur l\'embase Y−.',
      'Le fil de l\'ESP32 reste sur X+ et Y+ (même signal que X− et Y−).',
      'Remettre sous tension, se reconnecter (module Liaison).',
      'Lancer le test sans rien toucher : il contrôle d\'abord le repos (0 0).',
      'Puis appuyer à la main sur le contact X et le relâcher, puis sur le contact Y.',
    ], 'Vérifie le repos (contacts fermés = 0), puis attend pendant 30 s un appui sur X puis sur Y (1 = déclenché).'),
    EtapeMontage('leds', 'LED de retour (8 × WS2812B)', [
      'Hors tension. Repérer le sens du ruban : la flèche va de DIN vers DOUT ; la LED 1 est celle dont le DIN est libre.',
      'Données : TX0 de l\'ESP32 (GPIO 1, JD 3) → DIN de la LED 1, fil le plus court possible '
          '(R3 330 Ω en série côté LED conseillée : protège DIN et évite les rebonds du signal).',
      'Alimentation : + et − des LED sur le 5 V du câble USB du module CPT (jaune → +, noir → −), '
          'avec une diode en série sur le + (1N4007 ou 1N4148, bague côté LED) : OBLIGATOIRE. '
          'Sans elle, les LED en 5 V lisent mal le signal 3,3 V de l\'ESP32 (couleurs décalées, essai du 06/12). '
          'Masse des LED = masse de l\'ESP32 (même module CPT).',
      'Firmware 0.1.6 ou plus (module Firmware, mise à jour sans fil). TX0 sert aux LED : plus aucun message sur le port '
          'série USB. Pendant un téléversement par USB, les LED peuvent s\'allumer au hasard : c\'est normal.',
      'Remettre sous tension : les LED 4 et 5 s\'allument (statut) quand le firmware a démarré (0.2.15 ou plus). Se reconnecter (module Liaison).',
      'Lancer le test en regardant le ruban (luminosité plafonnée à 10 % par le firmware).',
    ], 'Allume les 8 LED en rouge, en vert puis en bleu, fait courir une LED blanche de 1 à 8, puis rend les LED au statut.'),
    EtapeMontage('origine', 'Prise d\'origine', [
      'Placer le chariot vers le milieu du plateau.',
      'Garder la main près de l\'interrupteur : couper si le chariot part vers toi ou vers la droite.',
    ], 'Envoie HOME et demande si le chariot est allé au fond à gauche.'),
    EtapeMontage('sens', 'Sens des moteurs', [
      'Origine faite à l\'étape précédente.',
      'Si un sens est faux : inverser le connecteur du moteur ou le réglage DIR dans le firmware.',
    ], 'Avance d\'une case vers la droite (axe Y machine) puis vers le fond (axe X machine) et demande le sens.'),
    EtapeMontage('course', 'Course complète', [
      'Rien sur le plateau, poutre et chariot libres.',
    ], 'Parcourt les 4 coins de la course (zones d\'attente comprises) à 60 mm/s.'),
    EtapeMontage('aimant', 'Électroaimant', [
      'Câbler l\'électroaimant (MOSFET et diode de roue libre).',
      'Poser un tournevis ou une pièce au-dessus du chariot.',
    ], 'Impulsion de 300 ms à la puissance de prise, puis question.'),
    EtapeMontage('cases', 'Matrice des cases', [
      'Câbler les 8 rangées et les 8 colonnes, une diode par case.',
      'Le test se suit aussi dans le module Cases.',
    ], 'Lance le test des 64 cases : poser puis retirer une pièce sur chaque case.'),
    EtapeMontage('calibration', 'Calibration de la grille', [
      'Module Mouvement : amener l\'aimant sous le centre de a1, cliquer « a1 ici ».',
      'Même chose pour h8, cliquer « h8 ici ».',
    ], 'Contrôle la calibration, va au centre de e4 et demande si c\'est juste.'),
    EtapeMontage('force', 'Force par type de pièce', [
      'Module Électroaimant : lancer le banc de force pour chaque type de pièce.',
    ], 'Vérifie que les 6 types de pièces ont été mesurés.'),
    EtapeMontage('essai', 'Coup d\'essai', [
      'Mettre les 32 pièces en position de départ.',
    ], 'Nouvelle partie, le robot joue e2-e4, puis contrôle des cases et question.'),
  ];

  final Map<String, Statut> statut = {};
  final Map<String, String> notes = {};
  String? enTest;
  String? question; // question en attente de réponse Oui / Non
  Completer<bool>? _reponse;
  String? message;

  static File get _fichier => File('${Chemins.atelier.path}/montage.json');

  void _charger() {
    try {
      final j = jsonDecode(_fichier.readAsStringSync()) as Map<String, dynamic>;
      for (final e in etapes) {
        final v = j[e.id];
        if (v is Map) {
          statut[e.id] = Statut.values.firstWhere((s) => s.name == v['statut'], orElse: () => Statut.aFaire);
          if (v['note'] is String) notes[e.id] = v['note'] as String;
        }
      }
    } catch (_) {}
    statut.updateAll((k, v) => v == Statut.enCours ? Statut.aFaire : v);
  }

  void _sauver() {
    try {
      _fichier.writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
        for (final e in etapes) e.id: {'statut': (statut[e.id] ?? Statut.aFaire).name, 'note': notes[e.id]}
      }));
    } catch (_) {}
  }

  Statut statutDe(String id) => statut[id] ?? Statut.aFaire;

  /// Première étape pas encore réussie.
  String? get prochaine => etapes.map((e) => e.id).where((id) => statutDe(id) != Statut.ok).firstOrNull;

  int get faites => etapes.where((e) => statutDe(e.id) == Statut.ok).length;

  void valider(String id, bool ok, [String? note]) {
    statut[id] = ok ? Statut.ok : Statut.probleme;
    if (note != null && note.isNotEmpty) {
      notes[id] = note;
    } else if (ok) {
      notes.remove(id);
    }
    _sauver();
    journal.info('Montage · ${_titre(id)} : ${ok ? 'OK' : 'problème'}${note == null ? '' : ' ($note)'}');
    notifyListeners();
  }

  void remettreAZero() {
    statut.clear();
    notes.clear();
    _sauver();
    notifyListeners();
  }

  /// Bouton Arrêter : abandonne le test en cours sans conclure (l'étape revient à « à faire »).
  /// Avant, il répondait « Non » à la question affichée, ce qui donnait un faux diagnostic.
  bool _annule = false;

  void annuler() {
    _annule = true;
    final r = _reponse;
    if (r != null && !r.isCompleted) r.completeError(StateError('Test arrêté'));
  }

  void repondre(bool oui) {
    final r = _reponse;
    if (r != null && !r.isCompleted) r.complete(oui);
  }

  String _titre(String id) => etapes.firstWhere((e) => e.id == id).titre;

  Future<bool> _demander(String q) async {
    if (_annule) throw StateError('Test arrêté');
    question = q;
    _reponse = Completer<bool>();
    notifyListeners();
    try {
      return await _reponse!.future;
    } finally {
      question = null;
      _reponse = null;
      notifyListeners();
    }
  }

  void _dire(String m) {
    message = m;
    notifyListeners();
  }

  bool get _connecte => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;

  /// « ECHECS 0.1.3 Dec 6 2026 … » → 103 (majeur × 10 000 + mineur × 100 + correctif).
  static int? _numeroVersion(String? texte) {
    final m = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(texte ?? '');
    if (m == null) return null;
    return int.parse(m[1]!) * 10000 + int.parse(m[2]!) * 100 + int.parse(m[3]!);
  }

  /// n pas sur le moteur A ou B (signe = sens), demi-période 500 µs ; attend la fin.
  Future<void> _pas(String axe, int n) async {
    // Seulement les réponses à PAS : un « ERR … STOP » envoyé par le bouton Arrêter ne doit pas être pris pour un refus.
    final r = liaison.attendreLigne((l) => l.startsWith('OK PAS') || l.startsWith('ERR PAS'), const Duration(seconds: 10));
    await liaison.envoyer('PAS $axe $n 500');
    final rep = await r;
    if (rep.startsWith('ERR')) throw StateError('PAS refusé : $rep');
  }

  /// LED n (0 = toutes) à la couleur r g b ; attend la réponse.
  Future<void> _led(int n, int r, int g, int b) async {
    if (_annule && !(n == 0 && r == 0 && g == 0 && b == 0)) {
      throw StateError('Test arrêté');
    }
    final rep = liaison.attendreLigne((l) => l.startsWith('OK LED') || l.startsWith('ERR LED'), const Duration(seconds: 3));
    await liaison.envoyer('LED $n $r $g $b');
    final l = await rep;
    if (l.startsWith('ERR')) throw StateError('LED refusé : $l');
  }

  Future<(bool, String?)> _testerLeds() async {
    if (!(liaison.appareil?.simule ?? false)) {
      liaison.versionEchiquier = null;
      final r = liaison.attendreLigne((l) => l.startsWith('ID '), const Duration(seconds: 3));
      await liaison.envoyer('ID?');
      await r;
      final v = _numeroVersion(liaison.versionEchiquier);
      if (v == null || v < 106) {
        return (false, 'Firmware ${liaison.versionEchiquier ?? '?'} : il faut la 0.1.6 ou plus (module Firmware)');
      }
    }
    final rn = liaison.attendreLigne((l) => l.startsWith('LEDS') || l.startsWith('ERR'), const Duration(seconds: 3));
    await liaison.envoyer('LEDS?');
    final nb = int.tryParse((await rn).split(RegExp(r'\s+')).elementAtOrNull(1) ?? '');
    if (nb != 8) return (false, 'Le firmware annonce ${nb ?? '?'} LED au lieu de 8 (NB_LED)');
    final defauts = <String>[];
    try {
      await _led(0, 0, 0, 0);
      // 1. Les 3 couleurs sur les 8 LED : alimentation, données, chaîne complète, ordre des canaux.
      for (final (nom, r, g, b) in const [('ROUGE', 255, 0, 0), ('VERT', 0, 255, 0), ('BLEU', 0, 0, 255)]) {
        await _led(0, r, g, b);
        final ok = await _demander('Les 8 LED sont-elles allumées, toutes en $nom ?');
        if (ok) continue;
        final une = await _demander('Au moins la LED 1 (côté fil de données) est-elle allumée ?');
        if (!une) {
          defauts.add('Aucune LED : sens du ruban (DIN/DOUT), fil TX0 → R3 → DIN, + et − du 5 V, D2 à l\'envers, '
              'masse commune avec l\'ESP32');
          break;
        }
        defauts.add('$nom : si la couleur est fausse sur toutes → ordre des canaux (ruban non GRB) ; '
            'si seules les premières s\'allument → coupure après la dernière allumée (DOUT → DIN, + ou −) ; '
            'couleurs au hasard → masse commune, R3, niveau de DIN (D2)');
      }
      // 2. Une LED blanche qui court de 1 à 8 : ordre et nombre.
      if (defauts.isEmpty) {
        _dire('Une LED blanche court de la LED 1 à la LED 8…');
        for (var passe = 0; passe < 2; passe++) {
          for (var i = 1; i <= 8; i++) {
            await _led(0, 0, 0, 0);
            await _led(i, 255, 255, 255);
            await Future<void>.delayed(const Duration(milliseconds: 400));
          }
        }
        await _led(0, 0, 0, 0);
        final ordre = await _demander('Une seule LED blanche à la fois, de la LED 1 à la LED 8 dans l\'ordre, sans saut, deux fois ?');
        if (!ordre) defauts.add('Ordre ou nombre faux : compter les LED du ruban (8) et vérifier le sens DIN → DOUT');
      }
    } finally {
      try {
        await _led(0, 0, 0, 0);
        final rendu = liaison.attendreLigne((l) => l.startsWith('OK LED') || l.startsWith('ERR LED'), const Duration(seconds: 3));
        await liaison.envoyer('LED STATUT'); // retour à l'état normal : statut sur les LED 4 et 5
        await rendu;
      } catch (_) {}
    }
    return (defauts.isEmpty, defauts.isEmpty ? null : defauts.join(' · '));
  }

  Future<void> tester(String id) async {
    if (enTest != null) throw StateError('Un test est déjà en cours : ${_titre(enTest!)}');
    if (!_connecte) {
      _dire('Pas d\'échiquier connecté (module Liaison).');
      throw StateError('Pas d\'échiquier connecté');
    }
    enTest = id;
    _annule = false;
    statut[id] = Statut.enCours;
    message = null;
    notifyListeners();
    try {
      final (ok, note) = await _tester(id);
      valider(id, ok, note);
    } catch (e) {
      if (_annule) {
        statut[id] = Statut.aFaire;
        notes[id] = 'test arrêté';
        _sauver();
        journal.info('Montage · ${_titre(id)} : test arrêté');
      } else {
        valider(id, false, '$e');
      }
    } finally {
      _annule = false;
      enTest = null;
      notifyListeners();
    }
  }

  Future<(bool, String?)> _tester(String id) async {
    switch (id) {
      case 'firmware':
        liaison.versionEchiquier = null;
        // Attente posée AVANT l'envoi : la réponse peut arriver pendant envoyer().
        final id = liaison.attendreLigne((l) => l.startsWith('ID '), const Duration(seconds: 3));
        await liaison.envoyer('ID?');
        await id;
        final mesures = await liaison.mesurerLatence(nombre: 5);
        final moyenne = mesures.isEmpty ? null : mesures.reduce((a, b) => a + b) / mesures.length;
        if (moyenne == null) return (false, 'Pas de PONG');
        return (true, '${liaison.versionEchiquier} · ${moyenne.toStringAsFixed(0)} ms');
      case 'alimentation':
        if (!(liaison.appareil?.simule ?? false)) {
          liaison.versionEchiquier = null;
          final r = liaison.attendreLigne((l) => l.startsWith('ID '), const Duration(seconds: 3));
          await liaison.envoyer('ID?');
          await r;
          final v = _numeroVersion(liaison.versionEchiquier);
          if (v == null || v < 103) {
            return (false, 'Firmware ${liaison.versionEchiquier ?? '?'} : il faut la 0.1.3 ou plus (module Firmware)');
          }
        }
        final maintien = await _demander(
            'Sous tension, les 2 moteurs résistent-ils quand on essaie de tourner leur axe (ou de pousser le chariot) à la main ?');
        if (!maintien) return (false, 'Moteurs libres : vérifier VMOT, cavalier EN–GND, sens des drivers, Vref');
        final defauts = <String>[];
        for (final (axe, nom, embase) in const [('A', 'A (côté joueur)', 'X'), ('B', 'B (côté Noirs)', 'Y')]) {
          _dire('Moteur $nom : un quart de tour…');
          await _pas(axe, 800);
          final tourne = await _demander(
              'Le moteur $nom, sur l\'embase $embase, vient-il de tourner d\'un quart de tour, régulièrement, sans claquer ni siffler fort ?');
          _dire('Moteur $nom : retour d\'un quart de tour en sens inverse…');
          await _pas(axe, -800);
          if (!tourne) {
            defauts.add('Moteur $nom : vibre sans tourner → paires de bobines ; tourne de trop ou pas assez → cavaliers M0 M1 M2 ; '
                'rien → STEP $axe, Vref, embase');
            continue;
          }
          final retour = await _demander('Est-il revenu à sa position de départ, en tournant dans l\'autre sens ?');
          if (!retour) defauts.add('Moteur $nom ne revient pas : DIR $axe (fil ou broche) ou pas perdus (Vref trop bas)');
        }
        final tiede = await _demander(
            'Après au moins 1 minute sous tension, les radiateurs des 2 DRV8825 sont-ils seulement tièdes (doigt tenu sans peine) ?');
        if (!tiede) defauts.add('Drivers trop chauds : baisser le Vref, vérifier les radiateurs');
        return (defauts.isEmpty, defauts.isEmpty ? null : defauts.join(' · '));
      case 'fins_de_course':
        var x = false, y = false;
        if (liaison.appareil?.simule ?? false) {
          // Simulé : la prise d'origine appuie sur les 2 fins de course.
          await executeur.sequence('Montage : fins de course (simulé)', executeur.home);
        }
        if (!(liaison.appareil?.simule ?? false)) {
          final r0 = liaison.attendreLigne((l) => l.startsWith('FDC') || l.startsWith('ERR'), const Duration(seconds: 2));
          await liaison.envoyer('FDC?');
          final m0 = (await r0).split(RegExp(r'\s+'));
          final repos = [
            if (m0.length > 1 && m0[1] == '1') 'X',
            if (m0.length > 2 && m0[2] == '1') 'Y',
          ];
          if (repos.isNotEmpty) {
            return (false, '${repos.join(' et ')} lu déclenché au repos : contact débranché, câblé en C + NO au lieu de C + NC, '
                'ou X+/Y+ pas relié à X−/Y− sur le shield');
          }
        }
        _dire('Appuyer sur X− puis sur Y− (30 s)…');
        final fin = DateTime.now().add(const Duration(seconds: 30));
        while (DateTime.now().isBefore(fin) && !(x && y)) {
          final r = liaison.attendreLigne((l) => l.startsWith('FDC') || l.startsWith('ERR'), const Duration(seconds: 2));
          await liaison.envoyer('FDC?');
          final rep = await r;
          if (rep.startsWith('ERR')) return (false, 'Firmware sans FDC? : $rep');
          final m = rep.split(RegExp(r'\s+'));
          if (m.length > 2) {
            if (m[1] == '1' && !x) {
              x = true;
              _dire('X− vu. Appuyer sur Y−…');
            }
            if (m[2] == '1' && !y) {
              y = true;
              _dire('Y− vu.${x ? '' : ' Appuyer sur X−…'}');
            }
          }
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
        return (x && y, x && y ? null : 'Pas vu : ${[if (!x) 'X−', if (!y) 'Y−'].join(', ')}');
      case 'leds':
        return _testerLeds();
      case 'origine':
        await executeur.sequence('Montage : origine', executeur.home);
        final oui = await _demander('Le chariot est-il allé au fond à gauche, puis s\'est arrêté sur les 2 fins de course ?');
        return (oui, oui ? null : 'Mauvais sens ou fin de course non vu');
      case 'sens':
        if (liaison.xRecu == null) await executeur.sequence('Montage : origine', executeur.home);
        final a1 = profil.centreCase('a1')!, b1 = profil.centreCase('b1')!, b2 = profil.centreCase('b2')!;
        await executeur.sequence('Montage : droite', () => executeur.allerA(a1.$1, a1.$2, v: 60));
        await executeur.sequence('Montage : droite', () => executeur.allerA(b1.$1, b1.$2, v: 60));
        final droite = await _demander('Le chariot vient-il d\'aller d\'une case vers la DROITE (vers la colonne h) ?');
        await executeur.sequence('Montage : fond', () => executeur.allerA(b2.$1, b2.$2, v: 60));
        final fond = await _demander('Le chariot vient-il d\'aller d\'une case vers le FOND (vers la rangée 8) ?');
        // La droite du joueur est l'axe Y de la machine, le fond son axe X.
        return (droite && fond, droite && fond ? null : 'Inverser : ${[if (!droite) 'Y', if (!fond) 'X'].join(' et ')}');
      case 'course':
        await executeur.sequence('Montage : course', () async {
          // Coins de la course, calés sur les 4 centres calibrés (a1, h1, h8, a8) : (21 ; 315) déclenchait X−.
          // Gauche / droite du joueur = bouts de la course Y ; les x restent ceux des coins mesurés.
          final g = profil.grille;
          for (final (cx, cy) in [
            (g.a1.$1, Geometrie.courseYMin), (g.h1.$1, Geometrie.courseYMax),
            (g.h8.$1, Geometrie.courseYMax), (g.a8.$1, Geometrie.courseYMin),
            (g.a1.$1, g.a1.$2)]) {
            await executeur.allerA(cx, cy, v: 60);
          }
        });
        final oui = await _demander('Les 4 coins atteints sans accrochage ni bruit anormal ?');
        return (oui, oui ? null : 'Accrochage à localiser');
      case 'aimant':
        await executeur.sequence('Montage : impulsion', () async {
          await executeur.aimant(profil.prise);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          await executeur.aimant(0);
        });
        final oui = await _demander('L\'électroaimant a-t-il attiré l\'objet ?');
        return (oui, oui ? null : 'Vérifier MOSFET, PWM sur la broche 12 et 12 V');
      case 'cases':
        capteurs.demarrerTest();
        _dire('Poser puis retirer une pièce sur chaque case (voir le module Cases).');
        while (capteurs.testEnCours) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
        final n = capteurs.validees.length;
        return (n == 64, n == 64 ? null : '$n/64 cases validées');
      case 'calibration':
        final err = Profil.verifierGrille(profil.a1, profil.h8);
        if (err != null) return (false, err);
        final simule = liaison.appareil?.simule ?? false;
        // Les 4 coins : après le quart de tour, a1 et h8 mesurés peuvent tomber sur la théorie.
        final g = profil.grille, t = Grille.theorique;
        if (!simule && g.a1 == t.a1 && g.h1 == t.h1 && g.a8 == t.a8 && g.h8 == t.h8) {
          return (false, 'Grille par défaut : faire « a1 ici » et « h8 ici » dans Mouvement');
        }
        final e4 = profil.centreCase('e4')!;
        await executeur.sequence('Montage : e4', () => executeur.allerA(e4.$1, e4.$2));
        final oui = await _demander('L\'électroaimant est-il bien sous le centre de e4 ?');
        return (oui, oui ? null : 'Refaire a1 et h8');
      case 'force':
        final manquants = [for (final p in 'PNBRQK'.split('')) if (!profil.forces.containsKey(p)) p];
        return (manquants.isEmpty, manquants.isEmpty ? null : 'Non mesurés : ${manquants.join(' ')}');
      case 'essai':
        cerveau.nouvellePartie();
        await cerveau.jouer('e4', executer: true);
        await liaison.envoyer('CASES?');
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final e2 = capteurs.etat[1 * 8 + 4], e4 = capteurs.etat[3 * 8 + 4];
        final capteursOk = !e2 && e4;
        final oui = await _demander('Le pion est-il arrivé au centre de e4, debout ?');
        final defauts = [
          if (!capteursOk) 'Cases : e2 ${e2 ? 'fermée' : 'ouverte'}, e4 ${e4 ? 'fermée' : 'ouverte'}',
          if (!oui) 'Pion mal posé',
        ];
        return (defauts.isEmpty, defauts.isEmpty ? null : defauts.join(' · '));
      default:
        throw ArgumentError('Étape inconnue : $id');
    }
  }

  Map<String, Object?> versJson() => {
        'faites': faites,
        'total': etapes.length,
        'prochaine': prochaine,
        'test_en_cours': enTest,
        'question': question,
        'message': message,
        'etapes': [
          for (final e in etapes)
            {'id': e.id, 'titre': e.titre, 'statut': statutDe(e.id).name, 'note': notes[e.id]}
        ],
      };
}

/// Écran « Montage » de l'atelier.
class PanneauMontage extends StatefulWidget {
  const PanneauMontage({super.key, required this.montage, required this.executeur});

  final Montage montage;
  final Executeur executeur;

  @override
  State<PanneauMontage> createState() => _PanneauMontageState();
}

class _PanneauMontageState extends State<PanneauMontage> {
  String? ouverte;

  Montage get m => widget.montage;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([m, widget.executeur]),
      builder: (context, _) {
        final choisie = ouverte ?? m.enTest ?? m.prochaine ?? Montage.etapes.last.id;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 300,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Montage', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${m.faites} / ${Montage.etapes.length} étapes validées',
                    style: const TextStyle(color: C.texteFaible)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                    value: m.faites / Montage.etapes.length, color: C.texte, backgroundColor: C.bord),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(children: [
                    for (final (n, e) in Montage.etapes.indexed)
                      Material(
                        color: e.id == choisie ? C.surface2 : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: ListTile(
                          dense: true,
                          leading: _Pastille(m.statutDe(e.id), n + 1),
                          title: Text(e.titre, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: m.notes[e.id] == null
                              ? null
                              : Text(m.notes[e.id]!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: C.texteFaible)),
                          onTap: () => setState(() => ouverte = e.id),
                        ),
                      ),
                  ]),
                ),
                TextButton(onPressed: m.remettreAZero, child: const Text('Tout reprendre à zéro')),
              ]),
            ),
            const SizedBox(width: 24),
            Expanded(child: _detail(Montage.etapes.firstWhere((e) => e.id == choisie))),
          ]),
        );
      },
    );
  }

  Widget _detail(EtapeMontage e) {
    final n = Montage.etapes.indexOf(e) + 1;
    final enTest = m.enTest == e.id;
    final st = m.statutDe(e.id);
    return ListView(children: [
      Text('Étape $n · ${e.titre}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      for (final (i, c) in e.consignes.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 22, child: Text('${i + 1}.', style: const TextStyle(color: C.texteFaible))),
            Expanded(child: Text(c)),
          ]),
        ),
      const SizedBox(height: 10),
      Text('Test : ${e.test}', style: const TextStyle(fontSize: 12, color: C.texteFaible)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton(
          onPressed: m.enTest == null ? () => m.tester(e.id).catchError((Object _) {}) : null,
          child: Text(enTest ? 'Test en cours…' : 'Tester'),
        ),
        if (enTest)
          OutlinedButton(
            onPressed: () {
              widget.executeur.arreter();
              if (e.id == 'cases') m.capteurs.arreterTest();
              m.annuler();
            },
            child: const Text('Arrêter'),
          ),
        if (!enTest) ...[
          OutlinedButton(onPressed: () => m.valider(e.id, true, 'validé à la main'), child: const Text('Marquer OK')),
          OutlinedButton(onPressed: () => m.valider(e.id, false), child: const Text('Marquer en problème')),
        ],
      ]),
      if (enTest && m.message != null)
        Padding(padding: const EdgeInsets.only(top: 12), child: Text(m.message!)),
      if (enTest && widget.executeur.etape != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(widget.executeur.etape!, style: const TextStyle(color: C.texteFaible)),
        ),
      if (enTest && m.question != null)
        Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: C.texte), borderRadius: BorderRadius.circular(8)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.question!, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              FilledButton(onPressed: () => m.repondre(true), child: const Text('Oui')),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: () => m.repondre(false), child: const Text('Non')),
            ]),
          ]),
        ),
      if (!enTest && st != Statut.aFaire)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            st == Statut.ok
                ? 'Réussi${m.notes[e.id] == null ? '' : ' · ${m.notes[e.id]}'}'
                : 'Problème${m.notes[e.id] == null ? '' : ' : ${m.notes[e.id]}'}',
            style: TextStyle(color: st == Statut.ok ? const Color(0xFF69F0AE) : C.ecart),
          ),
        ),
    ]);
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.statut, this.numero);

  final Statut statut;
  final int numero;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = switch (statut) {
      Statut.ok => (const Color(0xFF69F0AE), '✓'),
      Statut.probleme => (C.ecart, '!'),
      Statut.enCours => (const Color(0xFFFFE082), '…'),
      Statut.aFaire => (C.bord, '$numero'),
    };
    return CircleAvatar(
      radius: 12,
      backgroundColor: fond,
      child: Text(texte, style: const TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.w800)),
    );
  }
}
