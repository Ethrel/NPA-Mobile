import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/release_notes.dart';

void main() {
  // Fails a pull request whose changelog isn't ready to release.
  test('the changelog is ready for the current version', () {
    final release = latestRelease(File('CHANGELOG.md').readAsStringSync());
    expect(release.version, appVersion(File('pubspec.yaml').readAsStringSync()));
    expect(playNotes(release.notes).length, lessThanOrEqualTo(playLimit));
    expect(release.notes, isNot(contains('http')), reason: 'Google Play shows links as plain text');
  });

  test('takes only the newest entry', () {
    const changelog = '# Changelog\r\n\r\n## 2.0.0\r\n- New\r\n- Newer\r\n\r\n## 1.0.0\r\n- Old\r\n';
    final release = latestRelease(changelog);
    expect(release.version, '2.0.0');
    expect(release.notes, '- New\n- Newer');
    expect(playNotes(release.notes), '• New\n• Newer');
  });

  test('rejects a missing or empty entry', () {
    expect(() => latestRelease('# Changelog\n'), throwsFormatException);
    expect(() => latestRelease('## 2.0.0\n\n## 1.0.0\n- Old\n'), throwsFormatException);
  });
}
