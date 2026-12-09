import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';

import 'directory_fixtures.dart';

http.Response reports(
  int id,
  String status, {
  int? next,
  bool hidden = false,
}) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'data': [
        {
          'id': id,
          'target': 'photo',
          'photo_number': hidden ? null : 2,
          'mosque': hidden ? null : {'name': 'Mosquée $id', 'city': 'Cotonou'},
          'status': status,
          'reason': 'incorrect_information',
          'details': 'Autre quartier',
          'created_at': '2026-12-09T08:00:00Z',
          'reviewed_at': status == 'pending' ? null : '2026-12-09T10:00:00Z',
          'reply': status == 'resolved' ? 'Photo vérifiée.' : null,
          'moderator_note': 'Texte interne',
        },
      ],
      'next_before_id': next,
    }),
  ),
  200,
);

Future<void> open(WidgetTester t, MockClientHandler handler) async {
  FlutterSecureStorage.setMockInitialValues({});
  await mobileSession.save(
    'owner',
    userId: 1,
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  final client = MockClient((r) async {
    expect(r.headers['Authorization'], 'Bearer owner');
    if (r.url.path.endsWith('/profile')) {
      return http.Response(
        '{"name":"Test","email":"test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
        200,
      );
    }
    expect(r.url.path, '/api/v1/reports/mine');
    return handler(r);
  });
  addTearDown(client.close);
  await t.pumpWidget(
    MaterialApp(
      home: ProfilePage(token: 'owner', client: client),
    ),
  );
  await t.pumpAndSettle();
  await tap(t, 'Mes signalements');
}

void main() {
  testWidgets(
    'Pagination en échec, reprise puis consultation privée de la réponse',
    (t) async {
      var count = 0;
      try {
        await open(t, (r) async {
          if (++count == 1) return reports(4, 'pending', next: 4);
          expect(r.url.queryParameters['before_id'], '4');
          return count == 2 ? http.Response('', 503) : reports(3, 'resolved');
        });
        expect(find.text('En attente'), findsOneWidget);
        await tap(t, 'Voir la suite');
        expect(find.text('Mosquée 4'), findsOneWidget);
        await tap(t, 'Réessayer');
        await tap(t, 'Mosquée 3');
        expect(find.text('Résolu'), findsOneWidget);
        expect(find.text('Photo vérifiée.'), findsOneWidget);
        expect(find.text('Texte interne'), findsNothing);
        expect(find.text('Photo 2  ·  Mauvais lieu'), findsNWidgets(2));
      } finally {
        await mobileSession.clear('owner');
      }
    },
  );
  testWidgets(
    'Actualisation, contenu retiré et texte agrandi sur petit écran',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var empty = true;
      try {
        await open(
          t,
          (_) async => empty
              ? http.Response('{"data":[],"next_before_id":null}', 200)
              : reports(9, 'dismissed', hidden: true),
        );
        expect(find.text('Aucun signalement'), findsOneWidget);
        empty = false;
        t.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await t.tap(find.byTooltip('Actualiser'));
        await t.pumpAndSettle();
        await tap(t, 'Fiche retirée');
        expect(find.text('Classé sans suite'), findsOneWidget);
        expect(find.textContaining('Photo retirée'), findsOneWidget);
        expect(find.textContaining('Notre équipe a classé'), findsOneWidget);
      } finally {
        await mobileSession.clear('owner');
      }
    },
  );
  testWidgets('Une session expirée ferme la page et efface son historique', (
    t,
  ) async {
    await open(t, (_) async => http.Response('', 401));
    expect(find.byType(ReportHistory), findsNothing);
    expect(mobileSession.token, isNull);
  });
  testWidgets('Une réponse tardive ne traverse pas un changement de compte', (
    t,
  ) async {
    final pending = Completer<http.Response>();
    var requests = 0;
    await open(t, (_) async {
      if (++requests == 1) return reports(1, 'pending');
      return pending.future;
    });
    try {
      await t.tap(find.byTooltip('Actualiser'));
      await t.pump();
      expect(requests, 2);
      await mobileSession.save(
        'second',
        userId: 2,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      pending.complete(reports(7, 'resolved'));
      await t.pumpAndSettle();
      expect(find.text('Mosquée 7'), findsNothing);
      expect(mobileSession.token, 'second');
    } finally {
      await mobileSession.clear('second');
    }
  });
}
