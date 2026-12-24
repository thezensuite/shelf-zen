import SwiftUI

final class DropHost: NSHostingView<PrimaryPanel> {
    private func accepts(_ sender: NSDraggingInfo) -> Bool {
        !rootView.model.exporting && sender.draggingSourceOperationMask.contains(.copy)
            && sender.draggingPasteboard.types?.contains(.fileURL) == true
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        accepts(sender) ? .copy : []
    }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        draggingEntered(sender)
    }
    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { accepts(sender) }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard accepts(sender) else { return false }
        let before = rootView.model.shelf.files.count
        let accepted = collect(sender.draggingPasteboard)
        SuiteAction.completed(accepted && rootView.model.shelf.files.count > before)
        return accepted
    }

    func collect(_ board: NSPasteboard) -> Bool {
        guard let urls = board.readObjects(forClasses: [NSURL.self],
                options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty else { return false }
        rootView.model.shelf.collect(urls)
        rootView.model.collapse()
        return true
    }
}

struct DragHandle: NSViewRepresentable {
    let files: [URL]
    let model: Model
    func makeNSView(context: Context) -> Source { Source() }
    func updateNSView(_ view: Source, context: Context) {
        view.files = files
        view.model = model
    }

    final class Source: NSView, NSDraggingSource {
        weak var model: Model?
        var files: [URL] = []
        private var selection: [URL] = []
        private var start: CGPoint?
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { start = event.locationInWindow }
        override func mouseDragged(with event: NSEvent) {
            guard let origin = start, let model, !files.isEmpty,
                  hypot(event.locationInWindow.x - origin.x, event.locationInWindow.y - origin.y) > 3 else { return }
            start = nil
            selection = files
            model.exporting = true
            let point = convert(event.locationInWindow, from: nil)
            let items = files.map { url in
                let item = NSDraggingItem(pasteboardWriter: url as NSURL)
                item.setDraggingFrame(CGRect(x: point.x - 18, y: point.y - 18, width: 36, height: 36),
                                      contents: NSWorkspace.shared.icon(forFile: url.path))
                return item
            }
            beginDraggingSession(with: items, event: event, source: self).draggingFormation = .stack
        }
        func draggingSession(_ session: NSDraggingSession,
                             sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation { .copy }
        func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint,
                             operation: NSDragOperation) {
            model?.shelf.finish(selection, copied: operation == .copy)
            model?.exporting = false
            model?.collapse()
            selection = []
        }
    }
}
