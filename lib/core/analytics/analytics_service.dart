import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Firebase Analytics + Crashlytics 얇은 래퍼.
/// - 호출부가 Firebase SDK에 직접 의존하지 않도록 한곳에 모아둠.
/// - 이벤트 이름은 snake_case, GA4 권장 길이(<=40자) 준수.
class AnalyticsService {
  AnalyticsService(this._analytics, this._crashlytics);

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  FirebaseAnalyticsObserver get navObserver =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  Future<void> logEvent(String name, {Map<String, Object?>? params}) async {
    final clean = <String, Object>{};
    params?.forEach((k, v) {
      if (v == null) return;
      // GA4 파라미터 값은 String 또는 num만 허용 → bool은 1/0으로 변환.
      clean[k] = v is bool ? (v ? 1 : 0) : v;
    });
    await _analytics.logEvent(name: name, parameters: clean);
  }

  /// 수동 screen_view. 라우트가 아닌 화면(예: 온보딩 게이트)에서 사용.
  Future<void> screenView(String name) =>
      _analytics.logScreenView(screenName: name);

  Future<void> setUserId(String? id) => _analytics.setUserId(id: id);

  Future<void> setUserProperty(String name, String? value) =>
      _analytics.setUserProperty(name: name, value: value);

  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
    Iterable<Object> information = const [],
  }) =>
      _crashlytics.recordError(error, stack,
          fatal: fatal, information: information);

  Future<void> log(String message) => _crashlytics.log(message);

  // ===== 도메인 이벤트 헬퍼 =====
  Future<void> promptSaved({
    required String source, // 'manual' | 'ios_share' | 'android_share'
    required int bodyLength,
    bool hasSourceUrl = false,
    String? folderId,
  }) =>
      logEvent('prompt_saved', params: {
        'source': source,
        'body_length': bodyLength,
        'has_source_url': hasSourceUrl,
        'folder_id': folderId,
      });

  Future<void> promptUsed({required String promptId}) =>
      logEvent('prompt_used', params: {'prompt_id': promptId});

  Future<void> folderCreated() => logEvent('folder_created');

  Future<void> shareIntake({required String platform, required int count}) =>
      logEvent('share_intake', params: {
        'platform': platform,
        'count': count,
      });

  // ===== 유저 액션 이벤트 (메타데이터만 — 프롬프트 본문/검색어 텍스트는 전송 안 함) =====

  /// 검색 실행. 검색어 텍스트는 담지 않고 길이/결과 수만 보낸다.
  Future<void> searchPerformed({
    required int queryLength,
    required int resultCount,
  }) =>
      logEvent('search_performed', params: {
        'query_length': queryLength,
        'result_count': resultCount,
      });

  Future<void> promptFavorited({required bool value}) =>
      logEvent('prompt_favorited', params: {'value': value});

  Future<void> promptPinned({required bool value}) =>
      logEvent('prompt_pinned', params: {'value': value});

  Future<void> promptDeleted() => logEvent('prompt_deleted');

  Future<void> folderOpened({required bool isSystem, String? folderId}) =>
      logEvent('folder_opened', params: {
        'is_system': isSystem,
        'folder_id': folderId,
      });

  Future<void> folderDeleted() => logEvent('folder_deleted');

  Future<void> folderRenamed() => logEvent('folder_renamed');

  Future<void> foldersReordered({required int count}) =>
      logEvent('folders_reordered', params: {'count': count});

  Future<void> clipboardSuggestionShown() =>
      logEvent('clipboard_suggestion_shown');

  Future<void> clipboardSuggestionAccepted() =>
      logEvent('clipboard_suggestion_accepted');

  Future<void> clipboardSuggestionDismissed({required bool muted}) =>
      logEvent('clipboard_suggestion_dismissed', params: {'muted': muted});

  Future<void> editorOpened({required bool isEditing}) =>
      logEvent('editor_opened', params: {'is_editing': isEditing});

  Future<void> onboardingCompleted() => logEvent('onboarding_completed');
}
