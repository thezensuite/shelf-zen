import AppKit
import ZenModule
import ShelfZenModule

MainActor.assumeIsolated {
    ZenApplication.run(ShelfZenModule())
}

// AppKit can deliver Dock drops before the standalone module starts.
extension ZenApplication {
    @objc(application:openURLs:)
    public func application(_ application: NSApplication, open urls: [URL]) {
        ShelfInbox.shared.receive(urls)
    }
}
