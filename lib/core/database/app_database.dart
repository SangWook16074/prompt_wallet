import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prompt_wallet/core/database/tables.dart';

class AppDatabase {
  static const String _name = 'prompt_wallet.db';
  static const int _version = 2;

  AppDatabase._(this.db);
  final Database db;

  static Future<AppDatabase> open({String? path, bool useFfi = false}) async {
    if (useFfi) {
      sqfliteFfiInit();
      final factory = databaseFactoryFfi;
      final p = path ?? inMemoryDatabasePath;
      final database = await factory.openDatabase(
        p,
        options: OpenDatabaseOptions(
          version: _version,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onConfigure: _onConfigure,
        ),
      );
      return AppDatabase._(database);
    }
    final database = await openDatabase(
      path ?? _name,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
    return AppDatabase._(database);
  }

  static Future<void> _onUpgrade(Database db, int from, int to) async {
    if (from < 2) {
      // v2: prompts.is_pinned 추가 (카테고리별 상단 고정)
      await db.execute(
        'ALTER TABLE ${T.prompts} ADD COLUMN ${C.isPinned} INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int v) async {
    await db.execute('''
      CREATE TABLE ${T.folders} (
        ${C.id} TEXT PRIMARY KEY,
        ${C.name} TEXT NOT NULL,
        ${C.position} INTEGER NOT NULL DEFAULT 0,
        ${C.colorHex} TEXT,
        ${C.iconName} TEXT,
        ${C.createdAt} INTEGER NOT NULL,
        ${C.updatedAt} INTEGER NOT NULL,
        ${C.deletedAt} INTEGER,
        ${C.version} INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE ${T.prompts} (
        ${C.id} TEXT PRIMARY KEY,
        ${C.title} TEXT NOT NULL,
        ${C.body} TEXT NOT NULL,
        ${C.variables} TEXT NOT NULL DEFAULT '',
        ${C.variableDefaults} TEXT NOT NULL DEFAULT '{}',
        ${C.folderId} TEXT,
        ${C.isFavorite} INTEGER NOT NULL DEFAULT 0,
        ${C.isPinned} INTEGER NOT NULL DEFAULT 0,
        ${C.usageCount} INTEGER NOT NULL DEFAULT 0,
        ${C.lastUsedAt} INTEGER,
        ${C.sourceUrl} TEXT,
        ${C.sourceDomain} TEXT,
        ${C.sourceApp} TEXT,
        ${C.capturedAt} INTEGER NOT NULL,
        ${C.createdAt} INTEGER NOT NULL,
        ${C.updatedAt} INTEGER NOT NULL,
        ${C.deletedAt} INTEGER,
        ${C.deviceId} TEXT NOT NULL DEFAULT 'local',
        ${C.version} INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (${C.folderId}) REFERENCES ${T.folders}(${C.id}) ON DELETE SET NULL
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_prompts_folder ON ${T.prompts}(${C.folderId})');
    await db.execute(
        'CREATE INDEX idx_prompts_deleted ON ${T.prompts}(${C.deletedAt})');
    await db.execute(
        'CREATE INDEX idx_prompts_updated ON ${T.prompts}(${C.updatedAt})');

    await db.execute('''
      CREATE TABLE ${T.tags} (
        ${C.id} TEXT PRIMARY KEY,
        ${C.name} TEXT NOT NULL UNIQUE,
        ${C.createdAt} INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${T.promptTags} (
        ${C.promptId} TEXT NOT NULL,
        ${C.tagId} TEXT NOT NULL,
        PRIMARY KEY (${C.promptId}, ${C.tagId}),
        FOREIGN KEY (${C.promptId}) REFERENCES ${T.prompts}(${C.id}) ON DELETE CASCADE,
        FOREIGN KEY (${C.tagId}) REFERENCES ${T.tags}(${C.id}) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> close() => db.close();
}
