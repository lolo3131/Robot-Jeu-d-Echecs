import 'package:echecs/commun/dictee.dart';
import 'package:echecs/commun/exemples_coups.dart';
import 'package:echecs/commun/traduire.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CoupDicte c(String san, String de, String vers, String p) => (san: san, de: de, vers: vers, piece: p);
  final legaux = [
    c('e4', 'e2', 'e4', 'P'), c('Nf3', 'g1', 'f3', 'N'), c('Bxc6', 'b5', 'c6', 'B'), c('Nbd2', 'b1', 'd2', 'N'),
    c('Nfd2', 'f3', 'd2', 'N'), c('O-O', 'e1', 'g1', 'K'), c('O-O-O', 'e1', 'c1', 'K'), c('e8=Q', 'e7', 'e8', 'P'),
    c('e8=N', 'e7', 'e8', 'P'),
  ];
  const attendus = [
    ['e4', 'e4'], ['Nf3', 'Nf3'], ['Bxc6', 'Bxc6'], ['Nbd2'], ['O-O'], ['O-O-O'], ['e8=Q', 'e8=N'],
  ];
  test('chaque exemple affiché est compris par la dictée', () {
    for (final langue in Langue.values) {
      final ex = exemplesCoups(langue);
      expect(ex.length, attendus.length);
      for (var i = 0; i < ex.length; i++) {
        for (var j = 0; j < ex[i].length; j++) {
          expect(comprendre(ex[i][j], legaux, langue: langue).san, attendus[i][j], reason: '$langue « ${ex[i][j]} »');
        }
      }
    }
  });
}
