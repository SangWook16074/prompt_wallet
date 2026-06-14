import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';

sealed class WalletEvent extends Equatable {
  const WalletEvent();
  @override
  List<Object?> get props => [];
}

final class WalletStarted extends WalletEvent {
  const WalletStarted();
}

/// folderId == null  → Inbox (폴더 미지정)
/// folderId == 'all' → 전체
/// folderId == 'favorites' → 즐겨찾기
/// 그 외 → 특정 폴더 id
final class WalletFolderSelected extends WalletEvent {
  final String? folderId;
  const WalletFolderSelected(this.folderId);
  @override
  List<Object?> get props => [folderId];
}

final class WalletSearchChanged extends WalletEvent {
  final String query;
  const WalletSearchChanged(this.query);
  @override
  List<Object?> get props => [query];
}

final class WalletPromptSaveRequested extends WalletEvent {
  final SavePromptParams params;
  const WalletPromptSaveRequested(this.params);
  @override
  List<Object?> get props => [params];
}

final class WalletPromptToggleFavorite extends WalletEvent {
  final String id;
  const WalletPromptToggleFavorite(this.id);
  @override
  List<Object?> get props => [id];
}

final class WalletPromptTogglePin extends WalletEvent {
  final String id;
  const WalletPromptTogglePin(this.id);
  @override
  List<Object?> get props => [id];
}

final class WalletPromptDeleteRequested extends WalletEvent {
  final String id;
  const WalletPromptDeleteRequested(this.id);
  @override
  List<Object?> get props => [id];
}

final class WalletFolderCreateRequested extends WalletEvent {
  final String name;
  final String? colorHex;
  const WalletFolderCreateRequested(this.name, {this.colorHex});
  @override
  List<Object?> get props => [name, colorHex];
}

final class WalletFolderDeleteRequested extends WalletEvent {
  final String id;
  const WalletFolderDeleteRequested(this.id);
  @override
  List<Object?> get props => [id];
}

/// 이름 + 색상을 한 번에 갱신한다. (둘 중 하나만 바뀌어도 OK)
final class WalletFolderUpdateRequested extends WalletEvent {
  final String id;
  final String name;
  final String colorHex;
  const WalletFolderUpdateRequested(
    this.id, {
    required this.name,
    required this.colorHex,
  });
  @override
  List<Object?> get props => [id, name, colorHex];
}

final class WalletPromptUsed extends WalletEvent {
  final String id;
  const WalletPromptUsed(this.id);
  @override
  List<Object?> get props => [id];
}

/// 사용자 드래그로 결정된 새 카테고리 순서. orderedIds[i]가 i번째 위치.
final class WalletFoldersReordered extends WalletEvent {
  final List<String> orderedIds;
  const WalletFoldersReordered(this.orderedIds);
  @override
  List<Object?> get props => [orderedIds];
}

final class WalletRefreshRequested extends WalletEvent {
  const WalletRefreshRequested();
}

/// App이 foreground로 들어오거나 cold start 시 호출.
/// 클립보드 텍스트를 1회 검사해 자동 저장 제안을 띄울지 결정한다.
final class WalletClipboardChecked extends WalletEvent {
  final String? text;
  const WalletClipboardChecked(this.text);
  @override
  List<Object?> get props => [text];
}

final class WalletClipboardSuggestionAccepted extends WalletEvent {
  const WalletClipboardSuggestionAccepted();
}

final class WalletClipboardSuggestionDismissed extends WalletEvent {
  /// true면 세션 끝까지 다시 묻지 않음
  final bool sessionMute;
  const WalletClipboardSuggestionDismissed({this.sessionMute = false});
  @override
  List<Object?> get props => [sessionMute];
}
