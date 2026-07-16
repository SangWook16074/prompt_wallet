/// 앱 전역의 "버그성 예외" 수집을 위한 단일 choke point.
///
/// 데이터/플랫폼 계층이 Firebase SDK나 `app/di.dart`(sl)에 직접 의존하지 않도록,
/// static 콜백 sink 하나만 둔다. `main`에서 Firebase 초기화 직후 sink를 등록하고,
/// repository·platform 계층은 catch 블록에서 [report]만 호출한다.
///
/// - sink 미등록(테스트/초기 부팅 이전)에서는 완전한 no-op → 테스트 경로 안전.
/// - 여기서 다루는 것은 **버그성 non-fatal 예외**뿐이다. 예상된 비즈니스 실패
///   (PinLimit, 검증 실패, NotFound 등)는 애초에 이 경로로 오면 안 된다.
typedef ErrorSink = void Function(
  Object error,
  StackTrace stack, {
  Iterable<Object> context,
});

class CrashReporter {
  CrashReporter._();

  static ErrorSink? _sink;

  /// main에서 1회 등록. 이후 [report] 호출이 실제 Crashlytics로 흐른다.
  static void register(ErrorSink sink) => _sink = sink;

  /// 테스트에서 상태를 되돌리고 싶을 때.
  static void reset() => _sink = null;

  /// 버그성 예외를 non-fatal로 기록. sink 미등록이면 조용히 무시.
  /// [context]는 발생 위치 힌트(예: `['repo:prompt']`)로 Crashlytics에 함께 남는다.
  static void report(
    Object error,
    StackTrace stack, {
    Iterable<Object> context = const [],
  }) {
    _sink?.call(error, stack, context: context);
  }
}
