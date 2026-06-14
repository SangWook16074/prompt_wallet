import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/core/database/app_database.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/repositories/folder_repository_impl.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/repositories/prompt_repository_impl.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';

void main() {
  late AppDatabase appDb;
  late PromptRepositoryImpl repo;
  late FolderRepositoryImpl folderRepo;

  final t = DateTime.utc(2026, 6, 12, 10);

  Prompt make(String id, {String? folder, bool favorite = false}) => Prompt(
        id: id,
        title: 'title $id',
        body: 'body $id',
        folderId: folder,
        isFavorite: favorite,
        source: PromptSource(capturedAt: t),
        createdAt: t,
        updatedAt: t,
      );

  Future<void> seedFolders(List<String> ids) async {
    for (final id in ids) {
      await folderRepo.upsert(Folder(
        id: id,
        name: id,
        createdAt: t,
        updatedAt: t,
      ));
    }
  }

  setUp(() async {
    appDb = await AppDatabase.open(useFfi: true);
    repo = PromptRepositoryImpl(appDb);
    folderRepo = FolderRepositoryImpl(appDb);
  });

  tearDown(() async {
    await repo.dispose();
    await folderRepo.dispose();
    await appDb.close();
  });

  test('upsert → findById가 정상 동작한다', () async {
    await repo.upsert(make('p1'));
    final r = await repo.findById('p1');
    expect(r.isRight(), isTrue);
    expect(r.getOrElse(() => throw 'x').title, 'title p1');
  });

  test('findById: 없는 id → NotFoundFailure', () async {
    final r = await repo.findById('missing');
    expect(r.fold((l) => l, (_) => null), isA<NotFoundFailure>());
  });

  test('findByFolder(null)은 모든 활성 prompt 리턴', () async {
    await seedFolders(['f1']);
    await repo.upsert(make('p1', folder: 'f1'));
    await repo.upsert(make('p2', folder: null));
    final r = await repo.findByFolder(null);
    final list = r.getOrElse(() => []);
    expect(list.length, 2);
  });

  test('findByFolder(folderId) 필터링', () async {
    await seedFolders(['f1', 'f2']);
    await repo.upsert(make('p1', folder: 'f1'));
    await repo.upsert(make('p2', folder: 'f2'));
    await repo.upsert(make('p3', folder: 'f1'));
    final r = await repo.findByFolder('f1');
    final list = r.getOrElse(() => []);
    expect(list.length, 2);
    expect(list.map((e) => e.id).toSet(), {'p1', 'p3'});
  });

  test('softDelete: 이후 findByFolder에서 제외', () async {
    await repo.upsert(make('p1'));
    await repo.softDelete('p1', t);
    final r = await repo.findByFolder(null);
    expect(r.getOrElse(() => []), isEmpty);
  });

  test('favorites()는 isFavorite=true만', () async {
    await repo.upsert(make('p1', favorite: true));
    await repo.upsert(make('p2'));
    final r = await repo.favorites();
    final list = r.getOrElse(() => []);
    expect(list.length, 1);
    expect(list.first.id, 'p1');
  });

  test('search()는 title/body partial match', () async {
    await repo.upsert(make('p1').copyWith(body: '카피라이팅 프롬프트'));
    await repo.upsert(make('p2').copyWith(body: '코딩 헬퍼'));
    final r = await repo.search('카피');
    final list = r.getOrElse(() => []);
    expect(list.length, 1);
    expect(list.first.id, 'p1');
  });

  test('recordUsage가 count와 lastUsedAt를 갱신', () async {
    await repo.upsert(make('p1'));
    await repo.recordUsage('p1', t.add(const Duration(hours: 1)));
    final r = await repo.findById('p1');
    final p = r.getOrElse(() => throw 'x');
    expect(p.usage.count, 1);
    expect(p.usage.lastUsedAt, t.add(const Duration(hours: 1)));
  });
}
