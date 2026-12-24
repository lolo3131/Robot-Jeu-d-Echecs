/// Exemples de coups à dicter, montrés dans les réglages de langue.
/// Les formes longues sont celles que le robot annonce ; les courtes suffisent.
library;

import 'phrase_coup.dart';
import 'traduire.dart';

/// Chaque ligne : des façons différentes de dire le même coup.
List<List<String>> exemplesCoups(Langue langue) {
  String dit(String san, String piece, String de, String vers) =>
      phraseCoup(san: san, piece: piece, de: de, vers: vers, langue: langue);
  final i = langue.index; // fr, en, es
  return [
    [dit('e4', 'P', 'e2', 'e4'), 'e4'],
    [dit('Nf3', 'N', 'g1', 'f3'), const ['cavalier f3', 'knight f3', 'caballo f3'][i]],
    [dit('Bxc6', 'B', 'b5', 'c6'), const ['fou prend c6', 'bishop takes c6', 'alfil come c6'][i]],
    // Deux cavaliers peuvent aller en d2 : on précise la colonne de départ.
    [const ['cavalier b en d2', 'knight b to d2', 'caballo b a d2'][i]],
    [dit('O-O', 'K', 'e1', 'g1')],
    [dit('O-O-O', 'K', 'e1', 'c1')],
    [dit('e8=Q', 'P', 'e7', 'e8'), const ['e8 cavalier', 'e8 knight', 'e8 caballo'][i]],
  ];
}
