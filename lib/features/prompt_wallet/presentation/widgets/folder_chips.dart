import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';

class FolderChips extends StatelessWidget {
  final List<Folder> folders;
  final String? selected;
  final ValueChanged<String?> onSelect;
  final VoidCallback onAdd;

  const FolderChips({
    super.key,
    required this.folders,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final items = <_ChipDef>[
      const _ChipDef(id: 'all', label: '전체'),
      const _ChipDef(id: 'favorites', label: '즐겨찾기'),
      const _ChipDef(id: null, label: 'Inbox'),
      for (final f in folders) _ChipDef(id: f.id, label: f.name),
    ];

    return SizedBox(
      height: 34,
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
            isSelected: c.id == selected,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(c.id);
            },
          );
        },
      ),
    );
  }
}

class _ChipDef {
  final String? id;
  final String label;
  const _ChipDef({required this.id, required this.label});
}

class _Chip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _Chip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: isSelected ? p.textPrimary : p.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? Colors.transparent : p.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? p.onAccent : p.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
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
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.border),
          ),
          child: Icon(Icons.add_rounded, size: 16, color: p.textSecondary),
        ),
      ),
    );
  }
}
