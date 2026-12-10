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
      await tap(t, 'Sans GPS');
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
  });
}
