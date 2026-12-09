import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/main.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:io';

void main() {
  test('Un fichier renommé ne suffit pas à valider la photo', () {
    expect(isAcceptedPhoto('RIFFxxxxWEBP'.codeUnits), isTrue);
    expect(isAcceptedPhoto('not-an-image'.codeUnits), isFalse);
    expect(isAcceptedPhoto([255, 216]), isFalse);
  });
  test(
    'Les photos sélectionnées sont envoyées comme pièces jointes distinctes',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() => dir.delete(recursive: true));
      final files = <XFile>[];
      for (final name in ['un.jpg', 'deux.jpg']) {
        final file = await File(
          '${dir.path}/$name',
        ).writeAsBytes([255, 216, 255]);
        files.add(XFile(file.path));
      }
      final client = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer test');
        final body = String.fromCharCodes(req.bodyBytes);
        expect('name="photos[]"'.allMatches(body).length, 2);
        expect(body, contains('filename="deux.jpg"'));
        return http.Response('{}', 202);
      });
      await MosqueApi(client: client).submitContribution(
        token: 'test',
        name: 'Test',
        address: '',
        latitude: 6.37,
        longitude: 2.4,
        photos: files,
      );
    },
  );
}
