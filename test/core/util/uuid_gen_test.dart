import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';

void main() {
  group('UuidV4Gen', () {
    test('newId()는 비어있지 않은 36자 문자열을 리턴한다', () {
      const gen = UuidV4Gen();
      final id = gen.newId();
      expect(id.length, 36);
      expect(id, matches(RegExp(r'^[0-9a-f-]{36}$')));
    });

    test('연속 호출 시 서로 다른 ID가 나온다', () {
      const gen = UuidV4Gen();
      expect(gen.newId(), isNot(gen.newId()));
    });
  });

  group('FakeUuid', () {
    test('주어진 리스트를 순서대로 리턴한다', () {
      final gen = FakeUuid(['a', 'b', 'c']);
      expect(gen.newId(), 'a');
      expect(gen.newId(), 'b');
      expect(gen.newId(), 'c');
    });

    test('리스트가 소진되면 마지막 값을 반복 리턴한다', () {
      final gen = FakeUuid(['only']);
      expect(gen.newId(), 'only');
      expect(gen.newId(), 'only');
    });
  });
}
