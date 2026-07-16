import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/create_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/delete_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_favorite.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_pin.dart';
import 'package:prompt_wallet/core/error/failure.dart';

import 'wallet_event.dart';
import 'wallet_state.dart';

class WalletBloc extends Bloc<WalletEvent, WalletState> {
  final PromptRepository _promptRepo;
  final FolderRepository _folderRepo;
  final SavePrompt _save;
  final ToggleFavorite _toggle;
  final TogglePin _togglePin;
  final DeletePrompt _delete;
  final CreateFolder _createFolder;
  final Clock _clock;

  StreamSubscription? _promptSub;
  StreamSubscription? _folderSub;
  Timer? _searchDebounce;

  WalletBloc({
    required PromptRepository promptRepo,
    required FolderRepository folderRepo,
    required SavePrompt save,
    required ToggleFavorite toggle,
    required TogglePin togglePin,
    required DeletePrompt delete,
    required CreateFolder createFolder,
    required Clock clock,
  })  : _promptRepo = promptRepo,
        _folderRepo = folderRepo,
        _save = save,
        _toggle = toggle,
        _togglePin = togglePin,
        _delete = delete,
        _createFolder = createFolder,
        _clock = clock,
        super(const WalletState()) {
    on<WalletStarted>(_onStarted);
    on<WalletFolderSelected>(_onFolderSelected);
    on<WalletSearchChanged>(_onSearchChanged);
    on<WalletPromptSaveRequested>(_onSave);
    on<WalletPromptToggleFavorite>(_onToggle);
    on<WalletPromptTogglePin>(_onTogglePin);
    on<WalletPromptDeleteRequested>(_onDelete);
    on<WalletFolderCreateRequested>(_onCreateFolder);
    on<WalletFolderDeleteRequested>(_onDeleteFolder);
    on<WalletFolderUpdateRequested>(_onUpdateFolder);
    on<WalletFoldersReordered>(_onReorderFolders);
    on<WalletPromptUsed>(_onUsed);
    on<WalletRefreshRequested>((_, emit) => _refresh(emit));
    on<WalletClipboardChecked>(_onClipboardChecked);
    on<WalletClipboardSuggestionAccepted>(_onClipboardAccepted);
    on<WalletClipboardSuggestionDismissed>(_onClipboardDismissed);
  }

  Future<void> _onStarted(WalletStarted e, Emitter<WalletState> emit) async {
    emit(state.copyWith(status: WalletStatus.loading));
    await _refresh(emit);

    // 변경 스트림 구독: 백그라운드에서 inbox.jsonl이 들어와도 자동 갱신
    _promptSub?.cancel();
    _promptSub = _promptRepo.watchAll().listen((prompts) {
      if (isClosed) return;
      add(const WalletRefreshRequested());
    });
    _folderSub?.cancel();
    _folderSub = _folderRepo.watchAll().listen((folders) {
      if (isClosed) return;
      add(const WalletRefreshRequested());
    });
  }

  Future<void> _refresh(Emitter<WalletState> emit) async {
    final promptsResult = await _promptRepo.findByFolder(null);
    final foldersResult = await _folderRepo.all();
    final prompts = promptsResult.getOrElse(() => <Prompt>[]);
    final folders = foldersResult.getOrElse(() => <Folder>[]);
    emit(state.copyWith(
      status: WalletStatus.ready,
      allPrompts: prompts,
      folders: folders,
      prompts: _applyFilter(prompts, state.selectedFolderId, state.searchQuery),
    ));
  }

  Future<void> _onFolderSelected(
      WalletFolderSelected e, Emitter<WalletState> emit) async {
    emit(state.copyWith(
      selectedFolderId: e.folderId,
      prompts: _applyFilter(state.allPrompts, e.folderId, state.searchQuery),
    ));
  }

  Future<void> _onSearchChanged(
      WalletSearchChanged e, Emitter<WalletState> emit) async {
    emit(state.copyWith(
      searchQuery: e.query,
      prompts: _applyFilter(state.allPrompts, state.selectedFolderId, e.query),
    ));
    _scheduleSearchAnalytics(e.query);
  }

  /// 검색은 키 입력마다 발생하므로 500ms 디바운스 후 1회만 로깅한다.
  /// 검색어 텍스트는 보내지 않고 길이/결과 수(메타데이터)만 전송.
  void _scheduleSearchAnalytics(String query) {
    _searchDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) return;
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      final lower = q.toLowerCase();
      // HomePage 검색 결과와 동일한 기준(제목/본문/태그 contains)으로 개수 산정.
      final count = state.allPrompts
          .where((p) =>
              p.title.toLowerCase().contains(lower) ||
              p.body.toLowerCase().contains(lower) ||
              p.tags.any((t) => t.toLowerCase().contains(lower)))
          .length;
      unawaited(_analytics?.searchPerformed(
        queryLength: q.length,
        resultCount: count,
      ));
    });
  }

  Future<void> _onSave(
      WalletPromptSaveRequested e, Emitter<WalletState> emit) async {
    final r = await _save(e.params);
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '저장 실패: ${f.runtimeType}')),
      (p) async {
        emit(state.copyWith(lastSavedPromptId: p.id, lastError: null));
        unawaited(_analytics?.promptSaved(
          source: 'manual',
          bodyLength: e.params.body.length,
          hasSourceUrl: e.params.sourceUrl != null,
          folderId: e.params.folderId,
        ));
        await _refresh(emit);
      },
    );
  }

  AnalyticsService? get _analytics =>
      sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null;

  Future<void> _onToggle(
      WalletPromptToggleFavorite e, Emitter<WalletState> emit) async {
    final r = await _toggle(e.id);
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '즐겨찾기 변경 실패')),
      (p) async {
        unawaited(_analytics?.promptFavorited(value: p.isFavorite));
        await _refresh(emit);
      },
    );
  }

  Future<void> _onTogglePin(
      WalletPromptTogglePin e, Emitter<WalletState> emit) async {
    final r = await _togglePin(e.id);
    await r.fold(
      (f) async {
        if (f is PinLimitFailure) {
          emit(state.copyWith(
            lastError: '한 카테고리에는 ${f.max}개까지만 고정할 수 있어요',
          ));
        } else {
          emit(state.copyWith(lastError: '고정 변경 실패'));
        }
      },
      (p) async {
        unawaited(_analytics?.promptPinned(value: p.isPinned));
        await _refresh(emit);
      },
    );
  }

  Future<void> _onDelete(
      WalletPromptDeleteRequested e, Emitter<WalletState> emit) async {
    final r = await _delete(e.id);
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '삭제 실패')),
      (_) async {
        unawaited(_analytics?.promptDeleted());
        await _refresh(emit);
      },
    );
  }

  Future<void> _onCreateFolder(
      WalletFolderCreateRequested e, Emitter<WalletState> emit) async {
    final r = await _createFolder(CreateFolderParams(
      name: e.name,
      colorHex: e.colorHex,
    ));
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '카테고리 생성 실패: ${f.runtimeType}')),
      (_) async {
        unawaited(_analytics?.folderCreated());
        await _refresh(emit);
      },
    );
  }

  Future<void> _onDeleteFolder(
      WalletFolderDeleteRequested e, Emitter<WalletState> emit) async {
    final r = await _folderRepo.softDelete(e.id, _clock.now());
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '카테고리 삭제 실패')),
      (_) async {
        unawaited(_analytics?.folderDeleted());
        if (state.selectedFolderId == e.id) {
          emit(state.copyWith(selectedFolderId: 'all'));
        }
        await _refresh(emit);
      },
    );
  }

  Future<void> _onUpdateFolder(
      WalletFolderUpdateRequested e, Emitter<WalletState> emit) async {
    final name = e.name.trim();
    if (name.isEmpty) return;
    final idx = state.folders.indexWhere((f) => f.id == e.id);
    if (idx == -1) return;
    final updated = state.folders[idx].copyWith(
      name: name,
      colorHex: e.colorHex,
      updatedAt: _clock.now(),
    );
    final r = await _folderRepo.upsert(updated);
    await r.fold(
      (f) async => emit(state.copyWith(lastError: '카테고리 편집 실패')),
      (_) async {
        unawaited(_analytics?.folderRenamed());
        await _refresh(emit);
      },
    );
  }

  Future<void> _onReorderFolders(
      WalletFoldersReordered e, Emitter<WalletState> emit) async {
    // 낙관적 갱신: UI flicker 방지를 위해 state.folders 순서를 즉시 반영
    final byId = {for (final f in state.folders) f.id: f};
    final now = _clock.now();
    final reordered = <Folder>[];
    final dirty = <Folder>[];
    for (var i = 0; i < e.orderedIds.length; i++) {
      final id = e.orderedIds[i];
      final original = byId.remove(id);
      if (original == null) continue;
      if (original.position == i) {
        reordered.add(original);
      } else {
        final updated = original.copyWith(position: i, updatedAt: now);
        reordered.add(updated);
        dirty.add(updated);
      }
    }
    // orderedIds에 누락된 폴더(이론상 없음)는 뒤에 그대로
    reordered.addAll(byId.values);
    emit(state.copyWith(folders: reordered));

    // 실제 위치가 바뀐 것만 DB에 upsert
    for (final f in dirty) {
      await _folderRepo.upsert(f);
    }
    if (dirty.isNotEmpty) {
      unawaited(_analytics?.foldersReordered(count: dirty.length));
    }
  }

  Future<void> _onUsed(WalletPromptUsed e, Emitter<WalletState> emit) async {
    await _promptRepo.recordUsage(e.id, _clock.now());
    unawaited(_analytics?.promptUsed(promptId: e.id));
    await _refresh(emit);
  }

  static const int _clipboardMinLength = 50;

  Future<void> _onClipboardChecked(
      WalletClipboardChecked e, Emitter<WalletState> emit) async {
    if (state.clipboardMutedForSession) return;
    final text = e.text?.trim();
    if (text == null || text.length < _clipboardMinLength) return;

    // 가장 최근 prompt body와 같으면 (= 직전에 저장된 것) 제안하지 않음
    final recent = state.allPrompts.isEmpty ? null : state.allPrompts.first.body;
    if (recent != null && recent.trim() == text) return;

    // 이미 저장된 prompt 중 동일한 body가 있으면 (재공유) 제안하지 않음
    final duplicate = state.allPrompts.any((p) => p.body.trim() == text);
    if (duplicate) return;

    emit(state.copyWith(clipboardSuggestion: text));
    unawaited(_analytics?.clipboardSuggestionShown());
  }

  Future<void> _onClipboardAccepted(
      WalletClipboardSuggestionAccepted e, Emitter<WalletState> emit) async {
    final text = state.clipboardSuggestion;
    if (text == null) return;
    emit(state.copyWith(clipboardSuggestion: null));
    unawaited(_analytics?.clipboardSuggestionAccepted());
    add(WalletPromptSaveRequested(SavePromptParams(title: '', body: text)));
  }

  Future<void> _onClipboardDismissed(
      WalletClipboardSuggestionDismissed e, Emitter<WalletState> emit) async {
    emit(state.copyWith(
      clipboardSuggestion: null,
      clipboardMutedForSession: e.sessionMute ? true : state.clipboardMutedForSession,
    ));
    unawaited(_analytics?.clipboardSuggestionDismissed(muted: e.sessionMute));
  }

  List<Prompt> _applyFilter(List<Prompt> all, String? selected, String query) {
    Iterable<Prompt> filtered = all;
    switch (selected) {
      case 'all':
        break;
      case 'favorites':
        filtered = filtered.where((p) => p.isFavorite);
        break;
      case null:
        filtered = filtered.where((p) => p.folderId == null);
        break;
      default:
        filtered = filtered.where((p) => p.folderId == selected);
    }
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      filtered = filtered.where((p) =>
          p.title.toLowerCase().contains(q) ||
          p.body.toLowerCase().contains(q) ||
          p.tags.any((t) => t.toLowerCase().contains(q)));
    }
    final list = filtered.toList()
      ..sort((a, b) {
        // 최근 사용 → 즐겨찾기 → 최신 업데이트
        final aFav = a.isFavorite ? 1 : 0;
        final bFav = b.isFavorite ? 1 : 0;
        if (aFav != bFav) return bFav - aFav;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  @override
  Future<void> close() {
    _searchDebounce?.cancel();
    _promptSub?.cancel();
    _folderSub?.cancel();
    return super.close();
  }
}
