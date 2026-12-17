import 'dart:io';
import 'package:adhan_dart/adhan_dart.dart';

// The fixture contains only dates in Cotonou in 2026 (UTC+1 throughout).
void main(List<String> args) {
  final crossMethod = args.contains('--compare-calendars');
  final rows = File.fromUri(
    Platform.script.resolve(
      crossMethod ? 'calendar_comparison.csv' : 'cotonou.csv',
    ),
  ).readAsLinesSync();
  for (final row in rows.skip(1)) {
    final fields = row.split(',');
    final date = DateTime.parse('${fields[1]}T00:00:00Z');
    final times = PrayerTimes(
      coordinates: const Coordinates(6.37, 2.42),
      date: date,
      calculationParameters: CalculationMethodParameters.muslimWorldLeague(),
    );
    final calculated = [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ];
    final differences = <int>[];
    final clock = <String>[];
    for (final (index, instant) in calculated.indexed) {
      final expected = DateTime.parse(
        '${fields[1]}T${fields[index + 2]}:00+01:00',
      );
      final delta = instant.toUtc().difference(expected).inMinutes;
      differences.add(delta);
      clock.add(
        instant
            .toUtc()
            .add(const Duration(hours: 1))
            .toIso8601String()
            .substring(11, 16),
      );
      if (!crossMethod && delta.abs() > 2) exitCode = 1;
    }
    stdout.writeln(
      '${fields[0]} ${fields[1]} | ${clock.join(" ")} | ${differences.join(" ")}',
    );
  }
}
