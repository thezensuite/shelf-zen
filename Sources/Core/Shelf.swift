import Foundation

public struct Shelf: Equatable {
    public private(set) var files: [URL] = []
    public init() {}

    public mutating func collect(_ urls: [URL]) {
        var known = Set(files)
        for url in urls where url.isFileURL && known.insert(url).inserted {
            files.append(url)
        }
    }

    public mutating func remove(_ urls: [URL]) {
        let removed = Set(urls)
        files.removeAll(where: removed.contains)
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
