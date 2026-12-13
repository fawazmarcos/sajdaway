import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:sajdaway/main.dart';
import 'directory_fixtures.dart';

void main() {
  testWidgets('Recherche Joumou’a et retour à la recherche sans critère', (
    t,
  ) async {
    final urls = <Uri>[];
    final client = MockClient((r) async {
      urls.add(r.url);
      return page(
        r.url.queryParameters.containsKey('jumuah')
            ? []
            : [place(1, 'Lieu test')],
      );
    });
    await t.pumpWidget(MaterialApp(home: MosqueSearchPage(client: client)));
    await t.pumpAndSettle();
    Future<void> open() async {
      await t.tap(find.byTooltip('Filtres de prière'));
      await t.pumpAndSettle();
    }

    await open();
    final before = urls.length;
    await tap(t, 'Prière du vendredi (Joumou’a)');
    await t.tap(find.byTooltip('Fermer'));
    await t.pumpAndSettle();
    expect(urls.length, before);
    await open();
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile).first).value,
      false,
    );
    await tap(t, 'Prière du vendredi (Joumou’a)');
    await tap(t, 'Ablutions sur place');
    expect(urls.length, before);
    await tap(t, 'Appliquer');
    expect(urls.length, before + 1);
    expect(urls.last.queryParameters['ablutions'], '1');
    expect(urls.last.queryParameters['jumuah'], '1');
    await tap(t, 'Retirer les filtres de prière');
    expect(urls.last.queryParameters.containsKey('jumuah'), false);
  });
  testWidgets('Fiche publiée : oui, non, inconnu, date et entrée', (t) async {
    final record = {
      ...place(1, 'Lieu test'),
      'prayer': {
        'women_space': {
          'available': true,
          'verified_on': '2026-12-11',
          'entrance': 'Porte est',
        },
        'ablutions': {'available': false, 'verified_on': '2026-12-12'},
      },
    };
    final client = MockClient((_) async => detail(record));
    await t.pumpWidget(
      MaterialApp(
        home: MosqueDetailsPage(
          mosque: Mosque.fromJson(record),
          api: MosqueApi(client: client),
          onRemoved: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Non renseigné'), findsOneWidget);
    expect(
      find.text('Oui · Vérifié le 11/12/2026 · Porte est'),
      findsOneWidget,
    );
    expect(find.text('Non · Vérifié le 12/12/2026'), findsOneWidget);
  });
}
