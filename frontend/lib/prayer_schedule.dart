import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart';
import 'package:latlong2/latlong.dart';

import 'form_ui.dart';
import 'prayer_clock.dart';

part 'prayer_towns.dart';

const _storage = FlutterSecureStorage();
const _key = 'sajdaway.prayer.city';

class PrayerSchedulePage extends StatefulWidget {
  const PrayerSchedulePage({
    super.key,
    this.point,
    this.city,
    required this.locate,
  });
  final LatLng? point;
  final ({String name, String country})? city;
  final Future<LatLng> Function() locate;
  @override
  State<PrayerSchedulePage> createState() => _PrayerSchedulePageState();
}

class _PrayerSchedulePageState extends State<PrayerSchedulePage> {
  PrayerPlace? place;
  PrayerDay? day;
  String? message;
  bool busy = true;
  int version = 0;
  late final AppLifecycleListener lifecycle;
  Timer? rollover;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) _setPlace(place);
      },
    );
    _resolve(initial: true);
  }

  @override
  void dispose() {
    rollover?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> _resolve({bool initial = false}) async {
    final current = ++version;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      PrayerPlace? resolved;
      if (!initial || widget.point != null) {
        final p = initial
            ? widget.point!
            : await widget.locate().timeout(const Duration(seconds: 22));
        resolved = PrayerPlace(
          'Ma position',
          p.latitude,
          p.longitude,
          latLngToTimezoneString(p.latitude, p.longitude),
        );
      } else {
        final city = widget.city;
        if (city != null) {
          final matches = (await _towns).where(
            (t) =>
                [
                  t.name,
                  t.ascii,
                ].any((s) => s.toLowerCase() == city.name.toLowerCase()) &&
                t.country.toLowerCase() == city.country.toLowerCase(),
          );
          if (matches.length == 1) resolved = matches.first.place;
        } else {
          final saved = await _storage.read(key: _key);
          if (saved != null) {
            resolved = (await _towns)
                .where((t) => _id(t) == saved)
                .firstOrNull
                ?.place;
          }
        }
      }
      if (resolved != null && !hasPrayerZone(resolved.zone)) {
        throw const FormatException('Fuseau non reconnu.');
      }
      if (mounted && current == version) {
        _setPlace(resolved);
      }
    } catch (_) {
      if (mounted && current == version) {
        setState(() {
          message =
              'Lieu indisponible. Choisissez une ville ou réessayez la localisation.';
        });
      }
    } finally {
      if (mounted && current == version) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  String _id(_Town t) => '${t.place.latitude},${t.place.longitude}';
  Future<void> _choose() async {
    final town = await showModalBottomSheet<_Town>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _TownPicker(),
    );
    if (!mounted || town == null) return;
    version++;
    if (!hasPrayerZone(town.place.zone)) {
      setState(() {
        busy = false;
        message = 'Fuseau indisponible pour cette ville.';
      });
      return;
    }
    _setPlace(town.place);
    setState(() {
      busy = false;
      message = null;
    });
    try {
      await _storage.write(key: _key, value: _id(town));
    } on Exception {
      if (mounted && place == town.place) {
        setState(() {
          message = 'Ville sélectionnée pour cette visite.';
        });
      }
    }
  }

  void _setPlace(PrayerPlace? selected) {
    rollover?.cancel();
    final schedule = selected == null
        ? null
        : PrayerDay.at(selected, DateTime.now());
    setState(() {
      place = selected;
      day = schedule;
    });
    if (schedule != null) {
      rollover = Timer(schedule.untilMidnight + const Duration(seconds: 1), () {
        if (mounted) _setPlace(place);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = place;
    final day = this.day;
    final labels = [
      'Fajr',
      'Chourouk · Lever du soleil',
      'Dhuhr',
      'Asr',
      'Maghrib',
      'Isha',
    ];
    return Scaffold(
      appBar: const SectionBar('Horaires de prière'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Recherche du lieu',
              ),
            if (message != null) Text(message!),
            if (day != null && current != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: pine,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 16,
                          color: Color(0xffffdc98),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            current.name,
                            style: const TextStyle(
                              color: Color(0xffffdc98),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatFullDate(day.date),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontFamily: 'Georgia',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final (index, label) in labels.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    index == 1 ? Icons.wb_sunny_outlined : Icons.access_time,
                    color: pine,
                  ),
                  title: Text(label),
                  trailing: Text(
                    day.hours[index] == null
                        ? 'Indisponible'
                        : TimeOfDay.fromDateTime(day.hours[index]!).format24(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const Divider(),
              Text(
                'Méthode de calcul · Ligue islamique mondiale\nFuseau · ${current.zone}',
              ),
              if (day.hours.contains(null))
                const Text(
                  'Conditions polaires · certains horaires attendent une règle locale validée.',
                ),
              if (current.zone == 'Africa/Porto-Novo')
                const Text(
                  'Réglage provisoire au Bénin · validation locale en cours.',
                ),
            ] else if (!busy)
              const Text(
                'Pour quel lieu souhaitez-vous les horaires ?',
                style: TextStyle(fontSize: 20, color: pine),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _choose,
              icon: const Icon(Icons.location_city),
              label: const Text('Choisir une ville'),
            ),
            TextButton.icon(
              onPressed: busy ? null : () => _resolve(),
              icon: const Icon(Icons.my_location),
              label: const Text('Utiliser ma position'),
            ),
          ],
        ),
      ),
    );
  }
}

extension on TimeOfDay {
  String format24() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
