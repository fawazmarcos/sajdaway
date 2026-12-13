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
    if (response.statusCode >= 500 || response.statusCode == 429) {
      throw http.ClientException('Service temporairement indisponible');
    }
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
  Future<void>? _pending;
  _Detail? _detail;
  bool _failed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() =>
      _pending ??= _load().whenComplete(() => _pending = null);

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.api.detail(widget.mosque);
      if (!mounted) return;
      setState(() {
        _detail = data;
        _failed = false;
      });
      if (data == null) widget.onRemoved();
    } catch (error) {
      if (error is! Exception && error is! TypeError) rethrow;
      if (mounted) {
        final temporary =
            error is http.ClientException ||
            error is TimeoutException ||
            error is SocketException;
        setState(() {
          _failed = true;
          if (!temporary) _detail = null;
        });
        if (_detail != null) {
          _feedback(
            context,
            'Actualisation impossible. Vous consultez la dernière fiche chargée.',
            attention: true,
          );
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_detail case final detail?) {
      return _PublishedPlace(
        mosque: detail.mosque,
        photos: detail.photos,
        api: widget.api,
        onRefresh: _refresh,
      );
    }
    final place = widget.mosque;
    if (_loading && !_failed) return _PlacePreview(place);
    return _PlaceUnavailable(
      place: place,
      removed: !_failed,
      retrying: _loading,
      retry: _refresh,
    );
  }
}

class _PlaceUnavailable extends StatelessWidget {
  const _PlaceUnavailable({
    required this.place,
    required this.removed,
    required this.retrying,
    required this.retry,
  });

  final Mosque place;
  final bool removed, retrying;
  final Future<void> Function() retry;

  @override
  Widget build(BuildContext context) {
    final location = [
      place.city,
      place.country,
    ].where((v) => v.isNotEmpty).join(' · ');
    final demo = _placeTitle(place) != place.name;
    return Scaffold(
      appBar: const SectionBar('Fiche du lieu'),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: retry,
          color: pine,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              if (!removed) ...[
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: demo
                          ? Image.asset(
                              _art(place),
                              width: 76,
                              height: 84,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            )
                          : const ColoredBox(
                              color: Color(0xffe4eee6),
                              child: SizedBox(
                                width: 76,
                                height: 84,
                                child: Icon(
                                  Icons.mosque_outlined,
                                  color: pine,
                                  size: 32,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _placeTitle(place),
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                              color: pine,
                            ),
                          ),
                          if (location.isNotEmpty)
                            Text(
                              location,
                              style: const TextStyle(color: Color(0xff526961)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(height: 1),
              ],
              const SizedBox(height: 32),
              Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xffedf1e9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Icon(
                      removed
                          ? Icons.location_off_outlined
                          : Icons.cloud_off_outlined,
                      color: pine,
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                removed
                    ? 'Fiche indisponible'
                    : 'Les détails sont indisponibles',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: pine,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                removed
                    ? 'Ce lieu ne figure plus dans les résultats publics.'
                    : 'SajdaWay n’a pas pu récupérer la fiche. Vous pouvez relancer le chargement.',
                style: const TextStyle(height: 1.45, color: Color(0xff496057)),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: removed
                    ? FilledButton.icon(
                        icon: const Icon(Icons.search),
                        label: const Text('Retour à la recherche'),
                        onPressed: () => Navigator.pop(context),
                      )
                    : FilledButton.icon(
                        onPressed: retrying ? null : retry,
                        icon: retrying
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                        label: Text(retrying ? 'Chargement…' : 'Réessayer'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
