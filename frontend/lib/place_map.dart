part of 'main.dart';

class _MosqueMap extends StatefulWidget {
  const _MosqueMap({
    super.key,
    this.onExpand,
    this.expanded = false,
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

  final bool expanded;
  final VoidCallback? onExpand;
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

  void _zoom(int step) {
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + step).clamp(1.0, 19.0));
  }

  Widget _control(String label, IconData icon, VoidCallback action) =>
      IconButton(
        tooltip: label,
        icon: Icon(icon, size: 21, color: pine),
        onPressed: action,
      );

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

    final map = ClipRRect(
      borderRadius: BorderRadius.circular(widget.expanded ? 0 : 24),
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
            maxZoom: 19,
            initialZoom: window?.zoom ?? (mosques.length == 1 ? 16 : 12),
            backgroundColor: const Color(0xFFE8EEE5),
            interactionOptions: InteractionOptions(
              flags: widget.onExpand == null
                  ? InteractiveFlag.all & ~InteractiveFlag.rotate
                  : InteractiveFlag.all,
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
            _PlaceMarkers(mosques: mosques, onOpen: widget.onOpen),
            if (widget.onExpand != null) ...[
              Positioned(
                left: 8,
                top: 8,
                child: _MapTools(
                  children: [
                    _control('Zoom avant', Icons.add, () => _zoom(1)),
                    _control('Zoom arrière', Icons.remove, () => _zoom(-1)),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: _MapTools(
                  children: [
                    _control(
                      widget.expanded
                          ? 'Réduire la carte'
                          : 'Agrandir la carte',
                      widget.expanded
                          ? Icons.fullscreen_exit
                          : Icons.fullscreen,
                      widget.onExpand!,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 8,
                bottom: 32,
                child: _MapTools(
                  children: [
                    _control(
                      'Tourner la carte',
                      Icons.rotate_right,
                      () => _controller.rotate(
                        (_controller.camera.rotation + 45) % 360,
                      ),
                    ),
                    _control(
                      'Nord en haut',
                      Icons.north,
                      () => _controller.rotate(0),
                    ),
                    _control(
                      'Voir tout le trajet',
                      Icons.fit_screen_outlined,
                      () {
                        setState(() => _pan = true);
                        if (points.length > 1) {
                          _controller.fitCamera(
                            CameraFit.coordinates(
                              coordinates: points,
                              padding: const EdgeInsets.all(50),
                              maxZoom: 17,
                            ),
                          );
                        } else if (points.isNotEmpty) {
                          _controller.move(points.first, 16);
                        }
                      },
                    ),
                    _control(
                      widget.livePosition != null
                          ? 'Recentrer sur ma position'
                          : origin != null
                          ? 'Recentrer sur le départ'
                          : 'Recentrer sur l’entrée',
                      Icons.my_location,
                      () {
                        setState(() => _pan = false);
                        _controller.move(
                          widget.livePosition ??
                              origin ??
                              mosques.first.position,
                          16,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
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
    );
    return Column(
      children: [
        if (widget.expanded) Expanded(child: map) else map,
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

class _MapTools extends StatelessWidget {
  const _MapTools({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Material(
    elevation: 2,
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: Row(mainAxisSize: MainAxisSize.min, children: children),
  );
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
