import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/prayer_clock.dart';

void main() {
  test('Cotonou retrouve les six valeurs du banc de phase 1', () {
    final day = PrayerDay.at(
      const PrayerPlace('Cotonou', 6.37, 2.42, 'Africa/Porto-Novo'),
      DateTime.utc(2026, 12, 17),
    );
    expect(day.hours.map((h) => h!.hour * 60 + h.minute), [
      339,
      414,
      767,
      968,
      1119,
      1190,
    ]);
  });
  test(
    'New York utilise la date locale et applique les changements d’heure',
    () {
      const place = PrayerPlace('New York', 40.71, -74.01, 'America/New_York');
      final previous = PrayerDay.at(place, DateTime.utc(2026, 3, 8, 2));
      expect(previous.date.day, 7);
      expect(previous.date.timeZoneOffset.inHours, -5);
      expect(
        PrayerDay.at(
          place,
          DateTime.utc(2026, 3, 8, 15),
        ).date.timeZoneOffset.inHours,
        -4,
      );
      expect(
        PrayerDay.at(
          place,
          DateTime.utc(2026, 11, 1, 15),
        ).date.timeZoneOffset.inHours,
        -5,
      );
    },
  );
  test('La journée civile est respectée à Kiritimati', () {
    final day = PrayerDay.at(
      const PrayerPlace('Kiritimati', 1.87, -157.4, 'Pacific/Kiritimati'),
      DateTime.utc(2026, 12, 17, 19),
    );
    expect(day.hours.every((h) => h!.day == 18), isTrue);
  });
  test('Le soleil de minuit ne produit pas un faux Chourouk', () {
    final day = PrayerDay.at(
      const PrayerPlace('Tromsø', 69.65, 18.95, 'Europe/Oslo'),
      DateTime.utc(2026, 6, 21),
    );
    expect(day.hours[1], isNull);
    expect(day.hours[2], isNotNull);
  });
}
