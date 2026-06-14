import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/core/util/clock.dart';

void main() {
  group('SystemClock', () {
    test('now()는 현재 시각을 리턴한다 (단조 증가 보장)', () {
      const clock = SystemClock();
      final a = clock.now();
      final b = clock.now();
      expect(a.isBefore(b) || a.isAtSameMomentAs(b), isTrue);
    });
  });

  group('FakeClock', () {
    test('생성자에 주어진 시각을 고정해서 리턴한다', () {
      final fixed = DateTime.utc(2026, 6, 12, 12, 0, 0);
      final clock = FakeClock(fixed);
      expect(clock.now(), fixed);
      expect(clock.now(), fixed);
    });

    test('advance()로 시각을 앞으로 이동시킬 수 있다', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1));
      clock.advance(const Duration(hours: 2));
      expect(clock.now(), DateTime.utc(2026, 1, 1, 2));
    });

    test('set()으로 시각을 임의로 설정할 수 있다', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1));
      clock.set(DateTime.utc(2030, 5, 5));
      expect(clock.now(), DateTime.utc(2030, 5, 5));
    });
  });
}
