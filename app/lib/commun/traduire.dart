/// Traduction d'un texte français composé (sans Flutter : essayable seul).
library;

import 'traductions.dart';

enum Langue { fr, en, es }

/// Langue d'un appareil d'après son nom régional (« fr_FR », « es-ES »…) ; anglais sinon.
Langue langueDe(String nom) {
  final n = nom.toLowerCase();
  if (n.startsWith('fr')) return Langue.fr;
  if (n.startsWith('es')) return Langue.es;
  return Langue.en;
}

/// Phrases à parties variables, les plus précises d'abord.
final List<(RegExp, (String, String))> _modeles = () {
  int lettres(String k) => k.replaceAll('{}', '').replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '').length;
  final cles = [for (final k in traductions.keys) if (k.contains('{}') && lettres(k) >= 2) k]
    ..sort((a, b) => lettres(b).compareTo(lettres(a)));
  return [
    for (final k in cles) (RegExp('^${k.split('{}').map(RegExp.escape).join('(.*?)')}\$', dotAll: true), traductions[k]!)
  ];
}();

final _cache = <(String, Langue), String>{};

/// [texte] est en français ; il est rendu tel quel s'il n'est pas connu.
String traduire(String texte, Langue langue, [int profondeur = 0]) {
  if (langue == Langue.fr || texte.isEmpty) return texte;
  final connu = _cache[(texte, langue)];
  if (connu != null) return connu;
  if (_cache.length > 2000) _cache.clear();
  return _cache[(texte, langue)] = _chercher(texte, langue, profondeur);
}

String _chercher(String texte, Langue langue, int profondeur) {
  String de((String, String) t) => langue == Langue.en ? t.$1 : t.$2;
  final exact = traductions[texte];
  if (exact != null) return de(exact);
  if (profondeur > 3) return texte;
  for (final separateur in const ['\n', '   ·   ']) {
    if (texte.contains(separateur) && !traductions.keys.any((k) => k.contains(separateur) && k.contains('{}'))) {
      return texte.split(separateur).map((p) => traduire(p, langue, profondeur + 1)).join(separateur);
    }
  }
  for (final (modele, t) in _modeles) {
    final m = modele.firstMatch(texte);
    if (m == null) continue;
    var i = 0;
    return de(t).replaceAllMapped('{}', (_) => traduire(m[++i]!, langue, profondeur + 1));
  }
  return texte;
}
