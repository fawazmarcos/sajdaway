import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/prayer_schedule.dart';

void main() {
  testWidgets(
    'Au solstice polaire le bandeau qualifie le seul horaire disponible',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrayerPreview(
              point: const LatLng(69.65, 18.95),
              city: null,
              locating: false,
              locate: () async => fail('GPS'),
              now: () => DateTime.utc(2026, 12, 21, 18),
            ),
          ),
        ),
      );
      await t.pump();
      expect(
        find.text('Prochain horaire disponible · Dhuhr demain à 11:44'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'La reprise le lendemain recalcule sans attendre le précédent minuteur',
    (t) async {
      var instant = DateTime.utc(2026, 12, 17, 21);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrayerPreview(
              point: const LatLng(6.37, 2.42),
              city: null,
              locating: false,
              locate: () async => fail('GPS'),
              now: () => instant,
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('Fajr demain'), findsOneWidget);
      for (final state in [
        AppLifecycleState.resumed,
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
      }
      instant = DateTime.utc(2026, 12, 18, 12);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
      }
      await t.pump();
      expect(find.textContaining('Asr à'), findsOneWidget);
    },
  );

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
