import AppKit
import ZenModule
import ShelfZenModule

MainActor.assumeIsolated {
    ZenApplication.run(ShelfZenModule())
}
