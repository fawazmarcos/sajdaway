import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_map/flutter_map.dart';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:sajdaway/main.dart';

import 'directory_fixtures.dart';

Future<void> openGallery(WidgetTester t, MockClientHandler send) async {
  FlutterSecureStorage.setMockInitialValues({});
  await mobileSession.save(
    'session',
    userId: 1,
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  final client = MockClient((r) async {
    if (r.method == 'POST') {
      expect(r.headers['Authorization'], 'Bearer session');
      expect(r.url.path, '/api/v1/mosques/7/reports');
      return send(r);
    }
    expect(r.headers['Authorization'], isNull);
    if (r.url.path.endsWith('/7')) {
      return detail({
        ...place(7, 'Marché'),
        'photo_ids': [31, 58],
      });
    }
    return http.Response.bytes(
      img.encodeJpg(img.Image(width: 20, height: 20)),
      200,
      headers: {'content-type': 'image/jpeg'},
    );
  });
  addTearDown(client.close);
  await t.pumpWidget(
    MaterialApp(
      home: MosqueDetailsPage(
        mosque: Mosque.fromJson(place(7, 'Marché')),
        api: MosqueApi(client: client),
        onRemoved: () {},
      ),
    ),
  );
  await settlePhoto(t);
}

Future<void> settlePhoto(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 350));
  await t.pump();
  for (final image in t.widgetList<Image>(find.byType(Image)).toList()) {
    if (image.image is MemoryImage) {
      await t.runAsync(
        () => precacheImage(
          image.image,
          t.element(find.byType(MosqueDetailsPage)),
        ),
      );
    }
  }
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('report-map-');
    final cache = BuiltInMapCachingProvider.getOrCreateInstance(
      cacheDirectory: dir.path,
    );
    addTearDown(() async {
      await cache.destroy();
      await dir.delete(recursive: true);
    });
  });
  testWidgets(
    'Une réponse incomplète ou une autre cible conserve le brouillon',
    (t) async {
      var calls = 0;
      try {
        await openGallery(t, (r) async {
          calls++;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 12,
                'status': 'pending',
                'mosque_id': 7,
                'reason': 'closed',
                if (calls > 1) 'photo_id': calls == 2 ? 58 : null,
              },
            }),
            202,
          );
        });
        await tap(t, 'Signaler cette fiche');
        await tap(t, 'Choisir un motif');
        await tap(t, 'Lieu fermé');
        await t.enterText(find.byType(TextField), 'Depuis lundi');
        for (var attempt = 1; attempt <= 2; attempt++) {
          await tap(t, 'Envoyer le signalement');
          expect(find.textContaining('Envoi non confirmé'), findsOneWidget);
          expect(find.text('Depuis lundi'), findsOneWidget);
        }
        await tap(t, 'Envoyer le signalement');
        expect(calls, 3);
        expect(find.byType(ReportsPage), findsNothing);
      } finally {
        await mobileSession.clear('session');
      }
    },
  );
  testWidgets(
    'Photo 2, motif adapté, double appui et reprise sans perte après panne',
    (t) async {
      final response = Completer<http.Response>();
      var calls = 0;
      try {
        await openGallery(t, (r) async {
          expect(jsonDecode(r.body), {
            'reason': 'incorrect_information',
            'photo_id': 58,
            'details': 'Autre lieu',
          });
          if (++calls == 1) return response.future;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 9,
                'status': 'pending',
                'mosque_id': 7,
                ...jsonDecode(r.body) as Map<String, dynamic>,
              },
            }),
            202,
          );
        });
        await t.tap(find.byTooltip('Photo suivante'));
        await settlePhoto(t);
        await t.tap(find.byTooltip('Signaler cette photo'));
        await t.pumpAndSettle();
        expect(find.text('PHOTO 2 SUR 2'), findsOneWidget);
        await tap(t, 'Choisir un motif');
        expect(find.text('Lieu fermé'), findsNothing);
        await tap(t, 'Mauvais lieu');
        await t.enterText(find.byType(TextField), 'Autre lieu');
        final send = find.text('Envoyer le signalement');
        await t.tap(send);
        await t.tap(send);
        await t.pump(const Duration(milliseconds: 100));
        expect(calls, 1);
        response.completeError(http.ClientException('offline'));
        await t.pumpAndSettle();
        expect(find.text('Autre lieu'), findsOneWidget);
        expect(find.textContaining('Envoi non confirmé'), findsOneWidget);
        await tap(t, 'Envoyer le signalement');
        expect(calls, 2);
        expect(find.byType(ReportsPage), findsNothing);
        expect(find.text('2 / 2'), findsOneWidget);
      } finally {
        await mobileSession.clear('session');
      }
    },
  );
  testWidgets('Photo agrandie, refus du doublon puis retrait de la cible', (
    t,
  ) async {
    var calls = 0;
    try {
      await openGallery(t, (r) async {
        expect(jsonDecode(r.body)['photo_id'], 31);
        return http.Response('{}', ++calls == 1 ? 409 : 404);
      });
      await t.tap(find.bySemanticsLabel('Agrandir la photo 1'));
      await t.pumpAndSettle();
      await tap(t, 'Signaler cette photo');
      await tap(t, 'Choisir un motif');
      await tap(t, 'Photo en double');
      await tap(t, 'Envoyer le signalement');
      expect(find.textContaining('déjà signalé'), findsOneWidget);
      await tap(t, 'Envoyer le signalement');
      expect(calls, 1);
      await tap(t, 'Photo en double');
      await tap(t, 'Autre motif');
      await tap(t, 'Envoyer le signalement');
      expect(find.textContaining('plus disponible'), findsOneWidget);
      await tap(t, 'Fermer');
      expect(find.byType(ReportsPage), findsNothing);
    } finally {
      await mobileSession.clear('session');
    }
  });
  testWidgets(
    'Le signalement de fiche ignore la photo affichée et gère le quota',
    (t) async {
      try {
        await openGallery(t, (r) async {
          expect(jsonDecode(r.body), {'reason': 'closed', 'details': ''});
          return http.Response('{}', 429);
        });
        await tap(t, 'Signaler cette fiche');
        await tap(t, 'Choisir un motif');
        await tap(t, 'Lieu fermé');
        await tap(t, 'Envoyer le signalement');
        expect(find.textContaining('une minute'), findsOneWidget);
      } finally {
        await mobileSession.clear('session');
      }
    },
  );
}
