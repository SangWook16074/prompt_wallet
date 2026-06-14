import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/value_objects/prompt_title.dart';

void main() {
  group('PromptTitle', () {
    test('정상 문자열이면 trim 후 right(String)을 보유한다', () {
      final t = PromptTitle('  Hello  ');
      expect(t.value, right('Hello'));
      expect(t.getOrCrash, 'Hello');
      expect(t.isValid, isTrue);
    });

    test('빈 문자열은 ValueFailure.empty', () {
      final t = PromptTitle('   ');
      expect(t.value.isLeft(), isTrue);
      expect(t.value.swap().getOrElse(() => throw 'x').isEmpty, isTrue);
    });

    test('80자를 초과하면 ValueFailure.tooLong', () {
      final t = PromptTitle('a' * 81);
      expect(t.value.isLeft(), isTrue);
      expect(t.value.swap().getOrElse(() => throw 'x').isTooLong, isTrue);
    });

    test('정확히 80자는 허용', () {
      final t = PromptTitle('a' * 80);
      expect(t.isValid, isTrue);
    });

    test('동등성: 같은 raw면 동등', () {
      expect(PromptTitle('hi'), PromptTitle('hi'));
    });
  });
}
