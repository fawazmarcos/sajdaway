part of 'main.dart';

typedef Nearby = ({LatLng center, int radius});
typedef LocationFix = ({LatLng point, int accuracy});

class LocationIssue implements Exception {
  const LocationIssue(this.message, [this.settings]);
  final String message;
  final Future<bool> Function()? settings;
}

Future<LocationFix?>? _pendingAuthorizedFix;
Future<LocationFix?> _authorizedFix() =>
    _pendingAuthorizedFix ??= _readAuthorizedFix().whenComplete(() {
      _pendingAuthorizedFix = null;
    });

Future<LocationFix?> _readAuthorizedFix() async {
  final permission = await Geolocator.checkPermission();
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    return null;
  }
  await _ensureLocationService();
  // A neighbourhood search covers kilometres. Reuse a recent OS fix before
  // waking the GPS. Entrance placement still requires a fresh high-accuracy fix.
  try {
    final last = await Geolocator.getLastKnownPosition().timeout(
      const Duration(milliseconds: 500),
    );
    if (last != null && last.accuracy <= 250) {
      return _validatedFix(last, maxAge: const Duration(seconds: 60));
    }
  } on Exception {
    // The OS may have no usable saved fix (or the platform may not support it).
  } on UnsupportedError {
    // Continue with a live reading on platforms without a location cache.
  }
  final current = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 8),
    ),
  );
  return _validatedFix(current);
}

Future<LocationFix> _currentFix() => _readFix();

Future<void> _ensureLocationService() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationIssue(
      'La localisation est désactivée.',
      Geolocator.openLocationSettings,
    );
  }
}

Future<LocationFix> _readFix() async {
  await _ensureLocationService();
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission != LocationPermission.always &&
      permission != LocationPermission.whileInUse) {
    throw const LocationIssue(
      'Accès à la position refusé.',
      Geolocator.openAppSettings,
    );
  }
  final p = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return _validatedFix(p);
}

LocationFix _validatedFix(
  Position p, {
  Duration maxAge = const Duration(minutes: 2),
}) {
  final age = DateTime.now().difference(p.timestamp);
  if (age > maxAge || age < const Duration(seconds: -10)) {
    throw const LocationIssue(
      'La mesure GPS est trop ancienne. Actualisez votre position.',
    );
  }
  if (!p.latitude.isFinite ||
      !p.longitude.isFinite ||
      p.latitude.abs() > 90 ||
      p.longitude.abs() > 180 ||
      !p.accuracy.isFinite ||
      p.accuracy < 0) {
    throw const LocationIssue('Mesure GPS invalide.');
  }
  return (point: LatLng(p.latitude, p.longitude), accuracy: p.accuracy.ceil());
}

class _NearbyControl extends StatefulWidget {
  const _NearbyControl({
    super.key,
    required this.onChange,
    required this.onIntent,
    required this.locate,
    required this.area,
  });
  final VoidCallback onIntent;
  final ValueChanged<Nearby?> onChange;
  final Future<LocationFix> Function() locate;
  final Nearby? area;
  @override
  State<_NearbyControl> createState() => _NearbyControlState();
}

class _NearbyControlState extends State<_NearbyControl> {
  bool _busy = false;
  int _generation = 0;
  LocationIssue? _issue;
  int? _accuracy;

  void _clear() {
    _generation++;
    setState(() {
      _busy = false;
      _issue = null;
      _accuracy = null;
    });
    if (widget.area != null) widget.onChange(null);
  }

  Future<void> _find(int radius) async {
    if (_busy) return;
    widget.onIntent();
    final id = ++_generation;
    setState(() {
      _busy = true;
      _issue = null;
    });
    LocationIssue? failure;
    try {
      final fix = await widget.locate();
      if (!mounted || id != _generation) return;
      _accuracy = fix.accuracy;
      widget.onChange((center: fix.point, radius: radius));
    } on LocationIssue catch (e) {
      failure = e;
    } on TimeoutException {
      failure = const LocationIssue(
        'Aucun signal GPS. Réessayez à l’extérieur.',
      );
    } on Exception {
      failure = const LocationIssue('Position indisponible. Réessayez.');
    } finally {
      if (mounted && id == _generation) {
        setState(() {
          _busy = false;
          _issue = failure;
        });
        // A failed refresh keeps the last search area until the user changes it.
      }
    }
  }

  Future<void> _choose() async {
    FocusScope.of(context).unfocus();
    final area = widget.area;
    var selected = area?.radius ?? 5;
    final radius = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Autour de moi',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontWeight: FontWeight.bold,
                    fontSize: 25,
                    color: pine,
                  ),
                ),
                gap,
                Text(
                  area == null
                      ? 'Avec votre accord, SajdaWay utilise votre position à l’ouverture et au retour sur l’accueil. La recherche envoie ce point au serveur pour afficher les mosquées proches. « Annuaire mondial » permet de poursuivre sans GPS.'
                      : 'Choisissez le rayon autour de votre dernier point GPS. Les distances sont à vol d’oiseau.',
                ),
                gap,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final km in [1, 2, 5, 10, 20, 50])
                      ChoiceChip(
                        label: Text('$km km'),
                        selected: selected == km,
                        onSelected: (_) => update(() => selected = km),
                      ),
                  ],
                ),
                gap,
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, selected),
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(
                    area == null
                        ? 'Utiliser ma position'
                        : 'Appliquer le rayon',
                  ),
                ),
                if (area == null)
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Continuer sans GPS'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || radius == null) return;
    if (area == null) {
      await _find(radius);
    } else if (radius != area.radius) {
      widget.onChange((center: area.center, radius: radius));
    }
  }

  Future<void> _openSettings() async {
    final open = _issue?.settings;
    if (open == null) return;
    try {
      if (await open()) return;
    } on Exception {
      /* Provide a manual alternative below. */
    }
    if (mounted) {
      setState(
        () => _issue = const LocationIssue(
          'Ouvrez les réglages de localisation du téléphone.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.area;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            if (_busy) ...[
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const Text('Localisation…'),
              TextButton(onPressed: _clear, child: const Text('Annuler')),
            ] else ...[
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: area == null
                      ? const Color(0xffe6f0e9)
                      : pine,
                  foregroundColor: area == null ? pine : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: _choose,
                icon: const Icon(Icons.near_me_outlined, size: 19),
                label: Text(
                  area == null ? 'Autour de moi' : 'Rayon · ${area.radius} km',
                ),
              ),
              if (area != null) ...[
                IconButton(
                  tooltip: 'Actualiser ma position',
                  onPressed: () => _find(area.radius),
                  icon: const Icon(Icons.my_location, color: pine),
                ),
                TextButton(
                  onPressed: _clear,
                  child: const Text('Annuaire mondial'),
                ),
              ],
              if (_issue?.settings != null)
                TextButton(
                  onPressed: _openSettings,
                  child: const Text('Réglages'),
                ),
            ],
          ],
        ),
        if (_issue case final issue?)
          Semantics(
            liveRegion: true,
            child: Text(
              '${issue.message} La recherche manuelle reste disponible.',
              style: const TextStyle(color: Color(0xff794a1d)),
            ),
          ),
        if (area != null && !_busy)
          Text(
            _accuracy == null
                ? 'À vol d’oiseau'
                : 'À vol d’oiseau · Précision GPS ± $_accuracy m',
            style: const TextStyle(color: Color(0xff456158), fontSize: 13),
          ),
      ],
    );
  }
}
