part of 'main.dart';

class MosqueSearchPage extends StatefulWidget {
  const MosqueSearchPage({
    this.loadMosques,
    this.client,
    this.locate = _currentFix,
    super.key,
  });

  final Future<List<Mosque>> Function(String query)? loadMosques;
  final Future<LocationFix> Function() locate;
  final http.Client? client;

  @override
  State<MosqueSearchPage> createState() => _MosqueSearchPageState();
}

class _MosqueSearchPageState extends State<MosqueSearchPage> {
  final _search = TextEditingController();
  late final _client = widget.client ?? http.Client();
  Nearby? _area;
  Timer? _debounce;
  bool _showMap = false;
  String _query = '';
  City _city = pilotCity;
  int _cityVersion = 0;
  MapCamera? _window;
  final _draftWindow = ValueNotifier<MapCamera?>(null);
  late final _api = MosqueApi(client: _client);
  late final _results = DirectoryResults((query, cursor) async {
    if (widget.loadMosques case final load?) {
      return (items: await load(query.text), next: null);
    }
    return _api.searchPage(query, cursor);
  });

  void _openPlace(Mosque mosque) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MosqueDetailsPage(
          mosque: mosque,
          api: _api,
          onRemoved: () {
            if (mounted) _results.remove(mosque.id);
          },
        ),
      ),
    );
  }

  void _load() {
    _draftWindow.value = null;
    _results.replace((
      city: _city,
      text: _query,
      nearby: _area,
      bounds: _window?.visibleBounds,
    ));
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
    _cityVersion++;
    _city = city;
    _window = null;
    _area = null;
    _search.clear();
    _submit('', refresh: true);
  }

  void _searchWindow(MapCamera camera) {
    _window = camera;
    _area = null;
    _submit(_search.text, refresh: true);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _draftWindow.dispose();
    _results.dispose();
    _search.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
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
    final waiting = _results.loading;
    final error = _results.error;
    final title = _window != null
        ? 'Dans cette zone'
        : _area != null
        ? 'Les plus proches'
        : _query.isEmpty
        ? 'Explorer ${_city.name}'
        : 'Résultats';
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
                SizedBox(
                  height: 3,
                  child: waiting && items.isEmpty
                      ? const LinearProgressIndicator(
                          semanticsLabel: 'Chargement des mosquées',
                        )
                      : null,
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
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text('Recherche des lieux de prière…'),
                  ),
                if (!waiting && items.isEmpty && error == null) ...[
                  gap,
                  Text(
                    _window != null
                        ? 'Aucune mosquée dans cette zone. Déplacez la carte ou élargissez la vue.'
                        : _area == null
                        ? 'Aucune mosquée trouvée.'
                        : 'Aucune mosquée dans ce rayon. Modifiez le rayon ou revenez à la recherche sans GPS.',
                  ),
                  if (_query.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _search.clear();
                        _submit('');
                      },
                      child: Text(
                        _area == null && _window == null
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
                    onPressed: _results.hasMore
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
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  children: [
                    _Brand(() {
                      if (mounted) _submit(_search.text, refresh: true);
                    }),
                    const SizedBox(height: 10),
                    if (MediaQuery.sizeOf(context).height > 650)
                      _Cover(
                        _window == null
                            ? '${_city.name}  •  ${_city.country}'.toUpperCase()
                            : 'ZONE DE LA CARTE',
                      ),
                    const SizedBox(height: 16),
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: Color(0xffe5e4dc)),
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
                    const SizedBox(height: 8),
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
                                        ? _city.name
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
                              deleteButtonTooltipMessage: 'Revenir à la ville',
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
                              onChange: (area) {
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
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(22, 8, 22, 12),
              child: FilledButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(
                  _city == pilotCity && _window == null
                      ? 'Proposer une mosquée'
                      : 'Proposer une mosquée à Cotonou',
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
  const _Brand(this.refresh);
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.explore_rounded, color: _pine, size: 30),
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
