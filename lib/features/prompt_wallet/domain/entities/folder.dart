import 'package:equatable/equatable.dart';

class Folder extends Equatable {
  final String id;
  final String name;
  final int position;
  final String? colorHex; // optional accent color for the folder chip
  final String? iconName; // optional Material icon code identifier
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;

  const Folder({
    required this.id,
    required this.name,
    this.position = 0,
    this.colorHex,
    this.iconName,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.version = 1,
  });

  Folder copyWith({
    String? name,
    int? position,
    String? colorHex,
    String? iconName,
    DateTime? updatedAt,
    DateTime? deletedAt,
    int? version,
  }) =>
      Folder(
        id: id,
        name: name ?? this.name,
        position: position ?? this.position,
        colorHex: colorHex ?? this.colorHex,
        iconName: iconName ?? this.iconName,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt ?? this.deletedAt,
        version: version ?? this.version,
      );

  @override
  List<Object?> get props =>
      [id, name, position, colorHex, iconName, createdAt, updatedAt, deletedAt, version];
}
