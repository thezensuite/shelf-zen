import XCTest
import ShelfZenCore

final class ShelfTests: XCTestCase {
    let first = URL(fileURLWithPath: "/A/file.txt")
    let second = URL(fileURLWithPath: "/B/file.txt")

    func testCollectionAndPartialTransfer() {
        var shelf = Shelf()
        shelf.collect([first, URL(string: "https://example.org")!])
        shelf.collect([second, first])
        XCTAssertEqual(shelf.files, [first, second])
        shelf.finish(shelf.files, copied: false)
        XCTAssertEqual(shelf.files, [first, second])
        shelf.finish([first], copied: true)
        XCTAssertEqual(shelf.files, [second])
        shelf.remove([second])
        XCTAssertTrue(shelf.files.isEmpty)
    }

    func testBatchDoesNotTouchOriginals() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try Data([42]).write(to: file)
        var shelf = Shelf()
        shelf.collect([file, first])
        shelf.remove([file])
        shelf.collect([file])
        shelf.finish(shelf.files, copied: true)
        XCTAssertTrue(shelf.files.isEmpty)
        XCTAssertEqual(try Data(contentsOf: file), Data([42]))
    }

    func testStaleFileWindowMoveTextDragAndCancellation() {
        var gate = DragGate(generation: 5)
        XCTAssertFalse(gate.accepts(down: true, generation: 5, file: true))
        XCTAssertFalse(gate.accepts(down: true, generation: 6, file: false))
        XCTAssertTrue(gate.accepts(down: true, generation: 7, file: true))
        XCTAssertFalse(gate.accepts(down: false, generation: 7, file: true))
        XCTAssertFalse(gate.accepts(down: true, generation: 7, file: true))
    }

    func testPresentation() {
        XCTAssertEqual(Presentation.resolve(empty: true, manual: false, incoming: true,
                                            inside: false, waitForExit: false), .expanded)
        XCTAssertEqual(Presentation.resolve(empty: true, manual: false, incoming: false,
                                            inside: true, waitForExit: false), .hidden)
        XCTAssertEqual(Presentation.resolve(empty: false, manual: false, incoming: false,
                                            inside: true, waitForExit: true), .compact)
        XCTAssertEqual(Presentation.resolve(empty: false, manual: false, incoming: false,
                                            inside: true, waitForExit: false), .expanded)
        XCTAssertEqual(Presentation.resolve(empty: false, manual: false, incoming: false,
                                            inside: false, waitForExit: false), .compact)
    }
}

extension ShelfTests {
    func testSimilarExportNamesKeepTheirDistinctSuffixes() {
        var shelf = Shelf()
        let a = URL(fileURLWithPath: "/A/Studio-Session-Preview.mp4")
        let b = URL(fileURLWithPath: "/B/Studio-Session-Master.mp4")
        shelf.collect([a])
        XCTAssertEqual(shelf.displayNames[a], a.lastPathComponent)
        shelf.collect([b])
        XCTAssertEqual(shelf.displayNames[a], "…Preview.mp4")
        XCTAssertEqual(shelf.displayNames[b], "…Master.mp4")
        XCTAssertEqual(shelf.files, [a, b])
    }
}

extension ShelfTests {
    func testRangeAndToggleUseShelfOrder() {
        let third = URL(fileURLWithPath: "/C/sample.png")
        var shelf = Shelf()
        shelf.collect([first, second, third])
        shelf.select(third)
        shelf.select(first, toggle: true)
        XCTAssertEqual(shelf.dragging(first), [first, third])
        XCTAssertEqual(shelf.dragging(second), [second])
        XCTAssertEqual(shelf.batch, [first, third])
        shelf.select(third, extend: true)
        XCTAssertEqual(shelf.selectedFiles, shelf.files)
        shelf.select(second, extend: true)
        XCTAssertEqual(shelf.selectedFiles, [first, second])
        shelf.select(second, toggle: true)
        XCTAssertEqual(shelf.selectedFiles, [first])
        shelf.deselect()
        XCTAssertEqual(shelf.batch, shelf.files)
    }

    func testUndoRestoresSelectionOrderAndSubsequentCollections() {
        let third = URL(fileURLWithPath: "/C/file.txt")
        var shelf = Shelf()
        shelf.collect([first, second])
        shelf.select(second)
        shelf.remove(shelf.selectedFiles)
        XCTAssertTrue(shelf.selected.isEmpty)
        shelf.clear()
        XCTAssertTrue(shelf.files.isEmpty)
        shelf.collect([third, first])
        shelf.undo()
        XCTAssertEqual(shelf.files, [first, third])
        shelf.undo()
        XCTAssertEqual(shelf.files, [first, second, third])
        XCTAssertEqual(shelf.selectedFiles, [second])
        XCTAssertFalse(shelf.canUndo)
    }

    func testCanceledDragAndNoOpsDoNotAddHistory() {
        var shelf = Shelf()
        shelf.collect([first, second])
        shelf.selectAll()
        shelf.finish(shelf.batch, copied: false)
        shelf.remove([])
        XCTAssertFalse(shelf.canUndo)
        XCTAssertEqual(shelf.selectedFiles, [first, second])
        shelf.finish(shelf.batch, copied: true)
        shelf.clear()
        shelf.undo()
        XCTAssertEqual(shelf.selectedFiles, [first, second])
        XCTAssertFalse(shelf.canUndo)
    }

    func testUndoIsBounded() {
        var shelf = Shelf()
        for _ in 0..<22 {
            shelf.collect([first])
            shelf.clear()
        }
        for _ in 0..<20 { shelf.undo() }
        XCTAssertFalse(shelf.canUndo)
        XCTAssertEqual(shelf.files, [first])
    }
}
