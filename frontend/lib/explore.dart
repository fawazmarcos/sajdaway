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
  late Future<List<Mosque>> _results;

  Future<List<Mosque>> _load(String query) =>
      (widget.loadMosques?.call(query) ??
              MosqueApi(
                client: _client,
              ).list(city: 'Cotonou', search: query, nearby: _area))
          .timeout(const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    _results = _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  void _submit(String value, {bool refresh = false}) {
    _debounce?.cancel();
    final query = value.trim();
    if (!refresh && query == _query) return;
    setState(() {
      _query = query;
      // A fast failure may precede the next frame. FutureBuilder still receives it.
      _results = _load(query)..ignore();
    });
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _submit(value));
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
                    if (MediaQuery.sizeOf(context).height > 650) const _Cover(),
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
                          onChanged: _onChanged,
                          onSubmitted: _submit,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            filled: false,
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
                      child: _NearbyControl(
                        area: _area,
                        locate: widget.locate,
                        onChange: (area) {
                          _area = area;
                          _submit(_search.text, refresh: true);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FutureBuilder<List<Mosque>>(
              future: _results,
              builder: (context, snapshot) {
                final items = snapshot.connectionState == ConnectionState.done
                    ? snapshot.data ?? const <Mosque>[]
                    : const <Mosque>[];
                final waiting =
                    snapshot.connectionState != ConnectionState.done;
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _area != null
                                  ? 'Les plus proches'
                                  : _query.isEmpty
                                  ? 'Explorer Cotonou'
                                  : 'Résultats',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.6,
                                color: _pine,
                              ),
                            ),
                          ),
                          if (items.isNotEmpty)
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _showMap = !_showMap),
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
                        child: waiting
                            ? const LinearProgressIndicator(
                                semanticsLabel: 'Chargement des mosquées',
                              )
                            : null,
                      ),
                      if (waiting && items.isEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 22),
                          child: Text('Recherche des lieux de prière…'),
                        ),
                      ],
                      if (snapshot.hasError && !waiting)
                        _ErrorState(
                          onRetry: () => _submit(_search.text, refresh: true),
                        )
                      else if (items.isEmpty && !waiting)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _area == null
                                    ? 'Aucune mosquée trouvée.'
                                    : 'Aucune mosquée de Cotonou dans ce rayon. Modifiez le rayon ou revenez à la recherche sans GPS.',
                              ),
                              if (_query.isNotEmpty)
                                TextButton(
                                  onPressed: () {
                                    _search.clear();
                                    _submit('');
                                  },
                                  child: Text(
                                    _area == null
                                        ? 'Afficher toutes les mosquées'
                                        : 'Effacer le filtre',
                                  ),
                                ),
                            ],
                          ),
                        )
                      else ...[
                        if (_showMap && items.isNotEmpty) ...[
                          _MosqueMap(
                            mosques: items,
                            origin: _area?.center,
                            height: 320,
                            openDetails: true,
                          ),
                          const SizedBox(height: 12),
                        ] else
                          for (final mosque in items)
                            MosqueTile(mosque: mosque),
                      ],
                    ],
                  ),
                );
              },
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
                label: const Text('Proposer une mosquée'),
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
          const Text('Impossible de charger les mosquées.'),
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
  const _Cover();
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
            const Text(
              'COTONOU  •  BÉNIN',
              style: TextStyle(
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
  const MosqueTile({required this.mosque, super.key});
  final Mosque mosque;
  @override
  Widget build(BuildContext context) {
    final title = _placeTitle(mosque);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        FocusScope.of(context).unfocus();
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => MosqueDetailsPage(mosque: mosque),
          ),
        );
      },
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
                        ? 'Cotonou  ·  Démo'
                        : mosque.address ?? 'Cotonou',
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
