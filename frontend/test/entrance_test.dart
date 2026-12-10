import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

import 'directory_fixtures.dart';

const fix = (point: LatLng(6.3608, 2.4541), accuracy: 7);
Future<LocationFix> locate() async => fix;

Future<void> form(
  WidgetTester t,
  MockClientHandler handler, {
  Future<LocationFix> Function() gps = locate,
}) async {
  final client = MockClient(handler);
  addTearDown(client.close);
  await t.pumpWidget(
    MaterialApp(
      home: ContributionPage(
        client: client,
        locate: gps,
        resolveCity: (_) async => (name: 'Cotonou', country: 'Bénin'),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Contrôle public, consultation puis choix explicite avant dépôt privé',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      await mobileSession.save(
        'test',
        userId: 1,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      var submitted = 0;
      try {
        await form(t, (r) async {
          if (r.url.path.endsWith('/profile')) {
            return http.Response(
              '{"name":"Test","email":"test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
              200,
            );
          }
          if (r.url.path.endsWith('/contributions')) {
            submitted++;
            expect(r.headers['Authorization'], 'Bearer test');
            final body = utf8.decode(r.bodyBytes);
            expect(body, contains('6.3608'));
            expect(body, contains('2.4541'));
            return http.Response('{}', 202);
          }
          if (r.url.path.endsWith('/mosques/7')) {
            return detail(place(7, 'Entrée est'));
          }
          expect(r.url.path, '/api/v1/mosques/nearby');
          expect(r.method, 'POST');
          expect(r.url.hasQuery, isFalse);
          expect(r.headers['Authorization'], isNull);
          expect(jsonDecode(r.body), {
            'latitude': 6.3608,
            'longitude': 2.4541,
            'radius_km': 0.1,
            'per_page': 5,
          });
          return page([
            {...place(7, 'Entrée est'), 'distance_km': 0.04},
          ]);
        });
        await t.enterText(
          find.byType(TextFormField).first,
          'Mosquée du quartier',
        );
        await tap(t, 'Ma position');
        await tap(t, 'Soumettre à la modération');
        expect(submitted, 0);
        await tap(t, 'Confirmer l’entrée');
        expect(find.textContaining('40 m'), findsOneWidget);
        await tap(t, 'Entrée est');
        expect(find.byType(MosqueDetailsPage), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        await tap(t, 'Revenir au formulaire');
        expect(find.text('Mosquée du quartier'), findsOneWidget);
        expect(find.text('Entrée confirmée'), findsNothing);
        await tap(t, 'Confirmer l’entrée');
        await tap(t, 'C’est une autre mosquée');
        expect(find.text('Entrée confirmée'), findsOneWidget);
        await tap(t, 'Soumettre à la modération');
        expect(submitted, 1);
      } finally {
        await mobileSession.clear('test');
      }
    },
  );
  testWidgets(
    'Échec puis reprise, changement du repère invalide la confirmation',
    (t) async {
      final points = <Object?>[];
      await form(t, (r) async {
        points.add(jsonDecode(r.body)['longitude']);
        return points.length == 1 ? http.Response('', 503) : page([]);
      });
      await tap(t, 'Ma position');
      await tap(t, 'Confirmer l’entrée');
      expect(find.textContaining('Recherche indisponible'), findsOneWidget);
      expect(find.text('Entrée confirmée'), findsNothing);
      await tap(t, 'Confirmer l’entrée');
      await tap(t, 'Modifier le repère');
      expect(find.text('Entrée confirmée'), findsNothing);
      final map = find.byType(FlutterMap);
      await t.ensureVisible(map);
      await t.pumpAndSettle();
      await t.tapAt(t.getCenter(map) + const Offset(50, 0));
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(find.textContaining('placé à la main'), findsOneWidget);
      await tap(t, 'Confirmer l’entrée');
      expect(points, hasLength(3));
      expect(points[0], points[1]);
      expect(points[2], isNot(points[1]));
    },
  );
  testWidgets(
    'Le repère manuel prime sur le GPS et sur une réponse de proximité tardive',
    (t) async {
      final gps = Completer<LocationFix>();
      final pending = Completer<http.Response>();
      var calls = 0;
      await form(t, (_) {
        calls++;
        return pending.future;
      }, gps: () => gps.future);
      await t.tap(find.text('Ma position'));
      await t.pump();
      final map = find.byType(FlutterMap);
      await t.tap(map);
      await t.pump(const Duration(milliseconds: 400));
      gps.complete(fix);
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(find.textContaining('placé à la main'), findsOneWidget);
      final button = find.text('Confirmer l’entrée');
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.tap(button);
      await t.pump();
      await t.ensureVisible(map);
      await t.pump(const Duration(milliseconds: 500));
      await t.tapAt(t.getCenter(map) + const Offset(80, 10));
      await t.pump(const Duration(milliseconds: 400));
      pending.complete(page([place(5, 'Ancienne entrée')]));
      await t.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Déjà sur SajdaWay ?'), findsNothing);
      expect(find.text('Entrée confirmée'), findsNothing);
    },
  );
  testWidgets('Reprise du GPS au retour des réglages uniquement', (t) async {
    var calls = 0;
    await form(
      t,
      (_) async => page([]),
      gps: () async {
        calls++;
        if (calls == 1) throw LocationIssue('GPS désactivé', () async => true);
        return fix;
      },
    );
    await tap(t, 'Ma position');
    await tap(t, 'Ouvrir les réglages');
    for (var n = 0; n < 2; n++) {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
    }
    expect(calls, 2);
    expect(find.textContaining('Précision GPS ± 7'), findsOneWidget);
  });
  testWidgets('Point éloigné, aucune coordonnée transmise avant décision', (
    t,
  ) async {
    var requests = 0;
    await form(t, (_) async {
      requests++;
      return page([]);
    }, gps: () async => (point: const LatLng(9.3, 2.6), accuracy: 12));
    await tap(t, 'Ma position');
    expect(requests, 0);
    await tap(t, 'Confirmer l’entrée');
    expect(requests, 1);
    expect(find.text('Entrée confirmée'), findsOneWidget);
  });

  testWidgets(
    'Un ancien géocodage ne remplace pas la localité du nouveau repère',
    (t) async {
      final first = Completer<City?>();
      var fixes = 0;
      await t.pumpWidget(
        MaterialApp(
          home: ContributionPage(
            client: MockClient((_) async => page([])),
            locate: () async => (
              point: fixes++ == 0
                  ? const LatLng(14.7, -17.4)
                  : const LatLng(48.85, 2.35),
              accuracy: 5,
            ),
            resolveCity: (point) =>
                point.latitude < 20 ? first.future : Future.value(null),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Ma position');
      await tap(t, 'Confirmer l’entrée');
      await tap(t, 'Modifier le repère');
      await tap(t, 'Ma position');
      await tap(t, 'Confirmer l’entrée');
      final city = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Ville',
      );
      final country = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Pays',
      );
      await t.enterText(city, 'Paris');
      await t.enterText(country, 'France');
      first.complete((name: 'Dakar', country: 'Sénégal'));
      await t.pump();
      expect(t.widget<TextField>(city).controller!.text, 'Paris');
      expect(t.widget<TextField>(country).controller!.text, 'France');
    },
  );

  testWidgets('GPS puis réseau sans réponse, le formulaire reste utilisable', (
    t,
  ) async {
    var calls = 0;
    await form(t, (_) {
      calls++;
      return calls == 1
          ? Completer<http.Response>().future
          : Future.value(page([]));
    }, gps: () => Completer<LocationFix>().future);
    await t.tap(find.text('Ma position'));
    await t.pump(const Duration(seconds: 31));
    await t.pumpAndSettle();
    expect(find.textContaining('Aucun signal GPS'), findsOneWidget);
    final map = find.byType(FlutterMap);
    await t.tap(map);
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    final button = find.text('Confirmer l’entrée');
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pump(const Duration(seconds: 13));
    await t.pumpAndSettle();
    expect(find.textContaining('Vérification impossible'), findsOneWidget);
    expect(find.text('Entrée confirmée'), findsNothing);
    await tap(t, 'Confirmer l’entrée');
    expect(find.text('Entrée confirmée'), findsOneWidget);
  });
  testWidgets('Cinq suggestions sur écran étroit, annulation sans validation', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await form(
      t,
      (_) async => page([
        for (var i = 1; i <= 5; i++)
          {
            ...place(i, 'Mosquée du grand marché de Cotonou numéro $i'),
            'distance_km': 0.01 * i,
          },
      ]),
    );
    await tap(t, 'Ma position');
    await tap(t, 'Confirmer l’entrée');
    expect(find.textContaining('numéro 5'), findsOneWidget);
    await tap(t, 'Revenir au formulaire');
    expect(find.text('Entrée confirmée'), findsNothing);
    expect(find.text('Confirmer l’entrée'), findsOneWidget);
  });
}
