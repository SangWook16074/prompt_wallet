import 'package:prompt_wallet/core/database/tables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';

class FolderMapper {
  static Map<String, Object?> toRow(Folder f) => {
        C.id: f.id,
        C.name: f.name,
        C.position: f.position,
        C.colorHex: f.colorHex,
        C.iconName: f.iconName,
        C.createdAt: f.createdAt.millisecondsSinceEpoch,
        C.updatedAt: f.updatedAt.millisecondsSinceEpoch,
        C.deletedAt: f.deletedAt?.millisecondsSinceEpoch,
        C.version: f.version,
      };

  static Folder fromRow(Map<String, Object?> r) => Folder(
        id: r[C.id] as String,
        name: r[C.name] as String,
        position: r[C.position] as int? ?? 0,
        colorHex: r[C.colorHex] as String?,
        iconName: r[C.iconName] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r[C.createdAt] as int, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(r[C.updatedAt] as int, isUtc: true),
        deletedAt: r[C.deletedAt] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(r[C.deletedAt] as int, isUtc: true),
        version: r[C.version] as int? ?? 1,
      );
}
