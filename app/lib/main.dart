import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import 'atelier/atelier_app.dart';
import 'bonjour.dart';
import 'mobile/app_mobile.dart';

/// ECHECS : sur le téléphone, l'appli compagnon ; sur le Mac, l'atelier
/// de construction et de débogage (pilotable par Claude).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isMacOS) {
    runApp(const AtelierApp());
  } else {
    runApp(const AppMobile());
  }
}
