import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mediahub_news/ui/profile/help_screen.dart';

void main() {
  test('the version shown on the Help screen matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*(\S+?)(\+\S+)?\s*$', multiLine: true)
        .firstMatch(pubspec)!
        .group(1);
    expect(appVersion, version);
  });
}
