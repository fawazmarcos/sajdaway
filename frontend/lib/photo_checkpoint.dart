import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';

import 'contribution_photo.dart';

typedef PhotoDraft = ({
  String name,
  String address,
  String city,
  String country,
  String description,
  Map<String, String> prayer,
  LatLng? point,
  List<Uint8List> photos,
  bool missing,
});

/// One short-lived checkpoint while an external picker owns the screen.
/// A different account must never receive the pending native selection.
class PhotoCheckpoint {
  PhotoCheckpoint(String api, {this.scope = 'new'})
    : _key = 'sajdaway.picker.$api';
  final String scope;
  final String _key;
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static const _prefix = 'sajdaway-picker-';

  Future<void> save(int owner, PhotoDraft draft) async {
    final dir = await Directory.systemTemp.createTemp(_prefix);
    try {
      final hashes = <String>[];
      for (final (i, bytes) in draft.photos.indexed) {
        await File('${dir.path}/$i.jpg').writeAsBytes(bytes, flush: true);
        hashes.add(sha256.convert(bytes).toString());
      }
      await _storage.write(
        key: _key,
        value: jsonEncode({
          'owner': owner,
          'scope': scope,
          'created': DateTime.now().millisecondsSinceEpoch,
          'dir': dir.uri.pathSegments.where((s) => s.isNotEmpty).last,
          'name': draft.name,
          'city': draft.city,
          'country': draft.country,
          'address': draft.address,
          'description': draft.description,
          'prayer': draft.prayer,
          'lat': draft.point?.latitude,
          'lng': draft.point?.longitude,
          'hashes': hashes,
        }),
      );
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
  }

  Future<PhotoDraft?> take(int? owner) async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    await _storage.delete(key: _key);
    try {
      return await _readDraft(raw, owner);
    } on TypeError {
      throw const FormatException('Brouillon incompatible.');
    }
  }

  Future<PhotoDraft?> _readDraft(String raw, int? owner) async {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final folder = data['dir'] as String;
    if (!RegExp(r'^sajdaway-picker-[a-zA-Z0-9_-]+$').hasMatch(folder)) {
      return null;
    }
    final dir = Directory('${Directory.systemTemp.path}/$folder');
    try {
      final age =
          DateTime.now().millisecondsSinceEpoch - (data['created'] as int);
      if (owner == null ||
          owner != data['owner'] ||
          (data['scope'] ?? 'new') != scope ||
          age < 0 ||
          age > const Duration(hours: 1).inMilliseconds) {
        return null;
      }
      final photos = <Uint8List>[];
      final hashes = data['hashes'] as List;
      for (final (i, hash) in hashes.take(maxPhotos).indexed) {
        try {
          final file = File('${dir.path}/$i.jpg');
          if (await file.length() > maxPhotoBytes) continue;
          final bytes = await file.readAsBytes();
          if (sha256.convert(bytes).toString() == hash) photos.add(bytes);
        } on FileSystemException {
          // The OS may reclaim cache files under memory or disk pressure.
        }
      }
      final lat = data['lat'] as double?, lng = data['lng'] as double?;
      return (
        name: data['name'] as String,
        city: data['city'] as String? ?? '',
        country: data['country'] as String? ?? '',
        address: data['address'] as String,
        prayer: Map<String, String>.from(data['prayer'] as Map? ?? const {}),
        description: data['description'] as String? ?? '',
        point: lat == null || lng == null ? null : LatLng(lat, lng),
        photos: photos,
        missing: photos.length != hashes.length,
      );
    } finally {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  }
}
