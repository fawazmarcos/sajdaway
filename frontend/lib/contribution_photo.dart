import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const maxPhotos = 5;
const maxPhotoBytes = 5 * 1024 * 1024;

class InvalidPhoto implements Exception {
  const InvalidPhoto(this.message);
  final String message;
}

bool isAcceptedPhoto(List<int> bytes) {
  if (bytes.length < 12) return false;
  final signature = String.fromCharCodes(bytes.take(12));
  return signature.startsWith('\xff\xd8\xff') ||
      signature.startsWith('\x89PNG\r\n\x1a\n') ||
      (signature.startsWith('RIFF') && signature.endsWith('WEBP'));
}

Future<Uint8List> preparePhoto(XFile file) async {
  if (await file.length() > maxPhotoBytes) {
    throw const InvalidPhoto('5 Mo maximum par photo.');
  }
  return compute(normalizePhoto, await file.readAsBytes());
}

Uint8List normalizePhoto(Uint8List bytes) {
  if (bytes.length > maxPhotoBytes) {
    throw const InvalidPhoto('5 Mo maximum par photo.');
  }
  if (!isAcceptedPhoto(bytes)) {
    throw const InvalidPhoto('Choisissez un fichier JPEG, PNG ou WebP.');
  }
  try {
    final img.Decoder decoder = switch (bytes.first) {
      0xff => img.JpegDecoder(),
      0x89 => img.PngDecoder(),
      _ => img.WebPDecoder(),
    };
    final info = decoder.startDecode(bytes);
    if (info == null || info.width < 1 || info.height < 1) {
      throw const FormatException();
    }
    if (info.width > 4096 || info.height > 4096) {
      throw const InvalidPhoto('4 096 pixels maximum par côté.');
    }
    final frame = decoder.decodeFrame(0);
    if (frame == null) throw const FormatException();
    var photo = frame.exif.imageIfd.hasOrientation
        ? img.bakeOrientation(frame)
        : frame;
    if (photo.width > 2048 || photo.height > 2048) {
      photo = photo.width >= photo.height
          ? img.copyResize(
              photo,
              width: 2048,
              interpolation: img.Interpolation.linear,
            )
          : img.copyResize(
              photo,
              height: 2048,
              interpolation: img.Interpolation.linear,
            );
    }
    // Only pixels cross the upload boundary, never GPS, thumbnails, names or camera tags.
    photo.exif = img.ExifData();
    photo.iccProfile = null;
    final jpeg = img.encodeJpg(photo, quality: 86);
    if (jpeg.length > maxPhotoBytes) {
      throw const InvalidPhoto('5 Mo maximum par photo.');
    }
    return jpeg;
  } on InvalidPhoto {
    rethrow;
  } on Object {
    // The decoders can also throw RangeError on truncated input.
    throw const InvalidPhoto('Image illisible ou endommagée.');
  }
}
