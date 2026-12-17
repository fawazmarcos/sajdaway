import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Ouverture pendant la localisation déjà autorisée', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final gps = Completer<LocationFix?>();
    var reads = 0;
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          authorizedFix: () {
            reads++;
            return gps.future;
          },
          locate: () async => fail('Demande de permission inattendue'),
          loadMosques: (_) async => [],
        ),
      ),
    );
    final entry = find.byTooltip('Horaires de prière');
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Chargement des horaires de prière'),
      findsOneWidget,
    );
    gps.complete((point: const LatLng(6.37, 2.42), accuracy: 5));
    await t.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('Ma position'), findsOneWidget);
    expect(find.text('Chourouk · Lever du soleil'), findsOneWidget);
  });
  testWidgets('Horaires depuis l’accueil puis ville américaine hors annuaire', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          authorizedFix: () async =>
              (point: const LatLng(6.37, 2.42), accuracy: 5),
          loadMosques: (_) async => [],
        ),
      ),
    );
    await t.pumpAndSettle();
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (find.text('Rayon · 5 km').evaluate().isEmpty &&
        DateTime.now().isBefore(deadline)) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Rayon · 5 km'), findsOneWidget);
    final preview = find.textContaining('Prochaine prière ·');
    expect(preview, findsOneWidget);
    final initialText = t.widget<Text>(preview).data!;
    await t.ensureVisible(find.byTooltip('Horaires de prière'));
    await t.tap(find.byTooltip('Horaires de prière'));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel(initialText), findsOneWidget);
    expect(find.text('Chourouk · Lever du soleil'), findsOneWidget);
    final choose = find.byTooltip('Choisir une ville');
    await t.scrollUntilVisible(
      choose,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(choose);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'New York City');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ListTile, 'New York City').first);
    await t.pumpAndSettle();
    expect(find.textContaining('America/New_York'), findsOneWidget);
    final updatedText = t
        .getSemantics(find.bySemanticsLabel(RegExp(r'^Prochaine prière ·')))
        .label;
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text(updatedText), findsOneWidget);
    expect(find.text('New York City · États-Unis'), findsOneWidget);
  });
}
