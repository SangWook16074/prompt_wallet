//
//  ShareViewController.swift
//  Prompt Wallet — iOS Share Extension
//
//  PRD §2.2 A: 공유 시트 → Prompt Wallet 1탭 + 폴더 1탭 = 저장 완료. 메인 앱 안 띄움.
//
//  Flow:
//  1) 공유 시트에서 텍스트/URL 수집
//  2) App Group의 snapshot.json에서 폴더 목록 로드
//  3) SwiftUI 폴더 picker 표시 (Inbox 기본)
//  4) 폴더 탭 → inbox.jsonl에 folder_id 포함 line append → 토스트 → dismiss
//
//  데이터는 메인 앱이 다음 부팅 시 inbox.jsonl을 흡수한다.
//
import UIKit
import SwiftUI
import Social
import MobileCoreServices
import UniformTypeIdentifiers

class ShareViewController: UIViewController {

    private let appGroupId = "group.dev.sangwook.promptWallet.ios"
    private let inboxFileName = "inbox.jsonl"
    private let snapshotFileName = "snapshot.json"
    private let inboxFolderId = "inbox"

    private var hosting: UIHostingController<SharePickerView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await loadAndPresent() }
    }

    private func loadAndPresent() async {
        let collected = await collectInputs()
        guard !collected.isEmpty else {
            await showToast(success: false, count: 0)
            return
        }

        let folders = loadFolders()
        // Inbox는 항상 첫 자리. snapshot에 있어도 dedup.
        var ordered = [SharePickerFolder(id: inboxFolderId, name: "Inbox")]
        for f in folders where f.id != inboxFolderId {
            ordered.append(f)
        }

        let preview = collected.first?.0 ?? ""

        await MainActor.run {
            let view = SharePickerView(
                preview: preview,
                folders: ordered,
                onPick: { [weak self] folderId in
                    guard let self = self else { return }
                    let saved = self.appendToInbox(entries: collected, folderId: folderId)
                    Task { await self.showToast(success: saved > 0, count: saved) }
                },
                onCancel: { [weak self] in
                    self?.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
                }
            )
            let host = UIHostingController(rootView: view)
            host.view.backgroundColor = .clear
            host.view.translatesAutoresizingMaskIntoConstraints = false
            self.addChild(host)
            self.view.addSubview(host.view)
            host.didMove(toParent: self)
            NSLayoutConstraint.activate([
                host.view.topAnchor.constraint(equalTo: self.view.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
                host.view.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            ])
            self.hosting = host
        }
    }

    private func collectInputs() async -> [(String, String?)] {
        var collected: [(String, String?)] = []
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return collected }

        for item in items {
            guard let attachments = item.attachments else { continue }
            for provider in attachments {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    if let url = await loadURL(provider) {
                        collected.append((url.absoluteString, url.absoluteString))
                    }
                } else if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier)
                    || provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    if let text = await loadText(provider) {
                        collected.append((text, nil))
                    }
                }
            }
        }
        return collected
    }

    private func loadText(_ provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { cont in
            provider.loadItem(forTypeIdentifier: UTType.text.identifier, options: nil) { (data, _) in
                if let s = data as? String {
                    cont.resume(returning: s)
                } else if let url = data as? URL {
                    cont.resume(returning: url.absoluteString)
                } else {
                    cont.resume(returning: nil)
                }
            }
        }
    }

    private func loadURL(_ provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { cont in
            provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { (data, _) in
                cont.resume(returning: data as? URL)
            }
        }
    }

    private func loadFolders() -> [SharePickerFolder] {
        guard let dir = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupId) else { return [] }
        let url = dir.appendingPathComponent(snapshotFileName)
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let arr = json["folders"] as? [[String: Any]] else { return [] }
        return arr.compactMap { d in
            guard let id = d["id"] as? String, let name = d["name"] as? String else { return nil }
            return SharePickerFolder(id: id, name: name)
        }
    }

    private func appendToInbox(entries: [(String, String?)], folderId: String) -> Int {
        guard !entries.isEmpty,
              let dir = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupId) else { return 0 }
        let fileURL = dir.appendingPathComponent(inboxFileName)
        var lines: [String] = []
        let now = ISO8601DateFormatter().string(from: Date())
        for (text, url) in entries {
            let payload: [String: Any] = [
                "body": text,
                "source_url": url ?? NSNull(),
                "captured_at": now,
                "from": "ios_share_extension",
                "folder_id": folderId
            ]
            if let data = try? JSONSerialization.data(withJSONObject: payload),
               let json = String(data: data, encoding: .utf8) {
                lines.append(json)
            }
        }
        guard !lines.isEmpty else { return 0 }
        let blob = (lines.joined(separator: "\n") + "\n").data(using: .utf8)!
        if FileManager.default.fileExists(atPath: fileURL.path) {
            if let handle = try? FileHandle(forWritingTo: fileURL) {
                handle.seekToEndOfFile()
                handle.write(blob)
                try? handle.close()
            }
        } else {
            try? blob.write(to: fileURL, options: .atomic)
        }
        return lines.count
    }

    private func showToast(success: Bool, count: Int) async {
        await MainActor.run {
            // 기존 SwiftUI host 제거
            hosting?.willMove(toParent: nil)
            hosting?.view.removeFromSuperview()
            hosting?.removeFromParent()
            hosting = nil

            let toast = ToastView(message: success
                                  ? (count > 1 ? "\(count)개 저장됨" : "Wallet에 저장됨")
                                  : "저장 실패")
            view.addSubview(toast)
            toast.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                toast.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                toast.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                toast.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, multiplier: 0.8),
            ])
            toast.alpha = 0
            UIView.animate(withDuration: 0.18) { toast.alpha = 1 }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
            }
        }
    }
}

// MARK: - SwiftUI Picker

struct SharePickerFolder: Identifiable, Hashable {
    let id: String
    let name: String
}

struct SharePickerView: View {
    let preview: String
    let folders: [SharePickerFolder]
    let onPick: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack {
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("어디에 저장할까요?")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .foregroundColor(.white.opacity(0.6))
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                Text(preview.replacingOccurrences(of: "\n", with: " "))
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(2)

                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                    ], spacing: 8) {
                        ForEach(folders) { f in
                            Button(action: { onPick(f.id) }) {
                                Text(f.name)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.white.opacity(0.08))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                    )
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 260)
            }
            .padding(16)
            .background(Color(white: 0.08))
            .cornerRadius(18)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(.dark)
    }
}

final class ToastView: UIView {
    init(message: String) {
        super.init(frame: .zero)
        backgroundColor = UIColor(white: 0.11, alpha: 1.0)
        layer.cornerRadius = 14
        layer.borderColor = UIColor(white: 1.0, alpha: 0.08).cgColor
        layer.borderWidth = 1

        let label = UILabel()
        label.text = message
        label.textColor = .white
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.translatesAutoresizingMaskIntoConstraints = false

        addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 22),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -22),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}
