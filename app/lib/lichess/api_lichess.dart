/// Accès à Lichess (Board API). Dart pur, sans Flutter : essayable avec un faux serveur.
/// Documentation : https://lichess.org/api (Board, Challenges, OAuth PKCE).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Refus ou panne côté Lichess, avec un message lisible par le joueur.
class ErreurLichess implements Exception {
  const ErreurLichess(this.message, [this.code = 0]);

  final String message;
  final int code; // code HTTP, 0 = pas de réponse

  /// Le serveur n'a pas répondu (ou a échoué) : l'ordre peut être renvoyé.
  bool get passagere => code == 0 || code == 429 || code >= 500;

  @override
  String toString() => message;
}

/// Une réponse qui reste ouverte : une ligne JSON par événement, des lignes vides pour la garder en vie.
class FluxLichess {
  FluxLichess._(this._client);

  final HttpClient _client;
  final StreamController<Map<String, dynamic>> _evenements = StreamController<Map<String, dynamic>>();
  bool _ferme = false;

  Stream<Map<String, dynamic>> get evenements => _evenements.stream;

  void fermer() {
    if (_ferme) return;
    _ferme = true;
    _client.close(force: true);
    if (!_evenements.isClosed) _evenements.close();
  }
}

class ApiLichess {
  ApiLichess({Uri? base, this.silenceMax = const Duration(seconds: 45)})
      : base = base ?? Uri.parse('https://lichess.org');

  final Uri base;

  /// Un flux muet plus longtemps que cela est considéré comme coupé.
  final Duration silenceMax;

  static const String idClient = 'fr.laurent.echecs';
  static const String droits = 'board:play challenge:read challenge:write';
  static const Duration _delai = Duration(seconds: 15);

  String? jeton;

  Uri adresse(String chemin, [Map<String, String>? requete]) =>
      base.replace(path: chemin, queryParameters: requete == null || requete.isEmpty ? null : requete);

  /// Page de connexion à ouvrir dans le navigateur (le mot de passe n'est saisi que sur Lichess).
  Uri pageConnexion({required String retour, required String defi, required String etat}) => adresse('/oauth', {
        'response_type': 'code',
        'client_id': idClient,
        'redirect_uri': retour,
        'code_challenge_method': 'S256',
        'code_challenge': defi,
        'scope': droits,
        'state': etat,
      });

  HttpClient _nouveauClient() => HttpClient()
    ..connectionTimeout = _delai
    ..userAgent = 'ECHECS echiquier connecte';

  Future<HttpClientRequest> _ouvrir(HttpClient client, String methode, Uri uri, Map<String, String>? formulaire) async {
    final r = await client.openUrl(methode, uri);
    r.followRedirects = false;
    final j = jeton;
    if (j != null) r.headers.set(HttpHeaders.authorizationHeader, 'Bearer $j');
    r.headers.set(HttpHeaders.acceptHeader, 'application/x-ndjson, application/json');
    if (formulaire != null) {
      final corps = utf8.encode(Uri(queryParameters: formulaire).query);
      r.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      r.contentLength = corps.length;
      r.add(corps);
    }
    return r;
  }

  static String _motif(int code, String corps) {
    String? detail;
    try {
      final j = jsonDecode(corps);
      if (j is Map && j['error'] != null) {
        final e = j['error'];
        detail = e is String ? e : jsonEncode(e);
      }
    } catch (_) {}
    return switch (code) {
      401 => 'Lichess : connexion expirée, se reconnecter au compte',
      429 => 'Lichess demande d\'attendre une minute',
      404 => 'Lichess : introuvable',
      >= 500 => 'Lichess est indisponible',
      _ => 'Lichess refuse : ${detail ?? 'erreur $code'}',
    };
  }

  Future<Map<String, dynamic>> _requete(String methode, String chemin,
      {Map<String, String>? formulaire, Map<String, String>? requete}) async {
    final client = _nouveauClient();
    try {
      final r = await _ouvrir(client, methode, adresse(chemin, requete), formulaire).timeout(_delai);
      final reponse = await r.close().timeout(_delai);
      final corps = await reponse.transform(utf8.decoder).join().timeout(_delai);
      if (reponse.statusCode >= 300) {
        throw ErreurLichess(_motif(reponse.statusCode, corps), reponse.statusCode);
      }
      if (corps.trim().isEmpty) return const {};
      final j = jsonDecode(corps);
      return j is Map<String, dynamic> ? j : const {};
    } on ErreurLichess {
      rethrow;
    } catch (e) {
      throw const ErreurLichess('Lichess injoignable : vérifier la connexion Internet');
    } finally {
      client.close(force: true);
    }
  }

  Future<FluxLichess> _flux(String methode, String chemin, {Map<String, String>? formulaire}) async {
    final client = _nouveauClient();
    final flux = FluxLichess._(client);
    final HttpClientResponse reponse;
    try {
      final r = await _ouvrir(client, methode, adresse(chemin), formulaire).timeout(_delai);
      reponse = await r.close().timeout(_delai);
      if (reponse.statusCode >= 300) {
        final corps = await reponse.transform(utf8.decoder).join().timeout(_delai);
        throw ErreurLichess(_motif(reponse.statusCode, corps), reponse.statusCode);
      }
    } on ErreurLichess {
      flux.fermer();
      rethrow;
    } catch (e) {
      flux.fermer();
      throw const ErreurLichess('Lichess injoignable : vérifier la connexion Internet');
    }
    reponse.transform(utf8.decoder).transform(const LineSplitter()).timeout(silenceMax).listen(
      (ligne) {
        if (flux._ferme || ligne.trim().isEmpty) return;
        try {
          final j = jsonDecode(ligne);
          if (j is Map<String, dynamic>) flux._evenements.add(j);
        } catch (_) {}
      },
      onError: (Object _) => flux.fermer(),
      onDone: flux.fermer,
      cancelOnError: true,
    );
    return flux;
  }

  // ---------- Compte ----------

  Future<String> echangerCode({required String code, required String verificateur, required String retour}) async {
    final j = await _requete('POST', '/api/token', formulaire: {
      'grant_type': 'authorization_code',
      'code': code,
      'code_verifier': verificateur,
      'redirect_uri': retour,
      'client_id': idClient,
    });
    final jetonRecu = j['access_token'];
    if (jetonRecu is! String) throw const ErreurLichess('Lichess n\'a pas donné d\'accès');
    return jetonRecu;
  }

  Future<String> pseudo() async => '${(await _requete('GET', '/api/account'))['username']}';

  Future<List<Map<String, dynamic>>> partiesEnCours() async {
    final j = await _requete('GET', '/api/account/playing');
    return [for (final p in (j['nowPlaying'] as List<dynamic>? ?? const [])) p as Map<String, dynamic>];
  }

  Future<void> revoquer() => _requete('DELETE', '/api/token');

  // ---------- Flux ----------

  Future<FluxLichess> evenements() => _flux('GET', '/api/stream/event');

  Future<FluxLichess> partie(String id) => _flux('GET', '/api/board/game/stream/$id');

  // ---------- Chercher un adversaire ----------

  /// La recherche dure tant que le flux reste ouvert ; la partie est annoncée par [evenements].
  Future<FluxLichess> chercher({required int minutes, required int increment, bool classee = false}) =>
      _flux('POST', '/api/board/seek', formulaire: {
        'rated': '$classee',
        'variant': 'standard',
        'time': '$minutes',
        'increment': '$increment',
      });

  /// Défi à un ami ; le flux le garde ouvert et dit « accepted » ou « declined ».
  Future<FluxLichess> defier(String joueur,
          {required int secondes, required int increment, String couleur = 'random', bool classee = false}) =>
      _flux('POST', '/api/challenge/${Uri.encodeComponent(joueur)}', formulaire: {
        'rated': '$classee',
        'clock.limit': '$secondes',
        'clock.increment': '$increment',
        'color': couleur,
        'variant': 'standard',
        'keepAliveStream': 'true',
      });

  Future<void> defierOrdinateur(
          {required int niveau, required int secondes, required int increment, String couleur = 'random'}) =>
      _requete('POST', '/api/challenge/ai', formulaire: {
        'level': '$niveau',
        'clock.limit': '$secondes',
        'clock.increment': '$increment',
        'color': couleur,
        'variant': 'standard',
      });

  Future<void> accepterDefi(String id) => _requete('POST', '/api/challenge/$id/accept');

  Future<void> refuserDefi(String id) => _requete('POST', '/api/challenge/$id/decline');

  // ---------- Pendant la partie ----------

  Future<void> jouer(String id, String uci) => _requete('POST', '/api/board/game/$id/move/$uci');

  Future<void> abandonner(String id) => _requete('POST', '/api/board/game/$id/resign');

  Future<void> annuler(String id) => _requete('POST', '/api/board/game/$id/abort');

  Future<void> nulle(String id, bool oui) => _requete('POST', '/api/board/game/$id/draw/${oui ? 'yes' : 'no'}');

  Future<void> reprise(String id, bool oui) => _requete('POST', '/api/board/game/$id/takeback/${oui ? 'yes' : 'no'}');

  Future<void> reclamerVictoire(String id) => _requete('POST', '/api/board/game/$id/claim-victory');
}
