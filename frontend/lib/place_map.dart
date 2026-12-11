part of 'main.dart';

class _MosqueMap extends StatefulWidget {
  const _MosqueMap({
    required this.mosques,
    required this.height,
    this.onOpen,
    this.origin,
    this.route = const [],
    this.livePosition,
    this.onSelect,
    this.window,
    this.onMove,
  });

  final List<Mosque> mosques;
  final double height;
  final ValueChanged<Mosque>? onOpen;
  final LatLng? livePosition;
  final List<LatLng> route;
  final ValueChanged<LatLng>? onSelect;
  final LatLng? origin;
  final MapCamera? window;
  final ValueChanged<MapCamera>? onMove;

  @override
  State<_MosqueMap> createState() => _MosqueMapState();
}

class _MosqueMapState extends State<_MosqueMap> {
  final _controller = MapController();
  bool _tilesFailed = false;
  bool _pan = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_MosqueMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.livePosition == null) _pan = false;
    if (!_pan &&
        widget.livePosition != null &&
        widget.livePosition != oldWidget.livePosition) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_pan && widget.livePosition != null) {
          _controller.move(
            widget.livePosition!,
            oldWidget.livePosition == null ? 16 : _controller.camera.zoom,
          );
        }
      });
    }
  }

  int _attempt = 0;
  void _tileFailure(int attempt) {
    if (!mounted || attempt != _attempt || _tilesFailed) return;
    setState(() => _tilesFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final mosques = widget.mosques;
    final origin = widget.origin;
    final window = widget.window;
    final attempt = _attempt;

    final points = <LatLng>{
      ?origin,
      ...widget.route,
      for (final mosque in mosques) mosque.position,
    }.toList();

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: widget.height,
            child: FlutterMap(
              key: ValueKey(window == null ? Object.hashAll(points) : null),
              mapController: _controller,
              options: MapOptions(
                onTap: (_, point) => widget.onSelect?.call(point),
                onPositionChanged: (camera, gesture) {
                  if (gesture) {
                    if (widget.livePosition != null && !_pan) {
                      setState(() => _pan = true);
                    }
                    widget.onMove?.call(camera);
                  }
                },
                initialCameraFit: window == null && points.length > 1
                    ? CameraFit.coordinates(
                        coordinates: points,
                        padding: const EdgeInsets.all(44),
                        maxZoom: 16,
                      )
                    : null,
                initialCenter:
                    window?.center ??
                    (points.length == 1 ? points.first : const LatLng(0, 0)),
                initialZoom: window?.zoom ?? (mosques.length == 1 ? 16 : 12),
                backgroundColor: const Color(0xFFE8EEE5),
                interactionOptions: InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  key: ValueKey(attempt),
                  evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  errorTileCallback: (_, _, _) => _tileFailure(attempt),
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sajdaway.app',
                ),
                if (widget.route.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: widget.route,
                        color: pine,
                        strokeWidth: 5,
                        borderColor: Colors.white,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (widget.livePosition != null || origin != null)
                      Marker(
                        point: widget.livePosition ?? origin!,
                        child: Tooltip(
                          message:
                              widget.livePosition == null &&
                                  (widget.onSelect != null ||
                                      widget.route.isNotEmpty)
                              ? 'Départ'
                              : 'Votre position',
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0x33235ed3),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.my_location_rounded,
                                color: Color(0xff174fb5),
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_pan && widget.livePosition != null)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: IconButton.filledTonal(
                      tooltip: 'Recentrer sur ma position',
                      icon: const Icon(Icons.my_location),
                      onPressed: () {
                        setState(() => _pan = false);
                        _controller.move(widget.livePosition!, 16);
                      },
                    ),
                  ),
                _PlaceMarkers(mosques: mosques, onOpen: widget.onOpen),
                Positioned(
                  right: 5,
                  bottom: 5,
                  child: Material(
                    color: const Color(0xFFFFFBF3),
                    borderRadius: BorderRadius.circular(6),
                    child: InkWell(
                      onTap: () async {
                        await launchUrl(
                          Uri.https('www.openstreetmap.org', '/copyright'),
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Text(
                          '© OpenStreetMap',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_tilesFailed)
          Semantics(
            liveRegion: true,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _tilesFailed = false;
                _attempt++;
              }),
              icon: const Icon(Icons.refresh),
              label: const Text(
                'Carte incomplète. Recharger le fond de carte',
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchMap extends StatelessWidget {
  const _SearchMap({
    required this.mosques,
    required this.origin,
    required this.window,
    required this.onSearch,
    required this.draft,
    required this.onOpen,
  });
  final List<Mosque> mosques;
  final LatLng? origin;
  final MapCamera? window;
  final ValueChanged<MapCamera> onSearch;
  final ValueChanged<Mosque> onOpen;
  final ValueNotifier<MapCamera?> draft;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      _MosqueMap(
        mosques: mosques,
        origin: origin,
        window: draft.value ?? window,
        onMove: (camera) => draft.value = camera,
        height: 320,
        onOpen: onOpen,
      ),
      ValueListenableBuilder(
        valueListenable: draft,
        builder: (context, camera, _) => camera == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.all(10),
                child: FilledButton.tonalIcon(
                  onPressed: () => onSearch(camera),
                  icon: const Icon(Icons.search),
                  label: const Text('Rechercher dans cette zone'),
                ),
              ),
      ),
    ],
  );
}
