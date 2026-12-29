/// Connexion au compte Lichess (OAuth2 avec PKCE) et conservation de l'accès.
/// L'appli ne voit jamais le mot de passe : il est saisi sur la page de Lichess.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'api_lichess.dart';

/// Ouvre la page de Lichess et rend l'adresse de retour (avec le code), propre à chaque appareil.
typedef Navigateur = Future<Uri> Function(Uri Function(String retour) page, Future<void> annulation);

class CompteLichess {
  CompteLichess(this.api, this.fichier);

  final ApiLichess api;

  /// Fichier privé où est gardé l'accès (jamais le mot de passe).
  final File fichier;

  String? pseudo;
  bool get connecte => api.jeton != null;

  void charger() {
    try {
      if (!fichier.existsSync()) return;
      final j = jsonDecode(fichier.readAsStringSync()) as Map<String, dynamic>;
      api.jeton = j['jeton'] as String?;
      pseudo = j['pseudo'] as String?;
    } catch (_) {
      api.jeton = null;
      pseudo = null;
    }
  }

  static String _hasard(int octets) {
    final r = Random.secure();
    return base64Url.encode([for (var i = 0; i < octets; i++) r.nextInt(256)]).replaceAll('=', '');
  }

  static String defiPkce(String verificateur) =>
      base64Url.encode(sha256.convert(ascii.encode(verificateur)).bytes).replaceAll('=', '');

  Future<void> connecter(Navigateur navigateur, Future<void> annulation) async {
    final verificateur = _hasard(48);
    final etat = _hasard(16);
    late String adresseRetour;
    final reponse = await navigateur((retour) {
      adresseRetour = retour;
      return api.pageConnexion(retour: retour, defi: defiPkce(verificateur), etat: etat);
    }, annulation);
    final q = reponse.queryParameters;
    if (q['state'] != etat) throw const ErreurLichess('Réponse de Lichess inattendue, recommencer');
    final code = q['code'];
    if (code == null) throw const ErreurLichess('Connexion à Lichess refusée');
    api.jeton = null;
    api.jeton = await api.echangerCode(code: code, verificateur: verificateur, retour: adresseRetour);
    try {
      pseudo = await api.pseudo();
    } catch (_) {
      api.jeton = null;
      rethrow;
    }
    _enregistrer();
  }

  void _enregistrer() {
    fichier.parent.createSync(recursive: true);
    if (!fichier.existsSync()) fichier.createSync();
    // Sur le Mac, lisible par le seul utilisateur.
    if (Platform.isMacOS) Process.runSync('chmod', ['600', fichier.path]);
    fichier.writeAsStringSync(jsonEncode({'jeton': api.jeton, 'pseudo': pseudo}));
  }

  /// Retire l'accès chez Lichess puis l'efface de l'appareil.
  Future<void> deconnecter() async {
    try {
      if (connecte) await api.revoquer();
    } catch (_) {
      // Hors ligne : l'accès reste révocable sur lichess.org (Préférences → Sécurité).
    }
    api.jeton = null;
    pseudo = null;
    if (fichier.existsSync()) fichier.deleteSync();
  }
}

/// Sur le Mac : Lichess renvoie vers un petit serveur ouvert le temps de la connexion, sur ce seul ordinateur.
Future<Uri> navigateurDeBureau(Uri Function(String retour) page, Future<void> annulation,
    {Future<void> Function(Uri)? ouvrir}) async {
  final serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final retour = Completer<Uri>();
  serveur.listen((r) async {
    final ok = r.uri.path == '/lichess';
    r.response.statusCode = ok ? 200 : 404;
    if (ok) {
      r.response.headers.contentType = ContentType.html;
      r.response.write('<!doctype html><meta charset="utf-8"><title>ECHECS</title>'
          '<p style="font:20px sans-serif">C\'est fait : revenez à l\'atelier ECHECS.</p>');
    }
    await r.response.close();
    if (ok && !retour.isCompleted) retour.complete(r.uri);
  });
  unawaited(annulation.then((_) {
    if (!retour.isCompleted) retour.completeError(const ErreurLichess('Connexion annulée'));
  }));
  try {
    final uri = page('http://127.0.0.1:${serveur.port}/lichess');
    if (ouvrir != null) {
      await ouvrir(uri);
    } else {
      await Process.run('open', [uri.toString()]);
    }
    return await retour.future.timeout(const Duration(minutes: 5),
        onTimeout: () => throw const ErreurLichess('Connexion à Lichess abandonnée (trop long)'));
  } finally {
    await serveur.close(force: true);
  }
}
