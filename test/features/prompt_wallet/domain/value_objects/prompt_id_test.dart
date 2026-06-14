import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/value_objects/prompt_id.dart';

void main() {
  group('PromptId', () {
    test('비어있지 않은 문자열은 valid', () {
      final id = PromptId('abc-123');
      expect(id.isValid, isTrue);
      expect(id.getOrCrash, 'abc-123');
    });

    test('빈 문자열은 empty failure', () {
      final id = PromptId('');
      expect(id.isValid, isFalse);
    });

    test('동등성', () {
      expect(PromptId('a'), PromptId('a'));
      expect(PromptId('a'), isNot(PromptId('b')));
    });
  });
}
