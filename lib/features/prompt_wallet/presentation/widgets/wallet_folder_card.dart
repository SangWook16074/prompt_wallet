import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/widgets/folder_color_picker.dart';

const double _kCardRadius = 20;

/// 카드지갑의 한 장.
///
/// - 솔리드 surface, 1px border, 라운드 20
/// - 좌상단의 "칩"이 폴더 색을 담는 유일한 영역
/// - 탭 시 미세 스케일 인터랙션 + 햅틱
class WalletFolderCard extends StatefulWidget {
  final String title;
  final int count;
  final String? preview;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const WalletFolderCard({
    super.key,
    required this.title,
    required this.count,
    this.preview,
    this.accent = const Color(0xFFFFFFFF),
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<WalletFolderCard> createState() => _WalletFolderCardState();
}

class _WalletFolderCardState extends State<WalletFolderCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _setPressed(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: _CardSurface(
          accent: widget.accent,
          pressed: _pressed,
          title: widget.title,
          count: widget.count,
          preview: widget.preview,
        ),
      ),
    );
  }
}

class _CardSurface extends StatelessWidget {
  final Color accent;
  final bool pressed;
  final String title;
  final int count;
  final String? preview;

  const _CardSurface({
    required this.accent,
    required this.pressed,
    required this.title,
    required this.count,
    this.preview,
  });

  @override
  Widget build(BuildContext context) {
    final fg = onColorFor(accent);
    final muted = fg.withValues(alpha: 0.65);
    final rim = shiftLightness(accent, fg == Colors.white ? -0.08 : -0.12);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(_kCardRadius),
        border: Border.all(
          color: pressed ? rim : rim.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Spacer(),
              Text(
                '$count',
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            preview == null || preview!.isEmpty
                ? '비어있음'
                : preview!.replaceAll('\n', ' '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg.withValues(
                alpha: preview == null || preview!.isEmpty ? 0.45 : 0.7,
              ),
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// "+ 새 카테고리" 카드.
///
/// 펑키 컬러 카드들 사이의 "빈 슬롯". 어두운 surface, 솔리드 1px outline,
/// 같은 패딩/구조로 일반 카드와 동일한 사이즈를 유지한다.
class AddFolderCard extends StatefulWidget {
  final VoidCallback onTap;
  const AddFolderCard({super.key, required this.onTap});

  @override
  State<AddFolderCard> createState() => _AddFolderCardState();
}

class _AddFolderCardState extends State<AddFolderCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: BorderRadius.circular(_kCardRadius),
            border: Border.all(
              color: _pressed ? p.surfaceMuted : p.border,
              width: 1,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                children: [
                  _PlusBadge(),
                  Spacer(),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                '새 카테고리',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '새로운 카드 만들기',
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 일반 카드의 count 자리에 들어가는 + 뱃지. 작은 원형 배경 + 아이콘.
class _PlusBadge extends StatelessWidget {
  const _PlusBadge();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.add_rounded, size: 15, color: p.textPrimary),
    );
  }
}

/// 진입 시 스태거드 페이드 + 상승 애니메이션.
///
/// index에 따라 delay가 증가한다. 한 번 노출되면 다시 트리거되지 않음.
class StaggeredEntrance extends StatefulWidget {
  final int index;
  final Widget child;

  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 60 + widget.index * 55), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      offset: _visible ? Offset.zero : const Offset(0, 0.12),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        opacity: _visible ? 1.0 : 0.0,
        child: widget.child,
      ),
    );
  }
}
