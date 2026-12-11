import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

/// Run per city with a local fixture database and a matching simulated GPS start.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const id = int.fromEnvironment('WALK_FIXTURE_ID', defaultValue: 1);
  testWidgets('Trajet réel depuis la fiche publiée', (t) async {
    expect(Uri.parse(MosqueApi.baseUrl).host, '127.0.0.1');
    final client = http.Client();
    addTearDown(client.close);
    await t.pumpWidget(
      MaterialApp(
        home: MosqueDetailsPage(
          mosque: const Mosque(
            id: id,
            name: '',
            address: null,
            description: null,
            position: LatLng(0, 0),
            lastVerifiedAt: null,
          ),
          api: MosqueApi(client: client),
          onRemoved: () => fail('Fiche de recette absente'),
        ),
      ),
    );
    Future<void> waitFor(Finder f) async {
      final end = DateTime.now().add(const Duration(seconds: 40));
      while (f.evaluate().isEmpty && DateTime.now().isBefore(end)) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(f, findsOneWidget);
    }

    await waitFor(find.text('Ouvrir l’itinéraire'));
    await t.tap(find.text('Ouvrir l’itinéraire'));
    await waitFor(find.text('Depuis ma position'));
    await t.ensureVisible(find.text('Depuis ma position'));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Depuis ma position'));
    final result = find.textContaining('min à pied');
    await waitFor(result);
    final line = t
        .widget<PolylineLayer>(find.byType(PolylineLayer))
        .polylines
        .single;
    expect(line.points.length, greaterThan(2));
    final expectedStart = id == 1
        ? const LatLng(6.371, 2.3900)
        : const LatLng(6.4961, 2.6258);
    final expectedEnd = id == 1
        ? const LatLng(6.3703, 2.3912)
        : const LatLng(6.4969, 2.6289);
    expect(const Distance()(line.points.first, expectedStart), lessThan(101));
    expect(const Distance()(line.points.last, expectedEnd), lessThan(101));
    debugPrint(
      'Recette fiche $id : ${t.widget<Text>(result).data}, ${line.points.length} points ; ${t.widget<Text>(find.textContaining("Le chemin cartographié")).data}',
    );
    if (const bool.fromEnvironment('WALK_MOVEMENT')) {
      debugPrint(
        'WALK_MOVE ${line.points[line.points.length ~/ 2].latitude},${line.points[line.points.length ~/ 2].longitude}',
      );
      final progress = find.byWidgetPredicate(
        (w) =>
            w is LinearProgressIndicator &&
            (w.value ?? 0) > .1 &&
            (w.value ?? 0) < .99,
      );
      await waitFor(progress);
      debugPrint('WALK_ADVANCED ${t.widget<Text>(result).data}');
      await waitFor(find.text('Hors du tracé'));
      debugPrint('WALK_OFF_ROUTE');
      await waitFor(find.text('À proximité de l’entrée'));
      expect(
        t
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        1,
      );
    }
  });
}
