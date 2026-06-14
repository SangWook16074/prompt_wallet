import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 앱 전역 플래그 보관. 비밀번호급은 아니지만 시스템 표준 보안 저장소를 그대로 사용한다.
/// (별도 dep 추가 회피 — flutter_secure_storage가 이미 pubspec에 있음)
class AppPreferences {
  static const _kOnboardingSeen = 'onboarding_seen_v1';

  final FlutterSecureStorage _storage;
  const AppPreferences({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<bool> hasSeenOnboarding() async {
    final v = await _storage.read(key: _kOnboardingSeen);
    return v == '1';
  }

  Future<void> markOnboardingSeen() async {
    await _storage.write(key: _kOnboardingSeen, value: '1');
  }
}
