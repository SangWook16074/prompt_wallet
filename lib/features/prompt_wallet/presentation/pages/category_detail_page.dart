import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/core/analytics/analytics_events.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_event.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_state.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/pages/prompt_editor_page.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/adaptive_sheets.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/copied_toast.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_color_picker.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_form_sheet.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_empty_state.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_stack.dart';

/// Firebase 미등록 환경(테스트)에선 null → 호출부는 `?.`로 no-op.
AnalyticsService? _analytics() =>
    sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null;

/// 카테고리 카드 탭 시 진입하는 상세 페이지.
///
/// `categoryKey`는 `'all' | 'favorites' | <folderId>`.
/// 시스템 카테고리("전체", "즐겨찾기")는 이름변경/삭제 메뉴를 노출하지 않는다.
class CategoryDetailPage extends StatelessWidget {
  final String categoryKey;
  final String title;
  final bool isSystem;

  const CategoryDetailPage({
    super.key,
    required this.categoryKey,
    required this.title,
    this.isSystem = false,
  });

  List<Prompt> _filter(List<Prompt> all) {
    switch (categoryKey) {
      case 'all':
        return all;
      case 'favorites':
        return all.where((p) => p.isFavorite).toList();
      default:
        return all.where((p) => p.folderId == categoryKey).toList();
    }
  }

  String? _folderIdForNewPrompt() {
    if (categoryKey == 'all' || categoryKey == 'favorites') return null;
    return categoryKey;
  }

  /// 지갑 카드 좌측 바에 쓰는 카테고리 색. 시스템(전체/즐겨찾기/Inbox)은 뉴트럴.
  Color _accentColor(BuildContext context) {
    if (categoryKey == 'all' || categoryKey == 'favorites') {
      return context.palette.textSecondary;
    }
    for (final f in context.read<WalletBloc>().state.folders) {
      if (f.id == categoryKey) return colorFromHex(f.colorHex);
    }
    return context.palette.textSecondary;
  }

  void _openEditor(BuildContext context, {Prompt? editing}) {
    final bloc = context.read<WalletBloc>();
    _analytics()?.editorOpened(isEditing: editing != null);
    Navigator.of(context).push(MaterialPageRoute(
      settings: const RouteSettings(name: AnalyticsScreens.promptEditor),
      builder: (_) => PromptEditorPage(
        editing: editing,
        folders: bloc.state.folders,
        initialFolderId: editing == null ? _folderIdForNewPrompt() : null,
        onSave: (params) => bloc.add(WalletPromptSaveRequested(params)),
        onDelete: (id) => bloc.add(WalletPromptDeleteRequested(id)),
      ),
    ));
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
          label: p.isPinned ? '상단 고정 해제' : '상단 고정',
          icon: p.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
          onTap: () => bloc.add(WalletPromptTogglePin(p.id)),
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

  void _openEdit(BuildContext context) {
    final bloc = context.read<WalletBloc>();
    final folder = bloc.state.folders.firstWhere(
      (f) => f.id == categoryKey,
      orElse: () => bloc.state.folders.isNotEmpty
          ? bloc.state.folders.first
          : throw StateError('folder not found'),
    );
    showAppSheet(
      context,
      isScrollControlled: true,
      routeSettings: const RouteSettings(name: AnalyticsScreens.folderForm),
      builder: (_) => FolderFormSheet(
        initialName: folder.name,
        initialColorHex: folder.colorHex,
        onSubmit: (name, colorHex) => bloc.add(
          WalletFolderUpdateRequested(
            categoryKey,
            name: name,
            colorHex: colorHex,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<WalletBloc>();
    final ok = await showAdaptiveConfirmDialog(
      context,
      title: '카테고리 삭제',
      message: '"$title"을(를) 삭제합니다. 안에 있는 프롬프트는 유지돼.',
      confirmLabel: '삭제',
    );
    if (ok != true || !context.mounted) return;
    bloc.add(WalletFolderDeleteRequested(categoryKey));
    Navigator.of(context).pop();
  }

  void _showCategoryMenu(BuildContext context) {
    HapticFeedback.mediumImpact();
    showAdaptiveActionSheet(
      context,
      actions: [
        SheetAction(
          label: '편집',
          icon: Icons.tune_rounded,
          onTap: () => _openEdit(context),
        ),
        SheetAction(
          label: '카테고리 삭제',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
          onTap: () => _confirmDelete(context),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final prompts = _filter(state.allPrompts);
        // 사용 우선 정렬: 핀 → 즐겨찾기 → 최근 업데이트.
        prompts.sort((a, b) {
          final aPin = a.isPinned ? 1 : 0;
          final bPin = b.isPinned ? 1 : 0;
          if (aPin != bPin) return bPin - aPin;
          final aFav = a.isFavorite ? 1 : 0;
          final bFav = b.isFavorite ? 1 : 0;
          if (aFav != bFav) return bFav - aFav;
          return b.updatedAt.compareTo(a.updatedAt);
        });

        return AppBackground(
          child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${prompts.length}',
                  style: TextStyle(
                    color: context.palette.textMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              if (!isSystem)
                IconButton(
                  icon: const Icon(Icons.more_horiz_rounded),
                  onPressed: () => _showCategoryMenu(context),
                ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openEditor(context),
            child: const Icon(Icons.add_rounded, size: 26),
          ),
          body: SafeArea(
            top: false,
            child: prompts.isEmpty
                ? WalletEmptyState(
                    isSearch: false,
                    onAdd: () => _openEditor(context),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    child: WalletStack(
                      prompts: prompts,
                      accent: _accentColor(context),
                      onCopy: (p) => _copyToClipboard(context, p),
                      onActions: (p) => _showPromptActions(context, p),
                    ),
                  ),
          ),
          ),
        );
      },
    );
  }
}
