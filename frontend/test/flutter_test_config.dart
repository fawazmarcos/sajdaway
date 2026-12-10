import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

// Widget tests have no platform keychain. Default to manual browsing unless a
// scenario explicitly opts in to exercising the automatic location flow.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'sajdaway.nearby.enabled': 'no',
    }),
  );
  await testMain();
}
