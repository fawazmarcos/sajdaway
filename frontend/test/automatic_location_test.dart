import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';
import 'directory_fixtures.dart';

void main() {
  testWidgets(
    'Premier lancement sans permission : annuaire mondial sur demande',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      var requests = 0;
      await t.pumpWidget(
        MaterialApp(
          home: MosqueSearchPage(
            authorizedFix: () async => null,
            client: MockClient((r) async {
              requests++;
              return page([place(1, 'Zongo')]);
            }),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(requests, 0);
      expect(find.text('Où cherchez-vous une mosquée ?'), findsOneWidget);
      await tap(t, 'Explorer l’annuaire mondial');
      expect(requests, 1);
      expect(find.text('Zongo'), findsOneWidget);
    },
  );
  testWidgets('Position indisponible : aucun résultat mondial implicite', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    var requests = 0;
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          authorizedFix: () async => throw TimeoutException('GPS'),
          client: MockClient((r) async {
            requests++;
            return page([]);
          }),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Position indisponible'), findsOneWidget);
    expect(requests, 0);
  });
  testWidgets(
    'New York : élargissement autour du même point, sans nouvelle lecture GPS',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      int readings = 0;
      final radii = <int>[];
      await t.pumpWidget(
        MaterialApp(
          home: MosqueSearchPage(
            authorizedFix: () async {
              readings++;
              return (point: const LatLng(40.71, -74.01), accuracy: 8);
            },
            client: MockClient((r) async {
              expect(r.url.path, endsWith('/nearby'));
              final body = jsonDecode(r.body);
              expect(body['longitude'], -74.01);
              radii.add(body['radius_km'] as int);
              return page(
                radii.last == 10 ? [place(2, 'Mosquée de test')] : [],
              );
            }),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Élargir à 10 km');
      expect(radii, [5, 10]);
      expect(readings, 1);
      expect(find.text('Mosquée de test'), findsOneWidget);
    },
  );
  const dakar = (point: LatLng(14.69, -17.44), accuracy: 8);
  testWidgets(
    'Permission déjà accordée, recherche mondiale à l’ouverture et choix sans GPS conservé',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      var reads = 0;
      final calls = <http.Request>[];
      final app = MaterialApp(
        home: MosqueSearchPage(
          authorizedFix: () async {
            reads++;
            return dakar;
          },
          client: MockClient((request) async {
            calls.add(request);
            return page([]);
          }),
        ),
      );
      await t.pumpWidget(app);
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(calls.single.url.path, endsWith('/mosques/nearby'));
      expect(jsonDecode(calls.single.body), {
        'latitude': 14.69,
        'longitude': -17.44,
        'radius_km': 5,
      });
      await tap(t, 'Annuaire mondial');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app);
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(calls.last.method, 'GET');
    },
  );
  testWidgets('Une ville choisie pendant la localisation garde la priorité', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final fix = Completer<LocationFix?>();
    final calls = <http.Request>[];
    final client = MockClient((r) async {
      calls.add(r);
      return r.url.path.endsWith('/cities')
          ? page([
              {'city': 'Paris', 'country': 'France'},
            ])
          : page([]);
    });
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(authorizedFix: () => fix.future, client: client),
      ),
    );
    await t.pump();
    await t.tap(find.text('Choisir une ville').first);
    await t.pumpAndSettle();
    await tap(t, 'Paris');
    fix.complete(dakar);
    await t.pumpAndSettle();
    expect(calls.last.url.queryParameters['city'], 'Paris');
    expect(calls.any((r) => r.method == 'POST'), false);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          authorizedFix: () async =>
              throw StateError('La ville choisie doit être restaurée.'),
          client: client,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(calls.last.url.queryParameters['city'], 'Paris');
    expect(find.text('Explorer Paris'), findsOneWidget);
  });
}
