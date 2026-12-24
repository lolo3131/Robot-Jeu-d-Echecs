import 'package:flutter/material.dart';

/// ECHECS — appli compagnon (téléphone). Page d'accueil de test.
class EchecsApp extends StatelessWidget {
  const EchecsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ECHECS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const BonjourPage(),
    );
  }
}

class BonjourPage extends StatefulWidget {
  const BonjourPage({super.key});

  @override
  State<BonjourPage> createState() => _BonjourPageState();
}

class _BonjourPageState extends State<BonjourPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _apparition =
      CurvedAnimation(parent: _controle, curve: Curves.easeOutCubic);

  late final Animation<Offset> _glissement = Tween<Offset>(
    begin: const Offset(0, 0.15),
    end: Offset.zero,
  ).animate(_apparition);

  static const _mots = [
    'Esprit',
    'Calme',
    'Humain',
    'Endurant',
    'Conquérant',
    'Stratège',
  ];

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BandeDamier(),
            Expanded(
              child: FadeTransition(
                opacity: _apparition,
                child: SlideTransition(
                  position: _glissement,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/heaume.png',
                            height: 200,
                            semanticLabel: 'Heaume de roi, logo ECHECS',
                          ),
                          const SizedBox(height: 32),
                          const Text(
                            'Bonjour Papa',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 28),
                          for (final mot in _mots) Acrostiche(mot: mot),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Flutter + Android : tout fonctionne',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ),
            const BandeDamier(),
          ],
        ),
      ),
    );
  }
}

/// Une ligne de l'acrostiche : l'initiale en gros, le reste du mot à côté.
class Acrostiche extends StatelessWidget {
  const Acrostiche({super.key, required this.mot});

  final String mot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 34,
          child: Text(
            mot[0],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 30,
              height: 1.05,
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(
          width: 170,
          child: Text(
            mot.substring(1),
            style: const TextStyle(
              fontSize: 18,
              letterSpacing: 3,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

/// Une rangée de cases noires et blanches, en haut et en bas de la page.
class BandeDamier extends StatelessWidget {
  const BandeDamier({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 24,
      width: double.infinity,
      child: CustomPaint(painter: _PeintreDamier()),
    );
  }
}

class _PeintreDamier extends CustomPainter {
  const _PeintreDamier();

  @override
  void paint(Canvas canvas, Size size) {
    final cote = size.height;
    final noir = Paint()..color = Colors.black;
    for (var i = 0; i * cote < size.width; i += 2) {
      canvas.drawRect(Rect.fromLTWH(i * cote, 0, cote, cote), noir);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
