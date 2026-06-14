import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';

abstract class ValueObject<T> extends Equatable {
  const ValueObject();

  Either<ValueFailure, T> get value;

  bool get isValid => value.isRight();

  T get getOrCrash =>
      value.fold((f) => throw StateError('ValueObject invalid: $f'), id);

  @override
  List<Object?> get props => [value];
}
