import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:prompt_wallet/core/error/crash_reporter.dart';

/// iOS Share Extension이 App Group 컨테이너에 쌓아둔 inbox.jsonl을 읽어들이는 브리지.
/// Android는 받지 않는다 (Android는 receive_sharing_intent로 직접 흐름).
class ShareInboxReader {
  static const MethodChannel _channel =
      MethodChannel('dev.hansw.promptwallet/share_inbox');

  /// 쌓여있는 라인을 모두 읽어들이고, *읽은 직후 inbox를 비운다*.
  /// 라인은 `{ "body": "...", "source_url": "...?", "captured_at": "..." }` 형식.
  Future<List<ShareInboxEntry>> drain() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('read');
      if (raw == null || raw.isEmpty) return const [];
      final entries = <ShareInboxEntry>[];
      for (final line in raw) {
        try {
          final map = jsonDecode(line as String) as Map<String, dynamic>;
          final body = (map['body'] as String?)?.trim();
          if (body == null || body.isEmpty) continue;
          entries.add(ShareInboxEntry(
            body: body,
            sourceUrl: map['source_url'] as String?,
            folderId: map['folder_id'] as String?,
          ));
        } catch (e, st) {
          // 라인 하나가 깨져도 나머지는 계속 흡수하되, 데이터 손상 단서로 non-fatal 기록.
          CrashReporter.report(e, st,
              context: const ['platform:share_inbox_parse']);
        }
      }
      await _channel.invokeMethod('clear');
      return entries;
    } on PlatformException catch (e, st) {
      CrashReporter.report(e, st, context: const ['platform:share_inbox']);
      return const [];
    } on MissingPluginException {
      // Channel not registered (Android, simulator without Share Extension) → no-op
      return const [];
    }
  }
}

class ShareInboxEntry {
  final String body;
  final String? sourceUrl;
  final String? folderId;
  const ShareInboxEntry({required this.body, this.sourceUrl, this.folderId});
}
