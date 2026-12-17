import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/data/latest_all.dart' as database;
import 'package:timezone/timezone.dart' as tz;

final _zones = (() {
  database.initializeTimeZones();
  return tz.timeZoneDatabase;
})();

bool hasPrayerZone(String name) => _zones.locations.containsKey(name);

class PrayerPlace {
  const PrayerPlace(this.name, this.latitude, this.longitude, this.zone);
  final String name, zone;
  final double latitude, longitude;
}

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
