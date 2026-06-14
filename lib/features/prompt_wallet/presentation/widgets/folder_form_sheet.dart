import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_color_picker.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/wallet_folder_card.dart';

/// 폴더 생성/편집 통합 시트.
///
/// - 이름 입력 + 색 선택을 한 화면에서 처리.
/// - 카드 미리보기를 상단에 두어 색 선택 결과를 즉시 확인.
class FolderFormSheet extends StatefulWidget {
  final String? initialName;
  final String? initialColorHex;
  final void Function(String name, String colorHex) onSubmit;

  const FolderFormSheet({
    super.key,
    this.initialName,
    this.initialColorHex,
    required this.onSubmit,
  });

  bool get isEditing => initialName != null;

  @override
  State<FolderFormSheet> createState() => _FolderFormSheetState();
}

class _FolderFormSheetState extends State<FolderFormSheet> {
  late final TextEditingController _ctrl;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName ?? '');
    if (widget.initialName != null) {
      _ctrl.selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.initialName!.length,
      );
    }
    _colorHex = widget.initialColorHex ??
        hexFromColor(AppPalette.folderPalette.first);
    _ctrl.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_rebuild);
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _ctrl.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.mediumImpact();
    widget.onSubmit(name, _colorHex);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final previewName = _ctrl.text.trim().isEmpty
        ? (widget.isEditing ? widget.initialName! : '새 카테고리')
        : _ctrl.text.trim();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              widget.isEditing ? '카테고리 편집' : '새 카테고리',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 18),

            // 라이브 미리보기 카드
            IgnorePointer(
              ignoring: true,
              child: WalletFolderCard(
                title: previewName,
                count: 0,
                preview: null,
                accent: colorFromHex(_colorHex),
                onTap: () {},
              ),
            ),

            const SizedBox(height: 22),
            Text(
              '이름',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ctrl,
              autofocus: !widget.isEditing,
              maxLength: 30,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: '카테고리 이름',
                counterText: '',
              ),
              onSubmitted: (_) => _submit(),
            ),

            const SizedBox(height: 18),
            Text(
              '색상',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
            const SizedBox(height: 10),
            FolderColorPicker(
              selectedHex: _colorHex,
              onSelect: (hex) => setState(() => _colorHex = hex),
            ),

            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _ctrl.text.trim().isEmpty ? null : _submit,
                child: Text(widget.isEditing ? '저장' : '만들기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
