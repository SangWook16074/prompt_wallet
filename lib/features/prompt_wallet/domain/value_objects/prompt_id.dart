import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/core/value_object/value_object.dart';

class PromptId extends ValueObject<String> {
  @override
  final Either<ValueFailure, String> value;

  factory PromptId(String raw) {
    if (raw.isEmpty) return const PromptId._(Left(ValueFailure.empty()));
    return PromptId._(Right(raw));
  }

  const PromptId._(this.value);
}

class FolderId extends ValueObject<String> {
  @override
  final Either<ValueFailure, String> value;

  factory FolderId(String raw) {
    if (raw.isEmpty) return const FolderId._(Left(ValueFailure.empty()));
    return FolderId._(Right(raw));
  }

  const FolderId._(this.value);
}
