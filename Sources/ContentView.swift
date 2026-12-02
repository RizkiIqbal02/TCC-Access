import SwiftUI

struct ContentView: View {
    @StateObject private var store = TCCStore()
    @State private var selection: String?
    @State private var search = ""
    @State private var onlyWithAccess = false
    @State private var showSystem = false

    private var filtered: [AppItem] {
        store.apps.filter { app in
            (showSystem || !app.isSystem || !store.activeServices(for: app).isEmpty)
                && (!onlyWithAccess || !store.activeServices(for: app).isEmpty)
                && (search.isEmpty
                    || app.name.localizedCaseInsensitiveContains(search)
                    || app.bundleID.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationSplitView {
            List(filtered, selection: $selection) { app in
                AppRow(app: app, active: store.activeServices(for: app))
                    .tag(app.id)
            }
            .navigationSplitViewColumnWidth(min: 270, ideal: 310, max: 400)
            .overlay {
                if store.loading && store.apps.isEmpty { ProgressView() }
                else if filtered.isEmpty { ContentUnavailableView.search(text: search) }
            }
        } detail: {
            if let app = store.apps.first(where: { $0.id == selection }) {
                AppDetailView(app: app).environmentObject(store)
            } else {
                ContentUnavailableView("Select an app", systemImage: "lock.shield",
                                       description: Text("Pick an app on the left to manage its privacy permissions."))
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: "Search apps")
        .toolbar {
            ToolbarItemGroup {
                Toggle(isOn: $onlyWithAccess) { Label("Has permissions", systemImage: "checkmark.shield") }
                    .help("Only show apps that have a permission set")
                Toggle(isOn: $showSystem) { Label("System apps", systemImage: "apple.logo") }
                    .help("Show Apple system apps")
                Button { store.refresh() } label: { Label("Refresh", systemImage: "arrow.clockwise") }
                    .help("Reload apps and permissions")
            }
        }
        .environmentObject(store)
        .overlay(alignment: .bottom) {
            if !TCCBridge.isAvailable {
                Text("TCC private API not available on this system.")
                    .padding(10).background(.red.opacity(0.85), in: Capsule()).foregroundStyle(.white).padding()
            }
        }
    }
}

struct AppRow: View {
    let app: AppItem
    let active: [(PermissionService, AuthState)]

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon).resizable().frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).lineLimit(1)
                Text(app.bundleID).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            HStack(spacing: 3) {
                ForEach(active.prefix(4), id: \.0.id) { s, st in
                    Image(systemName: s.symbol)
                        .font(.system(size: 10))
                        .foregroundStyle(st == .allowed ? Color.green : Color.red)
                }
                if active.count > 4 { Text("+\(active.count - 4)").font(.caption2).foregroundStyle(.secondary) }
            }
        }
        .padding(.vertical, 3)
    }
}

struct AppDetailView: View {
    @EnvironmentObject var store: TCCStore
    let app: AppItem
    @State private var confirmReset = false

    private let columns = [GridItem(.adaptive(minimum: 270), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.services) { s in
                        PermissionCard(app: app, service: s)
                    }
                }
                Label("Running apps must be restarted for changes to take effect.", systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(28)
        }
        .background(.background)
        .navigationTitle(app.name)
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(nsImage: app.icon).resizable().frame(width: 72, height: 72)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.system(size: 26, weight: .bold, design: .rounded))
                Text(app.bundleID).font(.callout.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                Text(app.url.path).font(.caption).foregroundStyle(.tertiary).lineLimit(1).truncationMode(.middle)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                Button { NSWorkspace.shared.activateFileViewerSelecting([app.url]) } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }
                Button(role: .destructive) { confirmReset = true } label: {
                    Label("Reset all", systemImage: "arrow.counterclockwise")
                }
                .disabled(store.activeServices(for: app).isEmpty)
            }
            .controlSize(.regular)
        }
        .padding(18)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .confirmationDialog("Reset all permissions for \(app.name)?", isPresented: $confirmReset) {
            Button("Reset all", role: .destructive) { store.resetAll(for: app) }
        }
    }
}

struct PermissionCard: View {
    @EnvironmentObject var store: TCCStore
    let app: AppItem
    let service: PermissionService

    private var state: AuthState { store.state(app, service) }
    private var tint: Color { state == .allowed ? .green : state == .denied ? .red : .secondary }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: service.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(LinearGradient(colors: [service.color, service.color.opacity(0.65)],
                                               startPoint: .top, endPoint: .bottom),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(service.title).font(.headline)
                    Text(service.detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Circle().fill(tint).frame(width: 9, height: 9)
            }
            Picker("", selection: Binding(
                get: { state },
                set: { store.apply($0, to: app, service: service) })) {
                Text("Not set").tag(AuthState.notSet)
                Text("Allow").tag(AuthState.allowed)
                Text("Deny").tag(AuthState.denied)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(14)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(state == .notSet ? Color.clear : tint.opacity(0.45), lineWidth: 1.5))
        .animation(.easeOut(duration: 0.15), value: state)
    }
}
