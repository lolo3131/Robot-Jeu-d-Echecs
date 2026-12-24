import 'package:flutter_test/flutter_test.dart';

import 'package:echecs/bonjour.dart';

void main() {
  testWidgets('La page d\'accueil dit bonjour', (tester) async {
    await tester.pumpWidget(const EchecsApp());
    await tester.pumpAndSettle();
    expect(find.text('Bonjour Papa'), findsOneWidget);
  });
}
