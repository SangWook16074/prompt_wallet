import 'package:equatable/equatable.dart';

sealed class ValueFailure extends Equatable {
  const ValueFailure();

  const factory ValueFailure.empty() = _Empty;
  const factory ValueFailure.tooLong({required int max, required int actual}) = _TooLong;
  const factory ValueFailure.invalidFormat(String reason) = _InvalidFormat;

  @override
  List<Object?> get props => [];
}

final class _Empty extends ValueFailure {
  const _Empty();
}

final class _TooLong extends ValueFailure {
  final int max;
  final int actual;
  const _TooLong({required this.max, required this.actual});
  @override
  List<Object?> get props => [max, actual];
}

final class _InvalidFormat extends ValueFailure {
  final String reason;
  const _InvalidFormat(this.reason);
  @override
  List<Object?> get props => [reason];
}

extension ValueFailureMatchers on ValueFailure {
  bool get isEmpty => this is _Empty;
  bool get isTooLong => this is _TooLong;
  bool get isInvalidFormat => this is _InvalidFormat;
}
