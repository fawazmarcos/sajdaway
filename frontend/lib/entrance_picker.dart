part of 'main.dart';

enum _EntranceTask { locating, checking, reviewing }

class _EntrancePicker extends StatefulWidget {
  const _EntrancePicker({
    super.key,
    required this.api,
    required this.locate,
    required this.enabled,
    required this.confirmed,
    required this.onChange,
  });
  final MosqueApi api;
  final Future<LocationFix> Function() locate;
  final bool enabled;
  final LatLng? confirmed;
  final ValueChanged<LatLng?> onChange;

  @override
  State<_EntrancePicker> createState() => _EntrancePickerState();
}

class _EntrancePickerState extends State<_EntrancePicker> {
  final _map = MapController();
  late final AppLifecycleListener _lifecycle;
  LatLng? _draft;
  int? _accuracy;
  _EntranceTask? _task;
  LocationIssue? _issue;
  bool _awaitingSettings = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _draft = widget.confirmed;
    _lifecycle = AppLifecycleListener(onResume: _resume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _map.dispose();
    super.dispose();
  }

  bool get _locked => widget.confirmed != null || !widget.enabled;
  bool get _busy => _task != null;
  void _select(LatLng point, [int? accuracy]) {
    if (_locked) return;
    _generation++;
    setState(() {
      _draft = point;
      _accuracy = accuracy;
      _task = null;
      _issue = null;
      _awaitingSettings = false;
    });
    widget.onChange(null);
    _map.move(
      point,
      accuracy == null && _map.camera.zoom > 17 ? _map.camera.zoom : 17,
    );
  }

  LatLng? get draft => _draft;

  void restoreDraft(LatLng point) {
    _generation++;
    setState(() {
      _draft = point;
      _accuracy = null;
      _issue = null;
    });
    _map.move(point, 17);
  }

  Future<void> _settings() async {
    final open = _issue?.settings;
    if (open == null || _busy || _locked) return;
    _awaitingSettings = true;
    final id = _generation;
    try {
      if (await open()) return;
    } on Exception {
      // Manual placement remains available without system settings.
    }
    if (!mounted || id != _generation) return;
    _awaitingSettings = false;
    setState(
      () => _issue = const LocationIssue(
        'Réglages inaccessibles. Autorisez la localisation dans les réglages du téléphone.',
      ),
    );
  }

  void _resume() {
    if (!_awaitingSettings) return;
    _awaitingSettings = false;
    if (!_locked && !_busy) unawaited(_locate());
  }

  Future<void> _locate() async {
    if (_busy || _locked) return;
    FocusScope.of(context).unfocus();
    final id = ++_generation;
    _awaitingSettings = false;
    setState(() {
      _issue = null;
      _task = _EntranceTask.locating;
    });
    LocationIssue? issue;
    try {
      final fix = await widget.locate().timeout(const Duration(seconds: 30));
      if (!mounted || id != _generation) return;
      _select(fix.point, fix.accuracy);
    } on LocationIssue catch (e) {
      issue = e;
    } on TimeoutException {
      issue = const LocationIssue('Aucun signal GPS. Réessayez à l’extérieur.');
    } on Exception {
      issue = const LocationIssue(
        'Position indisponible. Réessayez ou placez le repère à la main.',
      );
    } finally {
      if (mounted && id == _generation) {
        setState(() {
          _task = null;
          _issue = issue;
        });
      }
    }
  }

  Future<void> _confirm() async {
    final point = _draft;
    if (point == null || _locked || _busy) return;
    FocusScope.of(context).unfocus();
    final id = ++_generation;
    _awaitingSettings = false;
    setState(() {
      _task = _EntranceTask.checking;
      _issue = null;
    });
    LocationIssue? issue;
    try {
      // Advisory distance only. Cotonou has no approved pilot polygon yet.
      if (const Distance()(_pilotCenter, point) > 20000) {
        setState(() => _task = _EntranceTask.reviewing);
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: const Text('Loin de Cotonou'),
            content: const Text(
              'Le repère est à plus de 20 km du centre de référence. La proposition sera enregistrée à Cotonou. Vérifiez l’entrée avant de continuer.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Continuer quand même'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Corriger le repère'),
              ),
            ],
          ),
        );
        if (proceed != true || !mounted || id != _generation || _locked) return;
      }
      if (_task != _EntranceTask.checking) {
        setState(() => _task = _EntranceTask.checking);
      }
      final places = await widget.api.nearbyEntrances(point);
      if (!mounted || id != _generation || _locked) return;
      if (places.isNotEmpty) {
        setState(() => _task = _EntranceTask.reviewing);
        final distinct = await showModalBottomSheet<bool>(
          context: context,
          useSafeArea: true,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _EntranceReview(places: places, api: widget.api),
        );
        if (distinct != true) return;
      }
      if (mounted && id == _generation && !_locked) {
        _map.move(point, _map.camera.zoom < 17 ? 17 : _map.camera.zoom);
        widget.onChange(point);
      }
    } on FormFailure catch (e) {
      issue = LocationIssue(e.message);
    } on Exception {
      issue = const LocationIssue(
        'Vérification impossible. Le repère est conservé. Réessayez.',
      );
    } finally {
      if (mounted && id == _generation) {
        setState(() {
          _issue = issue;
          _task = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = _draft;
    final confirmed = widget.confirmed != null;
    final locating = _task == _EntranceTask.locating;
    final checking = _task == _EntranceTask.checking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EntranceMap(
          controller: _map,
          point: point,
          confirmed: confirmed,
          onTap: _select,
        ),
        const SizedBox(height: 8),
        if (!confirmed)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _busy || _locked ? null : _locate,
              icon: locating
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(locating ? 'Localisation…' : 'Ma position'),
            ),
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            point == null
                ? 'Touchez la carte à l’entrée de la mosquée ou utilisez le GPS si vous êtes sur place.'
                : _accuracy == null
                ? 'Repère placé à la main.'
                : 'Précision GPS ± $_accuracy m.',
            style: const TextStyle(color: Color(0xff456158), height: 1.4),
          ),
        ),
        if (point != null) ...[
          Text(
            '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: pine, fontWeight: FontWeight.w600),
          ),
          if (!confirmed)
            const Text(
              'Ajustez le repère en touchant la carte. La confirmation envoie ce point pour rechercher les fiches à proximité.',
              style: TextStyle(height: 1.4),
            ),
        ],
        if (_issue case final issue?) ...[
          const SizedBox(height: 8),
          FormNotice(issue.message),
          if (issue.settings != null)
            TextButton(
              onPressed: widget.enabled ? _settings : null,
              child: const Text('Ouvrir les réglages'),
            ),
        ],
        if (confirmed) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: const Text(
              'Entrée confirmée',
              style: TextStyle(color: pine, fontWeight: FontWeight.bold),
            ),
          ),
          OutlinedButton.icon(
            onPressed: widget.enabled ? () => widget.onChange(null) : null,
            icon: const Icon(Icons.edit_location_alt_outlined),
            label: const Text('Modifier le repère'),
          ),
        ] else if (point != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy || _locked ? null : _confirm,
            icon: checking
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(
              checking ? 'Vérification…' : 'Confirmer l’entrée',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }
}
