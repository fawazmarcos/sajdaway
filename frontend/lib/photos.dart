part of 'main.dart';

class _Photos extends StatelessWidget {
  const _Photos({
    required this.files,
    required this.add,
    required this.remove,
    required this.enabled,
    required this.loading,
  });
  final List<XFile> files;
  final ValueChanged<int> remove;
  final VoidCallback add;
  final bool enabled, loading;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (files.isNotEmpty)
        SizedBox(
          height: 116,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: files.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) => Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    File(files[index].path),
                    width: 132,
                    height: 110,
                    fit: BoxFit.cover,
                    cacheWidth: 420,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 132,
                      child: Center(child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    tooltip: 'Retirer la photo ${index + 1}',
                    onPressed: enabled ? () => remove(index) : null,
                    icon: const CircleAvatar(
                      backgroundColor: Colors.black54,
                      radius: 15,
                      child: Icon(Icons.close, size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (files.length < 5)
        Material(
          color: const Color(0xffe3eee5),
          borderRadius: BorderRadius.circular(19),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? add : null,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: pine,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: loading
                        ? const Padding(
                            padding: EdgeInsets.all(16),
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
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          files.isEmpty
                              ? 'Montrer l’entrée'
                              : 'Ajouter une photo',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: pine,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Appareil photo ou galerie · ${files.length}/5',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xff436157),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.add, color: pine),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 8),
      const Text(
        'JPEG, PNG ou WebP · 5 Mo par photo. Évitez les visages reconnaissables.',
        style: TextStyle(color: Color(0xff526a63), fontSize: 13),
      ),
    ],
  );
}

Future<ImageSource?> _photoSource(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ajouter une photo',
              style: TextStyle(
                fontFamily: 'Georgia',
                color: pine,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            gap,
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            gap,
          ],
        ),
      ),
    );

Future<XFile?> _pickPhoto(ImageSource source) async {
  final picker = ImagePicker();
  if (!picker.supportsImageSource(source)) {
    throw const FormFailure(
      'Appareil photo indisponible. Choisissez une image dans la galerie.',
    );
  }
  final file = await picker.pickImage(
    source: source,
    maxWidth: 2048,
    maxHeight: 2048,
    imageQuality: 86,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  if (await file.length() > 5242880) {
    throw const FormFailure('Choisissez une photo de 5 Mo maximum.');
  }
  final header = await file.openRead(0, 12).expand((chunk) => chunk).toList();
  if (!isAcceptedPhoto(header)) {
    throw const FormFailure('Choisissez une image JPEG, PNG ou WebP.');
  }
  return file;
}

bool isAcceptedPhoto(List<int> bytes) {
  if (bytes.length < 12) return false;
  final signature = String.fromCharCodes(bytes.take(12));
  return signature.startsWith('\xff\xd8\xff') ||
      signature.startsWith('\x89PNG\r\n\x1a\n') ||
      (signature.startsWith('RIFF') && signature.endsWith('WEBP'));
}
