import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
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
  Future<void> open(WidgetTester t, MockClientHandler handler) async {
    final client = MockClient((r) async {
      if (r.url.path.endsWith('/mosques')) {
        return page([
          {...place(7, 'Ancien nom'), 'signature': 'Privé', 'distance_km': 2.5},
        ]);
      }
      expect(r.headers['Authorization'], isNull);
      return handler(r);
    });
    addTearDown(client.close);
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    await tap(t, 'Ancien nom');
  }

  testWidgets(
    'Une nouvelle tentative garde le lieu visible et bloque les doubles envois',
    (t) async {
      var calls = 0;
      final pending = Completer<http.Response>();
      await open(
        t,
        (_) async => ++calls == 1 ? http.Response('', 503) : pending.future,
      );
      await t.tap(find.text('Réessayer'));
      await t.pump();
      expect(find.text('Ancien nom'), findsOneWidget);
      expect(find.text('Chargement…'), findsOneWidget);
      await t.tap(find.text('Chargement…'));
      expect(calls, 2);
      pending.complete(detail(place(7, 'Nom vérifié')));
      await t.pumpAndSettle();
      expect(find.text('Nom vérifié'), findsOneWidget);
    },
  );
  testWidgets(
    'Tirer sur une fiche courte en erreur puis sur la fiche publiée',
    (t) async {
      var calls = 0;
      await open(t, (_) async {
        calls++;
        if (calls == 1) return http.Response('', 503);
        if (calls == 3) return http.Response('', 503);
        if (calls == 4) return http.Response('', 410);
        return detail(place(7, 'Entrée vérifiée'));
      });
      expect(find.text('Les détails sont indisponibles'), findsOneWidget);
      Future<void> pull() async {
        final list = find
            .descendant(
              of: find.byType(RefreshIndicator).last,
              matching: find.byType(ListView),
            )
            .first;
        await t.dragFrom(
          t.getTopLeft(list) + const Offset(40, 45),
          const Offset(0, 375),
        );
        await t.pumpAndSettle();
      }

      await pull();
      expect(find.text('Entrée vérifiée'), findsOneWidget);
      await pull();
      expect(find.text('Entrée vérifiée'), findsOneWidget);
      expect(find.textContaining('Actualisation impossible'), findsOneWidget);
      await pull();
      expect(find.text('Fiche indisponible'), findsOneWidget);
      expect(find.text('Ouvrir l’itinéraire'), findsNothing);
      expect(calls, 4);
    },
  );
  testWidgets(
    'Chaque ouverture relit la signature et la date sans réutiliser les données privées',
    (t) async {
      var count = 0;
      await open(t, (r) async {
        expect(r.url.path, '/api/v1/mosques/7');
        count++;
        return detail({
          ...place(7, 'Entrée est'),
          'signature': count == 1 ? 'Soleil' : null,
          'last_verified_at': '2026-12-09T08:40:32+00:00',
        });
      });
      expect(find.text('Entrée est'), findsOneWidget);
      expect(find.text('Proposé par Soleil'), findsOneWidget);
      expect(find.text('Vérification le 09/12/2026'), findsOneWidget);
      expect(find.text('2,5 km à vol d’oiseau'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, 'Ancien nom');
      expect(count, 2);
      expect(find.textContaining('Proposé par'), findsNothing);
    },
  );
  testWidgets('Retrait entre recherche et consultation, y compris au retour', (
    t,
  ) async {
    await open(t, (_) async => http.Response('', 404));
    expect(find.text('Fiche indisponible'), findsOneWidget);
    expect(find.text('Ouvrir l’itinéraire'), findsNothing);
    expect(find.text('Signaler cette fiche'), findsNothing);
    await tap(t, 'Retour à la recherche');
    expect(find.text('Ancien nom'), findsNothing);
    expect(find.text('Aucune mosquée trouvée.'), findsOneWidget);
  });
  testWidgets(
    'Une panne puis une mauvaise fiche ne réactivent pas les actions',
    (t) async {
      var calls = 0;
      await open(t, (_) async {
        calls++;
        if (calls == 1) throw const SocketException('offline');
        if (calls == 2) return detail(place(9, 'Autre'));
        return detail({
          ...place(7, 'Déplacée'),
          'coordinates': {'latitude': 6.38, 'longitude': 2.41},
        });
      });
      await tap(t, 'Réessayer');
      expect(find.text('Ouvrir l’itinéraire'), findsNothing);
      await tap(t, 'Réessayer');
      expect(find.text('Déplacée'), findsOneWidget);
      expect(find.textContaining('à vol d’oiseau'), findsNothing);
      expect(find.text('Date de vérification inconnue'), findsOneWidget);
    },
  );
  testWidgets(
    'Sortir pendant le chargement puis recevoir une réponse tardive',
    (t) async {
      final pending = Completer<http.Response>();
      await t.pumpWidget(
        MaterialApp(
          home: MosqueDetailsPage(
            mosque: Mosque.fromJson(place(7, 'Ancien nom')),
            api: MosqueApi(client: MockClient((_) => pending.future)),
            onRemoved: () => fail('écran déjà fermé'),
          ),
        ),
      );
      await t.pump();
      expect(find.bySemanticsLabel('Chargement de la fiche'), findsOneWidget);
      expect(find.text('Ancien nom'), findsOneWidget);
      expect(find.text('Ouvrir l’itinéraire'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      pending.complete(http.Response('', 404));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'La galerie permet de réessayer une photo seule puis de changer de vue',
    (t) async {
      final paths = <String>[];
      await open(t, (r) async {
        paths.add(r.url.path);
        if (r.url.path.endsWith('/7')) {
          return detail({
            ...place(7, 'Centre'),
            'photo_ids': [12, 13],
          });
        }
        return http.Response('', 503);
      });
      expect(find.text('1 / 2'), findsOneWidget);
      await tap(t, 'Recharger la photo');
      await t.tap(find.byTooltip('Photo suivante'));
      await t.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(paths.where((p) => p.endsWith('/7')), hasLength(1));
      expect(paths.where((p) => p.endsWith('/photos/12')), hasLength(2));
      expect(paths, contains('/api/v1/mosques/7/photos/13'));
      expect(find.text('Ouvrir l’itinéraire'), findsOneWidget);
    },
  );
}
