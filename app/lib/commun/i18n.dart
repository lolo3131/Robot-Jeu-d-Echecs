/// Langue de l'interface : celle de l'appareil par défaut, modifiable dans les réglages.
///
/// Le code reste écrit en français ; les textes sont traduits à l'affichage.
/// Les écrans importent `material.dart` avec `hide Text` et utilisent le [Text] d'ici.
library;

import 'dart:io' show Platform;

import 'package:flutter/material.dart' as m;
import 'package:flutter_localizations/flutter_localizations.dart';

import 'traduire.dart';

export 'traduire.dart' show Langue, langueDe;

/// « auto » (langue de l'appareil), « fr », « en » ou « es ».
final choixLangue = m.ValueNotifier<String>('auto');

Langue get langue => Langue.values.asNameMap()[choixLangue.value] ?? langueDe(Platform.localeName);

m.Locale get locale => switch (langue) {
      Langue.fr => const m.Locale('fr', 'FR'),
      Langue.en => const m.Locale('en', 'US'),
      Langue.es => const m.Locale('es', 'ES'),
    };

const delegues = GlobalMaterialLocalizations.delegates;
const languesGerees = [m.Locale('fr', 'FR'), m.Locale('en', 'US'), m.Locale('es', 'ES')];

String tr(String texte) => traduire(texte, langue);

/// Comme le `Text` de Flutter, traduit.
class Text extends m.StatelessWidget {
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap});

  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;

  @override
  m.Widget build(m.BuildContext context) => m.Text(tr(data),
      style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap);
}

/// Redessine toute l'application quand la langue change, sans quitter l'écran en cours.
class AvecLangue extends m.StatefulWidget {
  const AvecLangue({super.key, required this.builder});

  final m.WidgetBuilder builder;

  @override
  m.State<AvecLangue> createState() => _AvecLangueState();
}

class _AvecLangueState extends m.State<AvecLangue> {
  @override
  void initState() {
    super.initState();
    choixLangue.addListener(_redessiner);
  }

  @override
  void dispose() {
    choixLangue.removeListener(_redessiner);
    super.dispose();
  }

  void _redessiner() {
    void visiter(m.Element e) {
      e.markNeedsBuild();
      e.visitChildren(visiter);
    }

    setState(() {});
    (context as m.Element).visitChildren(visiter);
  }

  @override
  m.Widget build(m.BuildContext context) => widget.builder(context);
}
