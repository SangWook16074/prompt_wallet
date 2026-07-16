import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';

/// 애플 지갑식 카드 스택.
///
/// - 카드가 살짝 겹쳐 쌓여 있고(collapsed), 탭하면 그 카드가 스르륵 펼쳐지며
///   전문 + 복사 버튼이 드러난다(한 번에 하나만 펼침 = 아코디언).
/// - 좌측 컬러 바로 카테고리 색을 드러낸다.
class WalletStack extends StatefulWidget {
  final List<Prompt> prompts;
  final Color accent;
  final void Function(Prompt) onCopy;
  final void Function(Prompt) onActions;

  const WalletStack({
    super.key,
    required this.prompts,
    required this.accent,
    required this.onCopy,
    required this.onActions,
  });

  @override
  State<WalletStack> createState() => _WalletStackState();
}

class _WalletStackState extends State<WalletStack> {
  int _expanded = 0; // 진입 시 맨 위 카드는 펼쳐둔다.

  @override
  void didUpdateWidget(WalletStack old) {
    super.didUpdateWidget(old);
    if (_expanded >= widget.prompts.length) {
      _expanded = widget.prompts.isEmpty ? -1 : 0;
    }
  }

  void _toggle(int i) {
    HapticFeedback.selectionClick();
    setState(() => _expanded = _expanded == i ? -1 : i);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.prompts.length; i++)
          _StackItem(
            expanded: i == _expanded,
            child: _WalletCard(
              prompt: widget.prompts[i],
              accent: widget.accent,
              expanded: i == _expanded,
              onTap: () => _toggle(i),
              onCopy: () => widget.onCopy(widget.prompts[i]),
              onActions: () => widget.onActions(widget.prompts[i]),
            ),
          ),
      ],
    );
  }
}

/// 접힌 카드는 [Align.heightFactor]로 레이아웃 높이를 줄여, 다음 카드가 살짝
/// 겹쳐 올라오게 만든다(지갑 스택 느낌). 펼친 카드는 위아래 여백을 준다.
class _StackItem extends StatelessWidget {
  final bool expanded;
  final Widget child;
  const _StackItem({required this.expanded, required this.child});

  @override
  Widget build(BuildContext context) {
    if (expanded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: child,
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 0.86, // 하단 ~14%가 다음 카드에 가려짐
      child: child,
    );
  }
}

class _WalletCard extends StatelessWidget {
  final Prompt prompt;
  final Color accent;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onActions;

  const _WalletCard({
    required this.prompt,
    required this.accent,
    required this.expanded,
    required this.onTap,
    required this.onCopy,
    required this.onActions,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasTitle = prompt.title.trim().isNotEmpty;
    final headline =
        hasTitle ? prompt.title : prompt.body.replaceAll('\n', ' ').trim();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: () {
        HapticFeedback.mediumImpact();
        onActions();
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 15, 12, 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              headline.isEmpty ? '(내용 없음)' : headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedRotation(
                            turns: expanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 240),
                            child: Icon(Icons.expand_more_rounded,
                                size: 20, color: p.textMuted),
                          ),
                        ],
                      ),
                      // 펼침 영역
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: expanded
                            ? _ExpandedBody(
                                prompt: prompt,
                                accent: accent,
                                onCopy: onCopy,
                                onActions: onActions,
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedBody extends StatelessWidget {
  final Prompt prompt;
  final Color accent;
  final VoidCallback onCopy;
  final VoidCallback onActions;

  const _ExpandedBody({
    required this.prompt,
    required this.accent,
    required this.onCopy,
    required this.onActions,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Text(
          prompt.body.trim().isEmpty ? '(내용 없음)' : prompt.body.trim(),
          style: TextStyle(color: p.textSecondary, fontSize: 14, height: 1.5),
        ),
        if (prompt.tags.isNotEmpty || prompt.usage.count > 0) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in prompt.tags.take(3))
                Text('#$t',
                    style: TextStyle(color: p.textMuted, fontSize: 12)),
              if (prompt.usage.count > 0)
                Text('${prompt.usage.count}회 사용',
                    style: TextStyle(color: p.textMuted, fontSize: 12)),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onCopy,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: _onColor(accent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('복사',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onActions,
              icon: Icon(Icons.more_horiz_rounded, color: p.textSecondary),
              style: IconButton.styleFrom(
                backgroundColor: p.surfaceElevated,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _onColor(Color bg) =>
      bg.computeLuminance() > 0.55 ? Colors.black : Colors.white;
}
