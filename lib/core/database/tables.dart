// 테이블/컬럼 상수 — 문자열 리터럴 산재 방지
class T {
  static const prompts = 'prompts';
  static const folders = 'folders';
  static const tags = 'tags';
  static const promptTags = 'prompt_tags';
}

class C {
  // shared
  static const id = 'id';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
  static const deletedAt = 'deleted_at';
  static const version = 'version';

  // prompts
  static const title = 'title';
  static const body = 'body';
  static const folderId = 'folder_id';
  static const isFavorite = 'is_favorite';
  static const isPinned = 'is_pinned';
  static const variables = 'variables';        // CSV
  static const variableDefaults = 'variable_defaults'; // JSON
  static const usageCount = 'usage_count';
  static const lastUsedAt = 'last_used_at';
  static const sourceUrl = 'source_url';
  static const sourceDomain = 'source_domain';
  static const sourceApp = 'source_app';
  static const capturedAt = 'captured_at';
  static const deviceId = 'device_id';

  // folders
  static const name = 'name';
  static const position = 'position';
  static const colorHex = 'color_hex';
  static const iconName = 'icon_name';

  // prompt_tags
  static const promptId = 'prompt_id';
  static const tagId = 'tag_id';
}
