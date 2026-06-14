import 'package:flutter/services.dart';

/// 시스템 설정의 키보드 화면으로 점프. 사용자가 Prompt Wallet 키보드를 활성화하도록.
///
/// - iOS: 앱 자체 설정 페이지로 (iOS는 시스템 키보드 패널 직접 deeplink 불가)
/// - Android: `Settings.ACTION_INPUT_METHOD_SETTINGS` 로 모든 키보드 목록
class KeyboardSettings {
  static const MethodChannel _channel =
      MethodChannel('dev.sangwook.promptwallet/keyboard_settings');

  const KeyboardSettings();

  Future<void> open() async {
    try {
      await _channel.invokeMethod('open');
    } on MissingPluginException {
      // dev / web — no-op
    } on PlatformException {
      // 디바이스에서 설정 인텐트 실패 — UI에서 토스트 띄움
    }
  }
}
