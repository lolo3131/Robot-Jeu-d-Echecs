import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:universal_ble/universal_ble.dart';

import '../commun/grille.dart';

/// Service UART Nordic exposé par l'ESP32 (mêmes UUID que l'atelier Mac).
const String _service = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
const String _rx = '6e400002-b5a3-f393-e0a9-e50e24dcca9e'; // écrit par l'appli
const String _tx = '6e400003-b5a3-f393-e0a9-e50e24dcca9e'; // notifié par l'ESP32

enum Etat { deconnecte, recherche, connexion, connecte }

/// Liaison Bluetooth LE minimale (prototype Android) : recherche de l'ECHECS,
/// connexion, envoi de lignes de texte, réception des réponses.
class LiaisonMobile extends ChangeNotifier {
  Etat etat = Etat.deconnecte;
  String? nomAppareil;
  String? version;
  double? x, y; // dernière position POS reçue (mm, repère du plateau)
  bool homeFait = false;
  bool enMouvement = false;
  final List<String> journal = [];

  BleDevice? _ble;
  BleCharacteristic? _carRx;
  StreamSubscription<BleDevice>? _abScan;
  StreamSubscription<bool>? _abConnexion;
  StreamSubscription<Uint8List>? _abUart;
  Timer? _finRecherche;
  String _tampon = '';

  void _noter(String s) {
    final t = DateTime.now();
    String d(int n) => n.toString().padLeft(2, '0');
    journal.add('${d(t.hour)}:${d(t.minute)}:${d(t.second)} $s');
    if (journal.length > 200) journal.removeRange(0, 50);
    notifyListeners();
  }

  /// Cherche l'échiquier (annonce « ECHECS » ou service UART) puis s'y connecte.
  Future<void> connecter() async {
    if (etat != Etat.deconnecte) return;
    etat = Etat.recherche;
    _noter('Recherche de l\'échiquier…');
    final trouve = Completer<BleDevice>();
    _abScan?.cancel();
    _abScan = UniversalBle.scanStream.listen((d) {
      final nom = (d.name ?? '').toUpperCase();
      final services = d.services.map((s) => s.toLowerCase());
      if ((nom.contains('ECHECS') || services.contains(_service)) && !trouve.isCompleted) {
        trouve.complete(d);
      }
    });
    try {
      await UniversalBle.startScan();
      _finRecherche?.cancel();
      _finRecherche = Timer(const Duration(seconds: 12), () {
        if (!trouve.isCompleted) trouve.completeError(TimeoutException('ECHECS introuvable'));
      });
      final d = await trouve.future;
      await UniversalBle.stopScan();
      await _abScan?.cancel();
      await _brancher(d);
    } catch (e) {
      _noter('Connexion impossible : $e');
      try {
        await UniversalBle.stopScan();
      } catch (_) {}
      await _abScan?.cancel();
      _remettreAZero();
    }
  }

  Future<void> _brancher(BleDevice d) async {
    etat = Etat.connexion;
    nomAppareil = d.name ?? 'ECHECS';
    _noter('Connexion à $nomAppareil…');
    _ble = d;
    _abConnexion?.cancel();
    _abConnexion = d.connectionStream.listen((ok) {
      if (!ok && etat != Etat.deconnecte) {
        _noter('Liaison perdue (l\'échiquier s\'arrête)');
        _remettreAZero();
      }
    });
    await d.connect();
    final tx = await d.getCharacteristic(_tx, service: _service);
    _carRx = await d.getCharacteristic(_rx, service: _service);
    _abUart?.cancel();
    _abUart = tx.onValueReceived.listen(_surDonnees);
    await tx.notifications.subscribe();
    etat = Etat.connecte;
    _noter('Connecté');
    await envoyer('ID?');
    await envoyer('POS?');
  }

  void _surDonnees(Uint8List octets) {
    _tampon += utf8.decode(octets, allowMalformed: true);
    while (_tampon.contains('\n')) {
      final i = _tampon.indexOf('\n');
      final ligne = _tampon.substring(0, i).trim();
      _tampon = _tampon.substring(i + 1);
      if (ligne.isNotEmpty) _traiter(ligne);
    }
  }

  void _traiter(String ligne) {
    final m = ligne.split(RegExp(r'\s+'));
    switch (m.first) {
      case 'POS':
        if (m.length > 2) {
          x = double.tryParse(m[1]);
          y = double.tryParse(m[2]);
        }
        notifyListeners();
        return; // trop fréquent pour le journal
      case 'ID':
        version = m.length > 2 ? m[2] : null;
      case 'OK':
        if (m.length > 1 && m[1] == 'HOME') homeFait = true;
        if (m.length > 1 && (m[1] == 'MOVE' || m[1] == 'HOME' || m[1] == 'STOP')) enMouvement = false;
      case 'ERR':
        enMouvement = false;
        if (ligne.contains('HOME requis')) homeFait = false;
    }
    _noter('< $ligne');
  }

  Future<void> envoyer(String ligne) async {
    final rx = _carRx;
    if (etat != Etat.connecte || rx == null) throw StateError('Pas connecté');
    _noter('> $ligne');
    await rx.write(utf8.encode('$ligne\n'));
  }

  Future<void> home() async {
    enMouvement = true;
    homeFait = false;
    await envoyer('HOME');
  }

  Future<void> aller(double px, double py, double v) async {
    enMouvement = true;
    if (py < yMinChariot) py = yMinChariot; // protection du fin de course Y−
    await envoyer('MOVE ${px.toStringAsFixed(2)} ${py.toStringAsFixed(2)} ${v.round()}');
  }

  Future<void> stop() => envoyer('STOP');

  Future<void> deconnecter() async {
    try {
      await _ble?.disconnect();
    } catch (_) {}
    _remettreAZero();
  }

  void _remettreAZero() {
    _finRecherche?.cancel();
    _abUart?.cancel();
    _abConnexion?.cancel();
    _carRx = null;
    _ble = null;
    etat = Etat.deconnecte;
    homeFait = false;
    enMouvement = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _finRecherche?.cancel();
    _abScan?.cancel();
    _abUart?.cancel();
    _abConnexion?.cancel();
    super.dispose();
  }
}
