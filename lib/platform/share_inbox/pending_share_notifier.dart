import 'package:flutter/foundation.dart';

/// Android: SEND intent로 들어온 텍스트를 메인 앱(HomePage)에 전달.
/// HomePage가 listener로 잡아서 폴더 picker bottom sheet를 띄운다.
///
/// iOS는 Share Extension이 자체 UI로 폴더 선택을 끝내므로 이 notifier를 안 거친다.
class PendingShareNotifier extends ValueNotifier<PendingShare?> {
  PendingShareNotifier() : super(null);

  void push(PendingShare s) {
    value = s;
  }

  void clear() {
    value = null;
  }
}

class PendingShare {
  final String body;
  final String? sourceUrl;
  const PendingShare({required this.body, this.sourceUrl});
}
