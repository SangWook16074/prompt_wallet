import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/core/value_object/value_object.dart';

class PromptTitle extends ValueObject<String> {
  static const int maxLength = 80;

  @override
  final Either<ValueFailure, String> value;

  factory PromptTitle(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const PromptTitle._(Left(ValueFailure.empty()));
    }
    if (trimmed.length > maxLength) {
      return PromptTitle._(
        Left(ValueFailure.tooLong(max: maxLength, actual: trimmed.length)),
      );
    }
    return PromptTitle._(Right(trimmed));
  }

  const PromptTitle._(this.value);
}
