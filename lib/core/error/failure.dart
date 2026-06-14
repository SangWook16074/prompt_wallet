import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';

sealed class Failure extends Equatable {
  const Failure();
  @override
  List<Object?> get props => [];
}

final class DatabaseFailure extends Failure {
  final String message;
  const DatabaseFailure(this.message);
  @override
  List<Object?> get props => [message];
}

final class NotFoundFailure extends Failure {
  final String entity;
  final String id;
  const NotFoundFailure(this.entity, this.id);
  @override
  List<Object?> get props => [entity, id];
}

final class ValidationFailure extends Failure {
  final ValueFailure cause;
  const ValidationFailure(this.cause);
  @override
  List<Object?> get props => [cause];
}

final class PinLimitFailure extends Failure {
  final int max;
  const PinLimitFailure(this.max);
  @override
  List<Object?> get props => [max];
}

final class UnexpectedFailure extends Failure {
  final String message;
  final Object? cause;
  const UnexpectedFailure(this.message, {this.cause});
  @override
  List<Object?> get props => [message, cause];
}
