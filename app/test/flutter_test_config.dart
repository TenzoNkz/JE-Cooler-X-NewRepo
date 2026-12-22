import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// Loads the bundled Roboto faces once, before any widget test builds a tree.
///
/// Loading inside a test schedules a system-font relayout frame that outlives
/// the disposed tree and fails the next test with "an animation is still
/// running". Doing it here keeps every suite deterministic.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadJeFonts();
  await testMain();
}
