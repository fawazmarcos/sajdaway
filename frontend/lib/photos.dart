part of 'main.dart';

class _Photos extends StatelessWidget {
  const _Photos({
    required this.files,
    required this.add,
    required this.remove,
    required this.move,
    required this.enabled,
    required this.loading,
    required this.notice,
  });
  final List<Uint8List> files;
  final ValueChanged<int> remove;
  final void Function(int, int) move;
  final VoidCallback add;
  final bool enabled, loading;
  final String? notice;

  void _preview(BuildContext context, int index) {
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: Image.memory(
                files[index],
                fit: BoxFit.contain,
                semanticLabel: 'Photo ${index + 1} sur ${files.length}',
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: CloseButton(
                  color: Colors.white,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, int index) async {
    final bytes = files[index];
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                index == 0 ? 'Photo de couverture' : 'Photo ${index + 1}',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontWeight: FontWeight.bold,
                  color: pine,
                  fontSize: 24,
                ),
              ),
              gap,
              for (final item in _PhotoAction.values)
                if (item.available(index, files.length))
                  ListTile(
                    leading: Icon(
                      item.icon,
                      color: item == _PhotoAction.remove
                          ? Theme.of(sheet).colorScheme.error
                          : pine,
                    ),
                    title: Text(item.label),
                    onTap: () => Navigator.pop(sheet, item),
                  ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    final current = files.indexOf(bytes);
    if (current < 0 || !action.available(current, files.length)) return;
    switch (action) {
      case _PhotoAction.cover:
        move(current, 0);
      case _PhotoAction.earlier:
        move(current, current - 1);
      case _PhotoAction.later:
        move(current, current + 1);
      case _PhotoAction.remove:
        remove(current);
    }
  }

  Widget _tile(BuildContext context, int index) {
    final cover = index == 0;
    return AspectRatio(
      aspectRatio: cover ? 2.2 : 1.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: 'Agrandir la photo ${index + 1}',
              child: GestureDetector(
                onTap: enabled ? () => _preview(context, index) : null,
                child: Image.memory(
                  files[index],
                  cacheWidth: cover ? 900 : 460,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      cover ? 'Couverture' : '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                tooltip: 'Options de la photo ${index + 1}',
                onPressed: enabled ? () => _edit(context, index) : null,
                icon: const CircleAvatar(
                  radius: 15,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.more_horiz, size: 21, color: pine),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (files.isNotEmpty) ...[
        _tile(context, 0),
        if (files.length > 1) ...[
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 1; index < files.length; index++)
                    SizedBox(width: width, child: _tile(context, index)),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: 10),
      ],
      if (files.length < maxPhotos || loading)
        Material(
          color: const Color(0xffe3eee5),
          borderRadius: BorderRadius.circular(19),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? add : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: pine,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: loading
                        ? const Padding(
                            padding: EdgeInsets.all(15),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.add_a_photo_outlined,
                            color: Colors.white,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loading
                              ? 'Préparation…'
                              : files.isEmpty
                              ? 'Montrer l’entrée'
                              : 'Ajouter des photos',
                          style: const TextStyle(
                            color: pine,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Appareil photo ou galerie · ${files.length}/$maxPhotos',
                          style: const TextStyle(color: pine, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.add, color: pine),
                ],
              ),
            ),
          ),
        )
      else
        const Text('5 photos sur 5. Retirez une photo pour la remplacer.'),
      if (notice case final text?)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              text,
              style: const TextStyle(color: pine, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      const SizedBox(height: 8),
      const Text(
        'JPEG, PNG ou WebP · 5 Mo par photo. Utilisez vos propres images et évitez les visages reconnaissables.',
        style: TextStyle(color: Color(0xff526a63), fontSize: 13),
      ),
    ],
  );
}

enum _PhotoAction {
  cover('Choisir comme couverture', Icons.photo_outlined),
  earlier('Avancer dans la galerie', Icons.arrow_upward_rounded),
  later('Reculer dans la galerie', Icons.arrow_downward_rounded),
  remove('Retirer de la proposition', Icons.delete_outline_rounded);

  const _PhotoAction(this.label, this.icon);
  final String label;
  final IconData icon;

  bool available(int index, int count) => switch (this) {
    cover => index > 0,
    earlier => index > 1,
    later => index < count - 1,
    remove => true,
  };
}

Future<ImageSource?> _photoSource(BuildContext context, int remaining) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ajouter une photo',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  color: pine,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
              gap,
              const Text('Choisissez une vue de l’entrée depuis la rue.'),
              gap,
              for (final camera in [true, false])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xffebf3ef),
                    foregroundColor: pine,
                    child: Icon(
                      camera
                          ? Icons.camera_alt_outlined
                          : Icons.photo_library_outlined,
                    ),
                  ),
                  title: Text(
                    camera ? 'Prendre une photo' : 'Choisir dans la galerie',
                  ),
                  subtitle: Text(
                    camera
                        ? 'Utiliser l’appareil photo'
                        : remaining == 1
                        ? 'Une place disponible'
                        : 'Jusqu’à $remaining photos',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(
                    context,
                    camera ? ImageSource.camera : ImageSource.gallery,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
