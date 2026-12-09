part of 'main.dart';

const _reviewMeters = 100;

extension _EntranceApi on MosqueApi {
  // Check the chosen entrance only, never the user's GPS history or draft.
  Future<List<Mosque>> nearbyEntrances(LatLng point) async {
    final response = await _client
        .post(
          Uri.parse('${MosqueApi.baseUrl}/mosques/nearby'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'latitude': point.latitude,
            'longitude': point.longitude,
            'radius_km': _reviewMeters / 1000,
            'per_page': 5,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final body = _directoryResponse(response);
    try {
      return (body['data'] as List)
          .map((row) => Mosque.fromJson(row as Map<String, dynamic>))
          .toList();
    } on TypeError {
      throw const FormatException('Fiche de proximité invalide');
    }
  }
}

class _EntranceReview extends StatelessWidget {
  const _EntranceReview({required this.places, required this.api});
  final List<Mosque> places;
  final MosqueApi api;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Déjà sur SajdaWay ?',
            style: TextStyle(
              color: pine,
              fontFamily: 'Georgia',
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          gap,
          const Text(
            'Voici les fiches les plus proches dans un rayon de $_reviewMeters m. Touchez une fiche pour la vérifier.',
          ),
          gap,
          for (final place in places)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  _art(place),
                  fit: BoxFit.cover,
                  width: 48,
                  height: 48,
                  excludeFromSemantics: true,
                ),
              ),
              title: Text(_placeTitle(place)),
              subtitle: Text(
                [
                  place.address ?? place.city,
                  ?place.distanceLabel,
                  if (_placeTitle(place) != place.name) 'Démo',
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                var withdrawn = false;
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => MosqueDetailsPage(
                      mosque: place,
                      api: api,
                      onRemoved: () => withdrawn = true,
                    ),
                  ),
                );
                if (withdrawn && context.mounted) Navigator.pop(context, false);
              },
            ),
          gap,
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'C’est une autre mosquée',
              textAlign: TextAlign.center,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Revenir au formulaire'),
          ),
        ],
      ),
    ),
  );
}
