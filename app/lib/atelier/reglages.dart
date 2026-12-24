import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'chemins.dart';
import '../commun/i18n.dart';

/// Façon de compter le temps.
enum Cadence { aucune, parCoup, partie }

/// Couleurs proposées pour les LED (nom → rouge, vert, bleu).
const Map<String, (int, int, int)> couleursLed = {
  'blanc': (255, 255, 255),
  'bleu': (0, 40, 255),
  'cyan': (0, 220, 200),
  'vert': (0, 255, 0),
  'jaune': (255, 190, 0),
  'orange': (255, 97, 0),
  'rouge': (255, 0, 0),
  'violet': (150, 0, 255),
  'rose': (255, 0, 110),
};

/// Réglages de jeu, communs à l'appli Android et à l'atelier Mac (reglages.json).
class Reglages extends ChangeNotifier {
  // LED
  bool ledsJeu = true;
  int luminosite = 100; // % de la puissance maximale autorisée par le firmware
  String couleurJouer = 'vert';
  String couleurRobot = 'orange';
  String couleurAlerte = 'rouge';
  String couleurBlancs = 'blanc';
  String couleurNoirs = 'bleu';
  bool niveauLeds = true;

  // Avantage calculé par Stockfish
  bool evaluationLeds = true;
  bool evaluationEcran = false;

  // Langue (« auto » : celle de l'appareil) et annonce vocale du coup du robot
  String langueChoisie = 'auto';
  bool annonceRobot = false;

  // Pendule
  Cadence cadence = Cadence.aucune;
  int secondesParCoup = 10;
  int minutes = 10;
  int increment = 0; // secondes ajoutées après chaque coup
  bool perteAuTemps = true;
  bool vibration = true;

  // Aides
  bool annulationPermise = true;
  bool indicePermis = false;

  bool _charge = false;

  static File get _fichier => File('${Chemins.atelier.path}/reglages.json');

  Map<String, Object?> versJson() => {
        'langue': langueChoisie,
        'annonce_robot': annonceRobot,
        'leds_jeu': ledsJeu,
        'luminosite': luminosite,
        'couleur_jouer': couleurJouer,
        'couleur_robot': couleurRobot,
        'couleur_alerte': couleurAlerte,
        'couleur_blancs': couleurBlancs,
        'couleur_noirs': couleurNoirs,
        'niveau_leds': niveauLeds,
        'evaluation_leds': evaluationLeds,
        'evaluation_ecran': evaluationEcran,
        'cadence': cadence.name,
        'secondes_par_coup': secondesParCoup,
        'minutes': minutes,
        'increment': increment,
        'perte_au_temps': perteAuTemps,
        'vibration': vibration,
        'annulation_permise': annulationPermise,
        'indice_permis': indicePermis,
      };

  /// Applique les valeurs présentes et valables ; les autres sont ignorées.
  void appliquer(Map<String, dynamic> j) {
    bool b(String cle, bool defaut) => j[cle] is bool ? j[cle] as bool : defaut;
    int n(String cle, int defaut, int min, int max) =>
        j[cle] is num ? (j[cle] as num).toInt().clamp(min, max).toInt() : defaut;
    String c(String cle, String defaut) => couleursLed.containsKey(j[cle]) ? j[cle] as String : defaut;
    if (const {'auto', 'fr', 'en', 'es'}.contains(j['langue'])) langueChoisie = j['langue'] as String;
    annonceRobot = b('annonce_robot', annonceRobot);
    ledsJeu = b('leds_jeu', ledsJeu);
    luminosite = n('luminosite', luminosite, 40, 100);
    couleurJouer = c('couleur_jouer', couleurJouer);
    couleurRobot = c('couleur_robot', couleurRobot);
    couleurAlerte = c('couleur_alerte', couleurAlerte);
    couleurBlancs = c('couleur_blancs', couleurBlancs);
    couleurNoirs = c('couleur_noirs', couleurNoirs);
    niveauLeds = b('niveau_leds', niveauLeds);
    evaluationLeds = b('evaluation_leds', evaluationLeds);
    evaluationEcran = b('evaluation_ecran', evaluationEcran);
    cadence = Cadence.values.asNameMap()[j['cadence']] ?? cadence;
    secondesParCoup = n('secondes_par_coup', secondesParCoup, 3, 600);
    minutes = n('minutes', minutes, 1, 180);
    increment = n('increment', increment, 0, 60);
    perteAuTemps = b('perte_au_temps', perteAuTemps);
    vibration = b('vibration', vibration);
    annulationPermise = b('annulation_permise', annulationPermise);
    indicePermis = b('indice_permis', indicePermis);
  }

  void charger() {
    _charge = true;
    try {
      if (_fichier.existsSync()) appliquer(jsonDecode(_fichier.readAsStringSync()) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Réglages illisibles : $e');
    }
    choixLangue.value = langueChoisie;
    notifyListeners();
  }

  /// Modifie, enregistre et prévient les écrans et les LED.
  void changer(void Function() modification) {
    modification();
    choixLangue.value = langueChoisie;
    if (_charge) {
      try {
        _fichier.writeAsStringSync(jsonEncode(versJson()));
      } catch (e) {
        debugPrint('Réglages non enregistrés : $e');
      }
    }
    notifyListeners();
  }

  /// Résumé de la cadence, à afficher.
  String get resumeCadence => switch (cadence) {
        Cadence.aucune => 'Sans limite de temps',
        Cadence.parCoup => '$secondesParCoup s par coup',
        Cadence.partie => '$minutes min${increment > 0 ? ' + $increment s par coup' : ''} chacun',
      };
}
