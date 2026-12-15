part of 'main.dart';

typedef City = ({String name, String country});
typedef DirectoryQuery = ({
  City? city,
  String text,
  Nearby? nearby,
  LatLngBounds? bounds,
});
typedef DirectoryPage = ({List<Mosque> items, String? next});

extension DirectoryApi on MosqueApi {
  Future<List<City>> cities(String prefix) async {
    final response = await _client
        .get(
          Uri.parse(
            '${MosqueApi.baseUrl}/mosques/cities',
          ).replace(queryParameters: {'search': prefix}),
        )
        .timeout(const Duration(seconds: 12));
    final json = _directoryResponse(response);
    return [
      for (final city in json['data'] as List)
        if (city case {
          'city': final String name,
          'country': final String country,
        })
          (name: name, country: country),
    ];
  }

  Future<DirectoryPage> searchPage(
    DirectoryQuery query,
    String? cursor, {
    Set<PrayerFeature> prayer = const {},
  }) async {
    final nearby = query.nearby;
    final bounds = query.bounds;
    final city = query.city;
    final params = <String, String>{
      for (final feature in prayer) feature.code: "1",
      if (city != null && bounds == null && nearby == null) ...{
        'city': city.name,
        'country': city.country,
      },
      if (query.text.isNotEmpty) 'search': query.text,
      'cursor': ?cursor,
    };
    double wrap(double longitude) => (longitude + 180) % 360 - 180;
    final url = '${MosqueApi.baseUrl}/mosques';
    final response = nearby == null && bounds == null
        ? await _client.get(
            Uri.parse(url).replace(queryParameters: params),
            headers: {'Accept': 'application/json'},
          )
        : await _client.post(
            Uri.parse('$url/${bounds == null ? 'nearby' : 'area'}'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              ...params,
              if (nearby != null) ...{
                'latitude': nearby.center.latitude,
                'longitude': nearby.center.longitude,
                'radius_km': nearby.radius,
              },
              if (bounds != null) ...{
                'north': bounds.north,
                'south': bounds.south,
                'west': bounds.longitudeWidth >= 360
                    ? -180
                    : wrap(bounds.longitudeCenter - bounds.longitudeWidth / 2),
                'east': bounds.longitudeWidth >= 360
                    ? 180
                    : wrap(bounds.longitudeCenter + bounds.longitudeWidth / 2),
              },
            }),
          );
    final body = _directoryResponse(response);
    final next = body['meta']?['next_cursor'];
    if (next != null && (next is! String || next.isEmpty || next == cursor)) {
      throw const FormatException();
    }
    return (
      items: (body['data'] as List)
          .map((r) => Mosque.fromJson(r as Map<String, dynamic>))
          .toList(),
      next: next as String?,
    );
  }

  Map<String, dynamic> _directoryResponse(http.Response response) {
    if (response.statusCode == 429) {
      throw const FormFailure('Trop de recherches. Réessayez dans une minute.');
    }
    if (response.statusCode != 200) {
      throw const FormFailure(
        'Recherche indisponible. Vérifiez votre connexion.',
      );
    }
    final result = jsonDecode(utf8.decode(response.bodyBytes));
    if (result is! Map<String, dynamic> || result['data'] is! List) {
      throw const FormatException();
    }
    return result;
  }
}

class DirectoryResults extends ChangeNotifier {
  DirectoryResults(this.fetch);
  final Future<DirectoryPage> Function(DirectoryQuery, String?) fetch;
  var _items = <Mosque>[];
  final _ids = <int>{};
  List<Mosque> get items => _items;
  int _generation = 0;
  late DirectoryQuery _query;
  String? _next;
  bool get hasMore => _next != null;
  bool loading = false;
  bool refreshFailed = false;
  String? error;

  // Invalidate in-flight requests as soon as the text changes, before debounce.
  void _reset() {
    _generation++;
    _next = null;
    _items = <Mosque>[];
    _ids.clear();
    loading = true;
    refreshFailed = false;
    error = null;
  }

  void clear() {
    _reset();
    loading = false;
    notifyListeners();
  }

  void invalidate() {
    _reset();
    notifyListeners();
  }

  Future<void> replace(DirectoryQuery query) {
    _query = query;
    _reset();
    return _load();
  }

  void remove(int id) {
    if (!_items.any((place) => place.id == id)) return;
    _items = _items.where((place) => place.id != id).toList();
    notifyListeners();
    if (_items.isEmpty && hasMore) more();
  }

  void more() {
    if (!loading && hasMore) unawaited(_load());
  }

  Future<void> refresh() {
    _generation++;
    return _load(restart: true);
  }

  Future<void> _load({bool restart = false}) async {
    final generation = _generation;
    loading = true;
    refreshFailed = false;
    error = null;
    notifyListeners();
    try {
      final page = await fetch(
        _query,
        restart ? null : _next,
      ).timeout(const Duration(seconds: 12));
      if (generation != _generation) return;
      if (restart) {
        _ids.clear();
        _items = [];
      }
      _items = [..._items, ...page.items.where((item) => _ids.add(item.id))];
      _next = page.next;
    } on Object catch (e) {
      if (generation == _generation) {
        refreshFailed = restart;
        error = e is FormFailure
            ? e.message
            : 'Impossible de charger les mosquées.';
      }
    } finally {
      if (generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
