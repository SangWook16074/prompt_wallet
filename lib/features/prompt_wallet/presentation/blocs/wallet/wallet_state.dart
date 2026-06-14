import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';

enum WalletStatus { initial, loading, ready, failure }

class WalletState extends Equatable {
  final WalletStatus status;
  final List<Prompt> prompts;       // 화면에 표시되는 (이미 필터링된)
  final List<Prompt> allPrompts;    // 원본
  final List<Folder> folders;
  final String? selectedFolderId;   // null=Inbox 'all'=전체 'favorites'=즐겨찾기 or 폴더id
  final String searchQuery;
  final Failure? failure;
  final String? lastSavedPromptId;  // toast/하이라이트용
  final String? lastError;          // 사용자 표시용
  final String? clipboardSuggestion; // 비어있지 않으면 SuggestionBanner 노출
  final bool clipboardMutedForSession;

  const WalletState({
    this.status = WalletStatus.initial,
    this.prompts = const [],
    this.allPrompts = const [],
    this.folders = const [],
    this.selectedFolderId = 'all',
    this.searchQuery = '',
    this.failure,
    this.lastSavedPromptId,
    this.lastError,
    this.clipboardSuggestion,
    this.clipboardMutedForSession = false,
  });

  WalletState copyWith({
    WalletStatus? status,
    List<Prompt>? prompts,
    List<Prompt>? allPrompts,
    List<Folder>? folders,
    Object? selectedFolderId = _sentinel,
    String? searchQuery,
    Failure? failure,
    Object? lastSavedPromptId = _sentinel,
    Object? lastError = _sentinel,
    Object? clipboardSuggestion = _sentinel,
    bool? clipboardMutedForSession,
  }) =>
      WalletState(
        status: status ?? this.status,
        prompts: prompts ?? this.prompts,
        allPrompts: allPrompts ?? this.allPrompts,
        folders: folders ?? this.folders,
        selectedFolderId: selectedFolderId == _sentinel
            ? this.selectedFolderId
            : selectedFolderId as String?,
        searchQuery: searchQuery ?? this.searchQuery,
        failure: failure ?? this.failure,
        lastSavedPromptId: lastSavedPromptId == _sentinel
            ? this.lastSavedPromptId
            : lastSavedPromptId as String?,
        lastError:
            lastError == _sentinel ? this.lastError : lastError as String?,
        clipboardSuggestion: clipboardSuggestion == _sentinel
            ? this.clipboardSuggestion
            : clipboardSuggestion as String?,
        clipboardMutedForSession:
            clipboardMutedForSession ?? this.clipboardMutedForSession,
      );

  static const _sentinel = Object();

  @override
  List<Object?> get props => [
        status,
        prompts,
        allPrompts,
        folders,
        selectedFolderId,
        searchQuery,
        failure,
        lastSavedPromptId,
        lastError,
        clipboardSuggestion,
        clipboardMutedForSession,
      ];
}
