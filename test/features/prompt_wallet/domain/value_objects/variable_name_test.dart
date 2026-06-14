import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/value_objects/variable_name.dart';

void main() {
  group('VariableName', () {
    test('한글/영문/숫자/언더스코어 허용', () {
      expect(VariableName('topic').isValid, isTrue);
      expect(VariableName('주제').isValid, isTrue);
      expect(VariableName('tone_1').isValid, isTrue);
      expect(VariableName('var2').isValid, isTrue);
    });

    test('공백/특수문자 금지', () {
      expect(VariableName('var name').isValid, isFalse);
      expect(VariableName('var-name').isValid, isFalse);
      expect(VariableName('var.name').isValid, isFalse);
    });

    test('빈 문자열 금지', () {
      expect(VariableName('').isValid, isFalse);
    });

    test('동등성', () {
      expect(VariableName('topic'), VariableName('topic'));
    });
  });
}
