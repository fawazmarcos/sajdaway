import 'dart:convert';
import 'directory_fixtures.dart' as fixtures;
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  Future<void> tap(WidgetTester t, String label) async {
    final item = find.text(label);
    await t.pumpAndSettle();
    await t.ensureVisible(item);
    await t.pumpAndSettle();
    await t.tap(item);
    await t.pumpAndSettle();
  }

  testWidgets('La connexion valide la saisie et la conserve en inscription', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: AuthPage()));
    await tap(t, 'Me connecter');
    expect(find.text('Indiquez votre mot de passe.'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'test@example.org');
    await tap(t, 'Créer un compte');
    expect(find.text('test@example.org'), findsOneWidget);
    await tap(t, 'Créer mon compte');
    expect(find.text('Indiquez votre nom.'), findsOneWidget);
    await tap(t, 'J’ai déjà un compte');
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
  testWidgets('Le code reçu termine une inscription et peut être renvoyé', (
    t,
  ) async {
    final requests = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      final data = jsonDecode(request.body) as Map<String, dynamic>;
      requests.add(data);
      if (data['verification_code'] == '123456') {
        return http.Response(
          jsonEncode({
            'token': 'verified',
            'user': {'id': 4},
            'expires_at': '2099-01-01T00:00:00Z',
          }),
          200,
        );
      }
      return http.Response('{"status":"email_verification_required"}', 202);
    });
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AuthPage(client: client)),
              ),
              child: const Text('Accéder au compte'),
            ),
          ),
        ),
      ),
    );
    await tap(t, 'Accéder au compte');
    await tap(t, 'Créer un compte');
    final fields = find.byType(TextFormField);
    for (final (i, value) in [
      'Aminata',
      'test@example.org',
      'Password123',
      'Password123',
    ].indexed) {
      await t.enterText(fields.at(i), value);
    }
    await tap(t, 'Créer mon compte');
    expect(find.text('Code de confirmation'), findsOneWidget);
    await tap(t, 'Renvoyer un code');
    expect(requests.last['resend'], true);
    await t.enterText(find.byType(TextFormField), '123456');
    await tap(t, 'Confirmer mon adresse');
    expect(find.text('Accéder au compte'), findsOneWidget);
    expect(requests.last['verification_code'], '123456');
    await mobileSession.clear('verified');
  });
  const place = Mosque(
    id: 3,
    name: 'Akpakpa',
    address: 'Cotonou',
    description: null,
    position: LatLng(6.37, 2.42),
    lastVerifiedAt: null,
  );
  testWidgets(
    'Session restaurée partagée par ajout et signalement sans modération',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({
        'sajdaway.nearby.enabled': 'no',
      });
      await mobileSession.save(
        'session',
        userId: 1,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      await mobileSession.restore();

      await t.pumpWidget(
        MaterialApp(
          home: MosqueSearchPage(
            authorizedFix: () async => null,
            loadMosques: (_) async => [place],
            client: MockClient(
              (_) async => fixtures.detail(fixtures.place(3, 'Akpakpa')),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Modération'), findsNothing);
      await tap(t, 'Proposer une mosquée');
      expect(find.byType(ContributionPage), findsOneWidget);
      await tap(t, 'Montrer l’entrée');
      expect(find.text('Prendre une photo'), findsOneWidget);
      expect(find.text('Choisir dans la galerie'), findsOneWidget);
      Navigator.pop(t.element(find.text('Prendre une photo')));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, 'Akpakpa');
      await tap(t, 'Signaler cette fiche');
      expect(find.byType(ReportsPage), findsOneWidget);
      expect(find.byType(AuthPage), findsNothing);
      await mobileSession.clear('session');
    },
  );
  testWidgets('Le signalement exige un motif et conserve les précisions', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: ReportsPage(mosque: place)));
    expect(find.textContaining('Akpakpa'), findsOneWidget);
    Finder button = find.byWidgetPredicate((w) => w is FilledButton);
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    expect(find.text('Doublon'), findsNothing);
    await tap(t, 'Choisir un motif');
    expect(find.byType(ListTile).evaluate().length, greaterThanOrEqualTo(6));
    await tap(t, 'Doublon');
    expect(t.widget<FilledButton>(button).onPressed, isNotNull);
    await t.enterText(find.byType(TextField), 'Même adresse');
    await tap(t, 'Doublon');
    expect(
      t
          .widget<ListTile>(find.widgetWithText(ListTile, 'Doublon').last)
          .selected,
      isTrue,
    );
    await t.tap(find.byTooltip('Fermer'));
    await t.pumpAndSettle();
    expect(find.text('Doublon'), findsOneWidget);
    expect(find.text('Même adresse'), findsOneWidget);
    await tap(t, 'Doublon');
    await tap(t, 'Lieu fermé');
    expect(find.text('Même adresse'), findsOneWidget);
    expect(find.text('Lieu fermé'), findsOneWidget);
    expect(find.text('Doublon'), findsNothing);
    expect(t.widget<FilledButton>(button).onPressed, isNotNull);
  });
  testWidgets('Le centre initial de la carte ne vaut pas sélection GPS', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: ContributionPage()));
    await t.enterText(find.byType(TextFormField).first, 'Test');
    await tap(t, 'Soumettre à la modération');
    expect(find.textContaining('Choisissez l’emplacement'), findsOneWidget);
    expect(find.text('Test'), findsOneWidget);
  });
  testWidgets('GPS sur demande, refus puis autorisation et placement', (
    t,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = t.binding.defaultBinaryMessenger;
    final calls = <String>[];
    var allow = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return switch (call.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' => 0,
        'requestPermission' => allow ? 2 : 0,
        'getCurrentPosition' => <String, dynamic>{
          'latitude': 6.3608,
          'longitude': 2.4541,
          'accuracy': 7.0,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(const MaterialApp(home: ContributionPage()));
    expect(calls, isEmpty);
    await tap(t, 'Ma position');
    expect(find.text('Ouvrir les réglages'), findsOneWidget);
    expect(calls, isNot(contains('getCurrentPosition')));
    allow = true;
    await tap(t, 'Ma position');
    expect(find.textContaining('Précision GPS ± 7'), findsOneWidget);
    expect(find.text('Ouvrir les réglages'), findsNothing);
  });
  testWidgets('Un autre compte ne peut pas reprendre le brouillon', (t) async {
    final paths = <String>[];
    final client = MockClient((r) async {
      paths.add(r.url.path);
      if (r.url.path.endsWith('/logout')) {
        expect(r.headers['Authorization'], 'Bearer invalid-owner');
        return http.Response('{}', 200);
      }
      return http.Response(
        '{"token":"invalid-owner","user":{"id":2},"expires_at":"2039-01-01T00:00:00Z"}',
        200,
      );
    });
    addTearDown(client.close);
    await t.pumpWidget(
      MaterialApp(home: AuthPage(expired: true, owner: 1, client: client)),
    );
    await t.enterText(find.byType(TextFormField).first, 'other@example.org');
    await t.enterText(find.byType(TextFormField).last, 'test-1234');
    await tap(t, 'Me connecter');
    expect(find.textContaining('compte utilisé'), findsOneWidget);
    expect(paths, ['/api/v1/auth/login', '/api/v1/auth/logout']);
    expect(mobileSession.token, isNull);
  });
  testWidgets('Inscription avec confirmation incorrecte bloquée avant envoi', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: AuthPage(standalone: true)));
    await tap(t, 'Créer un compte');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(2), 'test-1234');
    await t.enterText(fields.at(3), 'test-1235');
    await tap(t, 'Créer mon compte');
    expect(
      find.text('Les mots de passe ne correspondent pas.'),
      findsOneWidget,
    );
  });
}
