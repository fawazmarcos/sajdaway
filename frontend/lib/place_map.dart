part of 'main.dart';

class _MosqueMap extends StatelessWidget {
  const _MosqueMap({
    required this.mosques,
    required this.height,
    this.openDetails = false,
    this.origin,
  });

  final List<Mosque> mosques;
  final double height;
  final bool openDetails;
  final LatLng? origin;

  @override
  Widget build(BuildContext context) {
    final points = <LatLng>{
      ?origin,
      for (final mosque in mosques) mosque.position,
    }.toList();
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          key: ValueKey(Object.hashAll(points)),
          options: MapOptions(
            initialCameraFit: points.length > 1
                ? CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.all(44),
                    maxZoom: 16,
                  )
                : null,
            initialCenter: points.length == 1
                ? mosques.first.position
                : const LatLng(6.37, 2.42),
            initialZoom: mosques.length == 1 ? 16 : 12,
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
                for (final mosque in mosques)
                  Marker(
                    point: mosque.position,
                    width: 48,
                    height: 48,
                    child: Material(
                      color: scheme.primary,
                      shape: const CircleBorder(
                        side: BorderSide(color: Colors.white, width: 2),
                      ),
                      elevation: 3,
                      child: !openDetails
                          ? Icon(Icons.mosque_outlined, color: scheme.onPrimary)
                          : IconButton(
                              tooltip: [
                                _placeTitle(mosque),
                                ?mosque.distanceLabel,
                              ].join(' · '),
                              color: scheme.onPrimary,
                              icon: const Icon(Icons.mosque_outlined),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      MosqueDetailsPage(mosque: mosque),
                                ),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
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
