import 'dart:convert';

import 'package:prompt_wallet/core/database/tables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';

class PromptMapper {
  static Map<String, Object?> toRow(Prompt p) => {
        C.id: p.id,
        C.title: p.title,
        C.body: p.body,
        C.variables: p.variables.join(','),
        C.variableDefaults: jsonEncode(p.variableDefaults),
        C.folderId: p.folderId,
        C.isFavorite: p.isFavorite ? 1 : 0,
        C.isPinned: p.isPinned ? 1 : 0,
        C.usageCount: p.usage.count,
        C.lastUsedAt: p.usage.lastUsedAt?.millisecondsSinceEpoch,
        C.sourceUrl: p.source.url,
        C.sourceDomain: p.source.domain,
        C.sourceApp: p.source.app,
        C.capturedAt: p.source.capturedAt.millisecondsSinceEpoch,
        C.createdAt: p.createdAt.millisecondsSinceEpoch,
        C.updatedAt: p.updatedAt.millisecondsSinceEpoch,
        C.deletedAt: p.deletedAt?.millisecondsSinceEpoch,
        C.deviceId: p.deviceId,
        C.version: p.version,
      };

  static Prompt fromRow(Map<String, Object?> r) {
    final varsStr = (r[C.variables] as String?) ?? '';
    final vars = varsStr.isEmpty ? <String>[] : varsStr.split(',');
    final defaultsStr = (r[C.variableDefaults] as String?) ?? '{}';
    final defaults = (jsonDecode(defaultsStr) as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as String));
    return Prompt(
      id: r[C.id] as String,
      title: r[C.title] as String,
      body: r[C.body] as String,
      variables: vars,
      variableDefaults: defaults,
      folderId: r[C.folderId] as String?,
      isFavorite: (r[C.isFavorite] as int) == 1,
      isPinned: ((r[C.isPinned] as int?) ?? 0) == 1,
      source: PromptSource(
        url: r[C.sourceUrl] as String?,
        domain: r[C.sourceDomain] as String?,
        app: r[C.sourceApp] as String?,
        capturedAt:
            DateTime.fromMillisecondsSinceEpoch(r[C.capturedAt] as int, isUtc: true),
      ),
      usage: PromptUsage(
        count: r[C.usageCount] as int,
        lastUsedAt: r[C.lastUsedAt] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(r[C.lastUsedAt] as int, isUtc: true),
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(r[C.createdAt] as int, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r[C.updatedAt] as int, isUtc: true),
      deletedAt: r[C.deletedAt] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(r[C.deletedAt] as int, isUtc: true),
      deviceId: (r[C.deviceId] as String?) ?? 'local',
      version: (r[C.version] as int?) ?? 1,
    );
  }
}
