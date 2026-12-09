import 'package:flutter_test/flutter_test.dart';

import 'package:sajdaway/main.dart';

void main() {
  testWidgets('affiche la promesse produit', (WidgetTester tester) async {
    await tester.pumpWidget(const SajdaWayApp());

    expect(find.text('Trouvez un lieu de prière'), findsOneWidget);
    expect(find.textContaining('SajdaWay vous aidera bientôt'), findsOneWidget);
  });
}

