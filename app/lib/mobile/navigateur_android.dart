import 'dart:async';

import 'package:flutter/services.dart';

import '../lichess/api_lichess.dart';

/// Connexion à Lichess depuis le téléphone : la page s'ouvre dans le navigateur, qui renvoie
/// ensuite vers l'appli (RetourLichessActivity garde l'adresse de retour).
Future<Uri> navigateurAndroid(Uri Function(String retour) page, Future<void> annulation) async {
  const canal = MethodChannel('echecs/systeme');
  await canal.invokeMethod<String>('retour'); // oublie un retour précédent
  final ouverte = await canal.invokeMethod<bool>('ouvrirPage', {'adresse': page('fr.laurent.echecs://lichess').toString()});
  if (ouverte != true) throw const ErreurLichess('Aucun navigateur pour ouvrir la page de Lichess');
  var annulee = false;
  unawaited(annulation.then((_) => annulee = true));
  final limite = DateTime.now().add(const Duration(minutes: 5));
  while (DateTime.now().isBefore(limite)) {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (annulee) throw const ErreurLichess('Connexion annulée');
    final adresse = await canal.invokeMethod<String>('retour');
    if (adresse != null) return Uri.parse(adresse);
  }
  throw const ErreurLichess('Connexion à Lichess abandonnée (trop long)');
}
