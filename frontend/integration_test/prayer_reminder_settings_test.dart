import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/prayer_schedule.dart';
import 'package:sajdaway/prayer_reminders.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Activer Fajr et Isha, consulter New York, puis désactiver Fajr',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      const here = LatLng(6.37, 2.42);
      final plugin = FlutterLocalNotificationsPlugin();
      await t.pumpWidget(
        MaterialApp(
          home: PrayerSchedulePage(point: here, locate: () async => here),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Rappels de prière'));
      await t.pumpAndSettle();
      Future<void> toggle(String name) async {
        final item = find.byKey(ValueKey('rappel-$name'));
        final ready = DateTime.now().add(const Duration(seconds: 20));
        while (item.evaluate().isEmpty && DateTime.now().isBefore(ready)) {
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.ensureVisible(item);
        await t.tap(item);
        await t.pumpAndSettle();
        // Wait for platform persistence and notification scheduling to finish.
        final deadline = DateTime.now().add(const Duration(seconds: 20));
        while (t.widget<Switch>(item).onChanged == null &&
            DateTime.now().isBefore(deadline)) {
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      expect(
        (await plugin.pendingNotificationRequests()).where(
          (p) => p.payload?.startsWith('prayer:') == true,
        ),
        isEmpty,
      );
      try {
        await toggle('Fajr');
        await toggle('Isha');
        await t.drag(find.byType(ListView).first, const Offset(0, -800));
        await t.pumpAndSettle();
        expect(find.text('Tester un rappel'), findsNothing);
        expect(find.text('Essai sur écran verrouillé'), findsNothing);
        await t.tap(find.byTooltip('Fonctionnement des rappels'));
        await t.pumpAndSettle();
        expect(find.text('Renouvellement'), findsOneWidget);
        await t.tap(find.byType(CloseButton));
        await t.pumpAndSettle();
        final before = await prayerReminders.read();
        expect(before.enabled, {0, 5});
        expect(before.place!.zone, 'Africa/Porto-Novo');
        Future<Map<int, String?>> pending() async => {
          for (final p in await plugin.pendingNotificationRequests())
            if (p.payload?.startsWith('prayer:') == true) p.id: p.payload,
        };
        final alerts = await pending();
        expect(alerts.keys.map((id) => id % 10).toSet(), {0, 5});
        await t.pageBack();
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Choisir une ville'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'New York City');
        await t.pumpAndSettle();
        final cities = find.widgetWithText(ListTile, 'New York City');
        final catalogDeadline = DateTime.now().add(const Duration(seconds: 45));
        while (cities.evaluate().isEmpty &&
            DateTime.now().isBefore(catalogDeadline)) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(cities, findsWidgets);
        await t.tap(cities.first);
        await t.pumpAndSettle();
        expect(find.textContaining('New York City'), findsWidgets);
        expect((await prayerReminders.read()).encode(), before.encode());
        expect(await pending(), alerts);
        await t.tap(find.byTooltip('Rappels de prière'));
        await t.pumpAndSettle();
        await toggle('Fajr');
        expect(
          (await pending()).keys.toSet(),
          alerts.keys.where((id) => id % 10 == 5).toSet(),
        );
      } finally {
        await prayerReminders.update((_) => const ReminderSettings());
      }
    },
  );
}
