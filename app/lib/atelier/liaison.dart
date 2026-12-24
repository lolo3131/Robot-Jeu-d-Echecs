import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show md5;

import 'package:flutter/foundation.dart';
import 'package:universal_ble/universal_ble.dart';

import 'journal.dart';
import 'simulateur.dart';

/// Service « UART » Bluetooth LE (format Nordic) exposé par l'ESP32.
const String kServiceUart = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';

/// Caractéristique écrite par l'appli (commandes vers l'ESP32).
const String kCaracRx = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';

/// Caractéristique notifiée par l'ESP32 (réponses et événements).
const String kCaracTx = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

/// Caractéristique des données de mise à jour du firmware (écriture sans réponse).
const String kCaracOta = '6e400004-b5a3-f393-e0a9-e50e24dcca9e';

enum EtatLiaison { deconnecte, connexion, connecte }

class AppareilVu {
  AppareilVu(this.appareil, this.nom, this.rssi, this.services, this.vuA,
      {String? id})
      : _id = id;

  /// null pour l'échiquier simulé.
  final BleDevice? appareil;
  final String? _id;
  String nom;
  int? rssi;
  List<String> services;
  DateTime vuA;

  String get id => _id ?? appareil!.deviceId;

  bool get simule => appareil == null;

  bool get estEchecs =>
      nom.toUpperCase().contains('ECHECS') ||
      services.map((s) => s.toLowerCase()).contains(kServiceUart);

  Map<String, Object?> versJson() => {
        'id': id,
        'nom': nom,
        'rssi': rssi,
        'echecs': estEchecs,
        'simule': simule,
        'services': services,
        'vu_a': vuA.toIso8601String(),
      };
}

/// Fonction 1 de l'atelier : recherche, connexion, état de la liaison,
/// qualité du signal (RSSI) et temps de réponse (PING / PONG).
class Liaison extends ChangeNotifier {
  Liaison(this.journal, this.simulateur) {
    _ajouterSimule();
  }

  static const String idSimule = 'simule';

  final Journal journal;
  final SimulateurEsp32 simulateur;

  /// Ce que l'appli a reçu de l'échiquier (vu « de l'appli ») : capteurs et chariot.
  List<bool> casesRecues = List<bool>.filled(64, false);
  bool? finCourseX, finCourseY; // dernière réponse à FDC? (true = déclenché)
  int? brutX, brutY; // dernière réponse à BRUT? : niveau lu sur la broche (1 = haut, 0 = bas)
  DateTime? finCourseHeure; // heure de la dernière réponse FDC ou BRUT
  /// Module Contacts ouvert : FDC? et BRUT? sont sondés plusieurs fois par seconde,
  /// on ne les écrit pas au journal (il ne garderait plus rien d'autre).
  bool silenceContacts = false;
  String? casesHexRecu;
  double? xRecu;
  double? yRecu;

  /// Trajet réel du chariot (positions POS reçues), pour la fonction 19.
  final List<(double, double)> trace = [];

  /// Historique des puissances envoyées à l'électroaimant (fonction 23).
  final List<(DateTime, int)> historiqueAimant = [];

  void effacerTrace() {
    trace.clear();
    notifyListeners();
  }

  /// Secondes passées à 90 % ou plus pendant les 60 dernières secondes.
  double get secondesPleinePuissance {
    final maintenant = DateTime.now();
    final debut = maintenant.subtract(const Duration(seconds: 60));
    var total = 0.0;
    for (var i = 0; i < historiqueAimant.length; i++) {
      final (t, p) = historiqueAimant[i];
      final fin = i + 1 < historiqueAimant.length ? historiqueAimant[i + 1].$1 : maintenant;
      if (p < 90 || fin.isBefore(debut)) continue;
      final de = t.isBefore(debut) ? debut : t;
      total += fin.difference(de).inMilliseconds / 1000;
    }
    return total;
  }

  /// Reçoit les réponses « COINS … » (calibrage mémorisé dans l'échiquier).
  void Function(String ligne)? surCoins;

  /// Version annoncée par l'échiquier en réponse à « ID? ».
  String? versionEchiquier;

  /// Mise à jour sans fil : progression de 0 à 1, null hors mise à jour.
  double? progressionOta;
  int _otaAcquitte = 0;
  BleCharacteristic? _ota;
  final List<(bool Function(String), Completer<String>)> _attentes = [];

  void _ajouterSimule() {
    appareils[idSimule] = AppareilVu(null, 'ECHECS (simulé)', -40,
        [kServiceUart], DateTime.now(), id: idSimule);
  }

  AvailabilityState disponibilite = AvailabilityState.unknown;
  bool enRecherche = false;
  bool seulementEchecs = false;
  final Map<String, AppareilVu> appareils = {};

  AppareilVu? appareil;
  EtatLiaison etat = EtatLiaison.deconnecte;
  DateTime? connecteDepuis;
  int? rssi;
  bool uartDisponible = false;
  double? latenceMs;
  final List<double> dernieresLatences = [];

  StreamSubscription<BleDevice>? _abonnementRecherche;
  StreamSubscription<bool>? _abonnementConnexion;
  StreamSubscription<Uint8List>? _abonnementUart;
  StreamSubscription<AvailabilityState>? _abonnementDispo;
  Timer? _minuterieRssi;
  Timer? _finRecherche;
  BleCharacteristic? _rx;
  String _tampon = '';
  int _numeroPing = 0;
  final Map<int, Completer<void>> _pingsEnAttente = {};

  List<AppareilVu> get appareilsTries {
    final liste = appareils.values
        .where((a) => !seulementEchecs || a.estEchecs)
        .toList()
      ..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
    return liste;
  }

  void filtrerEchecs(bool actif) {
    seulementEchecs = actif;
    notifyListeners();
  }

  Future<void> demarrer() async {
    _abonnementDispo = UniversalBle.availabilityStream.listen((s) {
      disponibilite = s;
      journal.info('Bluetooth du Mac : ${s.name}');
      notifyListeners();
    });
    _abonnementRecherche = UniversalBle.scanStream.listen(_surAppareilVu);
    try {
      disponibilite = await UniversalBle.getBluetoothAvailabilityState();
      journal.info('Bluetooth du Mac : ${disponibilite.name}');
    } catch (e) {
      journal.erreur('Bluetooth indisponible : $e');
    }
    notifyListeners();
    await _libererLiaisonsOrphelines();
  }

  /// Après un redémarrage à chaud (« R »), macOS garde la connexion Bluetooth ouverte alors que l'atelier
  /// l'a oubliée : l'échiquier se croit connecté (pas de pulsation bleue) et n'apparaît plus à la recherche.
  Future<void> _libererLiaisonsOrphelines() async {
    if (etat != EtatLiaison.deconnecte) return;
    try {
      final restes = await UniversalBle.getSystemDevices(withServices: [kServiceUart]);
      for (final d in restes) {
        if (etat != EtatLiaison.deconnecte) return;
        journal.info('Connexion restée ouverte avec ${d.name ?? d.deviceId} : fermeture');
        await UniversalBle.disconnect(d.deviceId, timeout: const Duration(seconds: 3));
        await Future<void>.delayed(const Duration(seconds: 1)); // le temps qu'il s'annonce à nouveau
      }
    } catch (e) {
      journal.info('Connexion restée ouverte non libérée : $e');
    }
  }

  void _surAppareilVu(BleDevice d) {
    final nom = (d.name ?? '').trim();
    final existant = appareils[d.deviceId];
    if (existant == null) {
      appareils[d.deviceId] = AppareilVu(
          d, nom.isEmpty ? '(sans nom)' : nom, d.rssi, d.services, DateTime.now());
    } else {
      if (nom.isNotEmpty) existant.nom = nom;
      existant.rssi = d.rssi ?? existant.rssi;
      if (d.services.isNotEmpty) existant.services = d.services;
      existant.vuA = DateTime.now();
    }
    notifyListeners();
  }

  Future<void> rechercher({int dureeS = 6}) async {
    if (enRecherche) return;
    appareils.clear();
    _ajouterSimule();
    enRecherche = true;
    notifyListeners();
    journal.info('Recherche Bluetooth pendant $dureeS s…');
    try {
      await _libererLiaisonsOrphelines();
      await UniversalBle.startScan();
    } catch (e) {
      journal.erreur('Recherche impossible : $e');
      enRecherche = false;
      notifyListeners();
      return;
    }
    _finRecherche?.cancel();
    _finRecherche = Timer(Duration(seconds: dureeS), arreterRecherche);
  }

  Future<void> arreterRecherche() async {
    _finRecherche?.cancel();
    if (!enRecherche) return;
    try {
      await UniversalBle.stopScan();
    } catch (e) {
      journal.erreur('Arrêt de la recherche : $e');
    }
    enRecherche = false;
    journal.info('Recherche terminée : ${appareils.length} appareil(s), '
        '${appareils.values.where((a) => a.estEchecs && !a.simule).length} ECHECS réel(s)');
    notifyListeners();
  }

  Future<void> connecter(String id) async {
    final cible = appareils[id];
    if (cible == null) throw StateError('Appareil inconnu : $id');
    if (etat != EtatLiaison.deconnecte) await deconnecter();
    await arreterRecherche();

    appareil = cible;
    etat = EtatLiaison.connexion;
    notifyListeners();
    journal.info('Connexion à ${cible.nom} ($id)…');

    final ble = cible.appareil;
    if (ble == null) {
      simulateur.emettre = _traiterLigne;
      etat = EtatLiaison.connecte;
      connecteDepuis = DateTime.now();
      uartDisponible = true;
      rssi = -40;
      journal.info('Connecté à l\'échiquier simulé');
      notifyListeners();
      await envoyer('ID?');
      await envoyer('COINS?');
      await envoyer('CASES?');
      await envoyer('POS?');
      return;
    }

    _abonnementConnexion?.cancel();
    _abonnementConnexion = ble.connectionStream.listen((connecte) {
      if (!connecte && etat != EtatLiaison.deconnecte) {
        journal.erreur('Liaison perdue avec ${cible.nom}');
        _remettreAZero();
      }
    });

    try {
      await ble.connect();
    } catch (e) {
      journal.erreur('Connexion échouée : $e');
      _remettreAZero();
      rethrow;
    }

    etat = EtatLiaison.connecte;
    connecteDepuis = DateTime.now();
    journal.info('Connecté à ${cible.nom}');
    notifyListeners();

    await _brancherUart(ble);
    _minuterieRssi?.cancel();
    _minuterieRssi =
        Timer.periodic(const Duration(seconds: 2), (_) => lireRssi());
    await lireRssi();
  }

  Future<void> _brancherUart(BleDevice d) async {
    uartDisponible = false;
    try {
      final tx = await d.getCharacteristic(kCaracTx, service: kServiceUart);
      _rx = await d.getCharacteristic(kCaracRx, service: kServiceUart);
      try {
        _ota = await d.getCharacteristic(kCaracOta, service: kServiceUart);
      } catch (_) {
        _ota = null;
      }
      _abonnementUart?.cancel();
      _abonnementUart = tx.onValueReceived.listen(_surDonnees);
      await tx.notifications.subscribe();
      uartDisponible = true;
      journal.info('Service UART de l\'échiquier trouvé'
          '${_ota != null ? ' (mise à jour sans fil possible)' : ''}');
      notifyListeners();
      unawaited(envoyer('ID?').then((_) => envoyer('COINS?')).catchError((Object _) {}));
    } catch (_) {
      journal.info('Pas de service UART ECHECS sur cet appareil '
          '(normal pour un autre appareil que l\'ESP32)');
    }
    notifyListeners();
  }

  void _surDonnees(Uint8List octets) {
    _tampon += utf8.decode(octets, allowMalformed: true);
    while (_tampon.contains('\n')) {
      final i = _tampon.indexOf('\n');
      final ligne = _tampon.substring(0, i).trim();
      _tampon = _tampon.substring(i + 1);
      if (ligne.isEmpty) continue;
      _traiterLigne(ligne);
    }
  }

  void _ajouterTrace() {
    final x = xRecu, y = yRecu;
    if (x == null || y == null) return;
    trace.add((x, y));
    if (trace.length > 3000) trace.removeRange(0, 500);
  }

  /// Une ligne reçue de l'échiquier (réel ou simulé).
  void _traiterLigne(String ligne) {
    final m = ligne.split(RegExp(r'\s+'));
    final mot = m.first;
    // Les positions pendant un trajet sont très fréquentes : pas dans le journal.
    final bruitContacts = silenceContacts && (mot == 'FDC' || mot == 'BRUT');
    if (mot != 'POS' && mot != 'OTA' && !bruitContacts) journal.recu(ligne);
    for (final attente in List.of(_attentes)) {
      if (attente.$1(ligne)) {
        _attentes.remove(attente);
        if (!attente.$2.isCompleted) attente.$2.complete(ligne);
      }
    }
    switch (mot) {
      case 'INFO':
        // Coupure de sécurité du firmware (30 s) : l'appli doit le voir.
        if (ligne.startsWith('INFO aimant coupe')) _aimantCoupe();
      case 'COINS':
        surCoins?.call(ligne);
      case 'ID':
        versionEchiquier = m.skip(1).join(' ');
      case 'OK':
        // « OK MOVE x y » donne aussi la position d'arrivée.
        if (m.length > 3 && m[1] == 'MOVE') {
          xRecu = double.tryParse(m[2]);
          yRecu = double.tryParse(m[3]);
          _ajouterTrace();
        } else if (m.length > 1 && m[1] == 'HOME') {
          xRecu = 0;
          yRecu = 0;
        }
      case 'OTA':
        if (m.length > 2 && m[1] == 'ACK') _otaAcquitte = int.tryParse(m[2]) ?? _otaAcquitte;
      case 'PONG':
        final n = m.length > 1 ? int.tryParse(m[1]) : null;
        final attente = n == null ? null : _pingsEnAttente.remove(n);
        if (attente != null && !attente.isCompleted) attente.complete();
      case 'CASES':
        if (m.length > 1) {
          final c = Geometrie.depuisHex(m[1]);
          if (c != null) {
            casesRecues = c;
            casesHexRecu = m[1].toUpperCase();
          }
        }
      case 'FDC':
        if (m.length > 2) {
          finCourseX = m[1] == '1';
          finCourseY = m[2] == '1';
          finCourseHeure = DateTime.now();
        }
      case 'BRUT':
        if (m.length > 2) {
          brutX = int.tryParse(m[1]);
          brutY = int.tryParse(m[2]);
          finCourseHeure = DateTime.now();
        }
      case 'POS':
        if (m.length > 2) {
          xRecu = double.tryParse(m[1]);
          yRecu = double.tryParse(m[2]);
          _ajouterTrace();
        }
    }
    notifyListeners();
  }

  Future<void> envoyer(String ligne) async {
    if (ligne.startsWith('MAG ')) {
      final p = int.tryParse(ligne.substring(4).trim());
      if (p != null) {
        historiqueAimant.add((DateTime.now(), p));
        if (historiqueAimant.length > 500) historiqueAimant.removeRange(0, 100);
      }
    }
    final sondage = silenceContacts && (ligne == 'FDC?' || ligne == 'BRUT?');
    if (etat == EtatLiaison.connecte && _surSimule) {
      if (!sondage) journal.envoi(ligne);
      scheduleMicrotask(() => simulateur.recevoir(ligne));
      return;
    }
    final rx = _rx;
    if (etat != EtatLiaison.connecte || rx == null) {
      throw StateError('Pas de liaison UART avec l\'échiquier');
    }
    if (!sondage) journal.envoi(ligne);
    await rx.write(utf8.encode('$ligne\n'));
  }

  bool get _surSimule => appareil?.simule ?? false;

  /// Attend une ligne de l'échiquier qui vérifie [filtre].
  Future<String> attendreLigne(bool Function(String) filtre, Duration delai) {
    final c = Completer<String>();
    final attente = (filtre, c);
    _attentes.add(attente);
    return c.future.timeout(delai, onTimeout: () {
      _attentes.remove(attente);
      throw TimeoutException('Pas de réponse de l\'échiquier');
    });
  }

  bool get otaPossible =>
      etat == EtatLiaison.connecte && !_surSimule && _ota != null && progressionOta == null;

  /// Mise à jour du firmware par Bluetooth (le firmware actuel doit déjà la gérer).
  Future<void> mettreAJour(File binaire) async {
    final ota = _ota;
    if (etat != EtatLiaison.connecte || _surSimule || ota == null) {
      throw StateError('Mise à jour impossible : connecter d\'abord le vrai échiquier');
    }
    final octets = await binaire.readAsBytes();
    final empreinte = md5.convert(octets).toString();
    final debut = DateTime.now();
    journal.info('Mise à jour : ${(octets.length / 1024).toStringAsFixed(0)} ko, md5 $empreinte');
    progressionOta = 0;
    _otaAcquitte = 0;
    notifyListeners();
    try {
      final pret = attendreLigne(
          (l) => l.startsWith('OK OTA PRET') || l.startsWith('ERR OTA'), const Duration(seconds: 15));
      await envoyer('OTA BEGIN ${octets.length} $empreinte');
      final r = await pret;
      if (r.startsWith('ERR')) throw StateError(r);

      const morceau = 180;
      const fenetre = 12 * 1024;
      var envoye = 0;
      while (envoye < octets.length) {
        final attenteDepuis = DateTime.now();
        while (envoye - _otaAcquitte > fenetre) {
          if (DateTime.now().difference(attenteDepuis).inSeconds > 10) {
            throw TimeoutException('L\'échiquier n\'acquitte plus les données');
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final fin = envoye + morceau > octets.length ? octets.length : envoye + morceau;
        await ota.write(octets.sublist(envoye, fin), withResponse: false);
        envoye = fin;
        final p = _otaAcquitte / octets.length;
        if ((p - (progressionOta ?? 0)).abs() > 0.01) {
          progressionOta = p;
          notifyListeners();
        }
      }
      final attenteDepuis = DateTime.now();
      while (_otaAcquitte < octets.length) {
        if (DateTime.now().difference(attenteDepuis).inSeconds > 15) {
          throw TimeoutException('Dernières données non acquittées');
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final finOta = attendreLigne(
          (l) => l.startsWith('OK OTA FIN') || l.startsWith('ERR OTA'), const Duration(seconds: 20));
      await envoyer('OTA END');
      final resultat = await finOta;
      if (resultat.startsWith('ERR')) throw StateError(resultat);
      final duree = DateTime.now().difference(debut).inMilliseconds / 1000;
      journal.info('Mise à jour réussie en ${duree.toStringAsFixed(1)} s : '
          'l\'échiquier redémarre sur le nouveau firmware');
    } catch (e) {
      journal.erreur('Mise à jour échouée : $e');
      try {
        await envoyer('OTA ABORT');
      } catch (_) {}
      rethrow;
    } finally {
      progressionOta = null;
      notifyListeners();
    }
  }

  /// Mesure le temps d'un aller-retour PING / PONG ; renvoie les mesures en ms.
  Future<List<double>> mesurerLatence({int nombre = 5}) async {
    final mesures = <double>[];
    for (var k = 0; k < nombre; k++) {
      final n = ++_numeroPing;
      final attente = Completer<void>();
      _pingsEnAttente[n] = attente;
      final chrono = Stopwatch()..start();
      await envoyer('PING $n');
      try {
        await attente.future.timeout(const Duration(seconds: 2));
        chrono.stop();
        mesures.add(chrono.elapsedMicroseconds / 1000.0);
      } on TimeoutException {
        _pingsEnAttente.remove(n);
        journal.erreur('PING $n sans réponse (2 s)');
      }
    }
    if (mesures.isNotEmpty) {
      latenceMs = mesures.reduce((a, b) => a + b) / mesures.length;
      dernieresLatences
        ..clear()
        ..addAll(mesures);
      journal.info('Latence moyenne : ${latenceMs!.toStringAsFixed(1)} ms '
          'sur ${mesures.length}/$nombre');
    }
    notifyListeners();
    return mesures;
  }

  Future<int?> lireRssi() async {
    final a = appareil;
    if (a == null || etat != EtatLiaison.connecte) return null;
    final ble = a.appareil;
    if (ble == null) return rssi;
    try {
      rssi = await ble.readRssi();
      a.rssi = rssi;
      notifyListeners();
    } catch (_) {
      // RSSI momentanément indisponible : on garde la dernière valeur.
    }
    return rssi;
  }

  Future<void> deconnecter() async {
    final a = appareil;
    if (a == null) return;
    journal.info('Déconnexion de ${a.nom}');
    etat = EtatLiaison.deconnecte;
    final ble = a.appareil;
    if (ble == null) {
      simulateur.emettre = null;
    } else {
      try {
        await ble.disconnect();
      } catch (e) {
        journal.erreur('Déconnexion : $e');
      }
    }
    _remettreAZero();
  }

  /// L'électroaimant s'est éteint sans ordre de l'appli (30 s, liaison coupée).
  void _aimantCoupe() {
    if (historiqueAimant.isNotEmpty && historiqueAimant.last.$2 > 0) {
      historiqueAimant.add((DateTime.now(), 0));
    }
  }

  void _remettreAZero() {
    _aimantCoupe();
    _minuterieRssi?.cancel();
    _abonnementUart?.cancel();
    _abonnementUart = null;
    _rx = null;
    _ota = null;
    versionEchiquier = null;
    etat = EtatLiaison.deconnecte;
    connecteDepuis = null;
    uartDisponible = false;
    rssi = null;
    latenceMs = null;
    for (final attente in _pingsEnAttente.values) {
      if (!attente.isCompleted) attente.completeError(StateError('Liaison coupée'));
    }
    _pingsEnAttente.clear();
    notifyListeners();
  }

  Map<String, Object?> versJson() => {
        'bluetooth_mac': disponibilite.name,
        'recherche_en_cours': enRecherche,
        'etat': etat.name,
        'appareil': appareil?.versJson(),
        'connecte_depuis': connecteDepuis?.toIso8601String(),
        'rssi_dbm': rssi,
        'uart': uartDisponible,
        'latence_ms': latenceMs,
        'version_echiquier': versionEchiquier,
        'fins_de_course': {
          'declenche_x': finCourseX,
          'declenche_y': finCourseY,
          'niveau_brut_x': brutX,
          'niveau_brut_y': brutY,
          'heure': finCourseHeure?.toIso8601String(),
        },
        'mise_a_jour_progression': progressionOta,
        'vu_par_l_appli': {
          'cases_hex': casesHexRecu,
          'chariot_mm': [xRecu, yRecu],
        },
        'appareils_vus': appareilsTries.map((a) => a.versJson()).toList(),
      };

  @override
  void dispose() {
    _finRecherche?.cancel();
    _minuterieRssi?.cancel();
    _abonnementRecherche?.cancel();
    _abonnementConnexion?.cancel();
    _abonnementUart?.cancel();
    _abonnementDispo?.cancel();
    super.dispose();
  }
}
