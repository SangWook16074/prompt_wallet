import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';

class Prompt extends Equatable {
  final String id;
  final String title;
  final String body;
  final List<String> variables;
  final Map<String, String> variableDefaults;
  final List<String> tags;
  final String? folderId;
  final bool isFavorite;
  final bool isPinned;
  final PromptSource source;
  final PromptUsage usage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String deviceId;
  final int version;

  const Prompt({
    required this.id,
    required this.title,
    required this.body,
    this.variables = const [],
    this.variableDefaults = const {},
    this.tags = const [],
    this.folderId,
    this.isFavorite = false,
    this.isPinned = false,
    required this.source,
    this.usage = const PromptUsage(),
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.deviceId = 'local',
    this.version = 1,
  });

  bool get hasVariables => variables.isNotEmpty;

  Prompt copyWith({
    String? title,
    String? body,
    List<String>? variables,
    Map<String, String>? variableDefaults,
    List<String>? tags,
    String? folderId,
    bool clearFolder = false,
    bool? isFavorite,
    bool? isPinned,
    PromptSource? source,
    PromptUsage? usage,
    DateTime? updatedAt,
    DateTime? deletedAt,
    int? version,
  }) =>
      Prompt(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        variables: variables ?? this.variables,
        variableDefaults: variableDefaults ?? this.variableDefaults,
        tags: tags ?? this.tags,
        folderId: clearFolder ? null : (folderId ?? this.folderId),
        isFavorite: isFavorite ?? this.isFavorite,
        isPinned: isPinned ?? this.isPinned,
        source: source ?? this.source,
        usage: usage ?? this.usage,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        deviceId: deviceId,
        version: version ?? this.version,
      );

  @override
  List<Object?> get props => [
        id, title, body, variables, variableDefaults, tags, folderId,
        isFavorite, isPinned, source, usage, createdAt, updatedAt, deletedAt,
        deviceId, version,
      ];
}
