import 'package:adhan_dart/adhan_dart.dart';
import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart';
import 'package:timezone/data/latest_all.dart' as database;
import 'package:timezone/timezone.dart' as tz;

final _zones = (() {
  database.initializeTimeZones();
  return tz.timeZoneDatabase;
})();

bool hasPrayerZone(String name) => _zones.locations.containsKey(name);

class PrayerPlace {
  const PrayerPlace(this.name, this.latitude, this.longitude, this.zone);
  factory PrayerPlace.fromGps(double latitude, double longitude) {
    final zone = latLngToTimezoneString(latitude, longitude);
    if (!hasPrayerZone(zone)) {
      throw const FormatException('Fuseau non reconnu.');
    }
    return PrayerPlace('Ma position', latitude, longitude, zone);
  }
  final String name, zone;
  final double latitude, longitude;
}

const prayerLabels = [
  'Fajr',
  'Chourouk · Lever du soleil',
  'Dhuhr',
  'Asr',
  'Maghrib',
  'Isha',
];
typedef UpcomingPrayer = ({
  String name,
  tz.TZDateTime time,
  bool tomorrow,
  bool incompleteDay,
});

class PrayerDay {
  PrayerDay(this.date, this.hours);
  final tz.TZDateTime date;
  final List<tz.TZDateTime?> hours;

  Duration get untilMidnight => tz.TZDateTime(
    date.location,
    date.year,
    date.month,
    date.day + 1,
  ).difference(date);

  UpcomingPrayer? next(PrayerPlace place) {
    final midnight = tz.TZDateTime(
      date.location,
      date.year,
      date.month,
      date.day + 1,
    );
    final candidates = <UpcomingPrayer>[];
    void consider(int index, tz.TZDateTime? time, {bool incomplete = false}) {
      if (index != 1 && time != null && time.isAfter(date)) {
        candidates.add((
          name: prayerLabels[index],
          incompleteDay: hours.contains(null) || incomplete,
          time: time,
          tomorrow: !time.isBefore(midnight),
        ));
      }
    }

    // Around midnight an Isha belonging to the prior solar day can still be ahead.
    final yesterday = tz.TZDateTime(
      date.location,
      date.year,
      date.month,
      date.day - 1,
    );
    consider(5, PrayerDay.at(place, yesterday).hours[5]);
    for (final (index, time) in hours.indexed) {
      consider(index, time);
    }
    if (candidates.isEmpty || candidates.every((p) => p.tomorrow)) {
      final nextDay = PrayerDay.at(place, midnight);
      for (final (index, time) in nextDay.hours.indexed) {
        consider(index, time, incomplete: nextDay.hours.contains(null));
      }
    }
    candidates.sort((a, b) => a.time.compareTo(b.time));
    return candidates.firstOrNull;
  }

  Duration nextUpdate(UpcomingPrayer? next) {
    final remaining = next?.time.difference(date);
    return remaining != null && remaining < untilMidnight
        ? remaining
        : untilMidnight;
  }

  static PrayerDay at(PrayerPlace place, DateTime instant) {
    final zone = _zones.get(place.zone);
    final day = tz.TZDateTime.from(instant, zone);
    final coordinates = Coordinates(place.latitude, place.longitude);
    var solarDate = DateTime.utc(day.year, day.month, day.day);
    PrayerTimes calculate(DateTime date) => PrayerTimes(
      coordinates: coordinates,
      date: date,
      calculationParameters: CalculationMethodParameters.muslimWorldLeague(),
    );
    // The civil date can differ from the astronomical day near the date line.
    var times = calculate(solarDate);
    final noon = tz.TZDateTime.from(times.dhuhr, zone);
    final offset = solarDate.difference(
      DateTime.utc(noon.year, noon.month, noon.day),
    );
    if (offset != Duration.zero) {
      solarDate = solarDate.add(offset);
      times = calculate(solarDate);
    }
    final solar = resolvePolarCircle(
      PolarCircleResolution.unresolved,
      solarDate,
      coordinates,
    );
    if (!solar.solarTime.hasSunriseAndSunset ||
        !solar.tomorrowSolarTime.hasSunriseAndSunset) {
      return PrayerDay(day, [
        null,
        null,
        tz.TZDateTime.from(times.dhuhr, zone),
        null,
        null,
        null,
      ]);
    }
    return PrayerDay(day, [
      for (final time in [
        times.fajr,
        times.sunrise,
        times.dhuhr,
        times.asr,
        times.maghrib,
        times.isha,
      ])
        tz.TZDateTime.from(time, zone),
    ]);
  }
}
