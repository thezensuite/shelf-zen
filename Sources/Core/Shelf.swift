import Foundation

public struct Shelf: Equatable {
    public private(set) var files: [URL] = []
    public private(set) var selected = Set<URL>()
    private var anchor: URL?
    private struct Snapshot: Equatable {
        let files: [URL]
        let selected: Set<URL>
        let anchor: URL?
    }
    private var history: [Snapshot] = []
    public init() {}

    public var canUndo: Bool { !history.isEmpty }
    public var selectedFiles: [URL] { files.filter(selected.contains) }
    public var batch: [URL] { selected.isEmpty ? files : selectedFiles }

    public func dragging(_ file: URL) -> [URL] {
        selected.contains(file) ? selectedFiles : [file]
    }

    public mutating func select(_ file: URL, toggle: Bool = false, extend: Bool = false) {
        guard let end = files.firstIndex(of: file) else { return }
        if extend, let anchor, let start = files.firstIndex(of: anchor) {
            let range = files[min(start, end)...max(start, end)]
            selected = toggle ? selected.union(range) : Set(range)
            return
        }
        anchor = file
        if toggle {
            if !selected.insert(file).inserted { selected.remove(file) }
        } else {
            selected = selected == [file] ? [] : [file]
        }
    }

    public mutating func selectAll() {
        selected = Set(files)
        anchor = files.first
    }

    public mutating func deselect() {
        selected.removeAll()
        anchor = nil
    }

    public mutating func clear() { remove(files) }

    public mutating func undo() {
        guard let previous = history.popLast() else { return }
        // Preserve later drops, including files re-collected after removal.
        let current = files
        files = previous.files
        collect(current)
        selected = previous.selected
        anchor = previous.anchor
    }

    public mutating func collect(_ urls: [URL]) {
        var known = Set(files)
        for url in urls where url.isFileURL && known.insert(url).inserted {
            files.append(url)
        }
    }

    public mutating func remove(_ urls: [URL]) {
        let removed = Set(urls)
        guard files.contains(where: removed.contains) else { return }
        history.append(Snapshot(files: files, selected: selected, anchor: anchor))
        if history.count > 20 { history.removeFirst() }
        files.removeAll(where: removed.contains)
        selected.subtract(removed)
        if let anchor, removed.contains(anchor) { self.anchor = nil }
    }

    public mutating func finish(_ selection: [URL], copied: Bool) {
        if copied { remove(selection) }
    }
}

// The drag pasteboard can retain an old file URL across unrelated gestures.
public struct DragGate {
    private var idleGeneration: Int
    public init(generation: Int) { idleGeneration = generation }

    public mutating func accepts(down: Bool, generation: Int, file: @autoclosure () -> Bool) -> Bool {
        if !down { idleGeneration = generation }
        return down && generation != idleGeneration && file()
    }
}

public enum Presentation {
    case hidden, compact, expanded

    public static func resolve(empty: Bool, manual: Bool, incoming: Bool,
                               inside: Bool, waitForExit: Bool) -> Self {
        if manual || incoming { return .expanded }
        if empty { return .hidden }
        return inside && !waitForExit ? .expanded : .compact
    }
}

extension Shelf {
    // Keep the distinguishing part of long names visible in a row of similar exports.
    public var displayNames: [URL: String] {
        let names = files.map(\.lastPathComponent)
        let common = names.dropFirst().reduce(names.first ?? "") { $0.commonPrefix(with: $1) }
        let split = common.lastIndex(where: { " _-".contains($0) })
        let prefix = split.map { common.distance(from: common.startIndex, to: $0) + 1 } ?? 0
        let shorten = files.count > 1 && prefix >= 5 && names.contains { $0.count > 15 }
            && names.allSatisfy { $0.count > prefix }
        return Dictionary(uniqueKeysWithValues: files.map { url in
            let name = url.lastPathComponent
            return (url, shorten ? "…" + String(name.dropFirst(prefix)) : name)
        })
    }
}
