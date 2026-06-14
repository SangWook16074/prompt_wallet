import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';

void main() {
  test('DatabaseFailure는 같은 메시지면 동등하다', () {
    expect(
      const DatabaseFailure('disk full'),
      const DatabaseFailure('disk full'),
    );
    expect(
      const DatabaseFailure('a'),
      isNot(const DatabaseFailure('b')),
    );
  });

  test('NotFoundFailure는 entity+id로 동등성 비교한다', () {
    expect(
      const NotFoundFailure('Prompt', 'x'),
      const NotFoundFailure('Prompt', 'x'),
    );
    expect(
      const NotFoundFailure('Prompt', 'x'),
      isNot(const NotFoundFailure('Folder', 'x')),
    );
  });

  test('ValidationFailure는 cause로 동등성 비교한다', () {
    expect(
      const ValidationFailure(ValueFailure.empty()),
      const ValidationFailure(ValueFailure.empty()),
    );
  });
}
