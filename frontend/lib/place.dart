part of 'main.dart';

String _placeTitle(Mosque mosque) =>
    mosque.name.replaceFirst(RegExp(r'^Mosquée de démonstration - '), '');

class _PublishedPlace extends StatelessWidget {
  const _PublishedPlace({
    required this.mosque,
    required this.photos,
    required this.api,
  });

  final Mosque mosque;
  final List<int> photos;
  final MosqueApi api;

  Future<void> _openDirections(BuildContext context) async {
    final point = mosque.position;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${point.latitude},${point.longitude}',
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Some devices have no handler for external links.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir l’itinéraire.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _placeTitle(mosque);
    final demo = title != mosque.name;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              SizedBox(
                height: (MediaQuery.sizeOf(context).width * .75).clamp(
                  240,
                  380,
                ),
                width: double.infinity,
                child: _PlaceGallery(mosque: mosque, photos: photos, api: api),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Material(
                    shape: const CircleBorder(),
                    color: Colors.white,
                    child: const BackButton(color: _pine),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${mosque.city}   /   ${mosque.country}'.toUpperCase(),
                  style: const TextStyle(
                    color: _pine,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 32,
                    fontFamily: 'Georgia',
                    fontWeight: FontWeight.bold,
                    color: _pine,
                    letterSpacing: -.6,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 19, color: _pine),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mosque.address ?? 'Adresse non renseignée',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (mosque.distanceLabel case final distance?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '$distance à vol d’oiseau',
                      style: const TextStyle(
                        color: pine,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (demo)
                  const Text(
                    'Fiche de démonstration. Ce lieu est fictif.',
                    style: TextStyle(color: Color(0xff80511c), height: 1.45),
                  )
                else if (mosque.description case final String description)
                  Text(
                    description,
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                const SizedBox(height: 18),
                _MosqueMap(mosques: [mosque], height: 190),
                const SizedBox(height: 18),
                _SourceLine(
                  icon: Icons.event_available_outlined,
                  text: mosque.lastVerifiedAt == null
                      ? 'Date de vérification inconnue'
                      : 'Vérification le ${mosque.lastVerifiedLabel}',
                ),
                if (mosque.signature case final String signature)
                  _SourceLine(
                    icon: Icons.person_outline,
                    text: 'Proposé par $signature',
                  ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _openForm(context, mosque: mosque),
                  icon: const Icon(Icons.flag_outlined, size: 19),
                  label: const Text('Signaler cette fiche'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton.icon(
          onPressed: () => _openDirections(context),
          icon: const Icon(Icons.near_me_outlined),
          label: const Text('Ouvrir l’itinéraire'),
        ),
      ),
    );
  }
}

String _art(Mosque mosque) => switch (mosque.name) {
  'Mosquée de démonstration - Akpakpa' => 'assets/places/place0.webp',
  'Mosquée de démonstration - Cotonou Centre' => 'assets/places/place1.webp',
  'Mosquée de démonstration - Zongo' => 'assets/places/place2.webp',
  _ => 'assets/places/cotonou.webp',
};

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, color: pine, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: pine, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
