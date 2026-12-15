import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sajdaway/main.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  testWidgets('recherche temporisée et résultat vide', (tester) async {
    final initial = Completer<List<Mosque>>();
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          loadMosques: (query) {
            calls.add(query);
            return query.isEmpty ? initial.future : Future.value([]);
          },
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Recherche des lieux de prière'),
      findsOneWidget,
    );
    initial.complete([]);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Zongo');
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, ['']);
    await tester.pumpAndSettle(const Duration(milliseconds: 360));
    expect(calls, ['', 'Zongo']);
    expect(find.text('Afficher toutes les mosquées'), findsOneWidget);
  });
  testWidgets('une réponse tardive ne remplace pas la dernière recherche', (
    tester,
  ) async {
    final slow = Completer<List<Mosque>>();
    final result = Mosque.fromJson({
      'id': 2,
      'name': 'Mosquée de démonstration - Zongo',
      'coordinates': {'latitude': 6.37, 'longitude': 2.42},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          loadMosques: (q) =>
              q == 'A' ? slow.future : Future.value(q == 'Z' ? [result] : []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final q in ['A', 'Z']) {
      await tester.enterText(find.byType(TextField), q);
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();
    expect(find.text('Zongo'), findsOneWidget);
    slow.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('Zongo'), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);
  });
  testWidgets('échec puis nouvelle tentative sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          loadMosques: (_) async {
            if (++calls == 1) throw TimeoutException('offline');
            return [];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Réessayer'));
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune mosquée trouvée.'), findsOneWidget);
    expect(calls, 2);
  });
}
