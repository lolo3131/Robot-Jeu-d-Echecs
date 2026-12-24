import 'dart:io';

/// Dossiers partagés entre l'atelier et Claude.
/// L'appli Mac n'est pas en bac à sable : elle écrit dans le dossier du projet.
class Chemins {
  static String get maison => Platform.environment['HOME'] ?? '.';

  /// Sur Android, dossier privé de l'appli (donné au démarrage) ; sur le Mac, le dossier du projet.
  static String? base;

  static Directory get projet => Directory(base ?? "$maison/Jeux d'echec");
  static Directory get atelier => Directory('${projet.path}/atelier');
  static Directory get pilote => Directory('${atelier.path}/pilote');
  static File get journal => File('${atelier.path}/journal.log');
  static File get etat => File('${atelier.path}/etat.json');
}
