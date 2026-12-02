import SwiftUI
import AppKit

struct PermissionService: Identifiable, Hashable {
    let id: String          // TCC service suffix, e.g. "Microphone"
    let title: String
    let detail: String
    let symbol: String
    let color: Color
}

extension PermissionService {
    static let all: [PermissionService] = [
        .init(id: "Microphone", title: "Microphone", detail: "Record audio", symbol: "mic.fill", color: .orange),
        .init(id: "Camera", title: "Camera", detail: "Capture video", symbol: "camera.fill", color: .green),
        .init(id: "ScreenCapture", title: "Screen Recording", detail: "Capture the screen", symbol: "rectangle.inset.filled.badge.record", color: .red),
        .init(id: "Accessibility", title: "Accessibility", detail: "Control this computer", symbol: "accessibility", color: .blue),
        .init(id: "ListenEvent", title: "Input Monitoring", detail: "Observe keyboard & mouse", symbol: "keyboard.fill", color: .indigo),
        .init(id: "SystemPolicyAllFiles", title: "Full Disk Access", detail: "Read all files", symbol: "internaldrive.fill", color: .gray),
        .init(id: "Photos", title: "Photos", detail: "Access photo library", symbol: "photo.fill", color: .pink),
        .init(id: "AddressBook", title: "Contacts", detail: "Read contacts", symbol: "person.crop.circle.fill", color: .brown),
        .init(id: "Calendar", title: "Calendars", detail: "Read calendar events", symbol: "calendar", color: .red),
        .init(id: "SystemPolicyDocumentsFolder", title: "Documents", detail: "Documents folder", symbol: "doc.fill", color: .cyan),
        .init(id: "SystemPolicyDownloadsFolder", title: "Downloads", detail: "Downloads folder", symbol: "arrow.down.circle.fill", color: .teal),
        .init(id: "SystemPolicyDesktopFolder", title: "Desktop", detail: "Desktop folder", symbol: "menubar.dock.rectangle", color: .purple),
    ]
}

struct AppItem: Identifiable, Hashable {
    let bundleID: String
    let name: String
    let url: URL
    let isSystem: Bool
    var id: String { bundleID }

    var icon: NSImage { NSWorkspace.shared.icon(forFile: url.path) }
}

final class TCCStore: ObservableObject {
    @Published private(set) var apps: [AppItem] = []
    @Published private(set) var states: [String: [String: AuthState]] = [:]   // service -> bundleID -> state
    @Published private(set) var loading = false

    let services = PermissionService.all
    private let queue = DispatchQueue(label: "tcc.store", qos: .userInitiated)

    init() { refresh() }

    func state(_ app: AppItem, _ service: PermissionService) -> AuthState {
        states[service.id]?[app.bundleID] ?? .notSet
    }

    func activeServices(for app: AppItem) -> [(PermissionService, AuthState)] {
        services.compactMap { s in
            let st = state(app, s)
            return st == .notSet ? nil : (s, st)
        }
    }

    func apply(_ new: AuthState, to app: AppItem, service: PermissionService) {
        queue.async {
            switch new {
            case .allowed: TCCBridge.set(service: service.id, appURL: app.url, allow: true)
            case .denied:  TCCBridge.set(service: service.id, appURL: app.url, allow: false)
            case .notSet:  TCCBridge.reset(service: service.id, appURL: app.url)
            }
            let fresh = Self.readStates(for: service)
            DispatchQueue.main.async { self.states[service.id] = fresh }
        }
    }

    func resetAll(for app: AppItem) {
        for s in services where state(app, s) != .notSet { apply(.notSet, to: app, service: s) }
    }

    func refresh() {
        loading = true
        queue.async {
            var all: [String: [String: AuthState]] = [:]
            var extra: [AppItem] = []
            for s in self.services {
                let entries = TCCBridge.entries(for: s.id)
                all[s.id] = Dictionary(entries.map { ($0.identifier, $0.state) }, uniquingKeysWith: { a, _ in a })
                for e in entries { if let u = e.bundleURL, let item = Self.item(at: u) { extra.append(item) } }
            }
            var byID: [String: AppItem] = [:]
            for a in Self.scanInstalledApps() + extra { byID[a.bundleID] = byID[a.bundleID] ?? a }
            let sorted = byID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            DispatchQueue.main.async {
                self.states = all
                self.apps = sorted
                self.loading = false
            }
        }
    }

    // MARK: - helpers

    private static func readStates(for s: PermissionService) -> [String: AuthState] {
        Dictionary(TCCBridge.entries(for: s.id).map { ($0.identifier, $0.state) }, uniquingKeysWith: { a, _ in a })
    }

    private static func item(at url: URL) -> AppItem? {
        guard url.pathExtension == "app", let b = Bundle(url: url), let id = b.bundleIdentifier else { return nil }
        let name = (b.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (b.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        return AppItem(bundleID: id, name: name, url: url, isSystem: url.path.hasPrefix("/System/"))
    }

    private static func scanInstalledApps() -> [AppItem] {
        let fm = FileManager.default
        let roots = ["/Applications", "/Applications/Utilities", "/System/Applications",
                     "/System/Applications/Utilities", NSHomeDirectory() + "/Applications"]
        var out: [AppItem] = []
        for r in roots {
            guard let list = try? fm.contentsOfDirectory(at: URL(fileURLWithPath: r), includingPropertiesForKeys: nil) else { continue }
            for u in list {
                if u.pathExtension == "app", let i = item(at: u) { out.append(i) }
                else if (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true, u.pathExtension != "app",
                        let sub = try? fm.contentsOfDirectory(at: u, includingPropertiesForKeys: nil) {
                    for s in sub { if let i = item(at: s) { out.append(i) } }   // one level of subfolders
                }
            }
        }
        return out
    }
}
