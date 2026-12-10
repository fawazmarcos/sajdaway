part of 'main.dart';

class _EntranceMap extends StatefulWidget {
  const _EntranceMap({
    required this.controller,
    required this.point,
    required this.confirmed,
    required this.onTap,
    this.initialCenter,
  });
  final MapController controller;
  final LatLng? point;
  final bool confirmed;
  final ValueChanged<LatLng> onTap;
  final LatLng? initialCenter;
  @override
  State<_EntranceMap> createState() => _EntranceMapState();
}

class _EntranceMapState extends State<_EntranceMap> {
  bool _failed = false;
  int _attempt = 0;
  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    final point = widget.point;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  ignoring: widget.confirmed,
                  child: FlutterMap(
                    mapController: widget.controller,
                    options: MapOptions(
                      initialCenter:
                          point ?? widget.initialCenter ?? const LatLng(0, 0),
                      initialZoom: point != null
                          ? 17
                          : widget.initialCenter != null
                          ? 14
                          : 2,
                      interactionOptions: InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onTap: (_, value) => widget.onTap(value),
                    ),
                    children: [
                      TileLayer(
                        key: ValueKey(attempt),
                        evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                        errorTileCallback: (_, _, _) {
                          if (mounted && attempt == _attempt && !_failed) {
                            setState(() => _failed = true);
                          }
                        },
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.sajdaway.app',
                      ),
                      if (point case final position?)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: position,
                              width: 44,
                              height: 44,
                              alignment: Alignment.topCenter,
                              child: Icon(
                                Icons.location_on,
                                size: 44,
                                color: pine,
                                semanticLabel: widget.confirmed
                                    ? 'Entrée confirmée'
                                    : 'Entrée à confirmer',
                                shadows: const [
                                  Shadow(color: Colors.white, blurRadius: 5),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Material(
                    color: Colors.white,
                    child: InkWell(
                      onTap: () => launchUrl(
                        Uri.https('www.openstreetmap.org', '/copyright'),
                      ),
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
        if (_failed)
          TextButton.icon(
            onPressed: () => setState(() {
              _attempt++;
              _failed = false;
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Carte incomplète. Recharger le fond de carte'),
          ),
      ],
    );
  }
}
