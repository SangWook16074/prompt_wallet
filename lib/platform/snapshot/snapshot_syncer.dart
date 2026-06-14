import 'dart:async';

import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/platform/snapshot/wallet_snapshot.dart';

/// 레포 변경 스트림을 구독해서 키보드 확장이 읽을 snapshot.json을 갱신한다.
/// 짧은 시간 내 여러 번 변경 시 디바운스(300ms)로 한 번만 write.
class SnapshotSyncer {
  final PromptRepository _prompts;
  final FolderRepository _folders;
  final WalletSnapshotWriter _writer;
  StreamSubscription? _pSub;
  StreamSubscription? _fSub;
  Timer? _debounce;

  List<Prompt> _lastPrompts = const [];
  List<Folder> _lastFolders = const [];

  SnapshotSyncer({
    required PromptRepository prompts,
    required FolderRepository folders,
    WalletSnapshotWriter writer = const WalletSnapshotWriter(),
  })  : _prompts = prompts,
        _folders = folders,
        _writer = writer;

  Future<void> start() async {
    final p = await _prompts.findByFolder(null);
    p.fold((_) {}, (list) => _lastPrompts = list);
    final f = await _folders.all();
    f.fold((_) {}, (list) => _lastFolders = list);
    await _flush();

    _pSub = _prompts.watchAll().listen((list) {
      _lastPrompts = list;
      _schedule();
    });
    _fSub = _folders.watchAll().listen((list) {
      _lastFolders = list;
      _schedule();
    });
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _flush);
  }

  Future<void> _flush() async {
    await _writer.write(prompts: _lastPrompts, folders: _lastFolders);
  }

  Future<void> dispose() async {
    _debounce?.cancel();
    await _pSub?.cancel();
    await _fSub?.cancel();
  }
}
