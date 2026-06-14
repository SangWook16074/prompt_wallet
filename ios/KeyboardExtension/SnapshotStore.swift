//
//  SnapshotStore.swift
//  Prompt Wallet — iOS Keyboard Extension
//
//  App Group 컨테이너의 snapshot.json을 read-only로 읽고
//  usage_inbox.jsonl에 사용 이벤트를 append-only로 쓴다.
//
import Foundation
import Combine

struct SnapshotFolder: Identifiable, Hashable {
    let id: String
    let name: String
    let position: Int
    let colorHex: String?
}

struct SnapshotPrompt: Identifiable, Hashable {
    let id: String
    let title: String
    let body: String
    let folderId: String?
    let isFavorite: Bool
    let isPinned: Bool
    let variables: [String]
    let variableDefaults: [String: String]
    let usageCount: Int
    let lastUsedAt: String?
    let updatedAt: String?

    var displayTitle: String {
        if !title.isEmpty { return title }
        let firstLine = body.split(separator: "\n").first.map(String.init) ?? body
        return String(firstLine.prefix(40))
    }

    var preview: String {
        return body
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
    }
}

final class SnapshotStore: ObservableObject {
    static let appGroupId = "group.dev.sangwook.promptWallet.ios"
    static let snapshotFileName = "snapshot.json"
    static let usageInboxFileName = "usage_inbox.jsonl"

    @Published private(set) var prompts: [SnapshotPrompt] = []
    @Published private(set) var folders: [SnapshotFolder] = []
    @Published private(set) var loadedAt: Date? = nil

    init() {
        reload()
    }

    func reload() {
        guard let url = Self.fileURL(Self.snapshotFileName),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            self.prompts = []
            self.folders = []
            return
        }

        let folderArr = json["folders"] as? [[String: Any]] ?? []
        self.folders = folderArr.compactMap { dict in
            guard let id = dict["id"] as? String,
                  let name = dict["name"] as? String else { return nil }
            return SnapshotFolder(
                id: id,
                name: name,
                position: dict["position"] as? Int ?? 0,
                colorHex: dict["color_hex"] as? String
            )
        }.sorted { $0.position < $1.position }

        let promptArr = json["prompts"] as? [[String: Any]] ?? []
        self.prompts = promptArr.compactMap { dict in
            guard let id = dict["id"] as? String,
                  let body = dict["body"] as? String else { return nil }
            return SnapshotPrompt(
                id: id,
                title: dict["title"] as? String ?? "",
                body: body,
                folderId: dict["folder_id"] as? String,
                isFavorite: (dict["is_favorite"] as? Bool) ?? false,
                isPinned: (dict["is_pinned"] as? Bool) ?? false,
                variables: dict["variables"] as? [String] ?? [],
                variableDefaults: dict["variable_defaults"] as? [String: String] ?? [:],
                usageCount: dict["usage_count"] as? Int ?? 0,
                lastUsedAt: dict["last_used_at"] as? String,
                updatedAt: dict["updated_at"] as? String
            )
        }

        self.loadedAt = Date()
    }

    func favorites() -> [SnapshotPrompt] {
        return prompts.filter { $0.isFavorite }
    }

    func recent(limit: Int = 12) -> [SnapshotPrompt] {
        return Array(prompts.sorted { (a, b) -> Bool in
            // last_used_at DESC, updated_at DESC
            let aUsed = a.lastUsedAt ?? ""
            let bUsed = b.lastUsedAt ?? ""
            if aUsed != bUsed { return aUsed > bUsed }
            return (a.updatedAt ?? "") > (b.updatedAt ?? "")
        }.prefix(limit))
    }

    func filter(folderId: String?, query: String) -> [SnapshotPrompt] {
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        return prompts.filter { p in
            if let fid = folderId, p.folderId != fid { return false }
            if q.isEmpty { return true }
            return p.title.lowercased().contains(q) || p.body.lowercased().contains(q)
        }.sorted { (a, b) in
            // 핀 → 즐겨찾기 → 최근 업데이트
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            if a.isFavorite != b.isFavorite { return a.isFavorite && !b.isFavorite }
            return (a.updatedAt ?? "") > (b.updatedAt ?? "")
        }
    }

    // MARK: - Usage append

    static func appendUsageLine(_ line: String) {
        guard let url = fileURL(usageInboxFileName),
              let data = (line + "\n").data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: url.path) {
            if let handle = try? FileHandle(forWritingTo: url) {
                handle.seekToEndOfFile()
                handle.write(data)
                try? handle.close()
            }
        } else {
            try? data.write(to: url, options: .atomic)
        }
    }

    // MARK: - Paths

    static func fileURL(_ name: String) -> URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupId
        )?.appendingPathComponent(name)
    }
}
