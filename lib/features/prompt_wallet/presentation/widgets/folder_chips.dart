import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_color_picker.dart';

/// 홈 상단 프롬프트 필터 칩 바.
///
/// `[전체][즐겨찾기][Inbox][사용자 폴더…][+]`
/// - 선택된 칩은 채운(accent) 스타일, 나머지는 유리 아웃라인.
/// - 사용자 폴더 칩은 폴더색 점을 달고, 롱프레스로 관리(편집/삭제) 진입.
class FolderChips extends StatelessWidget {
  final List<Folder> folders;
  final String? selected;
  final ValueChanged<String?> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<Folder>? onManage;

  const FolderChips({
    super.key,
    required this.folders,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
    this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final items = <_ChipDef>[
      const _ChipDef(id: 'all', label: '전체'),
      const _ChipDef(id: 'favorites', label: '즐겨찾기'),
      const _ChipDef(id: null, label: 'Inbox'),
      for (final f in folders)
        _ChipDef(id: f.id, label: f.name, color: colorFromHex(f.colorHex), folder: f),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          if (i == items.length) {
            return _AddChip(onTap: onAdd);
          }
          final c = items[i];
          return _Chip(
            label: c.label,
            color: c.color,
            isSelected: c.id == selected,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(c.id);
            },
            onLongPress: (c.folder != null && onManage != null)
                ? () {
                    HapticFeedback.mediumImpact();
                    onManage!(c.folder!);
                  }
                : null,
          );
        },
      ),
    );
  }
}

class _ChipDef {
  final String? id;
  final String label;
  final Color? color;
  final Folder? folder;
  const _ChipDef({required this.id, required this.label, this.color, this.folder});
}

class _Chip extends StatelessWidget {
  final String label;
  final Color? color;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _Chip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.color,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isCategory = color != null;
    // 선택 시: 카테고리는 그 색으로 채워지고 글로우, 시스템 칩은 B&W accent.
    final bg = isSelected ? (isCategory ? color! : p.accent) : p.surface;
    final fg = isSelected
        ? (isCategory ? onColorFor(color!) : p.onAccent)
        : p.textPrimary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? Colors.transparent : p.border,
        ),
        boxShadow: (isSelected && isCategory)
            ? [
                BoxShadow(
                  color: color!.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 미선택 카테고리 칩만 색 점을 노출(선택되면 칩 전체가 색).
                if (isCategory && !isSelected) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                ],
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  final VoidCallback onTap;
  const _AddChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border),
          ),
          child: Icon(Icons.add_rounded, size: 18, color: p.accent),
        ),
      ),
    );
  }
}
