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
      if (v != null) clean[k] = v;
    });
    await _analytics.logEvent(name: name, parameters: clean);
  }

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
}
