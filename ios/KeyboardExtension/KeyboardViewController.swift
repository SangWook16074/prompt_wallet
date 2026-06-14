//
//  KeyboardViewController.swift
//  Prompt Wallet — iOS Custom Keyboard Extension
//
//  PRD §2.3 A: 키보드 위에서 저장된 프롬프트를 1탭으로 꺼낸다.
//  - App Group 컨테이너의 snapshot.json을 read-only로 읽어 카드 리스트 표시
//  - 카드 탭 → textDocumentProxy.insertText(body)
//  - {{var}} 변수가 있으면 인라인 입력 칩으로 순서대로 채움
//  - 사용 시 usage_inbox.jsonl에 append → 메인 앱이 다음 부팅 시 흡수
//
//  Full Access는 *필요 없음*. App Group으로 데이터에 접근하므로.
//
import UIKit
import SwiftUI

class KeyboardViewController: UIInputViewController {

    private var hosting: UIHostingController<KeyboardRootView>?

    override func viewDidLoad() {
        super.viewDidLoad()

        let store = SnapshotStore()
        let root = KeyboardRootView(
            store: store,
            onInsert: { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            },
            onDelete: { [weak self] in
                self?.textDocumentProxy.deleteBackward()
            },
            onUsage: { [weak self] promptId in
                self?.recordUsage(promptId: promptId)
            }
        )

        let host = UIHostingController(rootView: root)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        // iOS 26+: 시스템 키보드 chrome이 Liquid Glass라 우리 chrome은 투명 → 자연 합성.
        // iOS 14-25: 시스템 키보드 솔리드 톤(systemGray4/6)과 동일하게.
        if #available(iOS 26.0, *) {
            host.view.backgroundColor = .clear
        } else {
            host.view.backgroundColor = UIColor { trait in
                trait.userInterfaceStyle == .dark
                    ? UIColor.systemGray6
                    : UIColor.systemGray4
            }
        }
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.heightAnchor.constraint(greaterThanOrEqualToConstant: 280),
        ])

        self.hosting = host
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 키보드 다시 띄울 때마다 snapshot 재로드 (메인 앱이 최근 갱신했을 수 있음)
        hosting?.rootView.store.reload()
    }

    private func recordUsage(promptId: String) {
        let payload: [String: Any] = [
            "prompt_id": promptId,
            "used_at": ISO8601DateFormatter().string(from: Date()),
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let line = String(data: data, encoding: .utf8) else { return }
        SnapshotStore.appendUsageLine(line)
    }
}
