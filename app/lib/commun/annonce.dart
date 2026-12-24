/// Annonce à voix haute du coup du robot, dans la langue choisie.
///
/// Sans greffon : la commande `say` sur le Mac, la synthèse d'Android (MainActivity.kt) sur le téléphone.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'i18n.dart';
import 'phrase_coup.dart';

const _canal = MethodChannel('echecs/systeme');
const _voixPreferees = {Langue.fr: 'Thomas', Langue.en: 'Samantha', Langue.es: 'Mónica'};

/// Rend null si la phrase a été dite, sinon la raison de l'échec.
Future<String?> annoncerCoup({required String san, required String piece, required String de, required String vers}) async {
  final phrase = phraseCoup(san: san, piece: piece, de: de, vers: vers, langue: langue);
  try {
    if (Platform.isMacOS) {
      final voix = await _voixMac();
      final r = await Process.run('/usr/bin/say', [if (voix != null) ...['-v', voix], phrase])
          .timeout(const Duration(seconds: 10));
      if (r.exitCode != 0) return '${r.stderr}'.trim();
    } else {
      final dit = await _canal.invokeMethod<bool>('dire', {'texte': phrase, 'langue': locale.toLanguageTag()})
          .timeout(const Duration(seconds: 10));
      if (dit != true) return 'synthèse vocale indisponible';
    }
    return null;
  } catch (e) {
    // Sans voix de synthèse, le robot joue quand même.
    return '$e';
  }
}

/// Une voix du Mac parlant la langue choisie (null : voix du système).
Future<String?> _voixMac() async {
  final liste = await Process.run('/usr/bin/say', ['-v', '?']);
  final voulue = locale.toLanguageTag().replaceAll('-', '_');
  final ligne = RegExp(r'^(.+?)\s+([a-z]{2}_[A-Z0-9]+)\s+#', multiLine: true);
  final voix = [for (final m in ligne.allMatches('${liste.stdout}')) (nom: m[1]!, lieu: m[2]!)];
  final proches = voix.where((v) => v.lieu == voulue).toList();
  if (proches.isEmpty) proches.addAll(voix.where((v) => v.lieu.startsWith('${langue.name}_')));
  if (proches.isEmpty) return null;
  return proches.where((v) => v.nom == _voixPreferees[langue]).firstOrNull?.nom ?? proches.first.nom;
}
