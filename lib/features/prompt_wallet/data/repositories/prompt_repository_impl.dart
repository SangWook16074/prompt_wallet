import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'package:prompt_wallet/core/database/app_database.dart';
import 'package:prompt_wallet/core/database/tables.dart';
import 'package:prompt_wallet/core/error/crash_reporter.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/mappers/prompt_mapper.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';

/// SQLite RepositoryImpl.
///
/// 향후 *두 번째 DataSource*(원격 sync 등)가 도입되면 LocalDataSource 인터페이스를
/// 추출한다. v0.1에서는 단일 sqlite 원천이라 RepositoryImpl이 직접 DB를 다룬다.
/// (ARCHITECTURE.md P6 YAGNI)
class PromptRepositoryImpl implements PromptRepository {
  final AppDatabase _appDb;
  final StreamController<List<Prompt>> _streamCtrl =
      StreamController.broadcast();

  PromptRepositoryImpl(this._appDb);

  Database get _db => _appDb.db;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() body) async {
    try {
      return right(await body());
    } on DatabaseException catch (e, st) {
      CrashReporter.report(e, st, context: const ['repo:prompt']);
      return left(DatabaseFailure(e.toString()));
    } catch (e, st) {
      // `_NotFound`는 findById의 정상 제어흐름 — 버그가 아니므로 기록하지 않는다.
      if (e is! _NotFound) {
        CrashReporter.report(e, st, context: const ['repo:prompt']);
      }
      return left(UnexpectedFailure(e.toString(), cause: e));
    }
  }

  @override
  Future<Either<Failure, List<Prompt>>> findByFolder(String? folderId) {
    return _guard(() async {
      final rows = folderId == null
          ? await _db.query(
              T.prompts,
              where: '${C.deletedAt} IS NULL',
              orderBy: '${C.updatedAt} DESC',
            )
          : await _db.query(
              T.prompts,
              where: '${C.folderId} = ? AND ${C.deletedAt} IS NULL',
              whereArgs: [folderId],
              orderBy: '${C.updatedAt} DESC',
            );
      return rows.map(PromptMapper.fromRow).toList();
    });
  }

  @override
  Future<Either<Failure, Prompt>> findById(String id) {
    return _guard(() async {
      final rows = await _db.query(
        T.prompts,
        where: '${C.id} = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const _NotFound();
      }
      return PromptMapper.fromRow(rows.first);
    }).then((either) => either.fold(
          (l) => l is UnexpectedFailure && l.cause is _NotFound
              ? left<Failure, Prompt>(NotFoundFailure('Prompt', id))
              : left(l),
          right,
        ));
  }

  @override
  Future<Either<Failure, List<Prompt>>> favorites() {
    return _guard(() async {
      final rows = await _db.query(
        T.prompts,
        where: '${C.isFavorite} = 1 AND ${C.deletedAt} IS NULL',
        orderBy: '${C.updatedAt} DESC',
      );
      return rows.map(PromptMapper.fromRow).toList();
    });
  }

  @override
  Future<Either<Failure, List<Prompt>>> recent({int limit = 20}) {
    return _guard(() async {
      final rows = await _db.query(
        T.prompts,
        where: '${C.deletedAt} IS NULL',
        orderBy: '${C.lastUsedAt} DESC, ${C.updatedAt} DESC',
        limit: limit,
      );
      return rows.map(PromptMapper.fromRow).toList();
    });
  }

  @override
  Future<Either<Failure, List<Prompt>>> search(String query) {
    return _guard(() async {
      final q = '%${query.trim()}%';
      if (query.trim().isEmpty) return <Prompt>[];
      final rows = await _db.query(
        T.prompts,
        where:
            '(${C.title} LIKE ? OR ${C.body} LIKE ?) AND ${C.deletedAt} IS NULL',
        whereArgs: [q, q],
        orderBy: '${C.updatedAt} DESC',
        limit: 100,
      );
      return rows.map(PromptMapper.fromRow).toList();
    });
  }

  @override
  Future<Either<Failure, Prompt>> upsert(Prompt prompt) async {
    final result = await _guard(() async {
      await _db.insert(
        T.prompts,
        PromptMapper.toRow(prompt),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return prompt;
    });
    await _broadcast();
    return result;
  }

  @override
  Future<Either<Failure, Unit>> softDelete(String id, DateTime at) async {
    final result = await _guard<Unit>(() async {
      await _db.update(
        T.prompts,
        {
          C.deletedAt: at.millisecondsSinceEpoch,
          C.updatedAt: at.millisecondsSinceEpoch,
        },
        where: '${C.id} = ?',
        whereArgs: [id],
      );
      return unit;
    });
    await _broadcast();
    return result;
  }

  @override
  Future<Either<Failure, Unit>> recordUsage(String id, DateTime at) async {
    final result = await _guard<Unit>(() async {
      await _db.rawUpdate(
        'UPDATE ${T.prompts} SET ${C.usageCount} = ${C.usageCount} + 1, '
        '${C.lastUsedAt} = ? WHERE ${C.id} = ?',
        [at.millisecondsSinceEpoch, id],
      );
      return unit;
    });
    await _broadcast();
    return result;
  }

  @override
  Stream<List<Prompt>> watchAll() => _streamCtrl.stream;

  Future<void> _broadcast() async {
    if (_streamCtrl.isClosed) return;
    final r = await findByFolder(null);
    r.fold((_) {}, _streamCtrl.add);
  }

  Future<void> dispose() async {
    await _streamCtrl.close();
  }
}

class _NotFound implements Exception {
  const _NotFound();
}
