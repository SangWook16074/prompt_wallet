import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/core/value_object/value_object.dart';

class VariableName extends ValueObject<String> {
  // Unicode letter/digit + underscore. No whitespace/punctuation.
  static final RegExp _pattern = RegExp(r'^[\p{L}\p{N}_]+$', unicode: true);

  @override
  final Either<ValueFailure, String> value;

  factory VariableName(String raw) {
    if (raw.isEmpty) return const VariableName._(Left(ValueFailure.empty()));
    if (!_pattern.hasMatch(raw)) {
      return const VariableName._(
        Left(ValueFailure.invalidFormat('letters/digits/_ only')),
      );
    }
    return VariableName._(Right(raw));
  }

  const VariableName._(this.value);
}
