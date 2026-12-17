part of 'main.dart';

class MosqueSearchPage extends StatefulWidget {
  const MosqueSearchPage({
    this.loadMosques,
    this.client,
    this.locate = _currentFix,
    this.authorizedFix = _authorizedFix,
    super.key,
  });

  final Future<List<Mosque>> Function(String query)? loadMosques;
  final Future<LocationFix> Function() locate;
  final Future<LocationFix?> Function() authorizedFix;
  final http.Client? client;

  @override
  State<MosqueSearchPage> createState() => _MosqueSearchPageState();
}

class _MosqueSearchPageState extends State<MosqueSearchPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late final _client = widget.client ?? http.Client();
  final _prayer = <PrayerFeature>{};
  Nearby? _area;
  Timer? _debounce;
  bool _showMap = false;
  String _query = '';
  City? _city;
  int _cityVersion = 0;
  MapCamera? _window;
  final _draftWindow = ValueNotifier<MapCamera?>(null);
  late final _api = MosqueApi(client: _client);
  late final _results = DirectoryResults((query, cursor) async {
    if (widget.loadMosques case final load?) {
      return (items: await load(query.text), next: null);
    }
    return _api.searchPage(query, cursor, prayer: _prayer);
  });

  late final AppLifecycleListener _lifecycle;
  static const _preferences = FlutterSecureStorage();
  static const _autoKey = 'sajdaway.nearby.enabled';
  bool _automatic = true;
  bool _starting = true;
  bool _worldwide = false;
  bool _positionUnavailable = false;
  bool get _needsArea =>
      !_worldwide &&
      _area == null &&
      _window == null &&
      _city == null &&
      _query.isEmpty &&
      _prayer.isEmpty;

  void _exploreWorldwide() {
    _manualIntent();
    _worldwide = true;
    _positionUnavailable = false;
    unawaited(_rememberScope('no'));
    _submit(_search.text, refresh: true);
  }

  int _locationVersion = 0;
  DateTime? _lastFix;
  late final Future<void> _initialScope;

  Future<LatLng?> _prayerPosition() async {
    final openingDuringStartup = _starting;
    await _initialScope;
    if (!mounted) return null;
    if (_area case final area?) return area.center;
    if (openingDuringStartup && _automatic) return null;
    return (await widget.authorizedFix())?.point;
  }

  Future<void> _rememberScope(String choice) async {
    try {
      await _preferences.write(key: _autoKey, value: choice);
    } on Exception {
      // The current session still respects the user's selection.
    }
  }

  void _manualIntent() {
    _locationVersion++;
    _automatic = false;
    if (_starting) setState(() => _starting = false);
  }

  Future<void> _refreshNearby({bool initial = false}) async {
    if (!_automatic ||
        (!initial &&
            (ModalRoute.of(context)?.isCurrent != true ||
                (_lastFix != null &&
                    DateTime.now().difference(_lastFix!) <
                        const Duration(minutes: 1))))) {
      return;
    }
    final version = ++_locationVersion;
    bool keepResults = false;
    try {
      if (initial) {
        String? choice;
        try {
          choice = await _preferences
              .read(key: _autoKey)
              .timeout(const Duration(seconds: 2));
        } on Exception {
          // If the preference cannot be read, wait for an explicit request.
          return;
        }
        if (!mounted || version != _locationVersion) return;
        if (choice != null && choice.startsWith('{')) {
          final city = jsonDecode(choice);
          if (city case {
            'name': final String name,
            'country': final String country,
          }) {
            _city = (name: name, country: country);
            _automatic = false;
            return;
          }
        }
        if (choice == 'no') {
          _worldwide = true;
          _automatic = false;
          return;
        }
      }
      final fix = await widget.authorizedFix().timeout(
        const Duration(seconds: 22),
      );
      if (!mounted || version != _locationVersion) return;
      _positionUnavailable = false;
      if (fix != null) {
        final previous = _area;
        keepResults =
            !initial &&
            previous != null &&
            _results.items.isNotEmpty &&
            _debounce == null &&
            const Distance()(previous.center, fix.point) <= 100;
        if (!keepResults) {
          _area = (center: fix.point, radius: previous?.radius ?? 5);
        }
        _lastFix = DateTime.now();
      } else {
        _area = null;
      }
    } on Exception {
      if (mounted && version == _locationVersion) {
        _positionUnavailable = true;
        _area = null;
      }
    } finally {
      if (mounted && version == _locationVersion) {
        _starting = false;
        if (keepResults) {
          await _results.refresh();
        } else {
          _submit(_search.text, refresh: true);
        }
      }
    }
  }

  void _openPlace(Mosque mosque) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MosqueDetailsPage(
          mosque: mosque,
          api: _api,
          onRemoved: () {
            unawaited(_DirectoryPreviewStore.discard());
            if (mounted) _results.remove(mosque.id);
          },
        ),
      ),
    );
  }

  Future<void> _load() {
    _draftWindow.value = null;
    if (_needsArea) {
      _results.clear();
      return Future.value();
    }
    final city = _city;
    final allowPreview =
        widget.loadMosques == null &&
        _area == null &&
        _window == null &&
        _query.isEmpty &&
        _prayer.isEmpty &&
        (city != null || _worldwide);
    return _results.replace((
      city: _city,
      text: _query,
      nearby: _area,
      bounds: _window?.visibleBounds,
    ), allowPreview: allowPreview);
  }

  Future<void> _choosePrayerFilters() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<Set<PrayerFeature>>(
      context: context,
      backgroundColor: Colors.white,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PrayerFilterSheet(initial: _prayer),
    );
    if (!mounted ||
        result == null ||
        (_prayer.length == result.length && _prayer.containsAll(result))) {
      return;
    }
    _prayer
      ..clear()
      ..addAll(result);
    _submit(_search.text, refresh: true);
  }

  Future<void> _chooseCity() async {
    FocusScope.of(context).unfocus();
    final city = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _CityPicker(_api, _city),
    );
    if (!mounted || city == null) return;
    _manualIntent();
    unawaited(
      _rememberScope(jsonEncode({'name': city.name, 'country': city.country})),
    );
    _worldwide = false;
    _cityVersion++;
    _positionUnavailable = false;
    _city = city;
    _window = null;
    _area = null;
    _search.clear();
    _submit('', refresh: true);
  }

  void _searchWindow(MapCamera camera) {
    _manualIntent();
    _window = camera;
    _area = null;
    _submit(_search.text, refresh: true);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_prefetchNextPage);
    _lifecycle = AppLifecycleListener(
      onPause: () => _locationVersion++,
      onResume: () => unawaited(_refreshNearby(initial: _starting)),
    );
    _initialScope = _refreshNearby(initial: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _lifecycle.dispose();
    _draftWindow.dispose();
    _results.dispose();
    _scroll.dispose();
    _search.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  void _prefetchNextPage() {
    if (_showMap ||
        _results.error != null ||
        !_results.hasMore ||
        _results.loading) {
      return;
    }
    final position = _scroll.position;
    if (position.userScrollDirection == ScrollDirection.reverse &&
        position.extentAfter <= position.viewportDimension * 0.75) {
      _results.more();
    }
  }

  void _submit(String value, {bool refresh = false}) {
    final pending = _debounce != null;
    _debounce?.cancel();
    _debounce = null;
    final query = value.trim();
    if (!refresh && !pending && query == _query) return;
    setState(() {
      _query = query;
      _load();
    });
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (_debounce == null && value.trim() == _query) return;
    _results.invalidate();
    _debounce = Timer(const Duration(milliseconds: 350), () => _submit(value));
  }

  Widget _resultSlivers() {
    final items = _results.items;
    final waiting = _starting || _results.loading;
    final error = _results.error;
    final title = _window != null
        ? 'Dans cette zone'
        : _area != null
        ? 'Les plus proches'
        : _query.isEmpty
        ? (_city == null ? 'Annuaire mondial' : 'Explorer ${_city!.name}')
        : 'Résultats';
    if (_needsArea && !_starting) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _positionUnavailable
                    ? 'Position indisponible'
                    : 'Où cherchez-vous une mosquée ?',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: pine,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _positionUnavailable
                    ? 'Réessayez avec « Autour de moi » ou choisissez une ville.'
                    : 'Utilisez « Autour de moi » pour chercher à proximité, ou choisissez une ville.',
              ),
              TextButton.icon(
                onPressed: _exploreWorldwide,
                icon: const Icon(Icons.public),
                label: const Text('Explorer l’annuaire mondial'),
              ),
            ],
          ),
        ),
      );
    }
    final radius = _area?.radius;
    final nextRadius = radius == null
        ? null
        : [5, 10, 20, 50].where((km) => km > radius).firstOrNull;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.6,
                          color: _pine,
                        ),
                      ),
                    ),
                    if (items.isNotEmpty || _window != null)
                      TextButton.icon(
                        onPressed: () => setState(() => _showMap = !_showMap),
                        icon: Icon(
                          _showMap
                              ? Icons.format_list_bulleted_rounded
                              : Icons.map_outlined,
                          size: 18,
                        ),
                        label: Text(_showMap ? 'Liste' : 'Carte'),
                      ),
                  ],
                ),
                if (_showMap && (items.isNotEmpty || _window != null))
                  _SearchMap(
                    onOpen: _openPlace,
                    mosques: items,
                    origin: _area?.center,
                    window: _window,
                    draft: _draftWindow,
                    onSearch: _searchWindow,
                  ),
                if (waiting && items.isEmpty)
                  const _DirectoryPreview('Recherche des lieux de prière'),
                if (!waiting && items.isEmpty && error == null) ...[
                  gap,
                  Text(
                    _prayer.isNotEmpty
                        ? 'Aucun lieu avec tous ces renseignements confirmés dans cette recherche.'
                        : _window != null
                        ? 'Aucune mosquée dans cette zone. Déplacez la carte ou élargissez la vue.'
                        : _area == null
                        ? 'Aucune mosquée trouvée.'
                        : 'Aucune fiche publiée ne correspond à votre recherche dans un rayon de $radius km.',
                  ),
                  if (nextRadius != null)
                    OutlinedButton.icon(
                      onPressed: () {
                        _area = (center: _area!.center, radius: nextRadius);
                        _submit(_search.text, refresh: true);
                      },
                      icon: const Icon(Icons.zoom_out_map),
                      label: Text('Élargir à $nextRadius km'),
                    ),
                  if (_prayer.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _prayer.clear();
                        _submit(_search.text, refresh: true);
                      },
                      child: const Text('Retirer les filtres de prière'),
                    ),
                  if (_query.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _search.clear();
                        _submit('');
                      },
                      child: Text(
                        _window == null
                            ? 'Afficher toutes les mosquées'
                            : 'Effacer le filtre',
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (!_showMap)
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) =>
                  MosqueTile(mosque: items[i], onOpen: _openPlace),
            ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                if (error != null) ...[
                  gap,
                  Text(error),
                  TextButton(
                    onPressed: _results.refreshFailed
                        ? _results.refresh
                        : _results.hasMore
                        ? _results.more
                        : () => _submit(_search.text, refresh: true),
                    child: const Text('Réessayer'),
                  ),
                ] else if (_results.hasMore) ...[
                  gap,
                  Text(
                    '${items.length} lieux affichés · Autres résultats disponibles',
                  ),
                  if (waiting)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Chargement de la suite',
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _results.more,
                      icon: const Icon(Icons.expand_more),
                      label: const Text('Voir plus'),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: pine,
          onRefresh: () async {
            if (_starting) return;
            if (_needsArea && _automatic) {
              await _refreshNearby(initial: true);
              return;
            }
            _debounce?.cancel();
            _debounce = null;
            if (_query == _search.text.trim() && _results.items.isNotEmpty) {
              await _results.refresh();
              if (context.mounted && _results.error != null) {
                _feedback(
                  context,
                  'Actualisation impossible. Les résultats précédents restent affichés.',
                  attention: true,
                );
              }
              return;
            }
            setState(() => _query = _search.text.trim());
            await _load();
          },
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Column(
                    children: [
                      _Brand(
                        refresh: () {
                          if (mounted) _submit(_search.text, refresh: true);
                        },
                      ),
                      const SizedBox(height: 10),
                      if (MediaQuery.sizeOf(context).height > 650)
                        _Cover(
                          _area != null
                              ? 'AUTOUR DE MOI'
                              : _window == null
                              ? (_city == null
                                    ? 'ANNUAIRE MONDIAL'
                                    : '${_city!.name}  •  ${_city!.country}'
                                          .toUpperCase())
                              : 'ZONE DE LA CARTE',
                        ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: const BorderSide(
                                  color: Color(0xffe5e4dc),
                                ),
                              ),
                              child: ValueListenableBuilder(
                                valueListenable: _search,
                                builder: (context, value, _) => TextField(
                                  controller: _search,
                                  maxLength: 120,
                                  onChanged: _onChanged,
                                  onSubmitted: _submit,
                                  textInputAction: TextInputAction.search,
                                  decoration: InputDecoration(
                                    filled: false,
                                    counterText: '',
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 17,
                                    ),
                                    hintText: 'Mosquée ou quartier',
                                    hintStyle: const TextStyle(
                                      color: Color(0xff65736e),
                                      letterSpacing: 0,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      color: _pine,
                                    ),
                                    suffixIcon: value.text.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: 'Effacer la recherche',
                                            onPressed: () {
                                              _search.clear();
                                              _submit('');
                                            },
                                            icon: const Icon(Icons.close),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: _prayer.isEmpty
                                ? 'Filtres de prière'
                                : 'Filtres de prière (${_prayer.length})',
                            onPressed: _choosePrayerFilters,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(52, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              foregroundColor: _prayer.isEmpty
                                  ? _pine
                                  : Colors.white,
                              backgroundColor: _prayer.isEmpty
                                  ? const Color(0xffe6efe8)
                                  : _pine,
                            ),
                            icon: Badge.count(
                              count: _prayer.length,
                              isLabelVisible: _prayer.isNotEmpty,
                              backgroundColor: Colors.white,
                              textColor: _pine,
                              child: const Icon(Icons.tune_rounded),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      PrayerPreview(
                        point: _area?.center,
                        city: _area == null ? _city : null,
                        locating: _starting,
                        authorizedPosition: _prayerPosition,
                        locate: () async => (await widget.locate()).point,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: _chooseCity,
                              icon: const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                              ),
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _window == null
                                          ? (_area == null
                                                ? (_city?.name ??
                                                      'Choisir une ville')
                                                : 'Choisir une ville')
                                          : 'Changer de ville',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.expand_more, size: 17),
                                ],
                              ),
                            ),
                            if (_window != null)
                              InputChip(
                                label: const Text('Zone de la carte'),
                                deleteButtonTooltipMessage:
                                    'Revenir à la ville',
                                onDeleted: () {
                                  _window = null;
                                  _submit(_search.text, refresh: true);
                                },
                              )
                            else
                              _NearbyControl(
                                key: ValueKey(_cityVersion),
                                area: _area,
                                locate: widget.locate,
                                onIntent: _manualIntent,
                                onChange: (area) {
                                  _worldwide = area == null;
                                  _positionUnavailable = false;
                                  if (area != null) _city = null;
                                  _automatic = area != null;
                                  _locationVersion++;
                                  _lastFix = area == null
                                      ? null
                                      : DateTime.now();
                                  unawaited(
                                    _rememberScope(_automatic ? 'yes' : 'no'),
                                  );
                                  _area = area;
                                  _submit(_search.text, refresh: true);
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: _results,
                builder: (context, _) => _resultSlivers(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(22, 8, 22, 12),
              child: FilledButton.icon(
                onPressed: () => _openForm(
                  context,
                  initialCenter: _area?.center ?? _window?.center,
                ),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(
                  'Proposer une mosquée',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Impossible de charger les villes.'),
          const SizedBox(height: 8),
          FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

const _pine = pine;

class _Brand extends StatelessWidget {
  const _Brand({required this.refresh});
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          'assets/brand/sajdaway.png',
          width: 32,
          height: 32,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 7),
      const Expanded(
        child: Text(
          'SajdaWay',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -.9,
            color: _pine,
          ),
        ),
      ),
      _AccountButton(refresh),
    ],
  );
}

class _Cover extends StatelessWidget {
  const _Cover(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      return Container(
        alignment: Alignment.centerLeft,
        constraints: BoxConstraints(minHeight: (width * .51).clamp(160, 280)),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _pine,
          borderRadius: BorderRadius.circular(24),
          image: const DecorationImage(
            image: AssetImage('assets/places/cotonou.webp'),
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xffffda96),
                fontSize: 11,
                letterSpacing: 1.5,
                shadows: [Shadow(blurRadius: 8)],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Trouver une\nmosquée',
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Georgia',
                fontSize: (width * .078).clamp(21, 38),
                height: 1.08,
                fontWeight: FontWeight.bold,
                letterSpacing: -.7,
                shadows: const [Shadow(blurRadius: 10, color: Colors.black54)],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class MosqueTile extends StatelessWidget {
  const MosqueTile({required this.mosque, required this.onOpen, super.key});
  final ValueChanged<Mosque> onOpen;
  final Mosque mosque;
  @override
  Widget build(BuildContext context) {
    final title = _placeTitle(mosque);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => onOpen(mosque),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Hero(
              tag: 'place-${mosque.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  _art(mosque),
                  height: 78,
                  width: 88,
                  cacheWidth: (88 * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      letterSpacing: -.35,
                      color: Color(0xff152f2a),
                    ),
                  ),
                  if (mosque.distanceLabel case final distance?)
                    Text(
                      distance,
                      style: const TextStyle(
                        color: pine,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 5),
                  Text(
                    title != mosque.name
                        ? '${mosque.city}  ·  Démo'
                        : mosque.address ?? mosque.city,
                    style: const TextStyle(
                      fontSize: 14,
                      letterSpacing: 0,
                      color: Color(0xff586b64),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _pine),
          ],
        ),
      ),
    );
  }
}
