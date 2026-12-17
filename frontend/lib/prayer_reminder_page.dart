part of 'prayer_schedule.dart';

class _PrayerReminderPage extends StatefulWidget {
  const _PrayerReminderPage(this.locate);
  final Future<LatLng> Function() locate;
  @override
  State<_PrayerReminderPage> createState() => _PrayerReminderPageState();
}

class _PrayerReminderPageState extends State<_PrayerReminderPage> {
  final service = prayerReminders;
  ReminderSettings? settings;
  bool busy = false, allowed = false, exact = true;
  String? notice;
  bool retry = false;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (!busy) _run(() async {});
      },
    );
    _run(() async {});
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      notice = null;
      retry = false;
    });
    try {
      await action();
    } on Exception {
      retry = true;
      notice =
          'Action incomplète. Vérifiez les autorisations du téléphone et réessayez.';
    } finally {
      try {
        settings = await service.read();
        allowed = await service.allowed();
        exact = await service.precise();
      } on Exception {
        retry = true;
        notice = 'Réglages indisponibles. Réessayez.';
      }
      if (mounted) setState(() => busy = false);
    }
  }

  Future<PrayerPlace> _gps() async {
    final point = await widget.locate().timeout(const Duration(seconds: 22));
    return (await _resolvePrayerPlace(point, null))!;
  }

  Future<void> _chooseCity() async {
    final town = await showModalBottomSheet<_Town>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _TownPicker(),
    );
    if (town == null || !mounted) return;
    await _run(() async {
      if (!hasPrayerZone(town.place.zone)) {
        notice = 'Fuseau indisponible pour cette ville.';
        return;
      }
      await service.update(
        (s) => ReminderSettings(
          place: town.place,
          followGps: false,
          enabled: s.enabled,
        ),
      );
    });
  }

  Future<void> _toggle(int index, bool enable) => _run(() async {
    if (enable && !await service.allowed(request: true)) {
      notice =
          'Autorisez les notifications de SajdaWay dans les réglages du téléphone.';
      return;
    }
    final gps = enable && settings?.place == null ? await _gps() : null;
    await service.update((s) {
      final selected = {...s.enabled};
      if (enable) {
        selected.add(index);
      } else {
        selected.remove(index);
      }
      return ReminderSettings(
        place: s.place ?? gps,
        followGps: s.followGps,
        enabled: selected,
      );
    });
  });

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Scaffold(
      appBar: const SectionBar('Rappels de prière'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (s == null && busy) const _ScheduleRowsPlaceholder(count: 5),
            if (s != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: pine,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lieu des rappels',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.place?.name ?? 'Ma position',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (s.place != null)
                      Text(
                        s.place!.zone,
                        style: const TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: busy ? null : _chooseCity,
                    icon: const Icon(Icons.location_city),
                    label: const Text('Fixer une ville'),
                  ),
                  if (!s.followGps || s.place == null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => _run(() async {
                              final p = await _gps();
                              await service.update(
                                (s) => ReminderSettings(
                                  place: p,
                                  enabled: s.enabled,
                                ),
                              );
                            }),
                      child: const Text('Utiliser ma position'),
                    ),
                ],
              ),
              for (final i in reminderPrayers)
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(prayerLabels[i]),
                  value: s.enabled.contains(i),
                  onChanged: busy ? null : (v) => _toggle(i, v),
                ),
              if (!allowed && s.enabled.isNotEmpty)
                const _PlaceNotice(
                  'Les notifications sont bloquées dans les réglages du téléphone.',
                ),
              if (!exact)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => _run(() async {
                          await service.requestPrecision();
                          await service.update((s) => s);
                        }),
                  child: const Text(
                    'Autoriser les alarmes précises pour éviter les retards',
                  ),
                ),
              if (s.enabled.isNotEmpty) ...[
                const Divider(),
                const Text(
                  'Les rappels sont préparés pour les 12 prochains jours et renouvelés à l’ouverture de SajdaWay.',
                ),
                if (allowed)
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => _run(() async {
                            await service.sample();
                            notice =
                                'Test programmé dans 30 secondes. Verrouillez votre écran.';
                          }),
                    icon: const Icon(Icons.notifications_outlined),
                    label: const Text('Tester un rappel'),
                  ),
              ],
            ],
            if (notice != null) _PlaceNotice(notice!),
            if (retry && !busy)
              TextButton(
                onPressed: () => _run(() => service.update((s) => s)),
                child: const Text('Réessayer la synchronisation'),
              ),
          ],
        ),
      ),
    );
  }
}
