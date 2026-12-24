import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'chemins.dart';
import 'journal.dart';

/// Chaîne de fabrication du firmware de l'ESP32, lancée depuis l'atelier :
/// arduino-cli (installé par Homebrew) et le cœur ESP32 d'Espressif.
class OutilsFirmware extends ChangeNotifier {
  OutilsFirmware(this.journal);

  final Journal journal;

  static const String brew = '/opt/homebrew/bin/brew';
  static const String cli = '/opt/homebrew/bin/arduino-cli';
  static const String fqbn = 'esp32:esp32:esp32:PartitionScheme=min_spiffs,UploadSpeed=115200'; // 921600 échoue avec le CH340 (06/12)
  static const String indexEsp32 =
      'https://espressif.github.io/arduino-esp32/package_esp32_index.json';

  static Directory get dossierFirmware => Directory('${Chemins.projet.path}/firmware');
  static Directory get croquis => Directory('${dossierFirmware.path}/echecs_esp32');
  static Directory get sortie => Directory('${dossierFirmware.path}/build');
  static File get binaire => File('${sortie.path}/echecs_esp32.ino.bin');

  /// Index réduit à l'ESP32 « classique » (sans RISC-V, débogueurs ni autres puces).
  static File get indexReduit => File('${dossierFirmware.path}/package_esp32seul_index.json');

  /// Seuls outils gardés : compilateur Xtensa, outil de flashage, systèmes de
  /// fichiers et bibliothèques précompilées de l'ESP32 seul.
  static const Set<String> outilsGardes = {
    'esp-x32',
    'esptool_py',
    'mklittlefs',
    'mkspiffs',
    'esp32-libs',
  };

  bool? cliPresent;
  bool? coeurEsp32;
  List<String> ports = [];
  String? tache;
  DateTime? derniereCompilation;
  int? tailleBinaire;

  bool get occupe => tache != null;

  /// Dernier résultat de chaque tâche (pour Claude).
  final Map<String, Object?> resultats = {};

  Map<String, String> get _env => {
        ...Platform.environment,
        'PATH': '/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin',
      };

  /// Lance un programme, recopie sa sortie dans le journal, renvoie (code, texte).
  Future<(int, String)> _executer(String exe, List<String> args, {String? titre}) async {
    journal.info('\$ ${exe.split('/').last} ${args.join(' ')}');
    final texte = StringBuffer();
    final Process p;
    try {
      p = await Process.start(exe, args, environment: _env, workingDirectory: Chemins.projet.path);
    } catch (e) {
      journal.erreur('Impossible de lancer $exe : $e');
      return (-1, '$e');
    }
    // Les barres de progression des téléchargements arrivent 5 fois par seconde :
    // on n'en garde qu'une tous les 10 %.
    final dernierPalier = <String, int>{};
    final progression = RegExp(r'^\s*(\S+) .* (\d+)\.\d+%');
    void lire(Stream<List<int>> flux, bool erreur) {
      flux.transform(utf8.decoder).transform(const LineSplitter()).listen((l) {
        texte.writeln(l);
        if (l.trim().isEmpty) return;
        final m = progression.firstMatch(l);
        if (m != null) {
          final palier = int.parse(m.group(2)!) ~/ 10;
          if (dernierPalier[m.group(1)!] == palier) return;
          dernierPalier[m.group(1)!] = palier;
        }
        journal.info(erreur ? '  ! $l' : '  $l');
      });
    }

    lire(p.stdout, false);
    lire(p.stderr, true);
    final code = await p.exitCode;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (code != 0) journal.erreur('${titre ?? exe.split('/').last} : code de sortie $code');
    return (code, texte.toString());
  }

  /// Lance un programme (ex. « brew install stockfish ») avec sortie dans le journal.
  Future<(int, String)> lancer(String exe, List<String> args) => _executer(exe, args);

  Future<T> _tache<T>(String nom, Future<T> Function() f) async {
    if (occupe) throw StateError('Déjà occupé : $tache');
    tache = nom;
    notifyListeners();
    try {
      final r = await f();
      resultats[nom] = {'resultat': r, 'fin': DateTime.now().toIso8601String()};
      return r;
    } catch (e) {
      resultats[nom] = {'erreur': '$e', 'fin': DateTime.now().toIso8601String()};
      rethrow;
    } finally {
      tache = null;
      notifyListeners();
    }
  }

  Future<Map<String, Object?>> verifier() async {
    cliPresent = File(cli).existsSync();
    coeurEsp32 = false;
    if (cliPresent!) {
      final (code, texte) = await _executer(cli, ['core', 'list']);
      coeurEsp32 = code == 0 && texte.contains('esp32:esp32');
    }
    listerPorts();
    if (binaire.existsSync()) {
      tailleBinaire = binaire.lengthSync();
      derniereCompilation ??= binaire.lastModifiedSync();
    }
    notifyListeners();
    return versJson();
  }

  /// Installe arduino-cli et le cœur ESP32, limité à l'ESP32 retenu
  /// (l'index officiel ferait télécharger les outils de toutes les puces).
  /// Les archives déjà téléchargées sont réutilisées : on reprend où on en était.
  Future<bool> installer() => _tache('installation des outils (ESP32 seul)', () async {
        if (!File(cli).existsSync()) {
          if (!File(brew).existsSync()) {
            journal.erreur('Homebrew introuvable ($brew)');
            return false;
          }
          final r = await _executer(brew, ['install', 'arduino-cli']);
          if (r.$1 != 0) return false;
        }
        // Une installation précédente encore en cours (lancée avant un redémarrage de l'atelier).
        await Process.run('/usr/bin/pkill', ['-f', 'arduino-cli core']);

        journal.info('Téléchargement de l\'index Espressif…');
        final complet = await _telecharger(indexEsp32);
        final reduit = _reduire(complet);
        dossierFirmware.createSync(recursive: true);
        indexReduit.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(reduit));

        // L'index complet déjà en cache ferait revenir toutes les dépendances : on le met de côté.
        final cache = File('${Chemins.maison}/Library/Arduino15/package_esp32_index.json');
        if (cache.existsSync()) cache.renameSync('${cache.path}.complet');

        final url = Uri.file(indexReduit.path).toString();
        final index = await _executer(cli, ['core', 'update-index', '--additional-urls', url]);
        if (index.$1 != 0) return false;
        final coeur = await _executer(cli, ['core', 'install', 'esp32:esp32', '--additional-urls', url]);
        await verifier();
        return coeur.$1 == 0;
      });

  Future<String> _telecharger(String url) async {
    final client = HttpClient();
    try {
      final requete = await client.getUrl(Uri.parse(url));
      final reponse = await requete.close();
      if (reponse.statusCode != 200) {
        throw HttpException('HTTP ${reponse.statusCode} pour $url');
      }
      return await reponse.transform(utf8.decoder).join();
    } finally {
      client.close();
    }
  }

  static List<int> _version(String v) =>
      v.split('.').map((x) => int.tryParse(x) ?? 0).toList();

  static int _comparer(String a, String b) {
    final x = _version(a), y = _version(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }

  Map<String, Object?> _reduire(String texte) {
    final j = jsonDecode(texte) as Map<String, dynamic>;
    final paquet = (j['packages'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((p) => p['name'] == 'esp32');
    final plateformes = (paquet['platforms'] as List)
        .cast<Map<String, dynamic>>()
        .where((p) => p['architecture'] == 'esp32' && !(p['version'] as String).contains('-'))
        .toList()
      ..sort((a, b) => _comparer(b['version'] as String, a['version'] as String));
    final derniere = Map<String, dynamic>.from(plateformes.first);
    final dependances = (derniere['toolsDependencies'] as List)
        .cast<Map<String, dynamic>>()
        .where((d) => outilsGardes.contains(d['name']))
        .toList();
    derniere['toolsDependencies'] = dependances;
    final cles = dependances.map((d) => '${d['name']}@${d['version']}').toSet();
    final outils = (paquet['tools'] as List)
        .cast<Map<String, dynamic>>()
        .where((t) => cles.contains('${t['name']}@${t['version']}'))
        .toList();
    journal.info('Index réduit : esp32 ${derniere['version']}, '
        'outils gardés : ${cles.join(', ')}');
    return {
      'packages': [
        {...paquet, 'platforms': [derniere], 'tools': outils}
      ]
    };
  }

  List<String> listerPorts() {
    try {
      ports = Directory('/dev')
          .listSync()
          .map((e) => e.path)
          .where((p) =>
              p.startsWith('/dev/cu.') &&
              (p.contains('usbserial') ||
                  p.contains('wchusbserial') ||
                  p.contains('SLAB') ||
                  p.contains('usbmodem')))
          .toList()
        ..sort();
    } catch (_) {
      ports = [];
    }
    notifyListeners();
    return ports;
  }

  Future<bool> compiler() => _tache('compilation', () async {
        sortie.createSync(recursive: true);
        final (c, _) = await _executer(
            cli, ['compile', '--fqbn', fqbn, '--output-dir', sortie.path, croquis.path],
            titre: 'Compilation');
        if (c == 0 && binaire.existsSync()) {
          tailleBinaire = binaire.lengthSync();
          derniereCompilation = DateTime.now();
          journal.info('Firmware compilé : ${(tailleBinaire! / 1024).toStringAsFixed(0)} ko');
        }
        return c == 0;
      });

  Future<bool> televerser(String? port) => _tache('téléversement USB', () async {
        final p = port ?? (listerPorts().length == 1 ? ports.first : null);
        if (p == null) {
          journal.erreur(ports.isEmpty
              ? 'Aucun ESP32 branché en USB'
              : 'Plusieurs ports USB : préciser lequel (${ports.join(', ')})');
          return false;
        }
        final (c, _) = await _executer(
            cli, ['upload', '-p', p, '--fqbn', fqbn, '--input-dir', sortie.path, croquis.path],
            titre: 'Téléversement');
        if (c == 0) journal.info('Firmware téléversé sur $p');
        return c == 0;
      });

  Map<String, Object?> versJson() => {
        'arduino_cli': cliPresent,
        'coeur_esp32': coeurEsp32,
        'ports_usb': ports,
        'tache_en_cours': tache,
        'croquis': croquis.path,
        'binaire': binaire.existsSync() ? binaire.path : null,
        'taille_ko': tailleBinaire == null ? null : (tailleBinaire! / 1024).round(),
        'compile_le': derniereCompilation?.toIso8601String(),
        'resultats': resultats,
      };
}
