import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';
import 'directory_fixtures.dart';

class _FailedTile extends Fake implements TileImage {}

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  testWidgets('La ville précédente disparaît pendant la saisie', (t) async {
    final client = MockClient(
      (r) async => r.url.path.endsWith('/cities')
          ? page([
              {'city': 'Porto-Novo', 'country': 'Bénin'},
            ])
          : page([]),
    );
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await t.tap(find.text('Choisir une ville').first);
    await t.pumpAndSettle();
    expect(find.text('Porto-Novo'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'Por');
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('Porto-Novo'), findsNothing);
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Porto-Novo'), findsOneWidget);
  });

  testWidgets('Recharger le fond de carte sans relancer la recherche', (
    t,
  ) async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return page([place(1, 'Zongo')]);
    });
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await tap(t, 'Carte');
    final layer = find.byType(TileLayer);
    final old = t.widget<TileLayer>(layer);
    old.errorTileCallback!(
      _FailedTile(),
      const SocketException('offline'),
      null,
    );
    await t.pumpAndSettle();
    await tap(t, 'Carte incomplète. Recharger le fond de carte');
    expect(t.widget<TileLayer>(layer).key, isNot(old.key));
    expect(calls, 1);
  });

  testWidgets('La saisie invalide immédiatement les résultats précédents', (
    t,
  ) async {
    final slow = Completer<List<Mosque>>();
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          loadMosques: (q) async =>
              q == 'A' ? slow.future : [Mosque.fromJson(place(1, 'Zongo'))],
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'A');
    await t.pump(const Duration(milliseconds: 360));
    await t.enterText(find.byType(TextField), 'Ak');
    slow.complete([Mosque.fromJson(place(2, 'Ancienne recherche'))]);
    await t.pump(const Duration(milliseconds: 50));
    await t.pump();
    expect(find.text('Ancienne recherche'), findsNothing);
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(find.text('Zongo'), findsOneWidget);
  });
  testWidgets('Le cadrage non confirmé survit au passage liste puis carte', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          client: MockClient((_) async => page([place(1, 'Zongo')])),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Carte');
    final map = find.byType(FlutterMap);
    await t.ensureVisible(map);
    await t.pumpAndSettle();
    await t.drag(map, const Offset(-95, 0));
    await t.pumpAndSettle();
    expect(find.text('Rechercher dans cette zone'), findsOneWidget);
    final center = MapCamera.of(t.element(find.byType(TileLayer))).center;
    expect(center.longitude, greaterThan(2.42));
    await tap(t, 'Liste');
    await tap(t, 'Carte');
    expect(t.widget<FlutterMap>(map).options.initialCenter, center);
    expect(find.text('Rechercher dans cette zone'), findsOneWidget);
  });
  testWidgets(
    'Petit écran, clavier et texte agrandi, retour de fiche sans perte de recherche',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      final queries = <String>[];
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/mosques/3')) {
          return detail(place(3, 'Mosquée de démonstration - Akpakpa'));
        }
        queries.add(r.url.queryParameters['search'] ?? '');
        return page([place(3, 'Mosquée de démonstration - Akpakpa')]);
      });
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: MosqueSearchPage(client: client),
        ),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Akpa');
      t.view.viewInsets = const FakeViewPadding(bottom: 230);
      await t.pump(const Duration(milliseconds: 400));
      await t.testTextInput.receiveAction(TextInputAction.search);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Akpakpa'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(t, 'Akpakpa');
      expect(find.byType(MosqueDetailsPage), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Akpa'), findsOneWidget);
      expect(queries, ['', 'Akpa']);
    },
  );
  testWidgets('Déconnexion entre deux pages puis reprise sans doublon', (
    t,
  ) async {
    var calls = 0;
    final client = MockClient((r) async {
      if (r.url.path.endsWith('/mosques/2')) return detail(place(2, 'Zongo'));
      calls++;
      if (calls == 1) return page([place(1, 'Centre')], 'second');
      if (calls == 2) throw const SocketException('offline');
      return page([place(2, 'Zongo')]);
    });
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await tap(t, 'Voir plus');
    expect(find.text('Centre'), findsOneWidget);
    await tap(t, 'Réessayer');
    await tap(t, 'Zongo');
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Centre'), findsOneWidget);
    expect(find.text('Zongo'), findsOneWidget);
    expect(calls, 3);
  });
}
