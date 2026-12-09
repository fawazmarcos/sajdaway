import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';

Map<String, Object> place(int id, String name) => {
  'id': id,
  'name': name,
  'city': 'Cotonou',
  'country': 'Bénin',
  'coordinates': {'latitude': 6.37, 'longitude': 2.42},
};
http.Response page(List<Object> records, [String? cursor]) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'data': records,
          'meta': {'next_cursor': cursor},
        }),
      ),
      200,
    );
Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test(
    'Changer de zone invalide une page tardive et bloque le double chargement',
    () async {
      final delayed = Completer<DirectoryPage>();
      var calls = 0;
      final result = DirectoryResults((query, cursor) async {
        calls++;
        if (cursor != null) return delayed.future;
        return (items: [Mosque.fromJson(place(1, query.text))], next: 'suite');
      });
      addTearDown(result.dispose);
      for (final name in ['A', 'B']) {
        result.replace((
          text: name,
          city: pilotCity,
          bounds: null,
          nearby: null,
        ));
        await Future<void>.delayed(Duration.zero);
        if (name == 'A') {
          result.more();
          result.more();
        }
      }
      delayed.complete((
        items: [Mosque.fromJson(place(2, 'Ancienne page'))],
        next: null,
      ));
      await Future<void>.delayed(Duration.zero);
      expect(calls, 3);
      expect(result.items.single.name, 'B');
      expect(result.hasMore, true);
    },
  );
  testWidgets('Nouvelle tentative, résultats conservés et dédoublonnés', (
    t,
  ) async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      if (calls == 1) return page([place(1, 'Zongo')], 'next');
      expect(r.url.queryParameters['cursor'], 'next');
      if (calls == 2) return http.Response('', 503);
      return page([place(1, 'Zongo'), place(2, 'Akpakpa')]);
    });
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await tap(t, 'Voir plus');
    expect(find.text('Zongo'), findsOneWidget);
    await tap(t, 'Réessayer');
    expect(find.text('Zongo'), findsOneWidget);
    expect(find.text('Akpakpa'), findsOneWidget);
    expect(find.text('Voir plus'), findsNothing);
  });
  testWidgets('Changement de ville et fiche sans mention erronée de Cotonou', (
    t,
  ) async {
    final client = MockClient((r) async {
      if (r.url.path.endsWith('/cities')) {
        return page([
          {'city': 'Porto-Novo', 'country': 'Bénin'},
        ]);
      }
      if (r.url.queryParameters['city'] == 'Porto-Novo') {
        expect(r.url.queryParameters['country'], 'Bénin');
        return page([
          {...place(4, 'Du marché'), 'city': 'Porto-Novo'},
        ]);
      }
      return page([place(1, 'Zongo')]);
    });
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await t.tap(find.text('Cotonou').first);
    await t.pumpAndSettle();
    await tap(t, 'Porto-Novo');
    expect(find.text('Zongo'), findsNothing);
    await tap(t, 'Du marché');
    expect(find.textContaining('PORTO-NOVO'), findsOneWidget);
  });
  testWidgets(
    'Glissement puis recherche explicite, zone vide encore déplaçable',
    (t) async {
      int searches = 0;
      final client = MockClient((r) async {
        if (r.method == 'GET') return page([place(1, 'Zongo')]);
        searches++;
        expect(r.url.path, endsWith('/mosques/area'));
        final bounds = jsonDecode(r.body) as Map;
        expect(
          bounds.keys,
          unorderedEquals(['north', 'south', 'east', 'west']),
        );
        expect(bounds['north'], greaterThan(bounds['south']));
        return page([]);
      });
      await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
      await t.pumpAndSettle();
      await tap(t, 'Carte');
      final map = find.byType(FlutterMap);
      await t.ensureVisible(map);
      await t.pumpAndSettle();
      await t.drag(map, const Offset(-100, 0));
      await t.pumpAndSettle();
      expect(searches, 0);
      await tap(t, 'Rechercher dans cette zone');
      expect(searches, 1);
      expect(map, findsOneWidget);
      expect(
        find.textContaining('Aucune mosquée dans cette zone'),
        findsOneWidget,
      );
      expect(find.byTooltip('Zongo'), findsNothing);
      await tap(t, 'Liste');
      expect(find.text('Zone de la carte'), findsOneWidget);
    },
  );

  testWidgets('Deux repères superposés donnent accès aux deux fiches', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          client: MockClient(
            (r) async => page([place(1, 'Zongo'), place(2, 'Autre entrée')]),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Carte');
    final marker = find.byTooltip('Voir les 2 mosquées');
    await t.ensureVisible(marker);
    await t.pumpAndSettle();
    await t.tap(marker);
    await t.pumpAndSettle();
    expect(find.text('Zongo'), findsOneWidget);
    await tap(t, 'Autre entrée');
    expect(find.byType(MosqueDetailsPage), findsOneWidget);
    expect(find.text('Autre entrée'), findsOneWidget);
  });
}
