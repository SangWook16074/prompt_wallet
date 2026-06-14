import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';

/// 폴더 색상 hex 헬퍼.
///
/// 저장 포맷: 알파 없는 6자리 hex (`#RRGGBB`). null이면 기본(흰색).
Color colorFromHex(String? hex) {
  if (hex == null || hex.isEmpty) return AppPalette.folderPalette.first;
  var h = hex.startsWith('#') ? hex.substring(1) : hex;
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return AppPalette.folderPalette.first;
  final parsed = int.tryParse(h, radix: 16);
  if (parsed == null) return AppPalette.folderPalette.first;
  return Color(parsed);
}

String hexFromColor(Color c) {
  String to2(double ch) =>
      (ch * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
  return '#${to2(c.r)}${to2(c.g)}${to2(c.b)}';
}

/// 배경 색 위에 올릴 텍스트 색 (흰/검) — luminance 기반.
Color onColorFor(Color bg) =>
    bg.computeLuminance() > 0.55 ? Colors.black : Colors.white;

/// 색을 HSL 명도 기준으로 어둡게(또는 밝게) 조정. border/rim 표현용.
Color shiftLightness(Color c, double delta) {
  final hsl = HSLColor.fromColor(c);
  final l = (hsl.lightness + delta).clamp(0.0, 1.0);
  return hsl.withLightness(l).toColor();
}

/// 그레이스케일 8톤 swatch 행. 단일 선택.
class FolderColorPicker extends StatelessWidget {
  final String? selectedHex;
  final ValueChanged<String> onSelect;

  const FolderColorPicker({
    super.key,
    required this.selectedHex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final selected = colorFromHex(selectedHex);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final color in AppPalette.folderPalette)
          _Swatch(
            color: color,
            selected: color.toARGB32() == selected.toARGB32(),
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(hexFromColor(color));
            },
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? p.textPrimary : p.border,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: selected ? 1.0 : 0.0,
          child: Icon(
            Icons.check_rounded,
            size: 18,
            color: _contrastOn(color),
          ),
        ),
      ),
    );
  }

  Color _contrastOn(Color bg) {
    final luminance = bg.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }
}
