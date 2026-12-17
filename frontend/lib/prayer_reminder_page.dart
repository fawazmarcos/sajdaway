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
        (s) =>
            s.copyWith(place: town.place, followGps: false, enabled: s.enabled),
      );
    });
  }

  Future<void> _chooseVoice(AdhanVoice current) async {
    final voice = await showModalBottomSheet<AdhanVoice>(
      context: context,
      backgroundColor: Colors.white,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              'Voix de l’adhan',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontFamily: 'Georgia',
                color: pine,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Pour tous vos rappels avec adhan.'),
            const SizedBox(height: 12),
            for (final option in AdhanVoice.values)
              ListTile(
                title: Text(option.label),
                selected: current == option,
                leading: Icon(
                  current == option
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                onTap: () => Navigator.pop(context, option),
                trailing: IconButton(
                  tooltip: 'Écouter · ${option.label}',
                  icon: const Icon(Icons.play_circle_outline),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AdhanPlayerPage(
                        tone: ReminderTone.full,
                        voice: option,
                      ),
                    ),
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: () => showLicensePage(context: context, applicationName: 'SajdaWay'),
              icon: const Icon(Icons.copyright, size: 16),
              label: const Text('Crédits et licences'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || voice == null || voice == current) return;
    await _run(() => service.update((s) => s.copyWith(voice: voice)));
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
        voice: settings!.voice,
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

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Scaffold(
      appBar: SectionBar(
        'Rappels de prière',
        actions: [
          IconButton(
            tooltip: 'Fonctionnement des rappels',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showPrayerInfo(
              context,
              'Fonctionnement des rappels',
              const [
                ListTile(
                  title: Text('Lieu des rappels'),
                  subtitle: Text(
                    'Consulter les horaires d’une autre ville ne change pas le lieu de vos rappels.',
                  ),
                ),
                ListTile(
                  title: Text('Renouvellement'),
                  subtitle: Text(
                    'Ouvrez SajdaWay au moins une fois tous les $reminderDays jours pour continuer à recevoir vos rappels.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
              ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const Icon(Icons.graphic_eq, color: pine),
                title: const Text('Voix de l’adhan'),
                subtitle: Text(s.voice.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: busy ? null : () => _chooseVoice(s.voice),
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
