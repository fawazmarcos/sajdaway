import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/prayer_reminders.dart';
import 'package:sajdaway/prayer_clock.dart';

void main() {
  test(
    'Chaque prière conserve son mode après désactivation et changement de lieu',
    () {
      final old = ReminderSettings.decode(
        '{"gps":true,"prayers":[0],"tones":{"2":"inconnu"}}',
      );
      expect(old.toneFor(0), ReminderTone.simple);
      expect(old.toneFor(2), ReminderTone.simple);
      final saved = old.copyWith(
        tones: {0: ReminderTone.short, 2: ReminderTone.full},
      );
      final restored = ReminderSettings.decode(
        saved.copyWith(enabled: {}, followGps: false).encode(),
      );
      expect(restored.toneFor(0), ReminderTone.short);
      expect(restored.toneFor(2), ReminderTone.full);
      expect(restored.enabled, isEmpty);
      expect(
        PrayerReminders.detailsFor(restored.toneFor(0)).iOS?.sound,
        'adhan_intro.caf',
      );
    },
  );
  test(
    'Le rappel complet utilise l’ouverture de l’adhan sur écran verrouillé',
    () {
      expect(
        PrayerReminders.detailsFor(ReminderTone.full).iOS?.sound,
        'adhan_intro.caf',
      );
      expect(
        PrayerReminders.detailsFor(ReminderTone.simple).iOS?.sound,
        isNull,
      );
    },
  );
  test('La voix suit le rappel et les anciens réglages restent lisibles', () {
    final previous = ReminderSettings.decode('{"gps":true,"prayers":[0]}');
    expect(previous.voice, AdhanVoice.classic);
    final selected = previous.copyWith(
      voice: AdhanVoice.aaqib,
      tones: {0: ReminderTone.full},
    );
    final restored = ReminderSettings.decode(selected.encode());
    expect(restored.voice, AdhanVoice.aaqib);
    expect(restored.toneFor(0), ReminderTone.full);
    expect(
      AdhanVoice.fromPayload('prayer:123:voice=aaqib:tone=full'),
      restored.voice,
    );
    expect(AdhanVoice.fromPayload('prayer:123:tone=full'), AdhanVoice.classic);
    for (final tone in [ReminderTone.short, ReminderTone.full]) {
      final details = PrayerReminders.detailsFor(tone, restored.voice);
      expect(details.iOS?.sound, 'adhan_aaqib.caf');
      expect(details.android?.channelId, 'prayer_adhan_aaqib');
    }
    expect(
      PrayerReminders.detailsFor(
        ReminderTone.simple,
        restored.voice,
      ).iOS?.sound,
      isNull,
    );
  });
  test(
    'Un ancien choix conserve ses prières et utilise la voix de remplacement',
    () {
      for (final entry in {
        'casablanca': AdhanVoice.makkah,
        'jarih': AdhanVoice.madina,
      }.entries) {
        final settings = ReminderSettings.decode(
          '{"voice":"${entry.key}","prayers":[2],"tones":{"2":"full"}}',
        );
        expect(settings.voice, entry.value);
        expect(settings.enabled, {2});
        expect(settings.toneFor(2), ReminderTone.full);
        expect(
          AdhanVoice.fromPayload('prayer:123:voice=${entry.key}:tone=full'),
          entry.value,
        );
        expect(ReminderSettings.decode(settings.encode()).voice, entry.value);
      }
    },
  );
  test(
    'Chaque voix conserve sa piste et son extrait sur les deux plateformes',
    () {
      final sounds = <String?>{};
      final channels = <String?>{};
      for (final voice in AdhanVoice.values) {
        final restored = ReminderSettings.decode(
          ReminderSettings(voice: voice).encode(),
        );
        expect(restored.voice, voice);
        final details = PrayerReminders.detailsFor(ReminderTone.full, voice);
        expect(details.iOS?.sound, voice.iosSound);
        expect(sounds.add(details.iOS?.sound), isTrue);
        expect(channels.add(details.android?.channelId), isTrue);
        expect(
          AdhanVoice.fromPayload('sample:voice=${voice.name}:tone=full'),
          voice,
        );
      }
    },
  );
  const cotonou = PrayerPlace('Cotonou', 6.37, 2.42, 'Africa/Porto-Novo');
  const ny = PrayerPlace('New York', 40.71, -74, 'America/New_York');
  test('Rappels indépendants de la consultation et désactivés au départ', () {
    final now = DateTime.utc(2026, 12, 17);
    expect(planPrayerReminders(const ReminderSettings(), now), isEmpty);
    const config = ReminderSettings(
      place: cotonou,
      followGps: false,
      enabled: {0, 4},
    );
    final before = planPrayerReminders(config, now);
    PrayerDay.at(ny, now);
    expect(
      planPrayerReminders(ReminderSettings.decode(config.encode()), now),
      before,
    );
    expect(before.map((a) => a.index).toSet(), {0, 4});
    final after = planPrayerReminders(
      const ReminderSettings(place: cotonou, enabled: {4}),
      now,
    );
    expect(after, before.where((a) => a.index == 4));
  });
  test(
    'Les dates et les heures suivent le fuseau et le passage à l’heure d’été',
    () {
      final now = DateTime.utc(2026, 3, 7, 2);
      final list = planPrayerReminders(
        const ReminderSettings(place: ny, enabled: {0, 2, 3, 4, 5}),
        now,
      );
      expect(list.length, lessThanOrEqualTo(61));
      expect(list.map((a) => a.id).toSet().length, list.length);
      for (final a in list) {
        expect(a.time.isAfter(now), isTrue);
        final hour = PrayerDay.at(ny, a.time).hours[a.index]!;
        expect(
          a.time.millisecondsSinceEpoch ~/ 60000,
          hour.millisecondsSinceEpoch ~/ 60000,
        );
      }
    },
  );
  test('Les heures indisponibles et Chourouk ne déclenchent aucun rappel', () {
    const north = PrayerPlace('Tromsø', 69.65, 18.96, 'Europe/Oslo');
    final list = planPrayerReminders(
      const ReminderSettings(place: north, enabled: {0, 1, 2, 3, 4, 5}),
      DateTime.utc(2026, 6, 21),
    );
    expect(list.map((a) => a.index).toSet(), {2});
  });
}
