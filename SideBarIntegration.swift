import AppKit

// Only these existing status-menu commands may be invoked by a side bar.
enum BatteryCommand: String, CaseIterable {
    case refresh, desktop, settings, open, quit
    var identifier: NSUserInterfaceItemIdentifier { .init(rawValue) }
}

#if canImport(SideBarKit)
import SwiftUI
import SideBarKit
import Combine

@MainActor final class BatterySideBar: ObservableObject {
    private weak var top: NSStatusItem?
    private var binding: SideBarMenuBinding?
    private var latest = SideBarAppearance()
    @Published private var discovery: Task<Void, Never>?
    private var observer: AnyCancellable?
    private var stopping = false
    @Published private(set) var client: SideBarKitClient?
    @Published private(set) var status = "正在查找宿主"
    var active: Bool { discovery != nil || client != nil }

    static func appearance(level: Int?, low: Bool, icon: String, tooltip: String) -> SideBarAppearance {
        .init(title: "V108 键盘电量", icon: .symbol(icon),
              badge: level.map { "\($0)%" } ?? "—",
              progress: level.map { Double($0) / 100 },
              tint: level != nil && low ? .orange : .primary, tooltip: tooltip)
    }

    static func attach(_ client: SideBarKitClient, to top: NSStatusItem,
                       appearance: SideBarAppearance) throws -> SideBarMenuBinding {
        try client.attach(id: "v108.battery", statusItem: top, placement: .automatic,
                          actions: Set(BatteryCommand.allCases.map(\.rawValue)),
                          deferredActions: [BatteryCommand.quit.rawValue], appearance: appearance)
    }

    func publish(top: NSStatusItem, level: Int?, low: Bool, icon: String, tooltip: String) {
        guard !stopping else { return }
        latest = Self.appearance(level: level, low: low, icon: icon, tooltip: tooltip)
        if self.top == nil {
            self.top = top
            connect()
        } else if let binding {
            do { try binding.sync(appearance: latest) }
            catch { status = "菜单同步失败" }
        }
    }

    func connect() {
        guard !active, !stopping else { return }
        status = "正在查找宿主"
        // The old path is only a discovery hint. The SDK owns approval and signature pinning.
        let old = UserDefaults.standard.string(forKey: "sideBarKitHostPath")
        let hints = old.map { [URL(fileURLWithPath: $0)] } ?? []
        discovery = Task { [weak self] in
            defer { self?.discovery = nil }
            do {
                let session = try await SideBarKitClient.discover(additionalHosts: hints)
                guard !Task.isCancelled, let self, let top = self.top else { return }
                self.binding = try Self.attach(session, to: top, appearance: self.latest)
                self.client = session
                self.observer = session.objectWillChange.receive(on: DispatchQueue.main)
                    .sink { [weak self] _ in self?.updateStatus() }
                self.updateStatus()
            } catch {
                self?.status = "接入失败，请检查应用签名和菜单"
            }
        }
    }

    private func updateStatus() {
        guard !stopping, let client, let binding else { return }
        let message: String
        if binding.error != nil {
            message = "菜单同步失败"
        } else if client.hostSelection == .selected {
            switch client.connection {
            case .offline: message = client.isPaused ? "已断开 · 顶部显示" : "宿主离线 · 顶部显示"
            case .connecting: message = "正在连接"
            case .awaitingApproval: message = "等待宿主允许接入"
            case .denied: message = "未获授权，请核对宿主"
            case .incompatible: message = "宿主版本不兼容"
            case .ready:
                switch binding.location {
                case .side: message = "已连接 · 侧栏显示"
                case .top: message = "已连接 · 顶部显示"
                case .none: message = "正在切换位置"
                }
            }
        } else {
            switch client.hostSelection {
            case .searching: message = "正在查找宿主"
            case .missing: message = "未找到宿主"
            case .changed: message = "请重新核对签名"
            case .conflict: message = "运行中的宿主与选择不符"
            default: message = "请选择并确认宿主"
            }
        }
        if status != message {
            status = message
            NSLog("V108 SideBarKit · %@", message)
        }
    }

    func stop() async {
        stopping = true
        observer?.cancel()
        discovery?.cancel()
        await discovery?.value
        await client?.shutdown()
        binding = nil
        client = nil
    }
}

struct SideBarSettings: View {
    @ObservedObject var link: BatterySideBar
    @State private var showing = false
    var body: some View {
        HStack {
            Label("SideBarKit", systemImage: "sidebar.right")
            Text(link.status).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer()
            if let client = link.client {
                Button("连接设置…") { showing = true }
                    .sheet(isPresented: $showing) {
                        VStack(spacing: 18) {
                            SideBarConnectionSettings(client: client)
                                .environment(\.locale, Locale(identifier: "zh-Hans"))
                            HStack {
                                Spacer()
                                Button("完成") { showing = false }.keyboardShortcut(.defaultAction)
                            }
                        }
                        .padding(22).frame(width: 520)
                    }
            } else if link.active {
                ProgressView().controlSize(.small)
            } else {
                Button("重试") { link.connect() }
            }
        }
    }
}
struct SideBarSetup: View {
    @ObservedObject var link: BatterySideBar
    @ObservedObject var model: Model
    let openEditor: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let client = link.client {
                SideBarConnectionSettings(client: client)
                    .environment(\.locale, Locale(identifier: "zh-Hans"))
            } else {
                HStack {
                    Text(link.status)
                    if link.active { ProgressView().controlSize(.small) }
                    else { Button("重试") { link.connect() } }
                }
            }
            Divider()
            if model.needsPermission {
                HStack {
                    Text("读取键盘电量还需要输入监控权限。").font(.callout)
                    Spacer()
                    Button("设置输入监控…") { model.authorize() }
                }
            }
            HStack {
                Button("在此屏幕打开主窗口", action: openEditor)
                Spacer()
                Button("完成", action: close).keyboardShortcut(.cancelAction)
            }
        }
        .padding(22).frame(width: 520).fixedSize(horizontal: false, vertical: true)
    }
}
#endif
