import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'package:prompt_wallet/core/database/app_database.dart';
import 'package:prompt_wallet/core/database/tables.dart';
import 'package:prompt_wallet/core/error/crash_reporter.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/mappers/folder_mapper.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';

class FolderRepositoryImpl implements FolderRepository {
  final AppDatabase _appDb;
  final StreamController<List<Folder>> _streamCtrl =
      StreamController.broadcast();

  FolderRepositoryImpl(this._appDb);

  Database get _db => _appDb.db;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() body) async {
    try {
      return right(await body());
    } catch (e, st) {
      CrashReporter.report(e, st, context: const ['repo:folder']);
      return left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Folder>>> all() {
    return _guard(() async {
      final rows = await _db.query(
        T.folders,
        where: '${C.deletedAt} IS NULL',
        orderBy: '${C.position} ASC, ${C.createdAt} ASC',
      );
      return rows.map(FolderMapper.fromRow).toList();
    });
  }

  @override
  Future<Either<Failure, Folder>> upsert(Folder folder) async {
    final r = await _guard(() async {
      await _db.insert(
        T.folders,
        FolderMapper.toRow(folder),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return folder;
    });
    await _broadcast();
    return r;
  }

  @override
  Future<Either<Failure, Unit>> softDelete(String id, DateTime at) async {
    final r = await _guard<Unit>(() async {
      await _db.update(
        T.folders,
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
    return r;
  }

  @override
  Stream<List<Folder>> watchAll() => _streamCtrl.stream;

  Future<void> _broadcast() async {
    if (_streamCtrl.isClosed) return;
    final r = await all();
    r.fold((_) {}, _streamCtrl.add);
  }

  Future<void> dispose() => _streamCtrl.close();
}
