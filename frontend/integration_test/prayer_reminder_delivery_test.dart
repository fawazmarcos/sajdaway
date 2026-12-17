import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sajdaway/prayer_clock.dart';
import 'package:sajdaway/prayer_reminders.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Livraison native de Dhuhr sur appareil de recette',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final service = PrayerReminders();
      final plugin = FlutterLocalNotificationsPlugin();
      // Run only on a test installation with no existing personal prayer reminders.
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Text('Recette des rappels · Autorisez les notifications'),
            ),
          ),
        ),
      );
      expect(await service.allowed(request: true), isTrue);
      expect(
        (await plugin.pendingNotificationRequests()).where(
          (p) => p.payload?.startsWith('prayer:') == true,
        ),
        isEmpty,
      );
      final now = DateTime.now().toUtc();
      // Shift only the test longitude to put a real calculated Dhuhr in the next two minutes.
      for (var step = -720; step < 720; step++) {
        final p = PrayerPlace('Lieu de recette', 6.37, step / 4, 'Etc/UTC');
        final settings = ReminderSettings(
          place: p,
          followGps: false,
          enabled: {2},
        );
        final hour = PrayerDay.at(p, now).hours[2]!;
        final remaining = hour.difference(now).inSeconds;
        if (remaining < 65 || remaining > 125) continue;
        final event = planPrayerReminders(settings, now).first;
        try {
          await service.update((_) => settings);
          expect(
            (await plugin.pendingNotificationRequests()).any(
              (p) => p.id == event.id,
            ),
            isTrue,
          );
          debugPrint('RAPPEL PROGRAMMÉ ${event.time.toIso8601String()}');
          await t.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Text('Dhuhr programmé · Verrouillez l’écran'),
                ),
              ),
            ),
          );
          final deadline = event.time.add(const Duration(minutes: 3));
          while (DateTime.now().isBefore(deadline)) {
            if ((await plugin.getActiveNotifications()).any(
              (n) => n.id == event.id && n.title == 'C’est l’heure de Dhuhr',
            )) {
              return;
            }
            await Future<void>.delayed(const Duration(seconds: 3));
          }
          fail('Aucune notification Dhuhr livrée dans le délai de recette.');
        } finally {
          await service.update((_) => const ReminderSettings());
        }
      }
      fail('Aucun lieu de recette adapté à cette heure.');
    },
    timeout: const Timeout(Duration(minutes: 9)),
  );
}
