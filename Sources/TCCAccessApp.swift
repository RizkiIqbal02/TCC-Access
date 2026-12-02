import SwiftUI

@main
struct TCCAccessApp: App {
    var body: some Scene {
        WindowGroup("TCC • Access") {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1000, height: 680)
    }
}
