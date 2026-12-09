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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (files.isNotEmpty) ...[
        Text(
          'La première photo apparaîtra en couverture.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        for (final (index, bytes) in files.indexed)
          Padding(
            key: ObjectKey(bytes),
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Agrandir la photo ${index + 1}',
                    child: InkWell(
                      onTap: enabled ? () => _preview(context, index) : null,
                      child: Stack(
                        children: [
                          Image.memory(
                            bytes,
                            width: 94,
                            height: 94,
                            cacheWidth: 300,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                          const Positioned(
                            bottom: 7,
                            right: 7,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              radius: 13,
                              child: Icon(
                                Icons.open_in_full,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          index == 0 ? 'Couverture' : 'Photo ${index + 1}',
                          style: const TextStyle(
                            color: pine,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Wrap(
                          children: [
                            if (index > 0)
                              IconButton(
                                tooltip: 'Monter la photo ${index + 1}',
                                onPressed: enabled
                                    ? () => move(index, index - 1)
                                    : null,
                                icon: const Icon(Icons.arrow_upward_rounded),
                              ),
                            if (index < files.length - 1)
                              IconButton(
                                tooltip: 'Descendre la photo ${index + 1}',
                                onPressed: enabled
                                    ? () => move(index, index + 1)
                                    : null,
                                icon: const Icon(Icons.arrow_downward_rounded),
                              ),
                            IconButton(
                              tooltip: 'Retirer la photo ${index + 1}',
                              onPressed: enabled ? () => remove(index) : null,
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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

Future<ImageSource?> _photoSource(
  BuildContext context,
  int remaining,
) => showModalBottomSheet<ImageSource>(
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
          const Text(
            'Privilégiez une vue nette de l’entrée depuis la rue. Les données GPS des photos seront retirées.',
          ),
          gap,
          for (final camera in [true, false])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: pine,
                foregroundColor: Colors.white,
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
