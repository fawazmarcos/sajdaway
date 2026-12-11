part of 'main.dart';

enum _DestinationAction { apple, google, copy }

Future<bool> _externalDirections(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

class DirectionsSheet extends StatefulWidget {
  const DirectionsSheet({
    required this.mosque,
    this.open = _externalDirections,
    super.key,
  });

  final Mosque mosque;
  final Future<bool> Function(Uri) open;

  @override
  State<DirectionsSheet> createState() => _DirectionsSheetState();
}

class _DirectionsSheetState extends State<DirectionsSheet> {
  _DestinationAction? _busy;
  String? _error;
  bool _copied = false;

  String get _coordinates {
    final point = widget.mosque.position;
    return '${point.latitude},${point.longitude}';
  }

  Future<void> _perform(_DestinationAction action) async {
    if (_busy != null) return;
    setState(() {
      _busy = action;
      _error = null;
      _copied = false;
    });
    final copy = action == _DestinationAction.copy;
    var success = false;
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: _coordinates));
        success = true;
      } else {
        // Only the published destination leaves SajdaWay. The navigation app chooses the origin.
        final uri = action == _DestinationAction.apple
            ? Uri.https('maps.apple.com', '/', {
                'daddr': _coordinates,
                'dirflg': 'w',
              })
            : Uri.https('www.google.com', '/maps/dir/', {
                'api': '1',
                'destination': _coordinates,
                'travelmode': 'walking',
              });
        success = await widget.open(uri).timeout(const Duration(seconds: 10));
      }
    } on Exception {
      // A missing handler and a platform refusal both leave the destination available.
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (success && !copy) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _busy = null;
      _copied = success;
      if (!success) {
        _error = copy
            ? 'Copie impossible. Sélectionnez les coordonnées ci-dessus pour les copier.'
            : 'Impossible d’ouvrir l’itinéraire. Réessayez ou copiez les coordonnées dans votre application de navigation.';
      }
    });
  }

  Widget _option(_DestinationAction action, IconData icon, String label) {
    final busy = _busy == action;
    return ListTile(
      enabled: _busy == null,
      onTap: () => _perform(action),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: CircleAvatar(
        backgroundColor: const Color(0xffe9f2ee),
        foregroundColor: pine,
        child: Icon(icon),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Ouverture en cours',
              ),
            )
          : action == _DestinationAction.copy
          ? null
          : const Icon(Icons.open_in_new_rounded, size: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.mosque;
    final title = _placeTitle(place);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Options du trajet',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: pine,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            gap,
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pine,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.flag_outlined, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 23,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          place.address ?? '${place.city}, ${place.country}',
                          style: const TextStyle(color: Colors.white),
                        ),
                        SelectableText(
                          _coordinates,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (title != place.name)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Lieu fictif. N’utilisez pas cet itinéraire pour vous rendre sur place.',
                  style: TextStyle(
                    color: Color(0xff80511c),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            gap,
            const Text(
              'Ouvrir dans une autre application',
              style: TextStyle(fontWeight: FontWeight.bold, color: pine),
            ),
            const SizedBox(height: 6),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: [
                  if (Theme.of(context).platform == TargetPlatform.iOS) ...[
                    _option(
                      _DestinationAction.apple,
                      Icons.map_outlined,
                      'Plans d’Apple',
                    ),
                    const Divider(height: 1, indent: 52),
                  ],
                  _option(
                    _DestinationAction.google,
                    Icons.directions_outlined,
                    'Google Maps',
                  ),
                  const Divider(height: 1, indent: 52),
                  Semantics(
                    liveRegion: true,
                    child: _option(
                      _DestinationAction.copy,
                      _copied ? Icons.check_circle_outline : Icons.copy_rounded,
                      _copied
                          ? 'Coordonnées copiées'
                          : 'Copier les coordonnées',
                    ),
                  ),
                ],
              ),
            ),
            if (_error case final message?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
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
