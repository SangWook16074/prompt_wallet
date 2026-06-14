import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/ensure_inbox_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';
import 'package:prompt_wallet/platform/share_inbox/pending_share_notifier.dart';
import 'package:prompt_wallet/platform/share_inbox/share_inbox_reader.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_picker_sheet.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_event.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_state.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/pages/category_detail_page.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/pages/prompt_editor_page.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/clipboard_banner.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_color_picker.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_form_sheet.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/prompt_card.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_folder_card.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_search_bar.dart';

/// 카테고리 카드 그리드/리스트 + 검색 결과 모드 토글.
///
/// - 검색 비어있음: 카테고리 카드 목록 (Add Category + 시스템 + 사용자 폴더).
/// - 검색 입력 중: 모든 폴더에서 매칭되는 prompt를 평탄화해 보여준다.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _searchCtrl = TextEditingController();
  final _pendingShare = sl<PendingShareNotifier>();
  bool _pickerOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkClipboard();
      _maybeShowFolderPicker();
    });
    _pendingShare.addListener(_maybeShowFolderPicker);
  }

  @override
  void dispose() {
    _pendingShare.removeListener(_maybeShowFolderPicker);
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
      _drainShareInbox();
    }
  }

  Future<void> _drainShareInbox() async {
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
  }

  Future<void> _maybeShowFolderPicker() async {
    if (!mounted || _pickerOpen) return;
    final pending = _pendingShare.value;
    if (pending == null) return;

    final bloc = context.read<WalletBloc>();
    final allFolders = bloc.state.folders;
    // Inbox 항상 첫 번째
    final inboxIdx = allFolders.indexWhere(
      (f) => f.id == EnsureInboxFolder.inboxFolderId,
    );
    final ordered = <Folder>[];
    if (inboxIdx >= 0) ordered.add(allFolders[inboxIdx]);
    for (int i = 0; i < allFolders.length; i++) {
      if (i == inboxIdx) continue;
      ordered.add(allFolders[i]);
    }

    _pickerOpen = true;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.palette.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FolderPickerSheet(
        preview: pending.body,
        folders: ordered,
        onPick: (id) => Navigator.of(ctx).pop(id),
        onCancel: () => Navigator.of(ctx).pop(null),
      ),
    );
    _pickerOpen = false;
    if (!mounted) return;

    // 폴더 선택했으면 그 폴더로, 아니면 Inbox로
    final folderId = picked ?? EnsureInboxFolder.inboxFolderId;
    bloc.add(WalletPromptSaveRequested(SavePromptParams(
      title: '',
      body: pending.body,
      sourceUrl: pending.sourceUrl,
      folderId: folderId,
    )));
    _pendingShare.clear();

    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Wallet에 저장됨'),
        duration: Duration(milliseconds: 1200),
      ),
    );
  }

  Future<void> _checkClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text;
    context.read<WalletBloc>().add(WalletClipboardChecked(text));
  }

  void _openEditor(BuildContext context, {Prompt? editing}) {
    final bloc = context.read<WalletBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PromptEditorPage(
          editing: editing,
          folders: bloc.state.folders,
          onSave: (params) => bloc.add(WalletPromptSaveRequested(params)),
          onDelete: (id) => bloc.add(WalletPromptDeleteRequested(id)),
        ),
      ),
    );
  }

  void _openNewFolder(BuildContext context) {
    final bloc = context.read<WalletBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      builder: (_) => FolderFormSheet(
        onSubmit: (name, colorHex) {
          bloc.add(WalletFolderCreateRequested(name, colorHex: colorHex));
        },
      ),
    );
  }

  void _openCategory(
    BuildContext context, {
    required String key,
    required String name,
    required bool isSystem,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryDetailPage(
          categoryKey: key,
          title: name,
          isSystem: isSystem,
        ),
      ),
    );
  }

  Future<void> _copyToClipboard(BuildContext context, Prompt p) async {
    await Clipboard.setData(ClipboardData(text: p.body));
    if (!context.mounted) return;
    context.read<WalletBloc>().add(WalletPromptUsed(p.id));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('복사됨'),
        duration: Duration(milliseconds: 1200),
      ),
    );
  }

  void _showPromptActions(BuildContext context, Prompt p) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.content_copy_rounded),
              title: const Text('복사'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _copyToClipboard(context, p);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('편집'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _openEditor(context, editing: p);
              },
            ),
            ListTile(
              leading: Icon(
                p.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: context.palette.textPrimary,
              ),
              title: Text(p.isFavorite ? '즐겨찾기 해제' : '즐겨찾기'),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<WalletBloc>().add(
                  WalletPromptToggleFavorite(p.id),
                );
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: context.palette.danger,
              ),
              title: Text(
                '삭제',
                style: TextStyle(color: context.palette.danger),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<WalletBloc>().add(
                  WalletPromptDeleteRequested(p.id),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WalletBloc, WalletState>(
      listenWhen: (a, b) => a.lastError != b.lastError && b.lastError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.lastError ?? '')));
      },
      builder: (context, state) {
        final isSearching = state.searchQuery.trim().isNotEmpty;

        return Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openEditor(context),
            child: const Icon(Icons.add_rounded, size: 26),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '프롬덱',
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: WalletSearchBar(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        context.read<WalletBloc>().add(WalletSearchChanged(v)),
                  ),
                ),
                if (state.clipboardSuggestion != null)
                  ClipboardBanner(
                    text: state.clipboardSuggestion!,
                    onSave: () => context.read<WalletBloc>().add(
                      const WalletClipboardSuggestionAccepted(),
                    ),
                    onDismiss: () => context.read<WalletBloc>().add(
                      const WalletClipboardSuggestionDismissed(),
                    ),
                    onMute: () => context.read<WalletBloc>().add(
                      const WalletClipboardSuggestionDismissed(
                        sessionMute: true,
                      ),
                    ),
                  ),
                Expanded(
                  child: isSearching
                      ? _SearchResults(
                          state: state,
                          onCardTap: (p) => _copyToClipboard(context, p),
                          onCardLongPress: (p) =>
                              _showPromptActions(context, p),
                        )
                      : _CategoryList(
                          state: state,
                          onAddCategory: () => _openNewFolder(context),
                          onOpenCategory: (k, n, sys) => _openCategory(
                            context,
                            key: k,
                            name: n,
                            isSystem: sys,
                          ),
                          onReorderFolders: (ids) => context
                              .read<WalletBloc>()
                              .add(WalletFoldersReordered(ids)),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CategoryList extends StatelessWidget {
  final WalletState state;
  final VoidCallback onAddCategory;
  final void Function(String key, String name, bool isSystem) onOpenCategory;
  final void Function(List<String> orderedIds) onReorderFolders;

  const _CategoryList({
    required this.state,
    required this.onAddCategory,
    required this.onOpenCategory,
    required this.onReorderFolders,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == WalletStatus.loading && state.allPrompts.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: context.palette.textPrimary),
      );
    }

    // 사용자가 드래그로 결정한 순서(position) 우선, 동률은 생성순.
    final ordered = [...state.folders]..sort((a, b) {
      final byPos = a.position.compareTo(b.position);
      if (byPos != 0) return byPos;
      return a.createdAt.compareTo(b.createdAt);
    });

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      buildDefaultDragHandles: false,
      proxyDecorator: (child, _, _) => Material(
        color: Colors.transparent,
        child: child,
      ),
      itemCount: ordered.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          // Add 카드: drag 핸들 미부착 → 사용자가 드래그로 옮기지 못함.
          return Padding(
            key: const ValueKey('__add__'),
            padding: const EdgeInsets.only(bottom: 14),
            child: StaggeredEntrance(
              index: 0,
              child: AddFolderCard(onTap: onAddCategory),
            ),
          );
        }
        final folder = ordered[index - 1];
        final isInbox = folder.id == EnsureInboxFolder.inboxFolderId;
        final count =
            state.allPrompts.where((p) => p.folderId == folder.id).length;
        return ReorderableDelayedDragStartListener(
          key: ValueKey(folder.id),
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: StaggeredEntrance(
              index: index,
              child: WalletFolderCard(
                title: folder.name,
                count: count,
                preview: _previewFor(folder.id, state.allPrompts),
                accent: colorFromHex(folder.colorHex),
                onTap: () => onOpenCategory(folder.id, folder.name, isInbox),
              ),
            ),
          ),
        );
      },
      onReorder: (oldIndex, newIndex) {
        // Add(0)는 source/target 모두 무효 — 폴더는 1.. 영역에서만 이동.
        if (oldIndex == 0) return;
        var target = newIndex;
        if (target == 0) target = 1;
        if (target > oldIndex) target -= 1;
        if (target == oldIndex) return;
        final ids = ordered.map((f) => f.id).toList();
        final moved = ids.removeAt(oldIndex - 1);
        ids.insert(target - 1, moved);
        onReorderFolders(ids);
      },
    );
  }

  String? _previewFor(String folderId, List<Prompt> all) {
    final list = all.where((p) => p.folderId == folderId).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (list.isEmpty) return null;
    final first = list.first;
    return first.title.isNotEmpty ? first.title : first.body;
  }
}

class _SearchResults extends StatelessWidget {
  final WalletState state;
  final void Function(Prompt) onCardTap;
  final void Function(Prompt) onCardLongPress;

  const _SearchResults({
    required this.state,
    required this.onCardTap,
    required this.onCardLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final q = state.searchQuery.trim().toLowerCase();
    final results =
        state.allPrompts.where((p) {
          return p.title.toLowerCase().contains(q) ||
              p.body.toLowerCase().contains(q) ||
              p.tags.any((t) => t.toLowerCase().contains(q));
        }).toList()..sort((a, b) {
          final aFav = a.isFavorite ? 1 : 0;
          final bFav = b.isFavorite ? 1 : 0;
          if (aFav != bFav) return bFav - aFav;
          return b.updatedAt.compareTo(a.updatedAt);
        });

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off_rounded,
                color: context.palette.textMuted,
                size: 36,
              ),
              const SizedBox(height: 14),
              Text(
                '검색 결과 없음',
                style: TextStyle(
                  color: context.palette.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = results[i];
        return PromptCard(
          prompt: p,
          onTap: () => onCardTap(p),
          onLongPress: () => onCardLongPress(p),
        );
      },
    );
  }
}
