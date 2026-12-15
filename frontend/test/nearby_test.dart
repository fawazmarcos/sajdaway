import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  const point = LatLng(6.37, 2.42);
  const fix = (point: point, accuracy: 11);
  Future<void> press(WidgetTester t, String text) async {
    final target = find.text(text).last;
    await t.ensureVisible(target);
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(target);
    await t.pump(const Duration(milliseconds: 450));
    await t.pump(const Duration(milliseconds: 450));
  }

  testWidgets('Consentement, rayon, carte et retour sans GPS', (t) async {
    t.view.physicalSize = const Size(375, 850);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final calls = <http.Request>[];
    int gps = 0;
    final client = MockClient((r) async {
      calls.add(r);
      final visible =
          r.method == 'POST' && jsonDecode(r.body)['radius_km'] == 5;
      return http.Response(
        jsonEncode({
          'data': [
            if (visible)
              {
                'id': 1,
                'name': 'Zongo',
                'coordinates': {'latitude': 6.371, 'longitude': 2.42},
                'distance_km': 0.11,
              },
          ],
        }),
        200,
      );
    });
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          client: client,
          locate: () async {
            gps++;
            return fix;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await press(t, 'Autour de moi');
    expect(gps, 0);
    await press(t, 'Utiliser ma position');
    await t.pumpAndSettle();
    expect(gps, 1);
    expect(calls.last.url.query, isEmpty);
    expect(calls.last.url.path, endsWith('/mosques/nearby'));
    expect(jsonDecode(calls.last.body), {
      'latitude': 6.37,
      'longitude': 2.42,
      'radius_km': 5,
    });
    expect(find.text('110 m'), findsOneWidget);
    await press(t, 'Carte');
    expect(find.byTooltip('Zongo · 110 m'), findsOneWidget);
    expect(find.byTooltip('Votre position'), findsOneWidget);
    await press(t, 'Liste');
    expect(calls.length, 2);
    await press(t, 'Rayon · 5 km');
    await press(t, '1 km');
    await press(t, 'Appliquer le rayon');
    await t.pumpAndSettle();
    expect(gps, 1);
    expect(find.textContaining('dans un rayon de'), findsOneWidget);
    expect(find.text('Zongo'), findsNothing);
    await press(t, 'Annuaire mondial');
    expect(calls.last.method, 'GET');
    expect(calls.last.url.queryParameters, isEmpty);
  });
  testWidgets('Refus du GPS et saisie manuelle sur petit écran', (t) async {
    t.view.physicalSize = const Size(320, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final queries = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: MosqueSearchPage(
          loadMosques: (q) async {
            queries.add(q);
            return [];
          },
          locate: () async =>
              throw LocationIssue('Accès refusé.', () async => false),
        ),
      ),
    );
    await t.pumpAndSettle();
    await press(t, 'Autour de moi');
    await press(t, 'Utiliser ma position');
    expect(find.textContaining('Accès refusé'), findsOneWidget);
    await press(t, 'Réglages');
    await t.enterText(find.byType(TextField), 'Akpakpa');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(queries, ['', 'Akpakpa']);
  });
  testWidgets(
    'Une position tardive après annulation ne déclenche aucun envoi',
    (t) async {
      final pending = Completer<LocationFix>();
      final calls = <String>[];
      final client = MockClient((r) async {
        calls.add(r.method);
        return http.Response('{"data":[]}', 200);
      });
      await t.pumpWidget(
        MaterialApp(
          home: MosqueSearchPage(client: client, locate: () => pending.future),
        ),
      );
      await t.pumpAndSettle();
      await press(t, 'Autour de moi');
      await press(t, 'Utiliser ma position');
      await press(t, 'Annuler');
      pending.complete(fix);
      await t.pumpAndSettle();
      expect(calls, ['GET']);
      expect(find.text('Autour de moi'), findsOneWidget);
    },
  );

  testWidgets(
    'Service désactivé, reprise puis panne serveur sans nouvelle lecture GPS',
    (t) async {
      const channel = MethodChannel('flutter.baseflow.com/geolocator');
      final messenger = t.binding.defaultBinaryMessenger;
      bool enabled = false;
      int readings = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isLocationServiceEnabled') return enabled;
        if (call.method == 'checkPermission') return 2;
        if (call.method == 'getCurrentPosition') {
          readings++;
          return {
            'latitude': 6.37,
            'longitude': 2.42,
            'accuracy': 8.0,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          };
        }
        throw StateError(call.method);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final requests = <String>[];
      final client = MockClient((r) async {
        if (r.method == 'POST') {
          requests.add(r.body);
          if (requests.length == 1) return http.Response('', 503);
        }
        return http.Response('{"data":[]}', 200);
      });
      await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
      await t.pumpAndSettle();
      await press(t, 'Autour de moi');
      await press(t, 'Utiliser ma position');
      expect(find.textContaining('désactivée'), findsOneWidget);
      expect(requests, isEmpty);
      enabled = true;
      await press(t, 'Autour de moi');
      await press(t, 'Utiliser ma position');
      await t.pumpAndSettle();
      await press(t, 'Réessayer');
      await t.pumpAndSettle();
      expect(requests.length, 2);
      expect(requests.first, requests.last);
      expect(readings, 1);
      expect(find.textContaining('dans un rayon de'), findsOneWidget);
    },
  );
}
