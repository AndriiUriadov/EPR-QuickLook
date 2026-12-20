import AppKit
import SwiftUI

/// Container app: it carries the Quick Look extensions and the file type declarations.
/// Launching it once registers the extensions with the system.
@main
struct EPRQuickLookApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("EPR QuickLook", id: "help") {
            HelpView()
        }
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
