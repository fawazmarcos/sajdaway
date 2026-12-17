import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';

import 'directory_fixtures.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  test(
    'Actualiser conserve la page pendant la requête et permet de repartir du début après une panne',
    () async {
      final requests = <String?>[];
      final interrupted = Completer<DirectoryPage>();
      final state = DirectoryResults((query, cursor) async {
        requests.add(cursor);
        if (requests.length == 2) return interrupted.future;
        final id = requests.length;
        return (
          items: [Mosque.fromJson(place(id, 'Lieu $id'))],
          next: id == 1 ? 'suite' : null,
        );
      });
      addTearDown(state.dispose);
      await state.replace((city: null, text: '', nearby: null, bounds: null));
      final refresh = state.refresh();
      expect(state.items.single.id, 1);
      interrupted.completeError(const FormatException());
      await refresh;
      expect(state.refreshFailed, isTrue);
      expect(state.items.single.id, 1);
      await state.refresh();
      expect(state.items.single.id, 3);
      expect(state.hasMore, isFalse);
      expect(requests, [null, null, null]);
    },
  );
  test(
    'La première page récente apparaît pendant le réseau et disparaît si le lieu est retiré',
    () async {
      const query = (city: null, text: '', nearby: null, bounds: null);
      final first = DirectoryResults(
        (_, _) async =>
            (items: [Mosque.fromJson(place(1, 'Zongo'))], next: null),
      );
      await first.replace(query, allowPreview: true);
      first.dispose();
      await Future<void>.delayed(Duration.zero);
      final network = Completer<DirectoryPage>();
      final next = DirectoryResults((_, _) => network.future);
      addTearDown(next.dispose);
      final pending = next.replace(query, allowPreview: true);
      await Future<void>.delayed(Duration.zero);
      expect(next.loading, isTrue);
      expect(next.items.single.name, 'Zongo');
      network.complete((items: <Mosque>[], next: null));
      await pending;
      expect(next.items, isEmpty);
      expect(next.loading, isFalse);
    },
  );

  test('Une ville ne reprend pas les fiches de la ville précédente', () async {
    const cotonou = (name: 'Cotonou', country: 'Bénin');
    const paris = (name: 'Paris', country: 'France');
    final state = DirectoryResults(
      (_, _) async => (items: [Mosque.fromJson(place(1, 'Zongo'))], next: null),
    );
    await state.replace((
      city: cotonou,
      text: '',
      nearby: null,
      bounds: null,
    ), allowPreview: true);
    state.dispose();
    await Future<void>.delayed(Duration.zero);
    final network = Completer<DirectoryPage>();
    final next = DirectoryResults((_, _) => network.future);
    addTearDown(next.dispose);
    final pending = next.replace((
      city: paris,
      text: '',
      nearby: null,
      bounds: null,
    ), allowPreview: true);
    await Future<void>.delayed(Duration.zero);
    expect(next.items, isEmpty);
    network.complete((items: <Mosque>[], next: null));
    await pending;
  });
  testWidgets(
    '103 mosquées se chargent progressivement pendant le défilement',
    (t) async {
      final offsets = <int>[];
      final client = MockClient((request) async {
        final start = int.parse(request.url.queryParameters['cursor'] ?? '0');
        offsets.add(start);
        final end = (start + 20).clamp(0, 103);
        return page([
          for (var i = start; i < end; i++) place(i + 1, 'Lieu ${i + 1}'),
        ], end < 103 ? end.toString() : null);
      });
      addTearDown(client.close);
      await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
      await t.pumpAndSettle();
      expect(offsets, [0]);
      final scroll = find.byType(CustomScrollView);
      for (
        var i = 0;
        i < 85 && find.text('Lieu 103').hitTestable().evaluate().isEmpty;
        i++
      ) {
        await t.drag(scroll, const Offset(0, -400));
        await t.pumpAndSettle();
      }
      expect(find.text('Lieu 103').hitTestable(), findsOneWidget);
      await t.drag(scroll, const Offset(0, -400));
      await t.pumpAndSettle();
      expect(offsets, [0, 20, 40, 60, 80, 100]);
    },
  );

  testWidgets(
    'Deux homonymes restent distincts après pagination et ouvrent la bonne adresse',
    (t) async {
      const name = 'Mosquée du Marché';
      final south = {
        ...place(2, name),
        'address': 'Entrée sud',
        'coordinates': {'latitude': 6.36, 'longitude': 2.42},
      };
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/mosques/2')) return detail(south);
        expect(r.url.path, endsWith('/mosques'));
        if (r.url.queryParameters['cursor'] == 'suite') return page([south]);
        return page([
          {...place(1, name), 'address': 'Entrée nord'},
        ], 'suite');
      });
      addTearDown(client.close);
      await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
      await t.pumpAndSettle();
      await tap(t, 'Voir plus');
      expect(find.text(name), findsNWidgets(2));
      expect(find.text('Entrée nord'), findsOneWidget);
      await tap(t, 'Entrée sud');
      expect(find.byType(MosqueDetailsPage), findsOneWidget);
      expect(find.text('Entrée sud'), findsOneWidget);
      expect(find.text('Entrée nord'), findsNothing);
    },
  );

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
          city: (name: 'Cotonou', country: 'Bénin'),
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
      if (r.url.path.endsWith('/mosques/4')) {
        return detail({...place(4, 'Du marché'), 'city': 'Porto-Novo'});
      }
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
    await t.tap(find.text('Choisir une ville').first);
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
            (r) async => r.url.path.endsWith('/mosques/2')
                ? detail(place(2, 'Autre entrée'))
                : page([place(1, 'Zongo'), place(2, 'Autre entrée')]),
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
