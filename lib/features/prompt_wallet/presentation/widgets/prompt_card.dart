import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';

/// 프롬프트 1건 카드 — 친근 프리미엄.
///
/// 솔리드 화이트 표면 + 부드러운 그림자로 "떠 있는 카드". 본문은 읽기 편한 sans,
/// 우측에 크고 명확한 복사 버튼(시그니처 인디고 틴트)으로 "꺼내 쓰기"를 강조한다.
class PromptCard extends StatefulWidget {
  final Prompt prompt;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onCopy;

  /// 소속 폴더 색상. null이면 점을 표시하지 않는다.
  final Color? folderColor;

  const PromptCard({
    super.key,
    required this.prompt,
    this.onTap,
    this.onLongPress,
    this.onCopy,
    this.folderColor,
  });

  @override
  State<PromptCard> createState() => _PromptCardState();
}

class _PromptCardState extends State<PromptCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final prompt = widget.prompt;
    final hasTitle = prompt.title.trim().isNotEmpty;
    final body = prompt.body.trim();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap?.call();
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        widget.onLongPress?.call();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 카테고리 색 좌측 바 — 색을 크게 드러내는 주역.
                if (widget.folderColor != null)
                  Container(width: 5, color: widget.folderColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasTitle) ...[
                                    Text(
                                      prompt.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  Text(
                                    body.isEmpty ? '(내용 없음)' : body,
                                    maxLines: hasTitle ? 2 : 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: hasTitle
                                          ? p.textSecondary
                                          : p.textPrimary,
                                      fontSize: 14,
                                      height: 1.45,
                                      fontWeight: hasTitle
                                          ? FontWeight.w400
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _CopyButton(onTap: widget.onCopy ?? widget.onTap),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _MetaRow(prompt: prompt),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 시그니처 인디고 틴트 원형 복사 버튼.
class _CopyButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _CopyButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.accentSoft,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(Icons.copy_rounded, size: 18, color: p.accent),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final Prompt prompt;
  const _MetaRow({required this.prompt});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final chips = <Widget>[];

    for (final t in prompt.tags.take(2)) {
      chips.add(_Pill(label: '#$t'));
    }

    if (prompt.hasVariables) {
      chips.add(_Pill(
        label: '빈칸 ${prompt.variables.length}',
        tinted: true,
      ));
    }

    final usageCount = prompt.usage.count;
    if (usageCount > 0) {
      chips.add(Text(
        '$usageCount회 사용',
        style: TextStyle(color: p.textMuted, fontSize: 12),
      ));
    }

    return Row(
      children: [
        if (prompt.isPinned)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Icon(Icons.push_pin_rounded, size: 14, color: p.accent),
          ),
        if (prompt.isFavorite)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Icon(Icons.star_rounded, size: 15, color: p.accent),
          ),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: chips,
          ),
        ),
      ],
    );
  }
}

/// 작은 알약형 메타 칩. [tinted]면 인디고 틴트(변수 등 강조).
class _Pill extends StatelessWidget {
  final String label;
  final bool tinted;
  const _Pill({required this.label, this.tinted = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tinted ? p.accentSoft : p.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tinted ? p.accent : p.textSecondary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
