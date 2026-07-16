import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prompt_wallet/app/theme.dart';

class ClipboardBanner extends StatelessWidget {
  final String text;
  final VoidCallback onSave;
  final VoidCallback onDismiss;
  final VoidCallback onMute;

  const ClipboardBanner({
    super.key,
    required this.text,
    required this.onSave,
    required this.onDismiss,
    required this.onMute,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final preview = text.length > 80
        ? '${text.substring(0, 80).replaceAll('\n', ' ')}…'
        : text.replaceAll('\n', ' ');
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      decoration: BoxDecoration(
        color: p.accentSoft,
        border: Border.all(color: p.accent.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.content_paste_rounded, size: 16, color: p.textSecondary),
              const SizedBox(width: 6),
              Text(
                '클립보드에서 발견',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDismiss();
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 16, color: p.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            preview,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                height: 32,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    onSave();
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    '저장',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 32,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onMute();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: p.textMuted,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    '다시 묻지 않기',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
