import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/main.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('restauration, réponse obsolète et déconnexion', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await MobileSession().save('abc');
    final restored = MobileSession();
    await restored.restore();
    expect(restored.token, 'abc');
    await restored.save('new');
    await restored.clear('abc');
    expect(restored.token, 'new');
    await restored.clear('new');
    final after = MobileSession();
    await after.restore();
    expect(after.token, isNull);
  });
  test('401 invalide la session, 503 conserve le droit de réessayer', () async {
    for (final status in [401, 503]) {
      final api = MosqueApi(
        client: MockClient((req) async {
          expect(req.headers['Authorization'], 'Bearer abc');
          return http.Response('{}', status);
        }),
      );
      await expectLater(
        api.report('abc', 3, ReportReason.wrongLocation, 'test'),
        throwsA(status == 401 ? isA<SessionExpired>() : isA<FormFailure>()),
      );
    }
  });
}
