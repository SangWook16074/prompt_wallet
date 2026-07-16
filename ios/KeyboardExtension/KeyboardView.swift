//
//  KeyboardView.swift
//  Prompt Wallet — iOS Custom Keyboard Extension UI
//
//  시스템 키보드 톤(systemGray4/6) 시맨틱 컬러로 완전 매칭. SF Pro Rounded.
//  백스페이스는 UIKit UIButton 기반 hold-to-repeat (시스템 키보드와 동일).
//  키보드 토글(globe) 버튼은 제거.
//
import SwiftUI

/// iOS 시스템 키보드와 동일한 시맨틱 컬러.
struct KbPalette {
    /// 키보드 chrome 배경 — iOS 26+면 투명(시스템 Liquid Glass 노출), 그 이하면 솔리드 systemGray.
    static var background: Color {
        if #available(iOS 26.0, *) {
            return .clear
        }
        return Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.systemGray6   // #1C1C1E — 시스템 키보드 다크 배경
                : UIColor.systemGray4   // #D1D1D6 — 시스템 키보드 라이트 배경
        })
    }

    /// 카드/키 표면 — 시스템 키보드의 문자키 색.
    static var surface: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.42, green: 0.42, blue: 0.44, alpha: 1.0)  // ~#6B6B70 (다크 문자키)
                : UIColor.white
        })
    }

    /// 보조 키 색 — Shift, Backspace 등 진한 키 (시스템 키보드 보조키).
    static var surfaceCommand: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.27, green: 0.27, blue: 0.30, alpha: 1.0)  // ~#444448 (다크 보조키)
                : UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1.0)  // ~#ABAFBA (라이트 보조키)
        })
    }

    /// 검색바·메타칩 — iOS searchTextField의 systemFill 톤.
    static var surfaceMuted: Color { Color(.systemFill) }

    static var border: Color { Color(.separator) }

    /// iOS 키 그림자 (라이트 모드만 진하게).
    static var keyShadow: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.black.withAlphaComponent(0.0)
                : UIColor.black.withAlphaComponent(0.28)
        })
    }

    static var textPrimary: Color { Color(.label) }
    static var textSecondary: Color { Color(.secondaryLabel) }
    static var textMuted: Color { Color(.tertiaryLabel) }

    static var accent: Color { Color(.label) }
    static var onAccent: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? .black : .white
        })
    }
}

extension Color {
    /// Parses `#RRGGBB` / `RRGGBB` / `#AARRGGBB`. Returns nil if missing or malformed.
    static func fromHex(_ hex: String?) -> Color? {
        guard let raw = hex?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        var s = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
        if s.count == 6 { s = "FF" + s }
        guard s.count == 8, let value = UInt64(s, radix: 16) else { return nil }
        let a = Double((value >> 24) & 0xFF) / 255.0
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Luminance-based onColor — black on light tints, white on dark tints.
    var onColor: Color {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        let lum = 0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)
        return lum > 0.55 ? .black : .white
    }
}

/// iOS 시스템 키 룩 — iOS 14-25는 솔리드 + 1pt 그림자, iOS 26+는 Liquid Glass.
private struct IOSKeyBackground: View {
    var cornerRadius: CGFloat = 10
    var fill: Color = KbPalette.surface

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(KbPalette.keyShadow)
                .offset(y: 1)
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(fill)
        }
    }
}

extension View {
    /// 카드/키 표면 — iOS 26+면 Liquid Glass, 그 이하면 솔리드 키.
    @ViewBuilder
    func iosKeySurface(cornerRadius: CGFloat = 10, fill: Color = KbPalette.surface) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(
                .regular,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
        } else {
            self.background(IOSKeyBackground(cornerRadius: cornerRadius, fill: fill))
        }
    }

    /// 캡슐 표면 — iOS 26+면 Glass capsule, 그 이하면 솔리드 systemFill.
    @ViewBuilder
    func iosKeyCapsule(fill: Color = KbPalette.surfaceMuted) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: Capsule())
        } else {
            self.background(Capsule().fill(fill))
        }
    }
}

/// 탭 칩 배경 — 활성은 강조 컬러(글래스 X), 비활성은 글래스 캡슐.
private struct TabChipBackground: ViewModifier {
    let active: Bool
    let activeBg: Color

    @ViewBuilder
    func body(content: Content) -> some View {
        if active {
            content.background(Capsule().fill(activeBg))
        } else {
            content.iosKeyCapsule()
        }
    }
}

/// iOS 시스템 백스페이스 동작 — 짧은 탭 1회 삭제, 0.4s 후부터 0.07s 간격으로 반복.
/// UIButton + target-action으로 SwiftUI 제스처보다 정확한 터치 이벤트 수신.
struct IOSBackspaceButton: UIViewRepresentable {
    let onDelete: () -> Void

    func makeUIView(context: Context) -> UIButton {
        let btn = UIButton(type: .system)
        let cfg = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        btn.setImage(UIImage(systemName: "delete.left", withConfiguration: cfg), for: .normal)
        btn.tintColor = .label
        btn.backgroundColor = .clear
        btn.addTarget(context.coordinator,
                      action: #selector(IOSBackspaceCoordinator.touchDown),
                      for: .touchDown)
        btn.addTarget(context.coordinator,
                      action: #selector(IOSBackspaceCoordinator.touchUp),
                      for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        return btn
    }

    func updateUIView(_ uiView: UIButton, context: Context) {
        context.coordinator.onDelete = onDelete
    }

    func makeCoordinator() -> IOSBackspaceCoordinator {
        IOSBackspaceCoordinator(onDelete: onDelete)
    }
}

final class IOSBackspaceCoordinator: NSObject {
    var onDelete: () -> Void
    private var initialDelayWork: DispatchWorkItem?
    private var repeatTimer: Timer?

    init(onDelete: @escaping () -> Void) {
        self.onDelete = onDelete
    }

    @objc func touchDown() {
        cancelTimers()
        onDelete()
        let work = DispatchWorkItem { [weak self] in
            self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { [weak self] _ in
                self?.onDelete()
            }
        }
        initialDelayWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    @objc func touchUp() {
        cancelTimers()
    }

    private func cancelTimers() {
        initialDelayWork?.cancel()
        initialDelayWork = nil
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    deinit { cancelTimers() }
}

struct KeyboardRootView: View {
    @ObservedObject var store: SnapshotStore
    let onInsert: (String) -> Void
    let onDelete: () -> Void
    let onUsage: (String) -> Void

    @State private var selectedTab: KeyboardTab = .favorites
    @State private var fillingPrompt: SnapshotPrompt? = nil

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            promptList
        }
        .background(KbPalette.background)
        .sheet(item: $fillingPrompt) { p in
            VariableFillSheet(prompt: p) { final in
                if let final = final {
                    onInsert(final)
                    onUsage(p.id)
                }
                fillingPrompt = nil
            }
        }
    }

    // MARK: Header — 탭 + 우측 끝 백스페이스 키 (한 줄 통합)

    private var headerBar: some View {
        HStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    tabChip(.favorites, label: "즐겨찾기")
                    tabChip(.recent, label: "최근")
                    tabChip(.all, label: "전체")
                    ForEach(store.folders) { f in
                        tabChip(.folder(f.id), label: f.name, color: folderColor(f.id))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }
            IOSBackspaceButton(onDelete: onDelete)
                .frame(width: 44, height: 32)
                .iosKeySurface(cornerRadius: 8, fill: KbPalette.surfaceCommand)
                .padding(.trailing, 10)
                .padding(.vertical, 4)
        }
    }

    private func folderColor(_ folderId: String?) -> Color? {
        guard let id = folderId,
              let folder = store.folders.first(where: { $0.id == id }) else { return nil }
        return Color.fromHex(folder.colorHex)
    }

    private func tabChip(_ tab: KeyboardTab, label: String, color: Color? = nil) -> some View {
        let active = selectedTab == tab
        let activeBg: Color = color ?? KbPalette.accent
        let activeFg: Color = color?.onColor ?? KbPalette.onAccent
        let inactiveFg: Color = KbPalette.textPrimary

        return Button(action: { selectedTab = tab }) {
            HStack(spacing: 6) {
                if let c = color, !active {
                    Circle()
                        .fill(c)
                        .frame(width: 6, height: 6)
                }
                Text(label)
                    .font(.system(size: 13, weight: active ? .semibold : .medium, design: .rounded))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .foregroundColor(active ? activeFg : inactiveFg)
            .modifier(TabChipBackground(active: active, activeBg: activeBg))
        }
        .buttonStyle(.plain)
    }

    // MARK: Prompt list

    private var promptList: some View {
        let items = filteredPrompts()
        return Group {
            if items.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(items) { p in
                            PromptCardRow(prompt: p, folderColor: folderColor(p.folderId)) {
                                if p.variables.isEmpty {
                                    onInsert(p.body)
                                    onUsage(p.id)
                                } else {
                                    fillingPrompt = p
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func filteredPrompts() -> [SnapshotPrompt] {
        switch selectedTab {
        case .favorites: return store.favorites()
        case .recent: return store.recent()
        case .all: return store.filter(folderId: nil, query: "")
        case .folder(let id): return store.filter(folderId: id, query: "")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.system(size: 28, weight: .light))
                .foregroundColor(KbPalette.textMuted)
            Text(store.prompts.isEmpty ? "프롬프트 지갑에 저장된 프롬프트가 없습니다" : "비어있음")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(KbPalette.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

enum KeyboardTab: Hashable {
    case favorites
    case recent
    case all
    case folder(String)
}

// MARK: - Card row — 시스템 키 룩 (표면 + 1pt 그림자)

struct PromptCardRow: View {
    let prompt: SnapshotPrompt
    let folderColor: Color?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if prompt.isPinned {
                        Image(systemName: "pin.fill")
                            .foregroundColor(KbPalette.textPrimary)
                            .font(.system(size: 10))
                    } else if prompt.isFavorite {
                        Image(systemName: "star.fill")
                            .foregroundColor(KbPalette.textPrimary)
                            .font(.system(size: 10))
                    }
                    Text(prompt.displayTitle)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(KbPalette.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    if !prompt.variables.isEmpty {
                        Text("{{ }} \(prompt.variables.count)")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(KbPalette.textSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .iosKeyCapsule()
                    }
                }
                Text(prompt.preview)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(KbPalette.textMuted)
                    .lineLimit(2)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .iosKeySurface(cornerRadius: 10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Variable fill sheet

struct VariableFillSheet: View {
    let prompt: SnapshotPrompt
    let onDone: (String?) -> Void

    @State private var values: [String: String] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(prompt.displayTitle)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(KbPalette.textPrimary)
                Spacer()
                Button(action: { onDone(nil) }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(KbPalette.textMuted)
                        .font(.system(size: 22))
                }
                .buttonStyle(.plain)
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(Array(prompt.variables.enumerated()), id: \.offset) { _, v in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("{{\(v)}}")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundColor(KbPalette.textSecondary)
                            TextField(
                                prompt.variableDefaults[v] ?? "값",
                                text: Binding(
                                    get: { values[v] ?? prompt.variableDefaults[v] ?? "" },
                                    set: { values[v] = $0 }
                                )
                            )
                            .font(.system(size: 15, design: .rounded))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .iosKeyCapsule()
                            .foregroundColor(KbPalette.textPrimary)
                            .accentColor(KbPalette.accent)
                        }
                    }
                }
            }
            Button(action: insert) {
                Text("삽입")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(KbPalette.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(KbPalette.accent))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(KbPalette.background)
    }

    private func insert() {
        var body = prompt.body
        for v in prompt.variables {
            let value = values[v] ?? prompt.variableDefaults[v] ?? ""
            body = body.replacingOccurrences(of: "{{\(v)}}", with: value)
        }
        onDone(body)
    }
}
