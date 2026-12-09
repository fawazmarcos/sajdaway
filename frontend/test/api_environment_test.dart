import 'package:flutter_test/flutter_test.dart';
import 'package:sajdaway/api_environment.dart';

void main() {
  test('HTTP limité aux émulateurs locaux en développement', () {
    for (final host in ['10.0.2.2', '127.0.0.1', 'localhost']) {
      final url = 'http://$host:8000/api/v1';
      validateApiUrl(url, debug: true);
      expect(() => validateApiUrl(url, debug: false), throwsStateError);
    }
    expect(
      () => validateApiUrl('http://api.example.org/api/v1', debug: true),
      throwsStateError,
    );
  });
  test('Distribution avec une adresse HTTPS explicite sans identifiants', () {
    validateApiUrl('https://api.example.org/api/v1', debug: false);
    for (final url in [
      '',
      'https://localhost/api/v1',
      'https://api.example.org',
      'https://user@api.example.org/api/v1',
      'https://api.example.org/api/v1?x=1',
    ]) {
      expect(() => validateApiUrl(url, debug: false), throwsStateError);
    }
  });
}
