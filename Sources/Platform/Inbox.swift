import AppKit

@MainActor
public final class ShelfInbox: NSObject {
    public static let shared = ShelfInbox()
    private var pending: [URL] = []
    private var handler: (([URL]) -> Void)?

    public func receive(_ urls: [URL]) {
        let files = urls.filter(\.isFileURL)
        guard !files.isEmpty else { return }
        if let handler { handler(files) }
        else { pending.append(contentsOf: files) }
    }

    func connect(_ handler: @escaping ([URL]) -> Void) {
        self.handler = handler
        let files = pending
        pending.removeAll()
        if !files.isEmpty { handler(files) }
    }

    func disconnect() {
        handler = nil
        pending.removeAll()
    }

    @objc func addToShelf(_ board: NSPasteboard, userData: String?,
                          error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        let files = Self.files(on: board)
        if files.isEmpty { error.pointee = "Select files or folders to add to ShelfZen." }
        else { receive(files) }
    }

    static func files(on board: NSPasteboard) -> [URL] {
        if let paths = board.propertyList(forType: .init("NSFilenamesPboardType")) as? [String],
           !paths.isEmpty {
            return paths.filter { $0.hasPrefix("/") }.map { URL(fileURLWithPath: $0) }
        }
        return board.readObjects(forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }
}
