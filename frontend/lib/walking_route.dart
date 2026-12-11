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

class _WalkingRoutePageState extends State<WalkingRoutePage>
    with WidgetsBindingObserver {
  final _client = http.Client();
  final _mapKey = GlobalKey();
  bool _expanded = false;
  LatLng? _origin;
  _Walk? _walk;
  String? _error;
  bool _busy = false, _manual = false;

  WalkPath? _path;
  StreamSubscription<Position>? _gps;
  LatLng? _live;
  double _fraction = 0;
  bool _following = false, _offRoute = false, _arrived = false;
  String? _signal;
  DateTime? _lastFix;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _following) {
      _listen();
    } else if (state != AppLifecycleState.resumed) {
      _cancelGps();
    }
  }

  void _cancelGps() {
    _gps?.cancel();
    _gps = null;
  }

  void _listen() {
    if (_gps != null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _gps =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 3,
          ),
        ).listen(
          (p) {
            if (!mounted || !_following || _path == null) return;
            final age = DateTime.now().difference(p.timestamp).inSeconds;
            if (age > 25 ||
                age < -5 ||
                (_lastFix != null && !p.timestamp.isAfter(_lastFix!))) {
              return;
            }
            if (!p.accuracy.isFinite ||
                p.accuracy < 0 ||
                p.accuracy > 35 ||
                !p.latitude.isFinite ||
                p.latitude.abs() > 90 ||
                !p.longitude.isFinite ||
                p.longitude.abs() > 180) {
              setState(() => _signal = 'GPS imprécis · progression en pause');
              return;
            }
            final point = LatLng(p.latitude, p.longitude);
            final match = _path!.project(point);
            final arrived =
                p.accuracy <= 15 &&
                const Distance()(point, widget.mosque.position) <= 15;
            setState(() {
              _lastFix = p.timestamp;
              _signal = null;
              _live = point;
              _offRoute = match.offset > 45;
              if (!_offRoute) _fraction = match.fraction;
              if (arrived) {
                _fraction = 1;
                _arrived = true;
                _following = false;
              }
            });
            if (arrived) _cancelGps();
          },
          onError: (Object e) {
            if (!mounted) return;
            _cancelGps();
            setState(() {
              _following = false;
              _signal = 'Signal GPS indisponible';
            });
          },
          onDone: () {
            if (!mounted || !_following) return;
            _gps = null;
            setState(() {
              _following = false;
              _signal = 'Suivi GPS interrompu';
            });
          },
        );
  }

  void _resetProgress() {
    _cancelGps();
    _following = false;
    _live = null;
    _lastFix = null;
    _fraction = 0;
    _offRoute = false;
    _arrived = false;
    _signal = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelGps();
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
          _path = WalkPath(_walk!.points);
          _following = !_manual;
          _manual = false;
        });
        if (_following) _listen();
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
    final map = _MosqueMap(
      key: _mapKey,
      expanded: _expanded,
      onExpand: () => setState(() => _expanded = !_expanded),
      mosques: [widget.mosque],
      height: MediaQuery.sizeOf(context).height * .41,
      origin: _origin,
      livePosition: _live,
      route: walk?.points ?? const [],
      onSelect: !_busy && _manual
          ? (point) => setState(() {
              _origin = point;
              _error = null;
            })
          : null,
    );
    if (_expanded) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _expanded = false);
        },
        child: Scaffold(body: SafeArea(child: map)),
      );
    }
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
            map,
            gap,
            if (walk != null) ...[
              _JourneySummary(
                walk: walk,
                fraction: _fraction,
                status: _arrived
                    ? 'À proximité de l’entrée'
                    : _signal ??
                          (_offRoute
                              ? 'Hors du tracé'
                              : _following
                              ? 'Marche en cours'
                              : 'Aperçu du trajet'),
                showProgress: _following || _live != null,
                uncertain: _offRoute || _signal != null,
              ),
              if (_following)
                TextButton.icon(
                  onPressed: () {
                    _cancelGps();
                    setState(() {
                      _following = false;
                      _signal = 'Suivi en pause';
                    });
                  },
                  icon: const Icon(Icons.pause_circle_outline),
                  label: const Text('Suspendre le suivi'),
                ),
              if (_signal == 'Suivi en pause')
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _following = true;
                      _signal = 'Recherche du signal GPS';
                    });
                    _listen();
                  },
                  icon: const Icon(Icons.directions_walk),
                  label: const Text('Reprendre la marche'),
                ),
              if (_offRoute || (_signal != null && _signal != 'Suivi en pause'))
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () {
                          setState(() {
                            _resetProgress();
                            _walk = null;
                            _origin = null;
                            _manual = false;
                          });
                          _calculate();
                        },
                  icon: const Icon(Icons.my_location),
                  label: const Text('Recalculer depuis ma position'),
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
                      _resetProgress();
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

class _JourneySummary extends StatelessWidget {
  const _JourneySummary({
    required this.walk,
    required this.fraction,
    required this.status,
    required this.showProgress,
    required this.uncertain,
  });
  final _Walk walk;
  final double fraction;
  final String status;
  final bool showProgress, uncertain;

  @override
  Widget build(BuildContext context) {
    final meters = walk.meters * (1 - fraction);
    final minutes = (walk.seconds * (1 - fraction) / 60).ceil();
    final duration = minutes < 60
        ? '$minutes min'
        : '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, "0")}';
    final distance = meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(2).replaceAll(".", ",")} km';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pine,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_walk, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            uncertain
                ? 'Dernière estimation'
                : showProgress
                ? 'Trajet restant'
                : 'Trajet prévu',
            style: const TextStyle(color: Colors.white70),
          ),
          Text(
            '$distance  ·  $duration à pied',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (showProgress) ...[
            gap,
            LinearProgressIndicator(
              value: fraction,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Le chemin cartographié arrive à environ ${walk.gap.round()} m du repère de l’entrée.',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
