import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';

class PromptEditorPage extends StatefulWidget {
  /// editing이 주어지면 *수정*, null이면 *신규 작성*.
  final Prompt? editing;
  /// 공유 시트로 들어온 텍스트 / 클립보드 텍스트.
  final String? prefillBody;
  final String? prefillSourceUrl;
  /// 신규 작성 시 미리 선택될 폴더 ID (특정 카테고리에서 추가할 때).
  final String? initialFolderId;
  final List<Folder> folders;
  final void Function(SavePromptParams) onSave;
  final void Function(String id)? onDelete;

  const PromptEditorPage({
    super.key,
    this.editing,
    this.prefillBody,
    this.prefillSourceUrl,
    this.initialFolderId,
    required this.folders,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<PromptEditorPage> createState() => _PromptEditorPageState();
}

class _PromptEditorPageState extends State<PromptEditorPage> {
  late TextEditingController _title;
  late TextEditingController _body;
  String? _folderId;
  bool _isFavorite = false;
  final _extractor = const ExtractVariables();

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.editing?.title ?? '');
    _body = TextEditingController(
      text: widget.editing?.body ?? widget.prefillBody ?? '',
    );
    _folderId = widget.editing?.folderId ?? widget.initialFolderId;
    _isFavorite = widget.editing?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final editing = widget.editing;
    final onDelete = widget.onDelete;
    if (editing == null || onDelete == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('프롬프트 삭제'),
        content: const Text('이 프롬프트를 삭제합니다.'),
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
    if (ok != true || !mounted) return;
    HapticFeedback.mediumImpact();
    onDelete(editing.id);
    Navigator.of(context).pop();
  }

  void _save() {
    final body = _body.text.trim();
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('본문을 입력해주세요')),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    widget.onSave(SavePromptParams(
      id: widget.editing?.id,
      title: _title.text,
      body: body,
      folderId: _folderId,
      sourceUrl: widget.prefillSourceUrl ?? widget.editing?.source.url,
      isFavorite: _isFavorite,
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editing == null ? '새 프롬프트' : '프롬프트 편집'),
        actions: [
          if (widget.editing != null && widget.onDelete != null)
            IconButton(
              tooltip: '삭제',
              onPressed: _confirmDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: context.palette.danger,
              ),
            ),
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _isFavorite = !_isFavorite);
            },
            icon: Icon(
              _isFavorite
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: _isFavorite
                  ? context.palette.textPrimary
                  : context.palette.textSecondary,
            ),
          ),
          TextButton(
            onPressed: _save,
            child: Text(
              '저장',
              style: TextStyle(
                color: context.palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
        children: [
          TextField(
            controller: _title,
            maxLength: 80,
            style: Theme.of(context).textTheme.headlineMedium,
            decoration: const InputDecoration(
              hintText: '제목 (비우면 본문 첫 줄로 자동)',
              counterText: '',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          Divider(color: context.palette.border, height: 1),
          const SizedBox(height: 16),
          // 폴더 선택
          _FolderPicker(
            folders: widget.folders,
            selected: _folderId,
            onSelect: (v) => setState(() => _folderId = v),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _body,
            maxLines: null,
            minLines: 8,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: const InputDecoration(
              hintText:
                  '여기에 프롬프트 본문…\n\n팁: {{변수명}} 형식으로 빈칸을 넣으면 재사용할 때 자동으로 채워집니다.',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _VariableSummary(body: _body.text, extractor: _extractor),
        ],
      ),
    );
  }
}

class _FolderPicker extends StatelessWidget {
  final List<Folder> folders;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _FolderPicker({
    required this.folders,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '카테고리',
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _PickerChip(
              label: 'Inbox',
              icon: Icons.inbox_rounded,
              selected: selected == null,
              onTap: () => onSelect(null),
            ),
            for (var i = 0; i < folders.length; i++)
              _PickerChip(
                label: folders[i].name,
                icon: Icons.folder_rounded,
                selected: selected == folders[i].id,
                onTap: () => onSelect(folders[i].id),
              ),
          ],
        ),
      ],
    );
  }
}

class _PickerChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _PickerChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? context.palette.textPrimary : context.palette.surface,
            border: Border.all(
              color: selected ? Colors.transparent : context.palette.border,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14,
                  color: selected ? Colors.black : context.palette.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.black : context.palette.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VariableSummary extends StatelessWidget {
  final String body;
  final ExtractVariables extractor;
  const _VariableSummary({required this.body, required this.extractor});

  @override
  Widget build(BuildContext context) {
    final vars = extractor(body);
    if (vars.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          Icon(Icons.tune_rounded,
              size: 16, color: context.palette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '빈칸 ${vars.length}개: ${vars.map((v) => '{{$v}}').join(' · ')}',
              style: TextStyle(
                color: context.palette.textPrimary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
