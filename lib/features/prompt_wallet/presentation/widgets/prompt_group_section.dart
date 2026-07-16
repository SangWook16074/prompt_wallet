import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prompt_wallet/app/theme.dart';

/// 카테고리별 그룹 섹션 — 색이 살아있는 헤더 + 부드러운 접기/펼치기.
///
/// - 기본은 접힘(목차처럼) → 카테고리가 많아도 한눈에 스캔 가능.
/// - 접혔을 때 [preview]로 최근 프롬프트 한 줄을 노출해 내용 힌트를 준다.
/// - 탭하면 body가 [AnimatedSize]로 부드럽게 펼쳐지고 셰브론이 회전.
/// - 롱프레스(onManage)로 카테고리 편집/삭제 진입.
class PromptGroupSection extends StatelessWidget {
  final String name;
  final Color? color; // null = 시스템(Inbox 등) → 뉴트럴
  final int count;
  final bool collapsed;
  final String? preview;
  final VoidCallback onToggle;
  final VoidCallback? onManage;
  final List<Widget> children;

  const PromptGroupSection({
    super.key,
    required this.name,
    required this.color,
    required this.count,
    required this.collapsed,
    required this.onToggle,
    required this.children,
    this.preview,
    this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = color;
    final tint = (c ?? p.textMuted).withValues(alpha: isDark ? 0.20 : 0.11);
    final swatch = c ?? p.textSecondary;
    final showPreview = collapsed && preview != null && preview!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 헤더 ─────────────────────────────
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onToggle();
            },
            onLongPress: onManage == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    onManage!();
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: swatch,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: (c ?? p.textMuted).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      AnimatedRotation(
                        turns: collapsed ? -0.25 : 0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: p.textSecondary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  // 접혔을 때만 최근 프롬프트 한 줄 미리보기
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topLeft,
                    child: showPreview
                        ? Padding(
                            padding: const EdgeInsets.only(top: 6, left: 22),
                            child: Text(
                              preview!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 12.5,
                                height: 1.3,
                              ),
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
          // ── 바디(접힘 애니메이션) ─────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: collapsed
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: children.isEmpty
                        ? _EmptyHint(color: swatch)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < children.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                children[i],
                              ],
                            ],
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final Color color;
  const _EmptyHint({required this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      alignment: Alignment.center,
      child: Text(
        '이 카테고리엔 아직 프롬프트가 없어요',
        style: TextStyle(color: p.textMuted, fontSize: 12.5),
      ),
    );
  }
}
