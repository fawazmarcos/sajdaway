part of 'main.dart';

typedef _Detail = ({Mosque mosque, List<int> photos});

extension _PlaceApi on MosqueApi {
  Future<_Detail?> detail(Mosque previous) async {
    final response = await _client
        .get(
          Uri.parse('${MosqueApi.baseUrl}/mosques/${previous.id}'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 404 || response.statusCode == 410) return null;
    if (response.statusCode != 200) throw const FormatException();
    final data =
        jsonDecode(utf8.decode(response.bodyBytes))['data']
            as Map<String, dynamic>;
    final current = Mosque.fromJson(data);
    final point = current.position;
    if (current.id != previous.id ||
        current.name.trim().isEmpty ||
        !point.latitude.isFinite ||
        !point.longitude.isFinite ||
        point.latitude.abs() > 90 ||
        point.longitude.abs() > 180) {
      throw const FormatException();
    }
    final ids = data['photo_ids'];
    final photos = ids is List
        ? ids.whereType<int>().where((id) => id > 0).toSet().take(5).toList()
        : <int>[];
    // The detail endpoint has no GPS origin. A moved entrance invalidates the old distance.
    if (point == previous.position) data['distance_km'] = previous.distanceKm;
    return (mosque: Mosque.fromJson(data), photos: photos);
  }

  Future<Uint8List> photo(int mosque, int photo) async {
    final response = await _client
        .get(
          Uri.parse('${MosqueApi.baseUrl}/mosques/$mosque/photos/$photo'),
          headers: {'Accept': 'image/jpeg'},
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 ||
        response.headers['content-type']?.split(';').first != 'image/jpeg' ||
        response.bodyBytes.isEmpty) {
      throw const FormatException();
    }
    return response.bodyBytes;
  }
}

class MosqueDetailsPage extends StatefulWidget {
  const MosqueDetailsPage({
    required this.mosque,
    required this.api,
    required this.onRemoved,
    super.key,
  });
  final Mosque mosque;
  final MosqueApi api;
  final VoidCallback onRemoved;
  @override
  State<MosqueDetailsPage> createState() => _MosqueDetailsPageState();
}

class _MosqueDetailsPageState extends State<MosqueDetailsPage> {
  Future<_Detail?>? _request;
  Future<_Detail?> _load() async {
    final detail = await widget.api.detail(widget.mosque);
    if (mounted && detail == null) widget.onRemoved();
    return detail;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Detail?>(
    future: _request ??= _load(),
    builder: (context, snapshot) {
      final waiting = snapshot.connectionState != ConnectionState.done;
      final failed = snapshot.hasError;
      final detail = snapshot.data;
      if (!waiting && detail != null) {
        return _PublishedPlace(
          mosque: detail.mosque,
          photos: detail.photos,
          api: widget.api,
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('SajdaWay')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (waiting)
                  const CircularProgressIndicator(
                    semanticsLabel: 'Actualisation de la fiche',
                  )
                else
                  Icon(
                    failed
                        ? Icons.cloud_off_outlined
                        : Icons.location_off_outlined,
                    size: 46,
                    color: pine,
                  ),
                gap,
                Text(
                  waiting
                      ? 'Actualisation de la fiche…'
                      : failed
                      ? 'Fiche non chargée'
                      : 'Fiche indisponible',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 24,
                    color: pine,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!waiting) ...[
                  gap,
                  Text(
                    failed
                        ? 'Impossible de charger les informations à jour. Réessayez dans un instant.'
                        : 'Ce lieu ne figure plus dans les résultats publics.',
                    textAlign: TextAlign.center,
                  ),
                  gap,
                  if (failed)
                    FilledButton.icon(
                      onPressed: () => setState(() {
                        _request = null;
                      }),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Retour à la recherche'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
