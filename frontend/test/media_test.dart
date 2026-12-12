import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/contribution_photo.dart';
import 'package:sajdaway/main.dart';
import 'package:sajdaway/photo_checkpoint.dart';
import 'package:sajdaway/photo_selection.dart';

Uint8List sample(int width) =>
    img.encodeJpg(img.Image(width: width, height: 10));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Un fichier renommé ou tronqué ne suffit pas à valider la photo', () {
    expect(isAcceptedPhoto('RIFFxxxxWEBP'.codeUnits), isTrue);
    expect(isAcceptedPhoto('not-an-image'.codeUnits), isFalse);
    expect(isAcceptedPhoto([255, 216]), isFalse);
    for (final bytes in [
      sample(32).sublist(0, 16),
      Uint8List(maxPhotoBytes + 1),
      sample(4097),
    ]) {
      expect(() => normalizePhoto(bytes), throwsA(isA<InvalidPhoto>()));
    }
  });
  test('Rotation, retrait EXIF et compression des formats acceptés', () async {
    final source = img.Image(width: 40, height: 12);
    source.exif.imageIfd.make = 'PRIVATE-CAMERA';
    source.exif.imageIfd.orientation = 6;
    final raw = img.encodeJpg(source);
    expect(String.fromCharCodes(raw), contains('PRIVATE-CAMERA'));
    final bytes = await preparePhoto(XFile.fromData(raw));
    final result = img.decodeJpg(bytes)!;
    expect([result.width, result.height], [12, 40]);
    expect(result.exif.isEmpty, isTrue);
    expect(String.fromCharCodes(bytes), isNot(contains('PRIVATE-CAMERA')));
    final png = img.encodePng(img.Image(width: 2560, height: 100));
    expect(img.decodeJpg(normalizePhoto(png))!.width, 2048);
    final webp = await File('assets/places/place0.webp').readAsBytes();
    expect(img.decodeJpg(normalizePhoto(webp))!.width, 720);
  });
  test(
    'Conserve les photos valides, écarte les doublons et plafonne à cinq',
    () async {
      final set = PhotoSelection();
      final notice = await set.append([
        for (final size in [10, 10, 0, 11, 12, 13, 14, 15])
          XFile.fromData(size == 0 ? Uint8List(15) : sample(size)),
      ], prepare: (file) async => normalizePhoto(await file.readAsBytes()));
      expect(set.files, hasLength(5));
      expect(notice, contains('déjà présente'));
      expect(notice, contains('JPEG'));
      expect(notice, contains('Limite'));
      set.move(1, 0);
      expect(img.decodeJpg(set.files.first)!.width, 11);
    },
  );
  test(
    'Pièces jointes JPEG distinctes dans l’ordre choisi, noms anonymisés',
    () async {
      final files = [sample(41), sample(32)];
      final client = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer test');
        final body = String.fromCharCodes(req.bodyBytes);
        expect('name="photos[]"'.allMatches(body).length, 2);
        expect('content-type: image/jpeg'.allMatches(body).length, 2);
        expect(body, contains('filename="photo-2.jpg"'));
        final first = body.indexOf(String.fromCharCodes(files.first));
        expect(first, greaterThan(0));
        expect(
          body.indexOf(String.fromCharCodes(files.last)),
          greaterThan(first),
        );
        return http.Response('{}', 202);
      });
      await MosqueApi(client: client).submitContribution(
        token: 'test',
        name: 'Test',
        address: '',
        locality: (name: 'Dakar', country: 'Sénégal'),
        latitude: 6.37,
        longitude: 2.4,
        photos: files,
      );
    },
  );
  test(
    'La reprise est unique et réservée au compte qui a ouvert la galerie',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final store = PhotoCheckpoint('test');
      final draft = (
        name: 'Lieu',
        address: 'Rue',
        point: const LatLng(6.37, 2.42),
        photos: [sample(10), sample(11)],
        missing: false,
        city: 'Dakar',
        country: 'Sénégal',
        description: 'Portail',
        prayer: {'jumuah': 'yes'},
      );
      await store.save(1, draft);
      expect(await store.take(2), isNull);
      expect(await store.take(1), isNull);
      await store.save(1, draft);
      final result = await store.take(1);
      expect(result!.name, 'Lieu');
      expect(result.address, 'Rue');
      expect(result.point, draft.point);
      expect(result.prayer, draft.prayer);
      expect(result.photos, equals(draft.photos));
      expect(await store.take(1), isNull);
    },
  );
  test(
    'Un brouillon incompatible est écarté dès la première lecture',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'sajdaway.picker.test': '{"dir":42}',
      });
      final store = PhotoCheckpoint('test');
      await expectLater(store.take(1), throwsFormatException);
      expect(await store.take(1), isNull);
    },
  );
}
