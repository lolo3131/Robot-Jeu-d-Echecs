import 'package:flutter/material.dart';

/// Palette sombre de l'atelier (noir et blanc, comme le logo).
class C {
  static const fond = Color(0xFF121212);
  static const surface = Color(0xFF1E1E1E);
  static const surface2 = Color(0xFF2A2A2A);
  static const journal = Color(0xFF0B0B0B);
  static const barre = Color(0xFF000000);
  static const texte = Color(0xFFEDEDED);
  static const texteFaible = Color(0xFF9A9A9A);
  static const bord = Color(0xFF3A3A3A);
  static const ecart = Color(0xFFFF5252);

  static ThemeData theme() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: fond,
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          onPrimary: Colors.black,
          secondary: Color(0xFFBDBDBD),
          onSecondary: Colors.black,
          surface: surface,
          onSurface: texte,
          outline: Color(0xFF6A6A6A),
        ),
        dividerColor: bord,
        cardColor: surface,
      );
}
