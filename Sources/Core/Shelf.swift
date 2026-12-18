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
