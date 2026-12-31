import 'package:flutter_test/flutter_test.dart';
import 'package:family_board/store.dart';
import 'package:family_board/logic.dart';
void main() {
  test('見本の星は達成直前の途中経過', () {
    for (final h in [8, 15, 20]) {
      final s = seedSample(DateTime.utc(2025, 6, 4, h));
      expect(s.balance >= 3 && s.balance <= 8, true, reason: 'balance=${s.balance}');
    }
  });
}
