import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:prompt_wallet/core/error/crash_reporter.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';

/// 키보드 확장(iOS/Android)이 read-only로 소비할 JSON 스냅샷을 네이티브 측 공유
/// 저장소(iOS App Group / Android internal storage)에 쓰는 브리지.
///
/// 키보드는 메인 앱 프로세스와 분리되어 있으므로 SQLite를 직접 열지 않고
/// `snapshot.json`만 읽는다. 메인 앱이 WalletBloc state 변경 시점마다 이 클래스의
/// `write`를 호출한다.
///
/// **사용량 역방향 채널**: 키보드가 카드를 사용하면 `usage_inbox.jsonl`에 라인을
/// append. 메인 앱이 다음 부팅/foreground 시 [drainUsage]로 흡수한다.
class WalletSnapshotWriter {
  static const MethodChannel _channel =
      MethodChannel('dev.hansw.promptwallet/snapshot');

  const WalletSnapshotWriter();

  Future<void> write({
    required List<Prompt> prompts,
    required List<Folder> folders,
  }) async {
    final payload = {
      'version': 1,
      'generated_at': DateTime.now().toUtc().toIso8601String(),
      'folders': folders.where((f) => f.deletedAt == null).map(_folderJson).toList(),
      'prompts': prompts
          .where((p) => p.deletedAt == null)
          .map(_promptJson)
          .toList(),
    };
    try {
      await _channel.invokeMethod('write', jsonEncode(payload));
    } on MissingPluginException {
      // dev/web/test 환경 — 무시.
    } on PlatformException catch (e, st) {
      // 디스크 풀 등 — 다음 변경 시 다시 시도하되, 원인 파악용으로 non-fatal 기록.
      CrashReporter.report(e, st, context: const ['platform:snapshot_write']);
    }
  }

  Future<List<UsageEvent>> drainUsage() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('drain_usage');
      if (raw == null || raw.isEmpty) return const [];
      final events = <UsageEvent>[];
      for (final line in raw) {
        try {
          final map = jsonDecode(line as String) as Map<String, dynamic>;
          final id = map['prompt_id'] as String?;
          if (id == null || id.isEmpty) continue;
          final usedAt = DateTime.tryParse(map['used_at'] as String? ?? '');
          events.add(UsageEvent(promptId: id, usedAt: usedAt ?? DateTime.now()));
        } catch (e, st) {
          // 라인 하나가 깨져도 전체 흡수는 계속하되, 데이터 손상 단서로 non-fatal 기록.
          CrashReporter.report(e, st,
              context: const ['platform:drain_usage_parse']);
        }
      }
      return events;
    } on MissingPluginException {
      return const [];
    } on PlatformException catch (e, st) {
      CrashReporter.report(e, st, context: const ['platform:drain_usage']);
      return const [];
    }
  }

  Map<String, dynamic> _folderJson(Folder f) => {
        'id': f.id,
        'name': f.name,
        'position': f.position,
        'color_hex': f.colorHex,
        'icon_name': f.iconName,
      };

  Map<String, dynamic> _promptJson(Prompt p) => {
        'id': p.id,
        'title': p.title,
        'body': p.body,
        'folder_id': p.folderId,
        'is_favorite': p.isFavorite,
        'is_pinned': p.isPinned,
        'variables': p.variables,
        'variable_defaults': p.variableDefaults,
        'usage_count': p.usage.count,
        'last_used_at': p.usage.lastUsedAt?.toUtc().toIso8601String(),
        'updated_at': p.updatedAt.toUtc().toIso8601String(),
      };
}

class UsageEvent {
  final String promptId;
  final DateTime usedAt;
  const UsageEvent({required this.promptId, required this.usedAt});
}
