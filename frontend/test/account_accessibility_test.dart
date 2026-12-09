import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';

void main() {
  testWidgets('Petit écran et texte agrandi, navigation et clavier', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetViewInsets);
    final client = MockClient(
      (r) async => r.method == 'GET'
          ? http.Response(
              '{"name":"Aminata","email":"une-adresse-longue-pour-le-test@example.org","pseudonym":null,"contributor_visibility":"anonymous"}',
              200,
            )
          : http.Response('{}', 202),
    );
    Future<void> open(Widget page) async {
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: page,
        ),
      );
      await t.pumpAndSettle();
    }

    Future<void> reach(String text, {bool tap = false}) async {
      final target = find.text(text);
      await t.pumpAndSettle();
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget, reason: text);
      if (tap) {
        await t.tap(target);
        await t.pumpAndSettle();
      }
    }

    await open(AuthPage(client: client, standalone: true));
    await reach('Créer un compte', tap: true);
    await t.enterText(find.byType(TextFormField).first, 'Aminata');
    t.view.viewInsets = const FakeViewPadding(bottom: 230);
    await reach('Créer mon compte');
    await reach('J’ai déjà un compte', tap: true);
    await t.enterText(find.byType(TextFormField).first, 'test@example.org');
    await reach('Mot de passe oublié ?', tap: true);
    await reach('Recevoir le code', tap: true);
    await reach('Modifier le mot de passe');
    t.view.resetViewInsets();
    await open(ProfilePage(token: 'local', client: client));
    await reach('Modifier le mot de passe', tap: true);
    await reach('Modifier le mot de passe');
  });

  testWidgets(
    'Afficher le nouveau mot de passe ne révèle ni la preuve ni le code',
    (t) async {
      final client = MockClient((_) async => http.Response('{}', 202));
      for (final token in ['session', null]) {
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: PasswordPage(
              token: token,
              client: client,
              email: 'user@example.org',
            ),
          ),
        );
        if (token == null) {
          await t.tap(find.text('Recevoir le code'));
          await t.pumpAndSettle();
        }
        final toggle = find.byIcon(Icons.visibility_outlined);
        await t.ensureVisible(toggle);
        await t.tap(toggle);
        await t.pumpAndSettle();
        expect(
          t
              .widgetList<EditableText>(find.byType(EditableText))
              .map((w) => w.obscureText),
          [true, false, false],
        );
      }
    },
  );
}
