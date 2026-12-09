part of 'main.dart';

class _PlaceMarkers extends StatefulWidget {
  const _PlaceMarkers({required this.mosques, required this.openDetails});
  final List<Mosque> mosques;
  final bool openDetails;
  @override
  State<_PlaceMarkers> createState() => _PlaceMarkersState();
}

class _PlaceMarkersState extends State<_PlaceMarkers> {
  double? _zoom;
  List<List<Mosque>> _groups = [];

  @override
  void didUpdateWidget(_PlaceMarkers oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mosques != widget.mosques) _zoom = null;
  }

  // World pixels remain stable during a pan. Only compare adjacent grid cells.
  List<List<Mosque>> _group(MapCamera camera) {
    const gap = 52.0;
    final cells = <(int, int), List<({Offset anchor, List<Mosque> members})>>{};
    final groups = <List<Mosque>>[];
    for (final place in widget.mosques) {
      final pixel = camera.projectAtZoom(place.position);
      final x = (pixel.dx / gap).floor(), y = (pixel.dy / gap).floor();
      List<Mosque>? match;
      for (var i = x - 1; i <= x + 1 && match == null; i++) {
        for (var j = y - 1; j <= y + 1 && match == null; j++) {
          final candidates = cells[(i, j)];
          if (candidates == null) continue;
          for (final group in candidates) {
            if ((pixel - group.anchor).distanceSquared < gap * gap) {
              match = group.members;
              break;
            }
          }
        }
      }
      if (match != null) {
        match.add(place);
        continue;
      }
      final members = [place];
      groups.add(members);
      (cells[(x, y)] ??= []).add((anchor: pixel, members: members));
    }
    return groups;
  }

  Future<void> _open(List<Mosque> group) async {
    final place = group.length == 1
        ? group.first
        : await showModalBottomSheet<Mosque>(
            context: context,
            showDragHandle: true,
            useSafeArea: true,
            builder: (sheet) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${group.length} mosquées proches',
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontWeight: FontWeight.bold,
                    fontSize: 21,
                    color: pine,
                  ),
                ),
                gap,
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: group.length,
                    itemBuilder: (_, i) {
                      final place = group[i];
                      return ListTile(
                        leading: const Icon(Icons.mosque_outlined, color: pine),
                        title: Text(_placeTitle(place)),
                        subtitle: Text(
                          [
                            place.address ?? place.city,
                            ?place.distanceLabel,
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pop(sheet, place),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
    if (!mounted || place == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => MosqueDetailsPage(mosque: place)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    if (camera.zoom != _zoom) {
      _zoom = camera.zoom;
      _groups = _group(camera);
    }
    return MarkerLayer(
      markers: [
        for (final group in _groups)
          Marker(
            point: group.first.position,
            width: 48,
            height: 48,
            child: Material(
              color: pine,
              shape: const CircleBorder(
                side: BorderSide(color: Colors.white, width: 2),
              ),
              elevation: 3,
              child: !widget.openDetails
                  ? const Icon(Icons.mosque_outlined, color: Colors.white)
                  : IconButton(
                      tooltip: group.length == 1
                          ? [
                              _placeTitle(group.first),
                              ?group.first.distanceLabel,
                            ].join(' · ')
                          : 'Voir les ${group.length} mosquées',
                      onPressed: () => _open(group),
                      icon: group.length == 1
                          ? const Icon(
                              Icons.mosque_outlined,
                              color: Colors.white,
                            )
                          : FittedBox(
                              child: Text(
                                '${group.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                    ),
            ),
          ),
      ],
    );
  }
}
