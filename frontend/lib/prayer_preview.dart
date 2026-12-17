part of 'prayer_schedule.dart';

Future<PrayerPlace?> _resolvePrayerPlace(
  LatLng? point,
  ({String name, String country})? city,
) async {
  if (point != null) {
    final zone = latLngToTimezoneString(point.latitude, point.longitude);
    if (!hasPrayerZone(zone)) {
      throw const FormatException('Fuseau non reconnu.');
    }
    return PrayerPlace('Ma position', point.latitude, point.longitude, zone);
  }

  if (city != null) {
    final matches = (await _towns).where(
      (t) =>
          [
            t.name,
            t.ascii,
          ].any((s) => s.toLowerCase() == city.name.toLowerCase()) &&
          t.country.toLowerCase() == city.country.toLowerCase(),
    );
    return matches.length == 1 && hasPrayerZone(matches.first.place.zone)
        ? matches.first.place
        : null;
  }
  final saved = await _storage.read(key: _key);
  if (saved == null) return null;
  return (await _towns)
      .where(
        (t) =>
            '${t.place.latitude},${t.place.longitude}' == saved &&
            hasPrayerZone(t.place.zone),
      )
      .firstOrNull
      ?.place;
}

String _upcomingText(UpcomingPrayer prayer) =>
    '${prayer.incompleteDay ? 'Prochain horaire disponible' : 'Prochaine prière'} · ${prayer.name} ${prayer.tomorrow ? 'demain ' : ''}à ${TimeOfDay.fromDateTime(prayer.time).format24()}';

class PrayerPreview extends StatefulWidget {
  const PrayerPreview({
    super.key,
    required this.point,
    required this.city,
    required this.locate,
    required this.locating,
    this.authorizedPosition,
    this.now = DateTime.now,
  });
  final LatLng? point;
  final ({String name, String country})? city;
  final Future<LatLng?> Function()? authorizedPosition;
  final bool locating;
  final DateTime Function() now;
  final Future<LatLng> Function() locate;
  @override
  State<PrayerPreview> createState() => _PrayerPreviewState();
}

class _PrayerPreviewState extends State<PrayerPreview> {
  PrayerPlace? place;
  UpcomingPrayer? next;
  Timer? timer;
  int version = 0;
  bool selectedThisVisit = false;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: () => _display(place));
    _resolve();
  }

  @override
  void didUpdateWidget(PrayerPreview old) {
    super.didUpdateWidget(old);
    if (old.point != widget.point ||
        old.city != widget.city ||
        old.locating != widget.locating) {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    selectedThisVisit = false;
    final id = ++version;
    _display(null);
    if (widget.locating) return;
    PrayerPlace? resolved;
    try {
      resolved = await _resolvePrayerPlace(widget.point, widget.city);
    } on Exception {
      resolved = null;
    }
    if (mounted && id == version) _display(resolved);
  }

  void _display(PrayerPlace? value) {
    timer?.cancel();
    final day = value == null ? null : PrayerDay.at(value, widget.now());
    final event = day?.next(value!);
    setState(() {
      place = value;
      next = event;
    });
    if (day != null) {
      timer = Timer(day.nextUpdate(event), () => _display(value));
    }
  }

  void _open() {
    final origin = (widget.point, widget.city);
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PrayerSchedulePage(
          initialPlace:
              selectedThisVisit || widget.point != null || widget.city != null
              ? place
              : null,
          point: widget.point,
          city: widget.city,
          locate: widget.locate,
          authorizedPosition: widget.authorizedPosition,
          onSelected: (value) {
            if (mounted && origin == (widget.point, widget.city)) {
              selectedThisVisit = true;
              version++;
              _display(value);
            }
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = next;
    return Tooltip(
      message: 'Horaires de prière',
      child: Material(
        color: const Color(0xffe9f2ed),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: _open,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.schedule_outlined, color: pine, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event == null
                            ? 'Horaires de prière'
                            : _upcomingText(event),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: pine,
                        ),
                      ),
                      if (widget.locating)
                        const SkeletonBlock(12, width: 96)
                      else
                        Text(
                          place?.name ?? 'Consulter les horaires',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: pine),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
