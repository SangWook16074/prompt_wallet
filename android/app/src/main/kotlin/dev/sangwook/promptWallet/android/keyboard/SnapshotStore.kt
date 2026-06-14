package dev.sangwook.promptWallet.android.keyboard

import android.content.Context
import org.json.JSONObject
import java.io.File

data class SnapshotFolder(
    val id: String,
    val name: String,
    val position: Int,
    val colorHex: String?
)

data class SnapshotPrompt(
    val id: String,
    val title: String,
    val body: String,
    val folderId: String?,
    val isFavorite: Boolean,
    val isPinned: Boolean,
    val variables: List<String>,
    val variableDefaults: Map<String, String>,
    val usageCount: Int,
    val lastUsedAt: String?,
    val updatedAt: String?
) {
    val displayTitle: String
        get() = if (title.isNotEmpty()) title
        else body.lineSequence().firstOrNull()?.take(40) ?: body.take(40)

    val preview: String
        get() = body.replace("\n", " ").trim()
}

/**
 * IME가 메인 앱과 공유하는 snapshot.json을 읽는다.
 * Android IME는 메인 앱과 같은 프로세스/스토리지를 공유하므로 context.filesDir에 그대로 둠.
 *
 * 사용량은 usage_inbox.jsonl에 append-only로 기록 — 메인 앱이 다음 부팅 시 흡수.
 */
class SnapshotStore(private val context: Context) {

    var folders: List<SnapshotFolder> = emptyList()
        private set
    var prompts: List<SnapshotPrompt> = emptyList()
        private set

    init { reload() }

    fun reload() {
        val file = File(context.filesDir, SNAPSHOT_FILE)
        if (!file.exists()) {
            folders = emptyList()
            prompts = emptyList()
            return
        }
        val json = try {
            JSONObject(file.readText(Charsets.UTF_8))
        } catch (_: Throwable) {
            folders = emptyList()
            prompts = emptyList()
            return
        }

        val fArr = json.optJSONArray("folders")
        val fList = mutableListOf<SnapshotFolder>()
        if (fArr != null) {
            for (i in 0 until fArr.length()) {
                val o = fArr.optJSONObject(i) ?: continue
                val id = o.optString("id").takeIf { it.isNotEmpty() } ?: continue
                fList += SnapshotFolder(
                    id = id,
                    name = o.optString("name", ""),
                    position = o.optInt("position", 0),
                    colorHex = o.optString("color_hex").takeIf { it.isNotEmpty() }
                )
            }
        }
        folders = fList.sortedBy { it.position }

        val pArr = json.optJSONArray("prompts")
        val pList = mutableListOf<SnapshotPrompt>()
        if (pArr != null) {
            for (i in 0 until pArr.length()) {
                val o = pArr.optJSONObject(i) ?: continue
                val id = o.optString("id").takeIf { it.isNotEmpty() } ?: continue
                val body = o.optString("body").takeIf { it.isNotEmpty() } ?: continue

                val varsArr = o.optJSONArray("variables")
                val vars = mutableListOf<String>()
                if (varsArr != null) for (j in 0 until varsArr.length()) vars += varsArr.optString(j)

                val defObj = o.optJSONObject("variable_defaults")
                val defs = mutableMapOf<String, String>()
                if (defObj != null) {
                    val keys = defObj.keys()
                    while (keys.hasNext()) {
                        val k = keys.next()
                        defs[k] = defObj.optString(k, "")
                    }
                }

                pList += SnapshotPrompt(
                    id = id,
                    title = o.optString("title", ""),
                    body = body,
                    folderId = o.optString("folder_id").takeIf { it.isNotEmpty() },
                    isFavorite = o.optBoolean("is_favorite", false),
                    isPinned = o.optBoolean("is_pinned", false),
                    variables = vars,
                    variableDefaults = defs,
                    usageCount = o.optInt("usage_count", 0),
                    lastUsedAt = o.optString("last_used_at").takeIf { it.isNotEmpty() },
                    updatedAt = o.optString("updated_at").takeIf { it.isNotEmpty() }
                )
            }
        }
        prompts = pList
    }

    fun favorites(): List<SnapshotPrompt> = prompts.filter { it.isFavorite }

    fun recent(limit: Int = 12): List<SnapshotPrompt> = prompts.sortedWith(
        compareByDescending<SnapshotPrompt> { it.lastUsedAt ?: "" }
            .thenByDescending { it.updatedAt ?: "" }
    ).take(limit)

    fun filter(folderId: String?, query: String): List<SnapshotPrompt> {
        val q = query.trim().lowercase()
        return prompts.filter { p ->
            (folderId == null || p.folderId == folderId) &&
                (q.isEmpty() ||
                    p.title.lowercase().contains(q) ||
                    p.body.lowercase().contains(q))
        }.sortedWith(
            // 핀 → 즐겨찾기 → 최근 업데이트
            compareByDescending<SnapshotPrompt> { it.isPinned }
                .thenByDescending { it.isFavorite }
                .thenByDescending { it.updatedAt ?: "" }
        )
    }

    fun appendUsage(promptId: String) {
        val now = java.time.Instant.now().toString()
        val json = JSONObject().apply {
            put("prompt_id", promptId)
            put("used_at", now)
        }
        val file = File(context.filesDir, USAGE_INBOX_FILE)
        file.appendText(json.toString() + "\n", Charsets.UTF_8)
    }

    companion object {
        const val SNAPSHOT_FILE = "snapshot.json"
        const val USAGE_INBOX_FILE = "usage_inbox.jsonl"
    }
}
