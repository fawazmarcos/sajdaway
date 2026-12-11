import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';

import 'directory_fixtures.dart';

void main() {
  Future<void> show(
    WidgetTester t,
    Future<bool> Function(Uri) launch, {
    bool ios = false,
    double scale = 1,
  }) async {
    final mosque = Mosque.fromJson({
      ...place(9, 'Mosquée de démonstration - Akpakpa'),
      'coordinates': {'latitude': 6.3608, 'longitude': 2.4541},
    });
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          platform: ios ? TargetPlatform.iOS : TargetPlatform.android,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                useSafeArea: true,
                builder: (_) => DirectionsSheet(mosque: mosque, open: launch),
              ),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tap(t, 'Ouvrir');
    expect(find.textContaining('Lieu fictif'), findsOneWidget);
  }

  for (final apple in [true, false]) {
    testWidgets(
      'Destination exacte sans origine et retour sur la fiche · ${apple ? "Plans" : "Google"}',
      (t) async {
        final launched = <Uri>[];
        await show(t, (uri) async {
          launched.add(uri);
          return true;
        }, ios: apple);
        expect(
          find.text('Plans d’Apple'),
          apple ? findsOneWidget : findsNothing,
        );
        await tap(t, apple ? 'Plans d’Apple' : 'Google Maps');
        final url = launched.single;
        expect(url.scheme, 'https');
        expect(url.host, apple ? 'maps.apple.com' : 'www.google.com');
        expect(url.path, apple ? '/' : '/maps/dir/');
        expect(
          url.queryParameters,
          apple
              ? {'daddr': '6.3608,2.4541', 'dirflg': 'w'}
              : {
                  'api': '1',
                  'destination': '6.3608,2.4541',
                  'travelmode': 'walking',
                },
        );
        expect(find.byType(DirectionsSheet), findsNothing);
        expect(find.text('Ouvrir'), findsOneWidget);
      },
    );
  }
  testWidgets('Refus puis exception, copie et nouvel essai sur petit écran', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final messenger = t.binding.defaultBinaryMessenger;
    String? copied;
    var refuseCopy = true;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (refuseCopy) throw PlatformException(code: 'unavailable');
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var count = 0;
    await show(
      t,
      (uri) async {
        count++;
        if (count == 2) throw PlatformException(code: 'missing');
        return count > 2;
      },
      ios: true,
      scale: 1.6,
    );
    for (final option in ['Plans d’Apple', 'Google Maps']) {
      await tap(t, option);
      expect(find.textContaining('Impossible d’ouvrir'), findsOneWidget);
    }
    await tap(t, 'Copier les coordonnées');
    expect(find.textContaining('Copie impossible'), findsOneWidget);
    expect(find.text('6.3608,2.4541'), findsOneWidget);
    refuseCopy = false;
    await tap(t, 'Copier les coordonnées');
    expect(copied, '6.3608,2.4541');
    expect(find.text('Coordonnées copiées'), findsOneWidget);
    await tap(t, 'Google Maps');
    expect(find.byType(DirectionsSheet), findsNothing);
  });
  testWidgets('Double appui et fermeture avant la réponse du système', (
    t,
  ) async {
    var calls = 0;
    final pending = Completer<bool>();
    await show(t, (_) {
      calls++;
      return pending.future;
    });
    await t.tap(find.text('Google Maps'));
    await t.tap(find.text('Google Maps'));
    await t.pump();
    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.byTooltip('Fermer'));
    await t.pumpAndSettle();
    pending.complete(true);
    await t.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Le délai système libère le bouton et permet la copie', (
    t,
  ) async {
    await show(t, (_) => Completer<bool>().future);
    await t.tap(find.text('Google Maps'));
    await t.pump(const Duration(seconds: 11));
    await t.pumpAndSettle();
    expect(find.textContaining('Impossible d’ouvrir'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
  testWidgets(
    'Une entrée déplacée remplace la destination issue de la recherche',
    (t) async {
      final client = MockClient(
        (r) async => detail({
          ...place(9, 'Nouvelle entrée'),
          'coordinates': {'latitude': -6.5, 'longitude': -2.25},
        }),
      );
      addTearDown(client.close);
      await t.pumpWidget(
        MaterialApp(
          home: MosqueDetailsPage(
            mosque: Mosque.fromJson(place(9, 'Ancienne entrée')),
            api: MosqueApi(client: client),
            onRemoved: () => fail('retrait inattendu'),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Ouvrir l’itinéraire');
      expect(find.text('Itinéraire à pied'), findsOneWidget);
      final entry = t
          .widget<WalkingRoutePage>(find.byType(WalkingRoutePage))
          .mosque
          .position;
      expect(entry.latitude, -6.5);
      expect(entry.longitude, -2.25);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Nouvelle entrée'), findsOneWidget);
    },
  );
  testWidgets('Coordonnées hors limites, aucun départ possible', (t) async {
    final client = MockClient(
      (r) async => detail({
        ...place(9, 'Invalide'),
        'coordinates': {'latitude': 91, 'longitude': 2.25},
      }),
    );
    addTearDown(client.close);
    await t.pumpWidget(
      MaterialApp(
        home: MosqueDetailsPage(
          mosque: Mosque.fromJson(place(9, 'Ancienne entrée')),
          api: MosqueApi(client: client),
          onRemoved: () => fail('retrait inattendu'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Ouvrir l’itinéraire'), findsNothing);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}
