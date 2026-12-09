part of 'main.dart';

class _MosqueMap extends StatelessWidget {
  const _MosqueMap({
    required this.mosques,
    required this.height,
    this.openDetails = false,
    this.origin,
    this.window,
    this.onMove,
  });

  final List<Mosque> mosques;
  final double height;
  final bool openDetails;
  final LatLng? origin;
  final MapCamera? window;
  final ValueChanged<MapCamera>? onMove;

  @override
  Widget build(BuildContext context) {
    final points = <LatLng>{
      ?origin,
      for (final mosque in mosques) mosque.position,
    }.toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          key: ValueKey(window == null ? Object.hashAll(points) : null),
          options: MapOptions(
            onPositionChanged: (camera, gesture) {
              if (gesture) onMove?.call(camera);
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
                (points.length == 1
                    ? mosques.first.position
                    : const LatLng(6.37, 2.42)),
            initialZoom: window?.zoom ?? (mosques.length == 1 ? 16 : 12),
            backgroundColor: const Color(0xFFE8EEE5),
            interactionOptions: InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.sajdaway.app',
            ),
            MarkerLayer(
              markers: [
                if (origin != null)
                  Marker(
                    point: origin!,
                    child: const Tooltip(
                      message: 'Votre position',
                      child: DecoratedBox(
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
            _PlaceMarkers(mosques: mosques, openDetails: openDetails),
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
  }
}

class _SearchMap extends StatefulWidget {
  const _SearchMap({
    required this.mosques,
    required this.origin,
    required this.window,
    required this.onSearch,
  });
  final List<Mosque> mosques;
  final LatLng? origin;
  final MapCamera? window;
  final ValueChanged<MapCamera> onSearch;
  @override
  State<_SearchMap> createState() => _SearchMapState();
}

class _SearchMapState extends State<_SearchMap> {
  MapCamera? _pending;
  @override
  void didUpdateWidget(_SearchMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.window != widget.window ||
        oldWidget.mosques.length != widget.mosques.length &&
            widget.window == null) {
      _pending = null;
    }
  }

  void _move(MapCamera camera) {
    final changed = _pending == null;
    _pending = camera;
    if (changed) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      _MosqueMap(
        mosques: widget.mosques,
        origin: widget.origin,
        window: widget.window,
        onMove: _move,
        height: 320,
        openDetails: true,
      ),
      if (_pending != null)
        Padding(
          padding: const EdgeInsets.all(10),
          child: FilledButton.tonalIcon(
            onPressed: () {
              final camera = _pending!;
              setState(() => _pending = null);
              widget.onSearch(camera);
            },
            icon: const Icon(Icons.search),
            label: const Text('Rechercher dans cette zone'),
          ),
        ),
    ],
  );
}
