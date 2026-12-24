/// Comprend un coup dicté en français : « cavalier f3 », « e2 e4 », « fou prend c6 »,
/// « petit roque », « e8 cavalier ». Aucune dépendance : essayable sans Flutter.
library;

import 'traduire.dart';

/// Un coup légal, tel que la dictée a besoin de le connaître.
typedef CoupDicte = ({String san, String de, String vers, String piece});

/// Ce qui a été compris : un coup, une commande (« oui », « non ») ou un refus expliqué.
class Dictee {
  const Dictee({this.san, this.commande, this.raison});

  final String? san;
  final String? commande;
  final String? raison;
}

const _pieces = {
  'roi': 'K',
  'dame': 'Q',
  'reine': 'Q',
  'tour': 'R',
  'fou': 'B',
  'cavalier': 'N',
  'cheval': 'N',
  'pion': 'P',
};

const _chiffres = {
  'un': '1', 'une': '1', 'deux': '2', 'trois': '3', 'troie': '3', 'quatre': '4', 'cinq': '5', //
  'six': '6', 'sis': '6', 'sept': '7', 'set': '7', 'cet': '7', 'huit': '8',
};

/// Ce que la reconnaissance vocale écrit à la place d'une lettre de colonne
/// (retenu seulement quand un chiffre suit).
const _colonnes = {
  'et': 'e', 'eu': 'e', 'euh': 'e', //
  'be': 'b', 'bee': 'b', 'bai': 'b', 'baie': 'b',
  'ce': 'c', 'ces': 'c', 'se': 'c',
  'de': 'd', 'des': 'd',
  'ef': 'f', 'eff': 'f', 'effe': 'f',
  'ge': 'g',
  'hache': 'h', 'ache': 'h', 'ash': 'h',
};

const _liaisons = {
  'est', 'en', 'le', 'la', 'les', 'sur', 'vers', 'case', 'va', 'aller', 'joue', 'jouer', 'je', 'il', //
  'on', 'du', 'de', 'des', 'au', 'mon', 'ma', 'son', 'sa', 'et', 'puis', 'colonne', 'ligne', 'deplace',
  'deplacer', 'avance', 'mets', 'met', 'j', 's', 'l',
};

String _sansAccents(String s) {
  const de = 'àâäéèêëîïôöùûüç';
  const vers = 'aaaeeeeiioouuuc';
  return s.split('').map((c) {
    final i = de.indexOf(c);
    return i >= 0 ? vers[i] : c;
  }).join();
}

/// Découpe le texte en mots : pièces, lettres de colonne, chiffres de rangée, mots-clés.
List<String> mots(String texte) {
  var t = texte.toLowerCase().replaceAll(RegExp('[’\'\\-.,;:!?×]'), ' ');
  t = ' $t ';
  // « à 3 » est la case a3 ; sinon « à » n'est qu'un mot de liaison.
  t = t.replaceAllMapped(RegExp(r' à(?= +(\d|un |deux |trois |quatre |cinq |six |sept |huit ))'), (_) => ' a');
  t = t.replaceAll(RegExp(r' à(?= )'), ' ');
  t = _sansAccents(t);
  t = t.replaceAll(' j ai ', ' ge ').replaceAll(' vas y ', ' oui ');
  // « c'est cavalier f3 » : le « c » n'est pas une colonne (« c'est 4 » reste la case c4).
  t = t.replaceAll(RegExp(r' c est (?=[a-z]{2,} )'), ' ');

  // « f3 », « e2e4 », « bd2 » : lettres et chiffres séparés.
  final bruts = <String>[];
  for (final m in t.split(RegExp(r'\s+')).where((m) => m.isNotEmpty)) {
    if (RegExp(r'^[a-h]?x?([a-h]x?[1-8])+$').hasMatch(m) || RegExp(r'^[1-8]$').hasMatch(m)) {
      bruts.addAll(m.split(''));
    } else {
      bruts.add(m);
    }
  }

  bool rangee(int i) =>
      i < bruts.length && (_chiffres.containsKey(bruts[i]) || RegExp(r'^[1-8]$').hasMatch(bruts[i]));

  final sortie = <String>[];
  for (var i = 0; i < bruts.length; i++) {
    var m = bruts[i];
    if (_colonnes.containsKey(m) && rangee(i + 1)) {
      sortie.add(_colonnes[m]!);
    } else if (RegExp(r'^[1-8]$').hasMatch(m)) {
      sortie.add(m);
    } else if (_chiffres.containsKey(m)) {
      sortie.add(_chiffres[m]!);
    } else {
      // Pluriels : « cavaliers », « fous ».
      if (m.endsWith('s') && _pieces.containsKey(m.substring(0, m.length - 1))) m = m.substring(0, m.length - 1);
      if (!_liaisons.contains(m)) sortie.add(m);
    }
  }
  return sortie;
}

/// Les mots anglais et espagnols, ramenés aux mots français que la suite comprend.
const _anglais = {
  'king': 'roi', 'queen': 'dame', 'rook': 'tour', 'bishop': 'fou', 'knight': 'cavalier', 'night': 'cavalier', //
  'nite': 'cavalier', 'horse': 'cavalier', 'pawn': 'pion', 'take': 'prend', 'takes': 'prend', 'capture': 'prend',
  'captures': 'prend', 'x': 'prend', 'promote': 'promotion', 'promotes': 'promotion', 'promotion': 'promotion',
  'no': 'non', 'cancel': 'non', 'stop': 'non', 'yes': 'oui', 'okay': 'oui', 'ok': 'oui', 'confirm': 'oui',
  'castle': 'roque', 'castles': 'roque', 'castling': 'roque',
};
const _chiffresAnglais = {
  'one': '1', 'won': '1', 'two': '2', 'three': '3', 'four': '4', 'five': '5', 'six': '6', 'seven': '7', //
  'eight': '8', 'ate': '8',
};
const _colonnesAnglaises = {
  'hey': 'a', 'bee': 'b', 'be': 'b', 'see': 'c', 'sea': 'c', 'dee': 'd', 'ee': 'e', 'he': 'e', 'eff': 'f', //
  'gee': 'g', 'jee': 'g', 'age': 'h', 'aitch': 'h',
};
const _espagnol = {
  'rey': 'roi', 'dama': 'dame', 'reina': 'dame', 'torre': 'tour', 'alfil': 'fou', 'caballo': 'cavalier', //
  'peon': 'pion', 'come': 'prend', 'captura': 'prend', 'toma': 'prend', 'por': 'prend', 'mata': 'prend', 'x': 'prend',
  'promocion': 'promotion', 'promociona': 'promotion', 'corona': 'promotion', 'coronar': 'promotion',
  'no': 'non', 'anular': 'non', 'anula': 'non', 'cancelar': 'non', 'cancela': 'non', //
  'si': 'oui', 'vale': 'oui', 'ok': 'oui', 'confirmar': 'oui', 'enroque': 'roque',
  'corto': 'petit', 'pequeno': 'petit', 'largo': 'grand', 'grande': 'grand',
};
const _chiffresEspagnols = {
  'uno': '1', 'dos': '2', 'tres': '3', 'cuatro': '4', 'cinco': '5', 'seis': '6', 'siete': '7', 'ocho': '8', //
};
const _colonnesEspagnoles = {
  'be': 'b', 've': 'b', 'ce': 'c', 'se': 'c', 'de': 'd', 'efe': 'f', 'ge': 'g', 'je': 'g', 'hache': 'h', //
  'ache': 'h',
};

List<String> _motsEtrangers(String texte, Langue langue) {
  final en = langue == Langue.en;
  var t = texte.toLowerCase().replaceAll(RegExp('[’\'\\-.,;:!?¡¿×]'), ' ');
  t = ' ${_sansAccents(t).replaceAll('á', 'a').replaceAll('í', 'i').replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ñ', 'n')} ';
  if (en) {
    t = t
        .replaceAll(RegExp(r' (king ?side|short) castl\w*| castl\w* (on the )?(king ?side|short)'), ' petit roque')
        .replaceAll(RegExp(r' (queen ?side|long) castl\w*| castl\w* (on the )?(queen ?side|long)'), ' grand roque');
  }
  final bruts = <String>[];
  for (final m in t.split(RegExp(r'\s+')).where((m) => m.isNotEmpty)) {
    if (RegExp(r'^[a-h]?x?([a-h]x?[1-8])+$').hasMatch(m) || RegExp(r'^[1-8]$').hasMatch(m)) {
      bruts.addAll(m.split(''));
    } else {
      bruts.add(m);
    }
  }
  final chiffres = en ? _chiffresAnglais : _chiffresEspagnols;
  final colonnes = en ? _colonnesAnglaises : _colonnesEspagnoles;
  bool rangee(int i) => i < bruts.length && (chiffres.containsKey(bruts[i]) || RegExp(r'^[1-8]$').hasMatch(bruts[i]));
  bool colonneAvant(List<String> s) => s.isNotEmpty && RegExp(r'^[a-h]$').hasMatch(s.last);

  final sortie = <String>[];
  for (var i = 0; i < bruts.length; i++) {
    final m = bruts[i];
    final suivant = i + 1 < bruts.length ? bruts[i + 1] : '';
    // « e to » = e2 et « e for » = e4, mais « b to d2 » : « to » reste un mot de liaison.
    final homophone = en && colonneAvant(sortie) ? const {'to': '2', 'too': '2', 'for': '4'}[m] : null;
    if (colonnes.containsKey(m) && rangee(i + 1)) {
      sortie.add(colonnes[m]!);
    } else if (m == 'a' && !rangee(i + 1)) {
      continue; // article ou préposition
    } else if (homophone != null && !RegExp(r'^[a-h]$').hasMatch(suivant) && !colonnes.containsKey(suivant)) {
      sortie.add(homophone);
    } else if (chiffres.containsKey(m)) {
      sortie.add(chiffres[m]!);
    } else {
      var mot = (en ? _anglais : _espagnol)[m] ?? m;
      // Mots français qui ne doivent pas être pris pour des ordres dans une autre langue.
      if (mot == m && _pieces.containsKey(m)) mot = '';
      if (mot.isNotEmpty) sortie.addAll(mot.split(' '));
    }
  }
  return sortie;
}

/// Cherche, parmi les coups [legaux], celui que désigne [texte].
Dictee comprendre(String texte, List<CoupDicte> legaux, {Langue langue = Langue.fr}) {
  final liste = langue == Langue.fr ? mots(texte) : _motsEtrangers(texte, langue);
  if (liste.isEmpty) return const Dictee(raison: 'Je n\'ai rien entendu');
  if (liste.any(const {'non', 'annule', 'annuler', 'stop'}.contains)) return const Dictee(commande: 'non');
  if (liste.every(const {'oui', 'ok', 'valide', 'confirme'}.contains)) return const Dictee(commande: 'oui');

  if (liste.any(const {'roque', 'roc', 'rock', 'rocque'}.contains)) {
    var roques = legaux.where((c) => c.san.startsWith('O-O'));
    if (liste.contains('petit')) roques = roques.where((c) => !c.san.startsWith('O-O-O'));
    if (liste.contains('grand')) roques = roques.where((c) => c.san.startsWith('O-O-O'));
    if (roques.length == 1) return Dictee(san: roques.single.san);
    return Dictee(raison: roques.isEmpty ? 'Roque impossible' : 'Petit ou grand roque ?');
  }

  // Éléments : pièce (P), case (S), colonne seule (F), rangée seule (R), prise (X), promotion (M).
  final elements = <(String, String)>[];
  for (var i = 0; i < liste.length; i++) {
    final m = liste[i];
    final colonne = RegExp(r'^[a-h]$').hasMatch(m);
    if (_pieces.containsKey(m)) {
      elements.add(('P', _pieces[m]!));
    } else if (colonne && i + 1 < liste.length && RegExp(r'^[1-8]$').hasMatch(liste[i + 1])) {
      elements.add(('S', '$m${liste[++i]}'));
    } else if (colonne) {
      elements.add(('F', m));
    } else if (RegExp(r'^[1-8]$').hasMatch(m)) {
      elements.add(('R', m));
    } else if (const {'prend', 'prends', 'prise', 'pris', 'mange', 'x'}.contains(m)) {
      elements.add(('X', m));
    } else if (const {'promotion', 'promu', 'promeut'}.contains(m)) {
      elements.add(('M', m));
    }
  }

  final cases = [for (var i = 0; i < elements.length; i++) if (elements[i].$1 == 'S') i];
  if (cases.isEmpty) return Dictee(raison: 'Case d\'arrivée non comprise : « $texte »');
  final arrivee = elements[cases.last].$2;
  final depart = cases.length >= 2 ? elements[cases[cases.length - 2]].$2 : null;
  final avant = elements.sublist(0, cases.last), apres = elements.sublist(cases.last + 1);
  String? premier(Iterable<(String, String)> l, String genre) => l.where((e) => e.$1 == genre).firstOrNull?.$2;

  var piece = premier(avant, 'P');
  var promotion = premier(apres, 'P');
  // « pion e8 promotion cavalier » ou « promotion cavalier e8 ».
  if (promotion == null && elements.any((e) => e.$1 == 'M')) {
    promotion = premier(avant.reversed, 'P');
    if (promotion == piece) piece = null;
  }
  final colonne = premier(avant, 'F'), rangee = premier(avant, 'R');
  final prise = elements.any((e) => e.$1 == 'X');
  final voulue = promotion ?? 'Q';

  final candidats = legaux.where((c) {
    if (c.vers != arrivee || (depart != null && c.de != depart)) return false;
    if (piece != null && c.piece != piece) return false;
    // « e4 » seul désigne un pion, comme en notation.
    if (piece == null && depart == null && c.piece != 'P') return false;
    if (colonne != null && c.de[0] != colonne) return false;
    if (rangee != null && c.de[1] != rangee) return false;
    if (prise && !c.san.contains('x')) return false;
    if (c.san.contains('=') && !c.san.contains('=$voulue')) return false;
    return true;
  }).toList();

  if (candidats.length == 1) return Dictee(san: candidats.single.san);
  if (candidats.isEmpty) return Dictee(raison: 'Coup impossible : « $texte »');
  return Dictee(raison: 'Deux pièces possibles : précisez, ${candidats.map((c) => '${c.de} $arrivee').join(' ou ')}');
}

/// Première hypothèse de la reconnaissance qui donne un coup ou une commande.
Dictee comprendreHypotheses(List<String> hypotheses, List<CoupDicte> legaux, {Langue langue = Langue.fr}) {
  Dictee? premiere;
  for (final h in hypotheses) {
    final d = comprendre(h, legaux, langue: langue);
    if (d.san != null || d.commande != null) return d;
    premiere ??= d;
  }
  return premiere ?? const Dictee(raison: 'Je n\'ai rien entendu');
}
