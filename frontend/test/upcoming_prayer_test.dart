import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/prayer_schedule.dart';

void main() {
  testWidgets(
    'Une nouvelle position remplace ensemble le lieu et la prochaine prière sur petit écran',
    (t) async {
      t.view.physicalSize = const Size(320, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final instant = DateTime.utc(2026, 12, 17, 12);
      Future<void> show(LatLng point) async {
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Scaffold(
                body: PrayerPreview(
                  point: point,
                  city: null,
                  locating: false,
                  locate: () async => fail('GPS redemandé'),
                  now: () => instant,
                ),
              ),
            ),
          ),
        );
        await t.pump();
      }

      await show(const LatLng(6.37, 2.42));
      expect(find.textContaining('Asr à'), findsOneWidget);
      await show(const LatLng(40.71, -74.01));
      expect(find.textContaining('Dhuhr à'), findsOneWidget);
      expect(find.textContaining('Asr à'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Le bandeau passe de Fajr à Dhuhr et conserve Dhuhr au Chourouk',
    (t) async {
      final start = t.binding.clock.now();
      final beforeFajr = DateTime.utc(2026, 12, 17, 4, 38, 59);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrayerPreview(
              point: const LatLng(6.37, 2.42),
              city: null,
              locating: false,
              locate: () async => fail('GPS redemandé'),
              now: () =>
                  beforeFajr.add(t.binding.clock.now().difference(start)),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('Fajr à 05:39'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('Dhuhr à 12:47'), findsOneWidget);
      await t.pump(const Duration(hours: 1, minutes: 15));
      expect(find.textContaining('Dhuhr à 12:47'), findsOneWidget);
    },
  );
  testWidgets(
    'À Isha puis à minuit le bandeau annonce Fajr avec le jour approprié',
    (t) async {
      final start = t.binding.clock.now();
      final beforeIsha = DateTime.utc(2026, 12, 17, 18, 49, 59);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrayerPreview(
              point: const LatLng(6.37, 2.42),
              city: null,
              locating: false,
              locate: () async => fail('GPS redemandé'),
              now: () =>
                  beforeIsha.add(t.binding.clock.now().difference(start)),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('Isha à 19:50'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('Fajr demain'), findsOneWidget);
      await t.pump(const Duration(hours: 4, minutes: 10));
      expect(find.textContaining('Fajr à'), findsOneWidget);
    },
  );
}
