import 'package:flutter/material.dart';

import 'package:prompt_wallet/app/theme.dart';

/// 모던 검색바.
///
/// - elevated surface, 라운드 16, 보더 없음
/// - 포커스 시 1px 미세 outline + 아이콘 강조
/// - 입력 있을 때만 clear 버튼이 페이드 인
class WalletSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const WalletSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  @override
  State<WalletSearchBar> createState() => _WalletSearchBarState();
}

class _WalletSearchBarState extends State<WalletSearchBar> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final focused = _focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      height: 52,
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: focused ? p.textPrimary : Colors.transparent,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(
              Icons.search_rounded,
              key: ValueKey(focused),
              size: 21,
              color: focused ? p.textPrimary : p.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              cursorColor: p.textPrimary,
              cursorWidth: 1.5,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                letterSpacing: -0.2,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: '프롬프트 검색',
                hintStyle: TextStyle(color: p.textMuted, fontSize: 15),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: widget.controller,
            builder: (_, _) {
              final hasText = widget.controller.text.isNotEmpty;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: hasText
                    ? _ClearButton(
                        key: const ValueKey('clear'),
                        onTap: () {
                          widget.controller.clear();
                          widget.onChanged('');
                        },
                      )
                    : const SizedBox(key: ValueKey('empty'), width: 18),
              );
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _ClearButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ClearButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close_rounded, size: 14, color: p.textSecondary),
      ),
    );
  }
}
