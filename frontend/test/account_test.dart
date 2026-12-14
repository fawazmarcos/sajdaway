import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

Future<void> tap(WidgetTester t, Finder finder) async {
  await t.pumpAndSettle();
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Le squelette précède les données privées et laisse place au compte',
    (t) async {
      final pending = Completer<http.Response>();
      final client = MockClient((_) => pending.future);
      addTearDown(client.close);
      await t.pumpWidget(
        MaterialApp(
          home: ProfilePage(token: 'test', client: client),
        ),
      );
      expect(find.bySemanticsLabel('Chargement du profil'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      pending.complete(
        http.Response(
          '{"name":"Test","email":"test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
          200,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Mes contributions'), findsOneWidget);
      expect(find.bySemanticsLabel('Chargement du profil'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
    },
  );

  testWidgets('Profil sur petit écran, reprise et signature explicite', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    int calls = 0;
    final client = MockClient((r) async {
      expect(r.headers['Authorization'], 'Bearer test');
      calls++;
      if (calls == 1) return http.Response('', 503);
      if (r.method == 'GET') {
        return http.Response(
          '{"name":"Test","email":"test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
          200,
        );
      }
      expect(r.method, 'PATCH');
      expect(jsonDecode(r.body), {
        'name': 'Test',
        'pseudonym': 'Soleil',
        'contributor_visibility': 'pseudonym',
      });
      return http.Response('{}', 200);
    });
    await t.pumpWidget(
      MaterialApp(
        home: ProfilePage(token: 'test', client: client),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Réessayer'));
    expect(find.byType(TextFormField), findsNothing);
    await tap(t, find.text('Identité et signature'));
    await tap(t, find.byType(RadioListTile<Signature>).at(1));
    await tap(t, find.text('Enregistrer'));
    expect(calls, 2);
    await t.enterText(find.byType(TextFormField).last, 'Soleil');
    await tap(t, find.text('Enregistrer'));
    expect(calls, 3);
    expect(find.text('Profil enregistré.'), findsOneWidget);
  });
  testWidgets('Récupération, erreur de code puis retour à la connexion', (
    t,
  ) async {
    int calls = 0;
    final client = MockClient((r) async {
      calls++;
      expect(r.headers.containsKey('Authorization'), false);
      expect(jsonDecode(r.body)['email'], 'test@example.org');
      if (calls == 1) {
        expect(r.url.path.endsWith('/forgot-password'), true);
        return http.Response('{}', 202);
      }
      expect(r.url.path.endsWith('/reset-password'), true);
      if (calls == 2) {
        return http.Response('{"errors":{"token":["Code incorrect"]}}', 422);
      }
      return http.Response('{}', 200);
    });
    await t.pumpWidget(MaterialApp(home: AuthPage(client: client)));
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'test@example.org');
    await tap(t, find.text('Mot de passe oublié ?'));
    await tap(t, find.text('Recevoir le code'));
    await t.enterText(fields.first, 'a' * 64);
    await t.enterText(fields.at(1), 'Change123!');
    await t.enterText(fields.last, 'Change123!');
    await tap(t, find.text('Modifier le mot de passe'));
    expect(find.text('Code incorrect'), findsOneWidget);
    await t.enterText(fields.first, 'b' * 64);
    await tap(t, find.text('Modifier le mot de passe'));
    expect(find.text('Me connecter'), findsOneWidget);
    expect(find.text('test@example.org'), findsOneWidget);
    expect(calls, 3);
  });
  testWidgets('Modification du mot de passe ferme la session locale', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await mobileSession.save(
      'test',
      userId: 11,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    final client = MockClient((r) async {
      expect(r.method, 'PUT');
      expect(jsonDecode(r.body)['current_password'], 'Current123!');
      return http.Response('{}', 200);
    });
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PasswordPage(token: 'test', client: client),
                ),
              ),
              child: const Text('Compte'),
            ),
          ),
        ),
      ),
    );
    await tap(t, find.text('Compte'));
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'Current123!');
    await t.enterText(fields.at(1), 'Change123!');
    await t.enterText(fields.last, 'Change123!');
    await tap(t, find.text('Modifier le mot de passe'));
    await mobileSession.restore();
    expect(mobileSession.token, isNull);
    expect(find.text('Compte'), findsOneWidget);
  });
}
