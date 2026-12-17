import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';

import 'form_ui.dart';
import 'skeleton_block.dart';
import 'prayer_clock.dart';
import 'prayer_reminders.dart';
import 'prayer_artwork.dart';
import 'reminder_sound_ui.dart';

part 'prayer_towns.dart';
part 'prayer_schedule_header.dart';
part 'prayer_schedule_skeleton.dart';
part 'prayer_preview.dart';
part 'prayer_reminder_page.dart';

const _storage = FlutterSecureStorage();
const _key = 'sajdaway.prayer.city';

class PrayerSchedulePage extends StatefulWidget {
  const PrayerSchedulePage({
    super.key,
    this.point,
    this.city,
    this.initialPlace,
    this.authorizedPosition,
    this.onSelected,
    required this.locate,
  });
  final Future<LatLng?> Function()? authorizedPosition;
  final PrayerPlace? initialPlace;
  final ValueChanged<PrayerPlace>? onSelected;
  final LatLng? point;
  final ({String name, String country})? city;
  final Future<LatLng> Function() locate;
  @override
  State<PrayerSchedulePage> createState() => _PrayerSchedulePageState();
}

class _PrayerSchedulePageState extends State<PrayerSchedulePage> {
  PrayerPlace? place;
  PrayerDay? day;
  UpcomingPrayer? upcoming;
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
      final existing = widget.initialPlace;
      final tryGps =
          initial &&
          widget.point == null &&
          widget.city == null &&
          widget.authorizedPosition != null &&
          existing == null;
      final automaticPoint = tryGps
          ? await widget.authorizedPosition!().timeout(
              const Duration(seconds: 24),
            )
          : null;
      final resolved = initial && existing != null
          ? existing
          : await _resolvePrayerPlace(
              initial
                  ? widget.point ?? automaticPoint
                  : await widget.locate().timeout(const Duration(seconds: 22)),
              initial ? widget.city : null,
            );
      if (mounted && current == version) {
        _setPlace(resolved);
        if ((!initial || automaticPoint != null) && resolved != null) {
          widget.onSelected?.call(resolved);
        }
      }
    } on Exception {
      PrayerPlace? fallback;
      if (initial && widget.city == null && widget.point == null) {
        try {
          fallback = await _resolvePrayerPlace(null, null);
        } on Exception {
          // A storage failure must still leave manual selection available.
        }
      }
      if (mounted && current == version) {
        if (place == null && fallback != null) {
          _setPlace(fallback);
          widget.onSelected?.call(fallback);
        }
        setState(() {
          message = place == null
              ? 'Position indisponible. Choisissez une ville ou réessayez.'
              : 'Position indisponible. Les horaires restent ceux de ${place!.name}.';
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
    widget.onSelected?.call(town.place);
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
    final next = schedule?.next(selected!);
    setState(() {
      upcoming = next;
      place = selected;
      day = schedule;
    });
    if (schedule != null) {
      rollover = Timer(schedule.nextUpdate(next), () {
        if (mounted) _setPlace(place);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = place;
    final day = this.day;
    return Scaffold(
      appBar: SectionBar(
        'Horaires de prière',
        actions: [
          IconButton(
            tooltip: 'Rappels de prière',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => _PrayerReminderPage(widget.locate),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (busy && day == null) const _ScheduleSkeleton(),
            if (day != null && current != null) ...[
              _ScheduleHeader(
                place: current,
                day: day,
                next: upcoming,
                choose: _choose,
              ),
              if (current.name != 'Ma position')
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: busy ? null : () => _resolve(),
                    icon: const Icon(Icons.my_location, size: 18),
                    label: Text(
                      busy
                          ? 'Recherche de votre position…'
                          : 'Utiliser ma position',
                    ),
                  ),
                ),
              if (message != null) _PlaceNotice(message!),
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(day.date),
                        style: const TextStyle(
                          color: pine,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Calcul des horaires',
                      icon: const Icon(Icons.info_outline, color: pine),
                      onPressed: () => _showPrayerInfo(
                        context,
                        'Calcul des horaires',
                        [
                          const ListTile(
                            leading: Icon(Icons.wb_twilight),
                            title: Text('Méthode de calcul'),
                            subtitle: Text('Ligue islamique mondiale'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.schedule),
                            title: const Text('Fuseau horaire'),
                            subtitle: Text(current.zone),
                          ),
                          if (current.zone == 'Africa/Porto-Novo')
                            const ListTile(
                              subtitle: Text(
                                'Au Bénin, ces horaires calculés restent en attente de validation locale.',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              for (final (index, label) in prayerLabels.indexed)
                ListTile(
                  selected:
                      upcoming?.name == label && upcoming?.tomorrow == false,
                  selectedTileColor: const Color(0xffe9f2ed),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    const [
                      Icons.wb_twilight,
                      Icons.wb_sunny_outlined,
                      Icons.light_mode,
                      Icons.wb_sunny_outlined,
                      Icons.nights_stay_outlined,
                      Icons.dark_mode_outlined,
                    ][index],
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
              if (day.hours.contains(null))
                const Text(
                  'À cette latitude, certains horaires ne peuvent pas être calculés pour cette date.',
                ),
            ] else if (!busy)
              const Text(
                'Pour quel lieu souhaitez-vous les horaires ?',
                style: TextStyle(fontSize: 20, color: pine),
              ),
            if (!busy && day == null) ...[
              if (message != null) _PlaceNotice(message!),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _choose,
                icon: const Icon(Icons.location_city_outlined),
                label: const Text('Choisir une ville'),
              ),
              if (current?.name != 'Ma position')
                TextButton.icon(
                  onPressed: busy ? null : () => _resolve(),
                  icon: const Icon(Icons.my_location),
                  label: const Text('Utiliser ma position'),
                ),
            ],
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

Future<void> _showPrayerInfo(
  BuildContext context,
  String title,
  List<Widget> details,
) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Colors.white,
  showDragHandle: true,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    top: false,
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: 'Georgia',
                    fontWeight: FontWeight.bold,
                    color: pine,
                  ),
                ),
              ),
              CloseButton(onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
        ...details,
      ],
    ),
  ),
);
