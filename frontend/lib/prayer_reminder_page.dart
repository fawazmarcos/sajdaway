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

  static const _trial = MethodChannel('sajdaway/alarm_trial');
  late final Future<bool> _supportsTrial = _trial
      .invokeMethod<bool>('supported')
      .then((v) => v == true);

  Future<void> _tryAlarm(bool cancel) => _run(() async {
    try {
      await _trial.invokeMethod<bool>(cancel ? 'cancel' : 'schedule');
      notice = cancel
          ? 'Essai annulé.'
          : 'Alarme dans 30 secondes. Verrouillez l’iPhone ou ouvrez une autre application.';
    } on PlatformException catch (e) {
      notice = e.message?.contains('Autorisez') == true
          ? e.message
          : 'Alarme indisponible. Vérifiez l’autorisation des alarmes dans les réglages.';
    }
  });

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
        (s) =>
            s.copyWith(place: town.place, followGps: false, enabled: s.enabled),
      );
    });
  }

  Future<void> _selectTone(int i) async {
    final selected = await showModalBottomSheet<ReminderTone>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (_) => ReminderToneSheet(
        prayer: prayerLabels[i],
        selected: settings!.toneFor(i),
      ),
    );
    if (selected == null || !mounted) return;
    await _run(
      () => service.update((s) => s.copyWith(tones: {...s.tones, i: selected})),
    );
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
      return s.copyWith(
        place: s.place ?? gps,
        followGps: s.followGps,
        enabled: selected,
      );
    });
  });

  Future<void> _testReminder(ReminderSettings settings) async {
    final index = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              'Tester un rappel',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontFamily: 'Georgia'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Choisissez une prière, puis verrouillez l’écran. Le rappel arrivera dans 30 secondes.',
              ),
            ),
            for (final i in reminderPrayers.where(settings.enabled.contains))
              ListTile(
                leading: Icon(settings.toneFor(i).icon, color: pine),
                title: Text(prayerLabels[i]),
                subtitle: Text(settings.toneFor(i).label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, i),
              ),
          ],
        ),
      ),
    );
    if (index == null || !mounted) return;
    await _run(() async {
      await service.sample(
        tone: settings.toneFor(index),
        prayer: prayerLabels[index],
      );
      notice =
          'Rappel de ${prayerLabels[index]} dans 30 secondes. Vous pouvez verrouiller l’écran.';
    });
  }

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
              PrayerArtwork(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lieu des rappels',
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.place?.name ?? 'Ma position',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Georgia',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (s.place != null)
                        Text(
                          s.place!.zone,
                          style: const TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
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
                                (s) => s.copyWith(
                                  place: p,
                                  followGps: true,
                                  enabled: s.enabled,
                                ),
                              );
                            }),
                      child: const Text('Utiliser ma position'),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8),
                child: Text(
                  'Les cinq prières',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: 'Georgia',
                    color: pine,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  children: [
                    for (final i in reminderPrayers) ...[
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 3,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xffedf4ef),
                          foregroundColor: pine,
                          child: Icon(
                            const {
                              0: Icons.wb_twilight,
                              2: Icons.light_mode_outlined,
                              3: Icons.wb_sunny_outlined,
                              4: Icons.nights_stay_outlined,
                              5: Icons.dark_mode_outlined,
                            }[i],
                          ),
                        ),
                        title: Text(
                          prayerLabels[i],
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(s.toneFor(i).label),
                            const Icon(Icons.expand_more, size: 16),
                          ],
                        ),
                        onTap: busy ? null : () => _selectTone(i),
                        trailing: Semantics(
                          label: 'Activer le rappel de ${prayerLabels[i]}',
                          child: Switch.adaptive(
                            key: ValueKey('rappel-${prayerLabels[i]}'),
                            value: s.enabled.contains(i),
                            onChanged: busy ? null : (v) => _toggle(i, v),
                          ),
                        ),
                      ),
                      if (i != reminderPrayers.last)
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    ],
                  ],
                ),
              ),
              if (const bool.fromEnvironment('SAJDAWAY_ALARM_TRIAL') &&
                  defaultTargetPlatform == TargetPlatform.iOS)
                FutureBuilder<bool>(
                  future: _supportsTrial,
                  builder: (context, snapshot) {
                    if (snapshot.data != true) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        Text(
                          'Essai sur écran verrouillé',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Text(
                          'Dans 30 secondes, l’iPhone déclenchera une alarme avec l’enregistrement de 2 min 34. Elle peut sonner en mode silencieux. Utilisez Arrêter pour couper la sonnerie.',
                        ),
                        Wrap(
                          children: [
                            TextButton.icon(
                              onPressed: busy ? null : () => _tryAlarm(false),
                              icon: const Icon(Icons.alarm),
                              label: const Text('Tester l’alarme'),
                            ),
                            TextButton(
                              onPressed: busy ? null : () => _tryAlarm(true),
                              child: const Text('Annuler l’essai'),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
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
                    onPressed: busy ? null : () => _testReminder(s),
                    icon: const Icon(Icons.notifications_active_outlined),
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
