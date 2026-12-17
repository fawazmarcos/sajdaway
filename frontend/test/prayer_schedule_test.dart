import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/prayer_schedule.dart';
import 'package:sajdaway/prayer_clock.dart';

void main() {
  testWidgets('Une autorisation existante ouvre directement les horaires GPS', (
    t,
  ) async {
    final fix = Completer<LatLng?>();
    var silentReads = 0;
    await t.pumpWidget(
      MaterialApp(
        home: PrayerSchedulePage(
          authorizedPosition: () {
            silentReads++;
            return fix.future;
          },
          locate: () async => fail('Une permission a été redemandée'),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Chargement des horaires de prière'),
      findsOneWidget,
    );
    expect(find.text('Choisir une ville'), findsNothing);
    fix.complete(const LatLng(6.37, 2.42));
    await t.pumpAndSettle();
    expect(silentReads, 1);
    expect(find.text('Ma position'), findsOneWidget);
    expect(find.text('Dhuhr'), findsWidgets);
    expect(find.byTooltip('Choisir une ville'), findsOneWidget);
    expect(find.text('Utiliser ma position'), findsNothing);
  });

  testWidgets('Sans lieu, un refus permet toujours de choisir une ville', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    var reads = 0;
    await t.pumpWidget(
      MaterialApp(
        home: PrayerSchedulePage(
          locate: () async {
            reads++;
            throw Exception('refus');
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(reads, 0);
    await t.tap(find.text('Utiliser ma position'));
    await t.pumpAndSettle();
    expect(reads, 1);
    expect(find.textContaining('Position indisponible'), findsOneWidget);
    expect(find.text('Choisir une ville'), findsOneWidget);
  });
  testWidgets(
    'Un échec GPS conserve la ville et explique les horaires affichés',
    (t) async {
      const city = PrayerPlace('New York City', 40.71, -74, 'America/New_York');
      await t.pumpWidget(
        MaterialApp(
          home: PrayerSchedulePage(
            initialPlace: city,
            locate: () async => throw Exception('GPS'),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Utiliser ma position'));
      await t.pumpAndSettle();
      expect(
        find.text(
          'Position indisponible. Les horaires restent ceux de New York City.',
        ),
        findsOneWidget,
      );
      expect(find.text('Fajr'), findsWidgets);
      expect(find.byTooltip('Choisir une ville'), findsOneWidget);
    },
  );
  testWidgets('Le point de l’accueil est réutilisé à Cotonou', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: PrayerSchedulePage(
          point: const LatLng(6.37, 2.42),
          locate: () async => fail('Deuxième lecture GPS'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Chourouk · Lever du soleil'), findsOneWidget);
    expect(find.text('Dhuhr'), findsWidgets);
    expect(find.text('Ligue islamique mondiale'), findsNothing);
    await t.ensureVisible(find.byTooltip('Calcul des horaires'));
    await t.tap(find.byTooltip('Calcul des horaires'));
    await t.pumpAndSettle();
    expect(find.text('Ligue islamique mondiale'), findsOneWidget);
    expect(find.textContaining('validation locale'), findsOneWidget);
    expect(find.textContaining('Africa/Porto-Novo'), findsOneWidget);
  });
}
