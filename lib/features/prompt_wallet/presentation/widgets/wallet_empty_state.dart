import 'package:flutter/material.dart';
import 'package:prompt_wallet/app/theme.dart';

class WalletEmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  final bool isSearch;

  const WalletEmptyState({
    super.key,
    required this.onAdd,
    this.isSearch = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: p.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSearch ? Icons.search_rounded : Icons.bookmark_added_rounded,
                color: p.accent,
                size: 34,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isSearch ? '검색 결과가 없어요' : '아직 모아둔 프롬프트가 없어요',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isSearch
                  ? '다른 키워드로 다시 찾아보세요'
                  : '자주 쓰는 프롬프트를 저장해두고\n필요할 때 한 번에 복사하세요',
              style: TextStyle(color: p.textMuted, fontSize: 13.5, height: 1.5),
              textAlign: TextAlign.center,
            ),
            if (!isSearch) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('프롬프트 추가'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
