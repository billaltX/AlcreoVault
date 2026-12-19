import 'package:alcreovault/core/tr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every translation has fr, ar and en', () {
    for (final e in kTr.entries) {
      expect(e.value.length, 3, reason: e.key);
    }
  });
}
