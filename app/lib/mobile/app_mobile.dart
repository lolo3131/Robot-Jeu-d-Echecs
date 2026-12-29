import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../atelier/cerveau.dart';
import '../atelier/chemins.dart';
import 'controleur.dart';
import 'page_accueil.dart';
import '../commun/i18n.dart';

/// Appli compagnon Android, en mode sombre.
class AppMobile extends StatefulWidget {
  const AppMobile({super.key});

  @override
  State<AppMobile> createState() => _AppMobileState();
}

class _AppMobileState extends State<AppMobile> {
  Controleur? _controleur;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _preparer();
  }

  Future<void> _preparer() async {
    try {
      final d = await const MethodChannel('echecs/systeme').invokeMapMethod<String, String>('dossiers');
      Chemins.base = d!['fichiers'];
      Moteur.chemin = '${d['natif']}/libstockfish.so';
      final c = Controleur(dossierPrive: d['prive']);
      await c.demarrer(profilParDefaut: await rootBundle.loadString('assets/profil_defaut.json'));
      setState(() => _controleur = c);
      await c.connecter();
    } catch (e) {
      setState(() => _erreur = '$e');
    }
  }

  @override
  void dispose() {
    _controleur?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AvecLangue(builder: (context) => MaterialApp(
        locale: locale,
        localizationsDelegates: delegues,
        supportedLocales: languesGerees,
        title: 'ECHECS',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8D6E63), brightness: Brightness.dark),
          scaffoldBackgroundColor: const Color(0xFF121212),
        ),
        home: _controleur != null
            ? PageAccueil(controleur: _controleur!)
            : Scaffold(body: Center(child: _erreur == null ? const CircularProgressIndicator() : Text(_erreur!))),
      ));
}
