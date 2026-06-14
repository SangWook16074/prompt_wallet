import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_event.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_state.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/pages/prompt_editor_page.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/prompt_card.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_form_sheet.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_empty_state.dart';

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

  void _openEditor(BuildContext context, {Prompt? editing}) {
    final bloc = context.read<WalletBloc>();
    Navigator.of(context).push(MaterialPageRoute(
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
                context
                    .read<WalletBloc>()
                    .add(WalletPromptToggleFavorite(p.id));
              },
            ),
            ListTile(
              leading: Icon(
                p.isPinned
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined,
                color: context.palette.textPrimary,
              ),
              title: Text(p.isPinned ? '상단 고정 해제' : '상단 고정'),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<WalletBloc>().add(WalletPromptTogglePin(p.id));
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded,
                  color: context.palette.danger),
              title: Text('삭제',
                  style: TextStyle(color: context.palette.danger)),
              onTap: () {
                Navigator.pop(sheetCtx);
                context
                    .read<WalletBloc>()
                    .add(WalletPromptDeleteRequested(p.id));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('카테고리 삭제'),
        content: Text('"$title"을(를) 삭제합니다. 안에 있는 프롬프트는 유지돼.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: Text(
              '삭제',
              style: TextStyle(color: context.palette.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    bloc.add(WalletFolderDeleteRequested(categoryKey));
    Navigator.of(context).pop();
  }

  void _showCategoryMenu(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text('편집'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _openEdit(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded,
                  color: context.palette.danger),
              title: Text('카테고리 삭제',
                  style: TextStyle(color: context.palette.danger)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _confirmDelete(context);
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

        return Scaffold(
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
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: prompts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final p = prompts[i];
                      return PromptCard(
                        prompt: p,
                        onTap: () => _copyToClipboard(context, p),
                        onLongPress: () => _showPromptActions(context, p),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
