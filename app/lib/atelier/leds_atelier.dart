import 'dart:async';

import 'package:flutter/material.dart';

import 'cerveau.dart';
import 'liaison.dart';

/// Commande à la main des 8 LED (page LED de l'atelier).
/// Chaque ordre reste court (`LED n r g b`, 20 octets au plus) et attend la réponse.
class LedsAtelier extends ChangeNotifier {
  LedsAtelier(this.liaison, this.cerveau) {
    liaison.addListener(_surveiller);
    cerveau.executeur.addListener(_surveiller);
    cerveau.addListener(notifyListeners);
  }

  final Liaison liaison;
  final Cerveau cerveau;

  static const Map<String, (int, int, int)> couleurs = {
    'blanc': (255, 255, 255),
    'rouge': (255, 0, 0),
    'vert': (0, 255, 0),
    'bleu': (0, 0, 255),
    'orange': (255, 100, 0),
  };

  /// Couleur des prochaines LED allumées.
  String couleur = 'blanc';

  /// Couleur de chaque LED allumée par cette page (indice 0 = LED 1) ; null = éteinte.
  final List<String?> etat = List<String?>.filled(8, null);

  /// Vrai quand cette page a pris les LED (sinon le firmware affiche le statut).
  bool prises = false;
  String? erreur;

  bool _robot = false;
  Future<void> _file = Future<void>.value();

  bool get connecte => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible;
  bool get libre => connecte && !cerveau.partieLancee;

  void choisirCouleur(String c) {
    if (!couleurs.containsKey(c)) throw FormatException('Couleur inconnue : $c (${couleurs.keys.join(', ')})');
    couleur = c;
    notifyListeners();
  }

  /// Allume ou éteint la LED n (1 à 8), ou toutes (n = 0).
  Future<void> regler(int n, bool allumer) => _enFile(() async {
        if (n < 0 || n > 8) throw const FormatException('LED de 1 à 8, ou 0 pour toutes');
        _verifier();
        // Première prise en main : tout éteindre pour ne pas revoir d'anciennes couleurs.
        if (!prises && n != 0) await _ordre('LED 0 0 0 0');
        if (!prises) etat.fillRange(0, 8, null);
        final nom = allumer ? couleur : null;
        final (r, g, b) = allumer ? couleurs[couleur]! : (0, 0, 0);
        await _ordre('LED $n $r $g $b');
        prises = true;
        if (n == 0) {
          etat.fillRange(0, 8, nom);
        } else {
          etat[n - 1] = nom;
        }
      });

  /// Rend les LED au firmware (statut et jauge de l'électroaimant).
  Future<void> rendre() => _enFile(() async {
        _verifier();
        await _ordre('LED STATUT');
        _oublier();
      });

  void _verifier() {
    if (!connecte) throw StateError('Pas de liaison avec l\'échiquier');
    if (cerveau.partieLancee) throw StateError('Partie lancée : les LED sont au jeu');
  }

  Future<void> _ordre(String ligne) async {
    final rep = liaison.attendreLigne(
        (l) => l.startsWith('OK LED') || l.startsWith('ERR LED'), const Duration(seconds: 3));
    rep.ignore();
    await liaison.envoyer(ligne);
    final l = await rep;
    if (l.startsWith('ERR')) throw StateError('LED refusé : $l');
  }

  /// Un ordre à la fois, même si l'on clique vite.
  Future<void> _enFile(Future<void> Function() action) {
    final suite = _file.then((_) async {
      erreur = null;
      try {
        await action();
      } catch (e) {
        erreur = '$e';
        rethrow;
      } finally {
        notifyListeners();
      }
    });
    _file = suite.catchError((Object _) {});
    return suite;
  }

  void _oublier() {
    prises = false;
    etat.fillRange(0, 8, null);
  }

  void _surveiller() {
    // Liaison perdue, séquence du robot (HOME) : le firmware a pu reprendre les LED.
    final robot = cerveau.executeur.enCours;
    if (!connecte || (_robot && !robot)) _oublier();
    _robot = robot;
    notifyListeners();
  }

  Map<String, Object?> versJson() => {'prises': prises, 'couleur': couleur, 'leds': etat, 'erreur': erreur};

  @override
  void dispose() {
    liaison.removeListener(_surveiller);
    cerveau.executeur.removeListener(_surveiller);
    cerveau.removeListener(notifyListeners);
    super.dispose();
  }
}
