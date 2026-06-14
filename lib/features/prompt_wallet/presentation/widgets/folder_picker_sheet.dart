import 'package:flutter/material.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';

/// Android 공유 인텐트로 들어온 텍스트를 어느 폴더에 저장할지 선택하는 bottom sheet.
/// 2탭(공유 시트 → Prompt Wallet → 폴더) UX의 마지막 1탭.
class FolderPickerSheet extends StatelessWidget {
  const FolderPickerSheet({
    super.key,
    required this.preview,
    required this.folders,
    required this.onPick,
    required this.onCancel,
  });

  final String preview;
  final List<Folder> folders;
  final void Function(String folderId) onPick;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '어디에 저장할까요?',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: onCancel,
                  color: p.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              preview.replaceAll('\n', ' '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.6,
                ),
                itemCount: folders.length,
                itemBuilder: (_, i) {
                  final f = folders[i];
                  return _FolderCell(
                    name: f.name,
                    onTap: () => onPick(f.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderCell extends StatelessWidget {
  const _FolderCell({required this.name, required this.onTap});
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
