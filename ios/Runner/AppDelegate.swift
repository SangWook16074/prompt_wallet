import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let appGroupId = "group.dev.sangwook.promptWallet.ios"
  private let inboxFileName = "inbox.jsonl"
  private let snapshotFileName = "snapshot.json"
  private let usageInboxFileName = "usage_inbox.jsonl"
  private let shareChannelName = "dev.sangwook.promptwallet/share_inbox"
  private let snapshotChannelName = "dev.sangwook.promptwallet/snapshot"
  private let keyboardSettingsChannelName = "dev.sangwook.promptwallet/keyboard_settings"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PromptWalletNativeChannels") else {
      return
    }

    let shareChannel = FlutterMethodChannel(
      name: shareChannelName,
      binaryMessenger: registrar.messenger()
    )
    shareChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "read":
        result(self.readLines(self.inboxFileName))
      case "clear":
        self.removeFile(self.inboxFileName)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let keyboardSettingsChannel = FlutterMethodChannel(
      name: keyboardSettingsChannelName,
      binaryMessenger: registrar.messenger()
    )
    keyboardSettingsChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "open":
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let snapshotChannel = FlutterMethodChannel(
      name: snapshotChannelName,
      binaryMessenger: registrar.messenger()
    )
    snapshotChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "write":
        if let json = call.arguments as? String {
          self.writeSnapshot(json)
          result(nil)
        } else {
          result(FlutterError(code: "bad_args", message: "expected String json", details: nil))
        }
      case "drain_usage":
        let lines = self.readLines(self.usageInboxFileName)
        self.removeFile(self.usageInboxFileName)
        result(lines)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func containerURL() -> URL? {
    return FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: appGroupId)
  }

  private func fileURL(_ name: String) -> URL? {
    return containerURL()?.appendingPathComponent(name)
  }

  private func readLines(_ name: String) -> [String] {
    guard let url = fileURL(name),
          FileManager.default.fileExists(atPath: url.path),
          let content = try? String(contentsOf: url, encoding: .utf8) else {
      return []
    }
    return content.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
  }

  private func removeFile(_ name: String) {
    guard let url = fileURL(name) else { return }
    try? FileManager.default.removeItem(at: url)
  }

  private func writeSnapshot(_ json: String) {
    guard let url = fileURL(snapshotFileName),
          let data = json.data(using: .utf8) else { return }
    // 원자적 쓰기: 키보드 확장이 partial JSON을 읽지 않도록.
    try? data.write(to: url, options: .atomic)
  }
}
