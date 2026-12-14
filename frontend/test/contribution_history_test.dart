import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';
import 'directory_fixtures.dart';

http.Response history(String status, {bool more = false}) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'data': [
            {
              'id': 7,
              'revision': 2,
              'name': 'Lieu test',
              'city': 'Cotonou',
              'country': 'Bénin',
              'address': 'Sud',
              'latitude': 6.37,
              'longitude': 2.42,
              'status': status,
              'visibility': 'anonymous',
              'photos_count': 2,
              'updated_at': '2026-12-09T09:30:00Z',
              'moderator_note': 'Vérifiez le nom',
            },
          ],
          'has_more': more,
        }),
      ),
      200,
    );

void main() {
  testWidgets('Une photo en attente s’ouvre depuis les détails du dépôt', (
    t,
  ) async {
    final body = jsonDecode(history('pending').body) as Map<String, dynamic>;
    body['data'][0]['photo_ids'] = [42];
    body['data'][0]['photos_count'] = 1;
    body['data'].add({
      ...body['data'][0] as Map,
      'id': 8,
      'name': 'Deuxième lieu',
      'photo_ids': [],
      'photos_count': 0,
    });
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer test');
      if (request.url.path.endsWith('/mine')) {
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
      }
      expect(request.url.path, '/api/v1/contributions/7/photos/42');
      return http.Response.bytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jGZkAAAAASUVORK5CYII=',
        ),
        200,
      );
    });
    addTearDown(client.close);
    await t.pumpWidget(
      MaterialApp(
        home: ContributionHistory(token: 'test', client: client),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Sud'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Deuxième lieu'), findsOneWidget);
    await tap(t, 'Lieu test');
    expect(find.text('Sud'), findsOneWidget);
    final thumb = find.byType(Image);
    await t.ensureVisible(thumb);
    await t.tap(thumb);
    await t.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Photo 1'), findsOneWidget);
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('Deuxième lieu'), findsOneWidget);
  });

  testWidgets(
    'La première proposition est accessible depuis un historique vide',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      await mobileSession.save(
        'test',
        userId: 1,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      final pending = Completer<http.Response>();
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/profile')) {
          return http.Response(
            '{"name":"Test","email":"test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
            200,
          );
        }
        return pending.future;
      });
      addTearDown(client.close);
      try {
        await t.pumpWidget(
          MaterialApp(
            home: ContributionHistory(token: 'test', client: client),
          ),
        );
        expect(
          find.bySemanticsLabel('Chargement des propositions'),
          findsOneWidget,
        );
        pending.complete(http.Response('{"data":[],"has_more":false}', 200));
        await t.pumpAndSettle();
        await tap(t, 'Proposer une mosquée');
        expect(find.byType(ContributionPage), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(find.text('Aucune proposition pour le moment'), findsOneWidget);
      } finally {
        await mobileSession.clear('test');
      }
    },
  );
  testWidgets('Ouverture, correction anonyme et actualisation de la même fiche', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await mobileSession.save(
      'test',
      userId: 1,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    var sent = false;
    var attempts = 0;
    final firstRequest = Completer<http.Response>();
    final client = MockClient((r) async {
      if (r.url.path.endsWith('/nearby')) return page([]);
      expect(r.headers['Authorization'], 'Bearer test');
      if (r.url.path.endsWith('/mine')) {
        return history(sent ? 'pending' : 'needs_correction');
      }
      if (r.url.path.endsWith('/profile')) {
        return http.Response(
          '{"name":"Test","email":"test@example.org","pseudonym":"Soleil","contributor_visibility":"pseudonym"}',
          200,
        );
      }
      expect(r.url.path, '/api/v1/contributions/7/correct');
      final body = utf8.decode(r.bodyBytes);
      for (final field in [
        'anonymous',
        'keep',
        'Entrée sud',
        'name="revision"\r\n\r\n2',
      ]) {
        expect(body, contains(field));
      }
      if (++attempts == 1) return firstRequest.future;
      sent = true;
      return http.Response('{}', 202);
    });
    try {
      await t.pumpWidget(
        MaterialApp(
          home: ProfilePage(token: 'test', client: client),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Mes contributions');
      expect(find.text('À corriger'), findsOneWidget);
      await tap(t, 'Lieu test');
      await tap(t, 'Corriger ma proposition');
      expect(find.text('Lieu test'), findsOneWidget);
      expect(find.text('Signer avec « Soleil »'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).first, 'Entrée sud');
      await tap(t, 'Confirmer l’entrée');
      final send = find.text('Renvoyer pour vérification');
      await t.tap(send);
      await t.tap(send);
      await t.pump(const Duration(milliseconds: 200));
      expect(attempts, 1);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      firstRequest.completeError(http.ClientException('Hors ligne'));
      await t.pumpAndSettle();
      expect(find.textContaining('Envoi non confirmé'), findsOneWidget);
      expect(find.text('Entrée sud'), findsOneWidget);
      expect(find.text('Entrée confirmée'), findsOneWidget);
      await tap(t, 'Renvoyer pour vérification');
      expect(attempts, 2);
      expect(sent, isTrue);
      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('Corriger ma proposition'), findsNothing);
    } finally {
      client.close();
      await mobileSession.clear('test');
    }
  });
  testWidgets(
    'Une erreur de pagination conserve le motif et permet de reprendre',
    (t) async {
      var requests = 0;
      final client = MockClient((r) async {
        requests++;
        if (requests == 1) return history('rejected', more: true);
        expect(r.url.queryParameters['page'], '2');
        return requests == 2
            ? http.Response('', 503)
            : http.Response('{"data":[],"has_more":false}', 200);
      });
      addTearDown(client.close);
      await t.pumpWidget(
        MaterialApp(
          home: ContributionHistory(token: 'test', client: client),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'Voir la suite');
      expect(find.text('Lieu test'), findsOneWidget);
      expect(find.text('Corriger ma proposition'), findsNothing);
      await tap(t, 'Réessayer');
      expect(requests, 3);
      expect(find.text('Refusée'), findsOneWidget);
    },
  );
}
