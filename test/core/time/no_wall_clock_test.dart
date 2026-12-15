import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app reads the time through `clock` (package:clock), never
/// `DateTime.now`, so a test can pin "today". The screenshot tests pin it to
/// one day and are compared in every run; one `DateTime.now` on a screen would
/// make them change from day to day again.
///
/// The offline queue is left as it is: it draws nothing, and its retry timing
/// is not changed by a screenshot pull request.
const _allowed = ['lib/core/sync/offline_queue.dart'];

void main() {
  test('lib reads the time through clock, not DateTime.now', () {
    final found = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') &&
            !f.path.contains('l10n/generated') &&
            !_allowed.contains(f.path))) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('DateTime.now')) {
          found.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(found, isEmpty);
  });
}
