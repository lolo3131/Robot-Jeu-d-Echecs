import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../atelier/cerveau.dart';
import 'dictee.dart';
import 'i18n.dart';
import 'phrase_coup.dart';

/// Les coups légaux sous la forme attendue par la dictée.
List<CoupDicte> coupsPourDictee(Cerveau cerveau) =>
    [for (final c in cerveau.coupsLegaux()) (san: c.san, de: c.de, vers: c.vers, piece: c.piece)];

/// Bouton « Dicter mon coup », commun à l'appli Android et à l'atelier Mac.
/// Le coup compris est affiché, puis joué par le robot après un court délai pour annuler.
class CommandeVocale extends StatefulWidget {
  const CommandeVocale({super.key, required this.cerveau, required this.refus, required this.jouer});

  final Cerveau cerveau;

  /// Pourquoi un coup ne peut pas être dicté maintenant (null : il peut l'être).
  final String? Function() refus;

  /// Joue le coup : le robot déplace la pièce.
  final Future<void> Function(CoupLegal coup) jouer;

  @override
  State<CommandeVocale> createState() => _CommandeVocaleState();
}

class _CommandeVocaleState extends State<CommandeVocale> {
  static const _delai = Duration(seconds: 3);

  // Un seul moteur de reconnaissance par appli ; ses retours vont au bouton qui écoute.
  static final SpeechToText _moteur = SpeechToText();
  static _CommandeVocaleState? _auditeur;
  static String? _localeVoix;
  static Langue? _langueVoix;

  bool _ecoute = false;
  String? _texte;
  String? _message;
  CoupLegal? _attente;
  String? _fenAttente;
  Timer? _minuterie;

  Future<bool> _preparer() async {
    if (!_moteur.isAvailable &&
        !await _moteur.initialize(
      onStatus: (etat) {
        if (etat == 'done' || etat == 'notListening') _auditeur?._finEcoute();
      },
      onError: (e) => _auditeur?._erreur(e.errorMsg),
    )) {
      return false;
    }
    if (_langueVoix != langue) {
      // La voix suit la langue de l'interface, dans sa variante la plus courante si elle est installée.
      final voulue = locale.toLanguageTag().replaceAll('-', '_').toLowerCase();
      String norme(String id) => id.replaceAll('-', '_').toLowerCase();
      final proches = [for (final l in await _moteur.locales()) if (norme(l.localeId).startsWith(langue.name)) l];
      _localeVoix = (proches.where((l) => norme(l.localeId) == voulue).firstOrNull ?? proches.firstOrNull)?.localeId ??
          locale.toLanguageTag().replaceAll('-', '_');
      _langueVoix = langue;
    }
    return true;
  }

  Future<void> _ecouter() async {
    if (_ecoute) {
      await _moteur.stop();
      return;
    }
    _oublier();
    final refus = widget.refus();
    if (refus != null) {
      setState(() => _message = refus);
      return;
    }
    setState(() {
      _texte = null;
      _message = null;
    });
    try {
      _auditeur = this;
      if (!await _preparer()) {
        _dire('Reconnaissance vocale indisponible : autoriser le micro dans les réglages');
        return;
      }
      if (!mounted) return;
      setState(() => _ecoute = true);
      var traite = false;
      await _moteur.listen(
        onResult: (SpeechRecognitionResult r) {
          if (!mounted || traite) return;
          setState(() => _texte = r.recognizedWords);
          if (!r.finalResult) return;
          traite = true;
          _comprendre([for (final a in r.alternates) a.recognizedWords]);
        },
        listenOptions: SpeechListenOptions(
          localeId: _localeVoix,
          listenFor: const Duration(seconds: 10),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      _finEcoute();
      _dire('Reconnaissance vocale : $e');
    }
  }

  void _finEcoute() {
    if (mounted && _ecoute) setState(() => _ecoute = false);
  }

  void _erreur(String code) {
    _finEcoute();
    if (_attente != null) return;
    _dire(code.contains('no_match') || code.contains('speech_timeout')
        ? 'Je n\'ai pas compris, recommencez'
        : 'Reconnaissance vocale : $code');
  }

  void _dire(String message) {
    if (mounted) setState(() => _message = message);
  }

  void _comprendre(List<String> hypotheses) {
    _finEcoute();
    final dictee = comprendreHypotheses(hypotheses, coupsPourDictee(widget.cerveau), langue: langue);
    if (dictee.commande != null) {
      _dire(dictee.commande == 'non' ? 'Annulé' : 'Aucun coup en attente');
      return;
    }
    final coup = dictee.san == null ? null : widget.cerveau.trouverCoup(dictee.san!);
    if (coup == null) {
      _dire(dictee.raison ?? 'Coup non reconnu');
      return;
    }
    _minuterie?.cancel();
    setState(() {
      _attente = coup;
      _fenAttente = widget.cerveau.fen;
      _message = null;
    });
    _minuterie = Timer(_delai, _valider);
  }

  void _oublier() {
    _minuterie?.cancel();
    _minuterie = null;
    _attente = null;
  }

  Future<void> _valider() async {
    final coup = _attente, fen = _fenAttente;
    _oublier();
    if (coup == null || !mounted) return;
    final refus = widget.refus() ?? (widget.cerveau.fen != fen ? 'La position a changé : coup abandonné' : null);
    if (refus != null) {
      _dire(refus);
      return;
    }
    setState(() {});
    try {
      await widget.jouer(coup);
    } catch (e) {
      _dire('$e'.replaceFirst('Bad state: ', ''));
    }
  }

  static String _annonce(CoupLegal c) =>
      phraseCoup(san: c.san, piece: c.piece, de: c.de, vers: c.vers, langue: langue);

  @override
  void dispose() {
    _minuterie?.cancel();
    if (_auditeur == this) {
      _auditeur = null;
      if (_ecoute) _moteur.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilledButton.tonalIcon(
          onPressed: _ecouter,
          icon: Icon(_ecoute ? Icons.stop_circle : Icons.mic),
          label: Text(_ecoute ? 'J\'écoute…' : 'Dicter mon coup'),
        ),
        if (_texte != null && _texte!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Entendu : « $_texte »', textAlign: TextAlign.center),
          ),
        if (_attente != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(_annonce(_attente!),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          TweenAnimationBuilder<double>(
            key: ObjectKey(_attente),
            tween: Tween(begin: 0, end: 1),
            duration: _delai,
            builder: (context, v, _) => LinearProgressIndicator(value: v),
          ),
          const SizedBox(height: 6),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            OutlinedButton(
              onPressed: () => setState(() {
                _oublier();
                _message = 'Annulé';
              }),
              child: const Text('Annuler'),
            ),
            FilledButton(onPressed: _valider, child: const Text('Jouer maintenant')),
          ]),
        ],
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.orangeAccent)),
          ),
      ]);
}
