import 'package:equatable/equatable.dart';

class PromptSource extends Equatable {
  final String? url;
  final String? domain;
  final String? app;
  final DateTime capturedAt;

  const PromptSource({
    this.url,
    this.domain,
    this.app,
    required this.capturedAt,
  });

  PromptSource copyWith({
    String? url,
    String? domain,
    String? app,
    DateTime? capturedAt,
  }) =>
      PromptSource(
        url: url ?? this.url,
        domain: domain ?? this.domain,
        app: app ?? this.app,
        capturedAt: capturedAt ?? this.capturedAt,
      );

  @override
  List<Object?> get props => [url, domain, app, capturedAt];
}

class PromptUsage extends Equatable {
  final int count;
  final DateTime? lastUsedAt;

  const PromptUsage({this.count = 0, this.lastUsedAt});

  PromptUsage copyWith({int? count, DateTime? lastUsedAt}) =>
      PromptUsage(count: count ?? this.count, lastUsedAt: lastUsedAt ?? this.lastUsedAt);

  PromptUsage incremented(DateTime at) =>
      PromptUsage(count: count + 1, lastUsedAt: at);

  @override
  List<Object?> get props => [count, lastUsedAt];
}
