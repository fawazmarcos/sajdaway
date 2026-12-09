import 'package:flutter/foundation.dart';

const defaultApiUrl = kDebugMode ? 'http://10.0.2.2:8000/api/v1' : '';

/// Reject unsafe configuration before restoring a session or making requests.
void validateApiUrl(String value, {bool debug = kDebugMode}) {
  final uri = Uri.tryParse(value);
  const localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.path != '/api/v1' ||
      (uri.scheme != 'https' &&
          !(debug && uri.scheme == 'http' && localHosts.contains(uri.host))) ||
      (!debug && localHosts.contains(uri.host))) {
    throw StateError(
      'Configurez SAJDAWAY_API_URL avec une URL HTTPS se terminant par /api/v1.',
    );
  }
}
