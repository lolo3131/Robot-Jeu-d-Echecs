import 'package:echecs/commun/dictee.dart';
import 'package:echecs/commun/phrase_coup.dart';
import 'package:echecs/commun/traduire.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const legaux = <CoupDicte>[
    (san: 'e4', de: 'e2', vers: 'e4', piece: 'P'),
    (san: 'Nf3', de: 'g1', vers: 'f3', piece: 'N'),
  ];

  test('dictée en anglais et en espagnol', () {
    expect(comprendre('knight to f three', legaux, langue: Langue.en).san, 'Nf3');
    expect(comprendre('caballo a f tres', legaux, langue: Langue.es).san, 'Nf3');
  });

  test('textes traduits', () {
    expect(traduire('Aux blancs de jouer', Langue.en), 'White to move');
    expect(traduire('Niveau 8', Langue.es), 'Nivel 8');
    expect(traduire('Réglages', Langue.fr), 'Réglages');
  });

  test('coup annoncé', () {
    expect(phraseCoup(san: 'Nf3', piece: 'N', de: 'g1', vers: 'f3', langue: Langue.en), 'knight g1 to f3');
  });
}
