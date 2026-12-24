/// Un coup dit en toutes lettres : « cavalier g1 en f3 », « knight g1 to f3 », « caballo g1 a f3 ».
library;

import 'traduire.dart';

String phraseCoup({
  required String san,
  required String piece,
  required String de,
  required String vers,
  required Langue langue,
}) {
  final i = langue.index; // fr, en, es
  const noms = {
    'K': ['roi', 'king', 'rey'],
    'Q': ['dame', 'queen', 'dama'],
    'R': ['tour', 'rook', 'torre'],
    'B': ['fou', 'bishop', 'alfil'],
    'N': ['cavalier', 'knight', 'caballo'],
    'P': ['pion', 'pawn', 'peón'],
  };
  String phrase;
  if (san.startsWith('O-O-O')) {
    phrase = const ['grand roque', 'castle queenside', 'enroque largo'][i];
  } else if (san.startsWith('O-O')) {
    phrase = const ['petit roque', 'castle kingside', 'enroque corto'][i];
  } else {
    final verbe = san.contains('x') ? const ['prend', 'takes', 'come'][i] : const ['en', 'to', 'a'][i];
    phrase = '${noms[piece.toUpperCase()]?[i] ?? ''} $de $verbe $vers';
    final promu = RegExp(r'=([QRBN])').firstMatch(san)?[1];
    if (promu != null) {
      phrase += ', ${const ['promotion', 'promotes to', 'corona'][i]} ${noms[promu]![i]}';
    }
  }
  if (san.endsWith('#')) {
    phrase += ', ${const ['échec et mat', 'checkmate', 'jaque mate'][i]}';
  } else if (san.endsWith('+')) {
    phrase += ', ${const ['échec', 'check', 'jaque'][i]}';
  }
  return phrase;
}
