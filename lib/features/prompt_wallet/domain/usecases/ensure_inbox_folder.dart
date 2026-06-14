import 'package:dartz/dartz.dart';

import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';

/// 기본 카테고리 "Inbox"가 항상 존재함을 보장한다.
///
/// 폴더 ID는 고정값 [inboxFolderId] = "inbox" 사용. 결정적 ID라서 백업/복원/마이그레이션
/// 시 별도 매핑이 필요 없다. SavePrompt가 `folderId == null`이면 이 id로 fallback.
class EnsureInboxFolder {
  static const String inboxFolderId = 'inbox';
  static const String inboxName = 'Inbox';

  final FolderRepository _repo;
  final Clock _clock;
  const EnsureInboxFolder(this._repo, this._clock);

  Future<Either<Failure, Folder>> call() async {
    final all = await _repo.all();
    return all.fold(
      left,
      (folders) async {
        final existing = folders.where((f) => f.id == inboxFolderId).toList();
        if (existing.isNotEmpty) return right(existing.first);

        final now = _clock.now();
        return _repo.upsert(Folder(
          id: inboxFolderId,
          name: inboxName,
          position: -1, // 항상 맨 앞
          createdAt: now,
          updatedAt: now,
        ));
      },
    );
  }
}
