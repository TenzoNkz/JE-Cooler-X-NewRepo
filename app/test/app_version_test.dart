import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/ui/screens/settings_pages.dart';

void main() {
  test('the About version matches the pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+', multiLine: true)
        .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml must declare a version');
    expect(AboutSettingsPage.appVersion, match!.group(1));
  });
}
