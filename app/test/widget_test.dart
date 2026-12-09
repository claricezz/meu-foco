import 'package:flutter_test/flutter_test.dart';
import 'package:meu_foco/models.dart';
import 'package:meu_foco/screens/progress.dart';

void main() {
  test('dateKey formata a data', () {
    expect(dateKey(DateTime(2026, 3, 7)), '2026-03-07');
  });

  test('sequência conta dias seguidos até ontem', () {
    final today = DateTime(2026, 3, 10);
    final s = [DateTime(2026, 3, 9), DateTime(2026, 3, 8), DateTime(2026, 3, 6)];
    expect(streakFrom(s, today), 2);
  });
}
