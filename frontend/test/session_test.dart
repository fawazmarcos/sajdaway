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
  test(
    'une déconnexion hors ligne survit à la relance sans réactiver le jeton',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final device = MobileSession();
      await device.save(
        'old',
        userId: 1,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      expect(await device.logout('old', revoke: (_) async => false), isFalse);
      final restart = MobileSession();
      await restart.restore();
      expect(restart.token, isNull);
      await restart.save(
        'new',
        userId: 2,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      final attempts = <String>[];
      for (var i = 0; i < 2; i++) {
        expect(
          await restart.retryRevocations(
            revoke: (value) async {
              attempts.add(value);
              return true;
            },
          ),
          isTrue,
        );
      }
      expect(attempts, ['old']);
      expect(restart.userId, 2);
      expect(restart.token, 'new');
      device.dispose();
      restart.dispose();
    },
  );
  test('un jeton expiré ne rouvre pas une session', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final device = MobileSession();
    await device.save(
      'old',
      userId: 1,
      expiresAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    await device.restore();
    expect(device.token, isNull);
    expect(device.userId, isNull);
  });
  test('401 et 200 confirment la révocation, 503 exige une reprise', () async {
    for (final status in [200, 401, 503]) {
      final api = MosqueApi(
        client: MockClient((r) async => http.Response('{}', status)),
      );
      expect(await api.revoke('old'), status != 503);
    }
  });

  test(
    'Une révocation indisponible ne bloque pas les autres comptes',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final device = MobileSession();
      addTearDown(device.dispose);
      await device.discard('first', (_) async => false);
      await device.discard('second', (_) async => false);
      final attempts = <String>[];
      expect(
        await device.retryRevocations(
          revoke: (token) async {
            attempts.add(token);
            return token == 'second';
          },
        ),
        isFalse,
      );
      expect(attempts, ['first', 'second']);
      attempts.clear();
      expect(
        await device.retryRevocations(
          revoke: (token) async {
            attempts.add(token);
            return true;
          },
        ),
        isTrue,
      );
      expect(attempts, ['first']);
    },
  );
}
