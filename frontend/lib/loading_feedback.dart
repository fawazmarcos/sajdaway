part of 'main.dart';

class _PlaceholderBlock extends StatelessWidget {
  const _PlaceholderBlock(this.height, {this.width, this.radius = 8});
  final double height, radius;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(
      color: const Color(0xffe4ebe6),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class _DirectoryPreview extends StatelessWidget {
  const _DirectoryPreview(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Column(
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const _PlaceholderBlock(68, width: 76, radius: 14),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: i == 1 ? .75 : .56,
                        child: const _PlaceholderBlock(15),
                      ),
                      const SizedBox(height: 10),
                      const FractionallySizedBox(
                        widthFactor: .38,
                        child: _PlaceholderBlock(10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _PlacePreview extends StatelessWidget {
  const _PlacePreview(this.place);
  final Mosque place;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            Semantics(
              label: 'Chargement de la fiche',
              liveRegion: true,
              child: _PlaceholderBlock(
                (MediaQuery.sizeOf(context).width * .75).clamp(240, 380),
                radius: 0,
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Material(
                  shape: const CircleBorder(),
                  color: Colors.white,
                  child: const BackButton(color: pine),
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
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  place.city,
                  place.country,
                ].where((s) => s.isNotEmpty).join('   /   ').toUpperCase(),
                style: const TextStyle(
                  color: pine,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _placeTitle(place),
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  color: pine,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 12),
              const _PlaceholderBlock(16, width: 175),
              const SizedBox(height: 26),
              const _PlaceholderBlock(13, width: 240),
              const SizedBox(height: 8),
              const _PlaceholderBlock(13, width: 145),
              const SizedBox(height: 20),
              const _PlaceholderBlock(190, width: double.infinity, radius: 20),
            ],
          ),
        ),
      ],
    ),
  );
}

void _feedback(BuildContext context, String message, {bool attention = false}) {
  final accent = attention ? const Color(0xff80521e) : pine;
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xffdbe6df)),
      ),
      showCloseIcon: true,
      closeIconColor: accent,
      content: Row(
        children: [
          Icon(
            attention
                ? Icons.info_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xff203b33), height: 1.35),
            ),
          ),
        ],
      ),
    ),
  );
}
