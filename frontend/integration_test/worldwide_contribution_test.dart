// Run against a disposable loopback backend with a contributor, an administrator
// and an empty directory. The reviewer publishes the pending proposal via the web.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Une première mosquée à Dakar apparaît sur la carte après modération',
    (t) async {
      const email = String.fromEnvironment('QA_CONTRIBUTOR');
      const password = String.fromEnvironment('QA_PASSWORD');
      expect(Uri.parse(MosqueApi.baseUrl).host, '127.0.0.1');
      final client = http.Client();
      addTearDown(client.close);
      final api = MosqueApi(client: client);
      final session = await api.authenticate(email: email, password: password);
      await mobileSession.save(
        session.token,
        userId: session.userId,
        expiresAt: session.expiresAt,
      );
      addTearDown(() => mobileSession.clear(session.token));
      const title = 'Entrée de recette Dakar';
      const point = LatLng(14.6928, -17.4467);
      final nearby = (
        city: (name: 'Cotonou', country: 'Bénin'),
        text: title,
        nearby: (center: point, radius: 5),
        bounds: null,
      );
      expect((await api.searchPage(nearby, null)).items, isEmpty);
      await t.pumpWidget(const SajdaWayApp());
      Future<void> until(bool Function() ready, {int seconds = 40}) async {
        final limit = DateTime.now().add(Duration(seconds: seconds));
        while (!ready() && DateTime.now().isBefore(limit)) {
          await t.pump(const Duration(milliseconds: 150));
        }
        expect(ready(), isTrue);
      }

      Future<void> tap(String label) async {
        final f = find.text(label).last;
        await until(() => f.evaluate().isNotEmpty);
        await t.ensureVisible(f);
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(f);
        await t.pump(const Duration(milliseconds: 400));
      }

      await tap('Proposer une mosquée');
      await tap('Ma position');
      await tap('Confirmer l’entrée');
      await until(() => find.text('Entrée confirmée').evaluate().isNotEmpty);
      Future<void> fill(String label, String value) async {
        final f = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label,
        );
        await t.ensureVisible(f);
        await t.enterText(f, value);
      }

      await fill('Nom de la mosquée', title);
      await fill('Ville', 'Dakar');
      await fill('Pays', 'Sénégal');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump(const Duration(milliseconds: 350));
      await tap('Soumettre à la modération');
      await until(() => find.byType(ContributionPage).evaluate().isEmpty);
      expect((await api.searchPage(nearby, null)).items, isEmpty);
      final limit = DateTime.now().add(const Duration(minutes: 2));
      while ((await api.searchPage(nearby, null)).items.isEmpty &&
          DateTime.now().isBefore(limit)) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      final place = (await api.searchPage(nearby, null)).items.single;
      expect(place.city, 'Dakar');
      expect(place.country, 'Sénégal');
      expect(const Distance()(place.position, point), lessThan(100));
      // Reopen the application and use its real already-authorized position.
      await t.pumpWidget(const SizedBox());
      await t.pump();
      await t.pumpWidget(const SajdaWayApp());
      await until(() => find.text(title).evaluate().isNotEmpty);
      await tap('Carte');
      final marker = find.byWidgetPredicate(
        (w) => w is IconButton && (w.tooltip ?? '').startsWith(title),
      );
      await until(() => marker.evaluate().isNotEmpty);
      await t.ensureVisible(marker);
      await t.tap(marker);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(MosqueDetailsPage), findsOneWidget);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
