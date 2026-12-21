import ZenCompatibility
import SwiftUI
import XCTest
import ZenSystem
import ZenUI
import ZenSnapshots
@testable import ShelfZenModule

final class SettingsTests: XCTestCase {
    override func invokeTest() {
        guard ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true" else {
            return super.invokeTest()
        }
        // SwiftPM buffers XCTest output. Preserve the failing case
        // before a blocked AppKit call can exhaust the entire hosted job.
        let test = name
        let timeout = DispatchWorkItem { fatalError("Timed out in " + test) }
        DispatchQueue.global().asyncAfter(deadline: .now() + 90, execute: timeout)
        defer { timeout.cancel() }
        super.invokeTest()
    }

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

    @MainActor func testFileDropOnPrivatePasteboard() throws {
        // This can run before the snapshots initialize AppKit on a fresh CI host.
        _ = NSApplication.shared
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
        // File promises and type resolution must only touch local fixtures.
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let urls = try ["A", "B"].map { folder in
            let dir = root.appendingPathComponent(folder, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let file = dir.appendingPathComponent("sample.txt")
            try Data([42]).write(to: file)
            return file
        }
        XCTAssertTrue(board.writeObjects(urls as [NSURL]))
        XCTAssertTrue(host.collect(board))
        XCTAssertEqual(model.shelf.files, urls)
        XCTAssertTrue(collapsed)
    }

    @MainActor func testPanel() throws {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("References")
        // IconServices can block indefinitely on a headless Intel runner, even
        // for a generic type. Draw the synthetic document without any XPC calls.
        let document = NSImage(size: NSSize(width: 36, height: 36), flipped: false) { _ in
            let outline = NSBezierPath()
            outline.move(to: NSPoint(x: 6, y: 2))
            outline.line(to: NSPoint(x: 30, y: 2))
            outline.line(to: NSPoint(x: 30, y: 25))
            outline.line(to: NSPoint(x: 21, y: 34))
            outline.line(to: NSPoint(x: 6, y: 34))
            outline.close()
            NSColor(white: 0.97, alpha: 1).setFill()
            outline.fill()
            NSColor(white: 0.78, alpha: 1).setStroke()
            outline.lineWidth = 0.5
            outline.stroke()
            return true
        }
        let model = Model(previewFileIcon: document)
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
