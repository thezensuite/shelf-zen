import SwiftUI
import Quartz
import QuickLookThumbnailing
import UniformTypeIdentifiers
import ShelfZenCore
import ZenSystem
import ZenUI

final class Model: ObservableObject {
    @Published var shelf = Shelf()
    @Published var names: Bool { didSet { defaults?.set(names, forKey: "names") } }
    var dockChanged: (Bool) -> Void = { _ in }
    let standalone: Bool
    @Published var showDock: Bool {
        didSet {
            defaults?.set(showDock, forKey: "showDock")
            dockChanged(showDock)
        }
    }
    @Published var preview: URL?
    var exporting = false
    var focus: () -> Void = {}
    var actions: () -> Void = {}
    var remove: ([URL]) -> Void = { _ in }
    var undo: () -> Void = {}
    @Published var offeringUndo = false
    var collapse: () -> Void = {}
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = nil, standalone: Bool = true) {
        self.standalone = standalone
        showDock = defaults?.bool(forKey: "showDock") ?? false
        self.defaults = defaults
        names = defaults?.object(forKey: "names") as? Bool ?? true
    }
}

struct Preview: NSViewRepresentable {
    let url: URL
    func makeNSView(context: Context) -> QLPreviewView {
        QLPreviewView(frame: .zero, style: .normal)!
    }
    func updateNSView(_ view: QLPreviewView, context: Context) { view.previewItem = url as NSURL }
}

struct FileTile: View {
    let url: URL
    let title: String
    @ObservedObject var model: Model
    @State private var hovering = false
    @State private var thumbnail: NSImage?

    private func loadThumbnail() async {
        guard let type = UTType(filenameExtension: url.pathExtension),
              type.conforms(to: .movie) || type.conforms(to: .image) else { return }
        let local = await Task.detached(priority: .utility) {
            let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .volumeIsLocalKey,
                                                           .isUbiquitousItemKey, .isSymbolicLinkKey])
            return values?.isRegularFile == true && values?.volumeIsLocal == true
                && values?.isUbiquitousItem != true && values?.isSymbolicLink != true
        }.value
        guard local, !Task.isCancelled else { return }
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 96, height: 72),
                                                   scale: 2, representationTypes: .thumbnail)
        let image = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
        if !Task.isCancelled { thumbnail = image?.nsImage }
    }

    var body: some View {
        VStack(spacing: 4) {
            Group {
                if let thumbnail {
                    Image(nsImage: thumbnail).resizable().scaledToFill()
                        .frame(width: 54, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                } else {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable().frame(width: 36, height: 36)
                }
            }.task(id: url) { await loadThumbnail() }
            if model.names {
                Text(title).font(.caption).lineLimit(1).truncationMode(.middle)
                    .frame(width: 84)
            }
        }
        .frame(width: 96, height: model.names ? 66 : 48)
        .background(.primary.opacity(hovering ? 0.07 : 0), in: RoundedRectangle(cornerRadius: 10))
        .background(Color.accentColor.opacity(model.shelf.selected.contains(url) ? 0.17 : 0),
                    in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            if model.shelf.selected.contains(url) {
                RoundedRectangle(cornerRadius: 10).strokeBorder(Color.accentColor, lineWidth: 1.5)
            }
        }
        .overlay(DragHandle(file: url, model: model))
        .overlay(alignment: .topTrailing) {
            if hovering {
                Button { model.remove([url]) } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .frame(width: 15, height: 15)
                        .background(.primary.opacity(0.12), in: Circle())
                        .frame(width: 22, height: 22).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Remove from shelf")
                .accessibilityLabel("Remove " + url.lastPathComponent)
            }
        }
        .help(url.path)
        .onHover { hovering = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(url.lastPathComponent)
        .accessibilityAddTraits(model.shelf.selected.contains(url) ? .isSelected : [])
        .accessibilityAction { model.focus(); model.shelf.select(url, toggle: true) }
        .accessibilityAction(named: "Preview") { model.preview = url }
        .accessibilityAction(named: "Remove from shelf") { model.remove([url]) }
    }
}

struct PrimaryPanel: View {
    @ObservedObject var model: Model
    var compact: Bool
    let settings: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            if model.shelf.files.isEmpty {
                if model.offeringUndo {
                    Text("Shelf cleared").font(.caption)
                    Button("Undo", action: model.undo).buttonStyle(.link)
                } else {
                    Image(systemName: "tray.and.arrow.down").font(.title2)
                    Text("Drop here").font(.callout.weight(.medium))
                    ZenSettingsButton(action: settings)
                }
            } else if compact {
                Image(systemName: "tray.full.fill").font(.headline)
                Text(String(model.shelf.files.count)).font(.callout.weight(.semibold))
            } else {
                let titles = model.shelf.displayNames
                let rows = CGFloat(min(5, model.shelf.files.count))
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 2) {
                        ForEach(model.shelf.files, id: \.self) { url in
                            FileTile(url: url, title: titles[url] ?? url.lastPathComponent, model: model)
                        }
                    }
                }.frame(width: 96, height: rows * (model.names ? 68 : 50) - 2)
                Divider().frame(width: 84)
                HStack(spacing: 6) {
                    if model.shelf.files.count > 1 {
                        HStack(spacing: 4) {
                            Image(systemName: "square.stack")
                            Text(model.shelf.selected.isEmpty ? "All" : String(model.shelf.selected.count))
                                .font(.caption.weight(.semibold))
                        }
                        .frame(width: 54, height: 24)
                        .overlay(DragHandle(model: model))
                        .help(model.shelf.selected.isEmpty ? "Drag all files" : "Drag selected files")
                    }
                    Button(action: model.actions) {
                        Image(systemName: "ellipsis").font(.system(size: 16, weight: .semibold))
                            .frame(width: 24, height: 24).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("Shelf actions").help("Shelf actions")
                }
            }
        }
        .frame(minWidth: compact ? 28 : 84)
        .padding(.horizontal, 7)
        .padding(.vertical, compact ? 11 : 8)
        .zenPanelStyle()
            .popover(item: $model.previewItem, arrowEdge: .leading) { item in
                Preview(url: item.url).frame(width: 400, height: 300)
            }
    }
}

struct PreviewItem: Identifiable {
    var url: URL
    var id: URL { url }
}

extension Model {
    var previewItem: PreviewItem? {
        get { preview.map(PreviewItem.init) }
        set { preview = newValue?.url }
    }
}

@MainActor
struct ProductSettings: View {
    @ObservedObject var model: Model
    @ObservedObject var services: ZenServices
    var initial: ZenSection = .primary

    var body: some View {
        ZenSettings(tabs: ZenTabs("Shelf"), services: services, height: 460, initial: initial) { _ in
            Form {
                Section("Appearance") {
                    if model.standalone {
                        Toggle("Show Dock icon", isOn: $model.showDock)
                    }
                    Toggle(isOn: $model.names) { Label("Show file names", systemImage: "textformat") }
                }
                Section("Using the shelf") {
                    Label("Drop files on the side shelf.", systemImage: "tray.and.arrow.down")
                    Label("Finder → Services → Add to ShelfZen", systemImage: "folder")
                    Label("Drag the stack to copy files.", systemImage: "square.stack")
                }
            }
        } footer: {
            Label("Clears on quit", systemImage: "clock").foregroundStyle(.secondary)
        }
    }
}
