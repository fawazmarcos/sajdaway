import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:image_picker/image_picker.dart';

import 'contribution_photo.dart';

class PhotoSelection {
  PhotoSelection({ImagePicker? picker}) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;
  final files = <Uint8List>[];

  Future<List<XFile>> pick(ImageSource source) async {
    if (!_picker.supportsImageSource(source)) {
      throw const InvalidPhoto(
        'Appareil photo indisponible. Utilisez la galerie.',
      );
    }
    if (source == ImageSource.gallery) {
      return _picker.pickMultiImage(
        limit: maxPhotos - files.length,
        maxWidth: 2048,
        maxHeight: 2048,
        requestFullMetadata: false,
      );
    }
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      requestFullMetadata: false,
    );
    return [?file];
  }

  Future<List<XFile>> recover() async {
    if (!Platform.isAndroid) return [];
    final lost = await _picker.retrieveLostData();
    if (lost.exception case final error?) throw error;
    return lost.files ?? [];
  }

  Future<String?> append(
    List<XFile> picked, {
    Future<Uint8List> Function(XFile) prepare = preparePhoto,
  }) async {
    final errors = <String>{};
    for (final file in picked) {
      if (files.length >= maxPhotos) {
        errors.add('Limite de 5 photos atteinte.');
        break;
      }
      try {
        final jpeg = await prepare(file);
        if (files.any((bytes) => listEquals(bytes, jpeg))) {
          errors.add('Une photo déjà présente a été ignorée.');
        } else {
          files.add(jpeg);
        }
      } on InvalidPhoto catch (e) {
        errors.add(e.message);
      } on Exception {
        errors.add('Une photo est inaccessible. Sélectionnez-la à nouveau.');
      }
    }
    return errors.isEmpty ? null : errors.join(' ');
  }

  void move(int from, int to) {
    files.insert(to, files.removeAt(from));
  }
}
