import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/create_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/delete_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_favorite.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_pin.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_event.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_state.dart';

class _MockPromptRepo extends Mock implements PromptRepository {}

class _MockFolderRepo extends Mock implements FolderRepository {}

class _FakePrompt extends Fake implements Prompt {}

class _FakeFolder extends Fake implements Folder {}

void main() {
  late _MockPromptRepo promptRepo;
  late _MockFolderRepo folderRepo;
  late FakeClock clock;

  final t = DateTime.utc(2026, 6, 12, 10);

  Prompt p(String id, {bool fav = false, String? folder}) => Prompt(
        id: id,
        title: 'title $id',
        body: 'body $id',
        folderId: folder,
        isFavorite: fav,
        source: PromptSource(capturedAt: t),
        createdAt: t,
        updatedAt: t,
      );

  setUpAll(() {
    registerFallbackValue(_FakePrompt());
    registerFallbackValue(_FakeFolder());
  });

  setUp(() {
    promptRepo = _MockPromptRepo();
    folderRepo = _MockFolderRepo();
    clock = FakeClock(t);
    when(() => promptRepo.watchAll()).thenAnswer((_) => const Stream.empty());
    when(() => folderRepo.watchAll()).thenAnswer((_) => const Stream.empty());
  });

  WalletBloc build() => WalletBloc(
        promptRepo: promptRepo,
        folderRepo: folderRepo,
        save: SavePrompt(promptRepo, clock, FakeUuid(['new-id']),
            const ExtractVariables()),
        toggle: ToggleFavorite(promptRepo, clock),
        togglePin: TogglePin(promptRepo, clock),
        delete: DeletePrompt(promptRepo, clock),
        createFolder: CreateFolder(folderRepo, clock, FakeUuid(['fid-1'])),
        clock: clock,
      );

  blocTest<WalletBloc, WalletState>(
    'WalletStarted: loading → ready 로 전이하고 데이터 로드',
    setUp: () {
      when(() => promptRepo.findByFolder(null))
          .thenAnswer((_) async => right([p('p1'), p('p2', fav: true)]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) => bloc.add(const WalletStarted()),
    expect: () => [
      predicate<WalletState>((s) => s.status == WalletStatus.loading),
      predicate<WalletState>((s) =>
          s.status == WalletStatus.ready &&
          s.allPrompts.length == 2 &&
          s.prompts.first.id == 'p2'), // favorite first
    ],
  );

  blocTest<WalletBloc, WalletState>(
    'FolderSelected("favorites")는 즐겨찾기만 보여준다',
    setUp: () {
      when(() => promptRepo.findByFolder(null)).thenAnswer(
          (_) async => right([p('p1'), p('p2', fav: true), p('p3')]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(const WalletFolderSelected('favorites'));
    },
    skip: 2,
    expect: () => [
      predicate<WalletState>(
          (s) => s.selectedFolderId == 'favorites' && s.prompts.length == 1),
    ],
  );

  blocTest<WalletBloc, WalletState>(
    'ClipboardChecked: 50자 이상 + 중복 아님 → suggestion 노출',
    setUp: () {
      when(() => promptRepo.findByFolder(null))
          .thenAnswer((_) async => right([]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(WalletClipboardChecked('a' * 60));
    },
    skip: 2,
    expect: () => [
      predicate<WalletState>((s) => s.clipboardSuggestion == 'a' * 60),
    ],
  );

  blocTest<WalletBloc, WalletState>(
    'ClipboardChecked: 50자 미만이면 무시',
    setUp: () {
      when(() => promptRepo.findByFolder(null))
          .thenAnswer((_) async => right([]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(const WalletClipboardChecked('short'));
    },
    skip: 2,
    expect: () => [],
  );

  blocTest<WalletBloc, WalletState>(
    'ClipboardChecked: 이미 저장된 body면 무시',
    setUp: () {
      when(() => promptRepo.findByFolder(null)).thenAnswer(
          (_) async => right([p('p1').copyWith(body: 'a' * 60)]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(WalletClipboardChecked('a' * 60));
    },
    skip: 2,
    expect: () => [],
  );

  blocTest<WalletBloc, WalletState>(
    'ClipboardDismissed(sessionMute) 이후 ClipboardChecked는 무시',
    setUp: () {
      when(() => promptRepo.findByFolder(null))
          .thenAnswer((_) async => right([]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(const WalletClipboardSuggestionDismissed(sessionMute: true));
      await Future.delayed(Duration.zero);
      bloc.add(WalletClipboardChecked('b' * 60));
    },
    skip: 2,
    expect: () => [
      predicate<WalletState>((s) => s.clipboardMutedForSession == true),
    ],
  );

  blocTest<WalletBloc, WalletState>(
    'SearchChanged: title/body 부분일치로 필터',
    setUp: () {
      when(() => promptRepo.findByFolder(null)).thenAnswer((_) async => right([
            p('p1').copyWith(body: '카피라이팅 프롬프트'),
            p('p2').copyWith(body: '코딩'),
          ]));
      when(() => folderRepo.all()).thenAnswer((_) async => right([]));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const WalletStarted());
      await Future.delayed(Duration.zero);
      bloc.add(const WalletSearchChanged('카피'));
    },
    skip: 2,
    expect: () => [
      predicate<WalletState>(
          (s) => s.searchQuery == '카피' && s.prompts.length == 1),
    ],
  );
}
