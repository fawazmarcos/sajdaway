import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/prayer_reminders.dart';
import 'package:sajdaway/reminder_sound_ui.dart';

void main() {
  testWidgets('Choisir un son pour Fajr sur un petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ReminderTone? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showModalBottomSheet<ReminderTone>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const ReminderToneSheet(
                      prayer: 'Fajr',
                      selected: ReminderTone.simple,
                    ),
                  );
                },
                child: const Text('Fajr'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    expect(find.text('Notification simple'), findsOneWidget);
    expect(find.byTooltip('Écouter · Adhan court'), findsOneWidget);
    await tester.ensureVisible(find.text('Adhan complet'));
    await tester.tap(find.text('Adhan complet'));
    await tester.pumpAndSettle();
    expect(result, ReminderTone.full);
    expect(tester.takeException(), isNull);
  });
}
