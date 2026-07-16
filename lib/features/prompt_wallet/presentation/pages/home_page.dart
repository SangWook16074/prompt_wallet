import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/core/analytics/analytics_events.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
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
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/adaptive_sheets.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/copied_toast.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_form_sheet.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/prompt_card.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_folder_card.dart'
    show StaggeredEntrance;
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_empty_state.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_search_bar.dart';

/// 프롬프트 저장소 홈.
///
/// 프롬프트 본문 프리뷰 카드가 바로 나열되고, 상단 필터 칩(전체/즐겨찾기/Inbox/폴더)과
/// 검색으로 좁힌다. 필터/검색 로직은 WalletBloc(`_applyFilter`)이 담당하고
/// 화면은 이미 필터링된 `state.prompts`만 렌더한다.
/// Firebase 미등록 환경(테스트)에선 null → 호출부는 `?.`로 no-op.
AnalyticsService? _analytics() =>
    sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _searchCtrl = TextEditingController();
  final _pendingShare = sl<PendingShareNotifier>();
  bool _pickerOpen = false;

  /// 홈 폴더 뷰: 그리드(Finder 아이콘 뷰) vs 리스트.
  bool _gridView = true;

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
    final picked = await showAppSheet<String>(
      context,
      isScrollControlled: true,
      routeSettings: const RouteSettings(name: AnalyticsScreens.folderPicker),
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
        content: Text('저장소에 담았어요'),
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
    _analytics()?.editorOpened(isEditing: editing != null);
    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: AnalyticsScreens.promptEditor),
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
    showAppSheet(
      context,
      isScrollControlled: true,
      routeSettings: const RouteSettings(name: AnalyticsScreens.folderForm),
      builder: (_) => FolderFormSheet(
        onSubmit: (name, colorHex) {
          bloc.add(WalletFolderCreateRequested(name, colorHex: colorHex));
        },
      ),
    );
  }

  void _pushCategory(
    BuildContext context, {
    required String key,
    required String title,
    required bool isSystem,
  }) {
    _analytics()?.folderOpened(isSystem: isSystem, folderId: key);
    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: AnalyticsScreens.categoryDetail),
        builder: (_) => CategoryDetailPage(
          categoryKey: key,
          title: title,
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
    showCopiedToast(context);
  }

  void _showPromptActions(BuildContext context, Prompt p) {
    HapticFeedback.mediumImpact();
    final bloc = context.read<WalletBloc>();
    showAdaptiveActionSheet(
      context,
      actions: [
        SheetAction(
          label: '복사',
          icon: Icons.content_copy_rounded,
          onTap: () => _copyToClipboard(context, p),
        ),
        SheetAction(
          label: '편집',
          icon: Icons.edit_rounded,
          onTap: () => _openEditor(context, editing: p),
        ),
        SheetAction(
          label: p.isFavorite ? '즐겨찾기 해제' : '즐겨찾기',
          icon: p.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
          onTap: () => bloc.add(WalletPromptToggleFavorite(p.id)),
        ),
        SheetAction(
          label: '삭제',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onTap: () => bloc.add(WalletPromptDeleteRequested(p.id)),
        ),
      ],
    );
  }

  Color? _folderColorFor(WalletState state, Prompt p) {
    if (p.folderId == null || p.folderId == EnsureInboxFolder.inboxFolderId) {
      return null;
    }
    for (final f in state.folders) {
      if (f.id == p.folderId) return colorFromHex(f.colorHex);
    }
    return null;
  }

  Widget _promptCard(BuildContext context, Prompt p, {Color? bar}) {
    return PromptCard(
      prompt: p,
      folderColor: bar,
      onTap: () => _copyToClipboard(context, p),
      onCopy: () => _copyToClipboard(context, p),
      onLongPress: () => _showPromptActions(context, p),
    );
  }

  /// 검색 중: 카테고리 구분 없이 매칭 결과를 평면 리스트로(카드 좌측 색 바 유지).
  Widget _buildFlatList(BuildContext context, WalletState state) {
    final prompts = state.prompts;
    if (prompts.isEmpty) {
      return WalletEmptyState(isSearch: true, onAdd: () => _openEditor(context));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      itemCount: prompts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final p = prompts[i];
        return StaggeredEntrance(
          index: i < 8 ? i : 8,
          child: _promptCard(context, p, bar: _folderColorFor(state, p)),
        );
      },
    );
  }

  /// 평소: (최근 사용) + 폴더(디렉토리) 그리드/리스트.
  Widget _buildFolderView(BuildContext context, WalletState state) {
    final all = state.allPrompts;
    final userFolders = state.folders
        .where((f) => f.id != EnsureInboxFolder.inboxFolderId)
        .toList()
      ..sort((a, b) {
        final byPos = a.position.compareTo(b.position);
        if (byPos != 0) return byPos;
        return a.createdAt.compareTo(b.createdAt);
      });

    if (all.isEmpty && userFolders.isEmpty) {
      return WalletEmptyState(isSearch: false, onAdd: () => _openEditor(context));
    }

    // 폴더 디스크립터: 즐겨찾기(스마트) → 사용자 폴더 → Inbox
    final data = <_FolderData>[];
    final favCount = all.where((p) => p.isFavorite).length;
    if (favCount > 0) {
      data.add(_FolderData(
        key: 'favorites',
        name: '즐겨찾기',
        icon: Icons.star_rounded,
        color: const Color(0xFFF5B301),
        count: favCount,
        isSystem: true,
      ));
    }
    for (final f in userFolders) {
      data.add(_FolderData(
        key: f.id,
        name: f.name,
        icon: Icons.folder_rounded,
        color: colorFromHex(f.colorHex),
        count: all.where((p) => p.folderId == f.id).length,
      ));
    }
    final inboxCount = all
        .where((p) =>
            p.folderId == null || p.folderId == EnsureInboxFolder.inboxFolderId)
        .length;
    data.add(_FolderData(
      key: 'inbox',
      name: 'Inbox',
      icon: Icons.inbox_rounded,
      color: context.palette.textSecondary,
      count: inboxCount,
      isSystem: true,
    ));

    void open(_FolderData d) => _pushCategory(context,
        key: d.key, title: d.name, isSystem: d.isSystem);

    final recent = all.where((p) => p.usage.lastUsedAt != null).toList()
      ..sort((a, b) => b.usage.lastUsedAt!.compareTo(a.usage.lastUsedAt!));
    final recentTop = recent.take(10).toList();

    final Widget folders = _gridView
        ? GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 18,
              crossAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            itemCount: data.length + 1,
            itemBuilder: (_, i) {
              if (i == data.length) {
                return _AddFolderTile(onTap: () => _openNewFolder(context));
              }
              final d = data[i];
              return StaggeredEntrance(
                index: i < 9 ? i : 9,
                child: _FolderTile(data: d, onTap: () => open(d)),
              );
            },
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
            physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics()),
            itemCount: data.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 4),
            itemBuilder: (_, i) {
              if (i == data.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _AddCategoryButton(onTap: () => _openNewFolder(context)),
                );
              }
              final d = data[i];
              return _FolderRow(data: d, onTap: () => open(d));
            },
          );

    if (recentTop.isEmpty) return folders;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: _RecentStrip(
            prompts: recentTop,
            colorOf: (p) => _folderColorFor(state, p),
            onCopy: (p) => _copyToClipboard(context, p),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(child: folders),
      ],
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
        final p = context.palette;
        final isSearching = state.searchQuery.trim().isNotEmpty;

        return AppBackground(
          child: Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openEditor(context),
            child: const Icon(Icons.add_rounded, size: 26),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '내 프롬프트',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${state.allPrompts.length}개',
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: _gridView ? '리스트로 보기' : '그리드로 보기',
                        onPressed: () => setState(() => _gridView = !_gridView),
                        icon: Icon(
                          _gridView
                              ? Icons.view_list_rounded
                              : Icons.grid_view_rounded,
                          color: p.textSecondary,
                          size: 23,
                        ),
                      ),
                      IconButton(
                        tooltip: '새 카테고리',
                        onPressed: () => _openNewFolder(context),
                        icon: Icon(Icons.create_new_folder_outlined,
                            color: p.textSecondary, size: 24),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: WalletSearchBar(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        context.read<WalletBloc>().add(WalletSearchChanged(v)),
                  ),
                ),
                if (state.clipboardSuggestion != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 4),
                    child: ClipboardBanner(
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
                  ),
                const SizedBox(height: 6),
                Expanded(
                  child: isSearching
                      ? _buildFlatList(context, state)
                      : _buildFolderView(context, state),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }
}

/// 상단 "최근 사용" 가로 스크롤 — 카테고리가 많아도 자주 쓰는 건 즉시 접근.
class _RecentStrip extends StatelessWidget {
  final List<Prompt> prompts;
  final Color? Function(Prompt) colorOf;
  final void Function(Prompt) onCopy;

  const _RecentStrip({
    required this.prompts,
    required this.colorOf,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.history_rounded, size: 16, color: p.textSecondary),
            const SizedBox(width: 6),
            Text(
              '최근 사용',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: prompts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _RecentChip(
              prompt: prompts[i],
              color: colorOf(prompts[i]),
              onCopy: () => onCopy(prompts[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentChip extends StatelessWidget {
  final Prompt prompt;
  final Color? color;
  final VoidCallback onCopy;

  const _RecentChip({
    required this.prompt,
    required this.color,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasTitle = prompt.title.trim().isNotEmpty;
    final primary = hasTitle ? prompt.title : prompt.body.replaceAll('\n', ' ');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCopy,
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (color != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    primary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(Icons.copy_rounded, size: 15, color: p.textMuted),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                prompt.body.replaceAll('\n', ' '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 그룹 리스트 맨 아래의 "새 카테고리" 추가 버튼 — 점선 테두리로 가볍게.
class _AddCategoryButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddCategoryButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: p.textSecondary),
              const SizedBox(width: 6),
              Text(
                '새 카테고리',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 폴더(디렉토리) 하나를 표현하는 데이터.
class _FolderData {
  final String key;
  final String name;
  final IconData icon;
  final Color color;
  final int count;
  final bool isSystem;
  const _FolderData({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.count,
    this.isSystem = false,
  });
}

/// Finder 아이콘 뷰의 폴더 타일.
class _FolderTile extends StatelessWidget {
  final _FolderData data;
  final VoidCallback onTap;
  const _FolderTile({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(data.icon, size: 52, color: data.color),
          const SizedBox(height: 6),
          Text(
            data.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${data.count}',
            style: TextStyle(color: p.textMuted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

/// Finder 아이콘 뷰의 "새 폴더" 타일.
class _AddFolderTile extends StatelessWidget {
  final VoidCallback onTap;
  const _AddFolderTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.create_new_folder_outlined,
              size: 46, color: p.textMuted),
          const SizedBox(height: 8),
          Text(
            '새 폴더',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Finder 리스트 뷰의 폴더 행.
class _FolderRow extends StatelessWidget {
  final _FolderData data;
  final VoidCallback onTap;
  const _FolderRow({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          child: Row(
            children: [
              Icon(data.icon, size: 26, color: data.color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text('${data.count}',
                  style: TextStyle(color: p.textMuted, fontSize: 13)),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
