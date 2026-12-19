import ZenCompatibility
import SwiftUI
import XCTest
import ZenSystem
import ZenUI
import ZenSnapshots
@testable import ShelfZenModule

final class SettingsTests: XCTestCase {
    func testPrimaryActionWorksWithoutAccessibility() {
        for major in [14, 15, 26, 27, 28] {
            XCTAssertEqual(ZenCapability.evaluate(on: ZenOSVersion(major), requiresAccessibility: false,
                                                  trusted: false), .available)
        }
    }

    @MainActor func testSettingsInBothAppearances() throws {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("References")
        let model = Model()
        let services = ZenServices(previewLogin: .off, trusted: false, updates: .unavailable)
        for tab in [ZenSection.primary, .system] {
            let view = ProductSettings(model: model, services: services, initial: tab)
            try ZenSnapshot.verify(view, name: tab.rawValue, directory: dir,
                                   record: ProcessInfo.processInfo.environment["ZEN_RECORD_SNAPSHOTS"] == "1")
        }
    }

    @MainActor func testFileDropOnPrivatePasteboard() {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let model = Model()
        let host = DropHost(rootView: PrimaryPanel(model: model, compact: false, settings: {}))
        var collapsed = false
        model.collapse = { collapsed = true }
        board.setString("plain text", forType: .string)
        XCTAssertFalse(host.collect(board))
        XCTAssertFalse(collapsed)
        board.clearContents()
        let urls = ["/A/sample.txt", "/B/sample.txt"].map { URL(fileURLWithPath: $0) }
        XCTAssertTrue(board.writeObjects(urls as [NSURL]))
        XCTAssertTrue(host.collect(board))
        XCTAssertEqual(model.shelf.files, urls)
        XCTAssertTrue(collapsed)
    }

    @MainActor func testDoubleClickPreviewsWithoutTogglingSelection() throws {
        let file = URL(fileURLWithPath: "/Fixture/Clip.mp4")
        let model = Model()
        model.shelf.collect([file])
        let source = DragHandle.Source()
        source.model = model
        source.file = file
        for count in 1...2 {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = try XCTUnwrap(NSEvent.mouseEvent(with: type, location: .zero,
                    modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                    eventNumber: count, clickCount: count, pressure: 1))
                if type == .leftMouseDown { source.mouseDown(with: event) }
                else { source.mouseUp(with: event) }
            }
            XCTAssertEqual(model.shelf.selectedFiles, [file])
            XCTAssertEqual(model.preview, count == 2 ? file : nil)
        }
    }

    @MainActor func testPanel() throws {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("References")
        let model = Model()
        // Small SF Symbols and labels round to different widths on the built-in Retina display.
        let retina15 = ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 15
            && NSScreen.screens.first?.backingScaleFactor == 2
        for name in ["empty", "expanded", "compact"] {
            if name == "expanded" {
                model.shelf.collect(["Studio-Session-Preview.mp4", "Studio-Session-Master.mp4", "Studio-Session-Review.mp4"].map { URL(fileURLWithPath: "/Fixture/" + $0) })
            }
            try ZenSnapshot.verify(PrimaryPanel(model: model, compact: name == "compact", settings: {}),
                                   name: retina15 ? name + "-2x" : name, directory: dir,
                                   record: ProcessInfo.processInfo.environment["ZEN_RECORD_SNAPSHOTS"] == "1")
        }
    }

    @MainActor func testNoAutomaticUpdaterWithoutCredentials() {
        let services = ZenServices()
        services.start()
        XCTAssertEqual(services.updates, .unavailable)
    }

    func testPlacementNearScreenEdges() {
        let screen = CGRect(x: -900, y: 10, width: 900, height: 700)
        for x: CGFloat in [-900, -450, 0] {
            let frame = Placement.panel(CGSize(width: 310, height: 120), area: screen.offsetBy(dx: x, dy: 0))
            XCTAssertEqual(frame.midX, screen.midX + x)
            XCTAssertEqual(frame.minY, screen.minY + 12)
        }
    }
}
