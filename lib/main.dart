import 'dart:async';
import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'package:prompt_wallet/app/app.dart';
import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
import 'package:prompt_wallet/core/error/crash_reporter.dart';
import 'package:prompt_wallet/core/observability/app_bloc_observer.dart';
import 'package:prompt_wallet/core/database/app_database.dart';
import 'package:prompt_wallet/core/database/tables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/ensure_inbox_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';
import 'package:prompt_wallet/firebase_options.dart';
import 'package:prompt_wallet/platform/share_inbox/pending_share_notifier.dart';
import 'package:prompt_wallet/platform/share_inbox/share_inbox_reader.dart';
import 'package:prompt_wallet/platform/snapshot/snapshot_syncer.dart';
import 'package:prompt_wallet/platform/snapshot/wallet_snapshot.dart';

Future<void> main() async {
  // runZonedGuarded로 비동기 에러까지 잡아 Crashlytics로 보낸다.
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF0A0A0A),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Debug 빌드에선 Crashlytics 수집을 끄고, Release에서만 켠다.
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(!kDebugMode);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    // 데이터/플랫폼 계층이 catch로 삼키던 "버그성" 예외를 non-fatal로 흘려보낼 sink.
    // (fatal 크래시는 위의 FlutterError/PlatformDispatcher 훅이 담당)
    CrashReporter.register((error, stack, {context = const []}) {
      FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        fatal: false,
        information: context.toList(),
      );
    });
    // 어떤 Bloc 핸들러에서 던져져도 놓치지 않도록 전역 옵저버 등록.
    Bloc.observer = const AppBlocObserver();

    await configureDependencies();
    // Firebase 인스턴스가 살아있는 상태에서만 등록. 테스트는 di.dart를 거치므로 영향 없음.
    if (!sl.isRegistered<AnalyticsService>()) {
      sl.registerLazySingleton<AnalyticsService>(
        () => AnalyticsService(
          FirebaseAnalytics.instance,
          FirebaseCrashlytics.instance,
        ),
      );
    }
    await _runApp();
  }, (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  });
}

Future<void> _runApp() async {

  // 기본 카테고리 보장 + 미분류 prompt 마이그레이션. 두 작업 모두 첫 부팅 1회성.
  await sl<EnsureInboxFolder>().call();
  await _migrateUncategorizedToInbox();

  // 두 가지 공유 흡수 경로:
  //   1) Android: receive_sharing_intent → MainActivity SEND intent
  //   2) iOS:     Share Extension이 inbox.jsonl에 append → ShareInboxReader가 drain
  // 부팅 시 배경 흡수 작업은 실패해도 UI 렌더는 막지 않는다. 예외는 non-fatal로 기록.
  _wireShareIntake();
  await _guardStartup('drain_ios_inbox', _drainIosInbox);
  await _guardStartup('drain_keyboard_usage', _drainKeyboardUsage);
  await _guardStartup('snapshot_syncer_start', () => sl<SnapshotSyncer>().start());

  runApp(const PromptWalletApp());
}

/// 부팅용 배경 작업 래퍼: 예외를 non-fatal로 기록하고 삼켜서 runApp을 막지 않는다.
Future<void> _guardStartup(String label, Future<void> Function() body) async {
  try {
    await body();
  } catch (e, st) {
    CrashReporter.report(e, st, context: ['startup:$label']);
  }
}

/// 기존에 폴더 없이 저장된 prompt들을 Inbox로 이주.
/// "기본 카테고리" 도입 이전 데이터 호환용 — 1회성, idempotent.
Future<void> _migrateUncategorizedToInbox() async {
  final db = sl<AppDatabase>().db;
  await db.rawUpdate(
    'UPDATE ${T.prompts} SET ${C.folderId} = ? '
    'WHERE ${C.folderId} IS NULL AND ${C.deletedAt} IS NULL',
    [EnsureInboxFolder.inboxFolderId],
  );
}

Future<void> _drainKeyboardUsage() async {
  final events = await const WalletSnapshotWriter().drainUsage();
  if (events.isEmpty) return;
  final repo = sl<PromptRepository>();
  for (final e in events) {
    await repo.recordUsage(e.promptId, e.usedAt);
  }
}

void _wireShareIntake() {
  if (!Platform.isAndroid) return; // iOS는 별도 경로
  ReceiveSharingIntent.instance.getMediaStream().listen(_ingestFiles);
  ReceiveSharingIntent.instance.getInitialMedia().then((files) {
    _ingestFiles(files);
    ReceiveSharingIntent.instance.reset();
  });
}

void _ingestFiles(List<SharedMediaFile> files) {
  // Android: 즉시 저장하지 않고 HomePage의 폴더 picker로 넘김.
  // 여러 텍스트가 동시에 들어오면 마지막 것만 picker에 노출되고, 이전 것은 기본 Inbox로 저장.
  final notifier = sl<PendingShareNotifier>();
  final save = sl<SavePrompt>();
  PendingShare? lastPending;
  var count = 0;
  for (final f in files) {
    final text = f.path;
    if (text.trim().isEmpty) continue;
    final isUrl = text.startsWith('http://') || text.startsWith('https://');
    // 이전에 들어온 pending이 있으면 그건 Inbox로 즉시 저장하고 새 것만 picker로
    if (lastPending != null) {
      save(SavePromptParams(
        title: '',
        body: lastPending.body,
        sourceUrl: lastPending.sourceUrl,
      ));
    }
    lastPending = PendingShare(body: text, sourceUrl: isUrl ? text : null);
    count++;
  }
  if (lastPending != null) notifier.push(lastPending);
  if (count > 0) {
    unawaited(sl<AnalyticsService>()
        .shareIntake(platform: 'android', count: count));
  }
}

Future<void> _drainIosInbox() async {
  if (!Platform.isIOS) return;
  final reader = ShareInboxReader();
  final entries = await reader.drain();
  if (entries.isEmpty) return;
  final save = sl<SavePrompt>();
  for (final e in entries) {
    await save(SavePromptParams(
      title: '',
      body: e.body,
      sourceUrl: e.sourceUrl,
      folderId: e.folderId,
    ));
  }
  unawaited(sl<AnalyticsService>()
      .shareIntake(platform: 'ios', count: entries.length));
}
