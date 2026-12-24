import 'package:echecs/commun/dictee.dart';
import 'package:flutter_test/flutter_test.dart';

const _legaux = <CoupDicte>[
  (san: 'e4', de: 'e2', vers: 'e4', piece: 'P'),
  (san: 'Nf3', de: 'g1', vers: 'f3', piece: 'N'),
  (san: 'O-O', de: 'e1', vers: 'g1', piece: 'K'),
];

void main() {
  test('coups dictés en français', () {
    expect(comprendre('e quatre', _legaux).san, 'e4');
    expect(comprendre('E2 E4', _legaux).san, 'e4');
    expect(comprendre('Cavalier F3', _legaux).san, 'Nf3');
    expect(comprendre('je joue cheval en f trois', _legaux).san, 'Nf3');
    expect(comprendre('petit roque', _legaux).san, 'O-O');
    expect(comprendre('dame d4', _legaux).san, isNull);
    expect(comprendre('annule', _legaux).commande, 'non');
  });
}
