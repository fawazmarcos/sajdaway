part of 'main.dart';

class _Walk {
  const _Walk(this.points, this.meters, this.seconds, this.gap);
  final List<LatLng> points;
  final double meters, seconds, gap;

  factory _Walk.decode(String body) {
    final data = jsonDecode(body);
    if (data case {
      'coordinates': final List coords,
      'meters': final num meters,
      'seconds': final num seconds,
      'entrance_gap': final num gap,
    }) {
      final points = [
        for (final c in coords)
          if (c case [
            final num lon,
            final num lat,
          ] when lon.abs() <= 180 && lat.abs() <= 90)
            LatLng(lat.toDouble(), lon.toDouble()),
      ];
      if (points.length == coords.length &&
          points.length >= 2 &&
          meters >= 0 &&
          seconds >= 0 &&
          gap >= 0) {
        return _Walk(
          points,
          meters.toDouble(),
          seconds.toDouble(),
          gap.toDouble(),
        );
      }
    }
    throw const FormatException('Trajet incomplet.');
  }
}

class WalkingRoutePage extends StatefulWidget {
  const WalkingRoutePage({super.key, required this.mosque});
  final Mosque mosque;

  @override
  State<WalkingRoutePage> createState() => _WalkingRoutePageState();
}

class _WalkingRoutePageState extends State<WalkingRoutePage> {
  final _client = http.Client();
  LatLng? _origin;
  _Walk? _walk;
  String? _error;
  bool _busy = false, _manual = false;

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _calculate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final start = _origin ?? (await _currentFix()).point;
      if (!mounted) return;
      setState(() => _origin = start);
      final response = await _client
          .post(
            Uri.parse(
              '${MosqueApi.baseUrl}/mosques/${widget.mosque.id}/walking-route',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'latitude': start.latitude,
              'longitude': start.longitude,
            }),
          )
          .timeout(const Duration(seconds: 14));
      if (!mounted) return;
      if (response.statusCode == 200) {
        setState(() {
          _walk = _Walk.decode(response.body);
          _manual = false;
        });
      } else {
        _error = switch (response.statusCode) {
          422 =>
            'Aucun chemin piéton trouvé. Essayez un départ sur une rue accessible.',
          429 => 'Le calcul est occupé. Réessayez dans un instant.',
          404 => 'Cette fiche est indisponible.',
          _ => 'Service de calcul indisponible. Réessayez plus tard.',
        };
      }
    } on LocationIssue catch (e) {
      _error = e.message;
    } on TimeoutException {
      _error =
          'Le délai est dépassé. Réessayez ou choisissez le départ sur la carte.';
    } on Exception {
      _error =
          'Calcul impossible. Vérifiez la connexion ou choisissez un autre départ.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walk = _walk;
    return Scaffold(
      appBar: AppBar(title: const Text('Itinéraire à pied')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              _placeTitle(widget.mosque),
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: pine,
              ),
            ),
            Text('${widget.mosque.city} · ${widget.mosque.country}'),
            gap,
            _MosqueMap(
              mosques: [widget.mosque],
              height: MediaQuery.sizeOf(context).height * .41,
              origin: _origin,
              route: walk?.points ?? const [],
              onSelect: !_busy && _manual
                  ? (point) => setState(() {
                      _origin = point;
                      _error = null;
                    })
                  : null,
            ),
            gap,
            if (walk != null) ...[
              Text(
                '${walk.meters < 1000 ? "${walk.meters.round()} m" : "${(walk.meters / 1000).toStringAsFixed(2).replaceAll(".", ",")} km"}  ·  ${(walk.seconds / 60).ceil()} min à pied',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: pine,
                ),
              ),
              Text(
                'Durée estimée. Le chemin cartographié arrive à environ ${walk.gap.round()} m du repère de l’entrée.',
              ),
              TextButton(
                onPressed: () =>
                    launchUrl(Uri.https('www.openstreetmap.org', '/fixthemap')),
                child: const Text('Signaler une erreur de cartographie'),
              ),
            ] else ...[
              Text(
                _manual
                    ? 'Touchez la carte pour placer votre point de départ.'
                    : 'Calculez le chemin depuis votre position ou choisissez le départ sur la carte.',
              ),
              const Text(
                'Le service de routage reçoit les deux points pour calculer le trajet.',
                style: TextStyle(color: Color(0xff526a63)),
              ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              gap,
              FilledButton.icon(
                onPressed: _busy || (_manual && _origin == null)
                    ? null
                    : _calculate,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.directions_walk),
                label: Text(
                  _busy
                      ? 'Calcul en cours…'
                      : _origin == null
                      ? 'Depuis ma position'
                      : 'Calculer le trajet',
                ),
              ),
            ],
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _manual = !_manual;
                      _origin = null;
                      _walk = null;
                      _error = null;
                    }),
              child: Text(
                _manual ? 'Utiliser le GPS' : 'Choisir le départ sur la carte',
              ),
            ),
            const Divider(),
            TextButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                useSafeArea: true,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => DirectionsSheet(mosque: widget.mosque),
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Autres options d’itinéraire'),
            ),
          ],
        ),
      ),
    );
  }
}
