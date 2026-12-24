import 'dart:io';

import 'package:flutter/foundation.dart';

import 'chemins.dart';

enum Niveau { info, envoi, recu, pilote, erreur, chessLink }

class Ligne {
  Ligne(this.heure, this.niveau, this.texte);

  final DateTime heure;
  final Niveau niveau;
  final String texte;

  String get heureTexte {
    String deux(int n) => n.toString().padLeft(2, '0');
    final ms = heure.millisecond.toString().padLeft(3, '0');
    return '${deux(heure.hour)}:${deux(heure.minute)}:${deux(heure.second)}.$ms';
  }

  String get prefixe => switch (niveau) {
        Niveau.info => '   ',
        Niveau.envoi => '>> ',
        Niveau.recu => '<< ',
        Niveau.pilote => '[C]',
        Niveau.erreur => '!! ',
        Niveau.chessLink => 'CL ',
      };

  @override
  String toString() => '$heureTexte $prefixe $texte';
}

/// Journal de l'atelier : affiché à l'écran et recopié dans
/// ~/Jeux d'echec/atelier/journal.log (lisible par Claude).
class Journal extends ChangeNotifier {
  static const int maxLignes = 500;

  final List<Ligne> lignes = [];
  IOSink? _fichier;

  void demarrer() {
    try {
      Chemins.atelier.createSync(recursive: true);
      _fichier = Chemins.journal.openWrite(mode: FileMode.append);
      info('--- Atelier démarré ---');
    } catch (e) {
      lignes.add(Ligne(DateTime.now(), Niveau.erreur, 'Journal fichier impossible : $e'));
    }
  }

  void ajouter(Niveau niveau, String texte) {
    final ligne = Ligne(DateTime.now(), niveau, texte);
    lignes.add(ligne);
    if (lignes.length > maxLignes) lignes.removeAt(0);
    _fichier?.writeln(ligne.toString());
    notifyListeners();
  }

  void info(String t) => ajouter(Niveau.info, t);
  void envoi(String t) => ajouter(Niveau.envoi, t);
  void recu(String t) => ajouter(Niveau.recu, t);
  void pilote(String t) => ajouter(Niveau.pilote, t);
  void erreur(String t) => ajouter(Niveau.erreur, t);

  void effacer() {
    lignes.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _fichier?.close();
    super.dispose();
  }
}
