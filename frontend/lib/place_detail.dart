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
    if (_loading) return _PlacePreview(place);
    final unavailable = !_failed;
    return Scaffold(
      appBar: const SectionBar('Fiche du lieu'),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: pine,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: pine,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.mosque_outlined,
                      color: Color(0xffffdc99),
                      size: 32,
                    ),
                    gap,
                    Text(
                      unavailable ? 'Lieu retiré' : _placeTitle(place),
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 28,
                      ),
                    ),
                    if (!unavailable)
                      Text(
                        [
                          place.city,
                          place.country,
                        ].where((v) => v.isNotEmpty).join(' · '),
                        style: const TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _failed ? 'Fiche non chargée' : 'Fiche indisponible',
                style: const TextStyle(
                  fontSize: 22,
                  fontFamily: 'Georgia',
                  color: pine,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ...[
                const SizedBox(height: 8),
                Text(
                  _failed
                      ? 'Vérifiez votre connexion, puis tirez vers le bas ou réessayez.'
                      : 'Ce lieu ne figure plus dans les résultats publics.',
                ),
                gap,
                if (_failed)
                  FilledButton.icon(
                    onPressed: _refresh,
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
  }
}
