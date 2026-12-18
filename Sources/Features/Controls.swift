import SwiftUI
import Quartz
import ShelfZenCore
import ZenSystem
import ZenUI

final class Model: ObservableObject {
    @Published var shelf = Shelf()
    @Published var names: Bool { didSet { defaults?.set(names, forKey: "names") } }
    @Published var preview: URL?
    var exporting = false
    var collapse: () -> Void = {}
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = nil) {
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

struct PrimaryPanel: View {
    @ObservedObject var model: Model
    var compact: Bool
    let settings: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            if model.shelf.files.isEmpty {
                Image(systemName: "tray.and.arrow.down").font(.title2)
                Text("Drop files here").font(.headline)
            } else if compact {
                Label("\(model.shelf.files.count)", systemImage: "tray.full.fill").font(.headline)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 4) {
                        ForEach(model.shelf.files, id: \.self) { url in
                            VStack(spacing: 3) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                                    .resizable().frame(width: 36, height: 36)
                                    .overlay(DragHandle(files: [url], model: model))
                                    .accessibilityLabel(url.lastPathComponent)
                                if model.names {
                                    Text(url.lastPathComponent).font(.caption).lineLimit(1).truncationMode(.middle)
                                }
                                HStack(spacing: 12) {
                                    Button { model.preview = url } label: { Image(systemName: "eye") }
                                        .help("Preview").accessibilityLabel("Preview " + url.lastPathComponent)
                                    Button { model.shelf.remove([url]) } label: { Image(systemName: "xmark") }
                                        .help("Remove from shelf").accessibilityLabel("Remove " + url.lastPathComponent)
                                }.buttonStyle(.plain).foregroundStyle(.secondary).frame(height: 18)
                            }.frame(width: 76).help(url.path)
                        }
                    }
                }.frame(width: CGFloat(min(5, model.shelf.files.count)) * 80 - 4,
                        height: model.names ? 82 : 64)
                if model.shelf.files.count > 1 {
                    Label("Drag all", systemImage: "square.stack.fill").font(.callout.weight(.medium))
                        .padding(8).background(.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
                        .overlay(DragHandle(files: model.shelf.files, model: model))
                }
            }
            if !compact { ZenSettingsButton(action: settings) }
        }.padding(.horizontal, 14).padding(.vertical, compact ? 7 : 10).zenPanelStyle()
            .popover(item: $model.previewItem) { item in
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
                    Toggle(isOn: $model.names) { Label("Show file names", systemImage: "textformat") }
                }
                Section("Using the shelf") {
                    Label("Drop files at the bottom of the screen.", systemImage: "tray.and.arrow.down")
                    Label("Hover to expand the shelf.", systemImage: "cursorarrow")
                    Label("Drag one icon or use Drag all to copy files.", systemImage: "square.stack")
                }
            }
        } footer: {
            Label("Clears on quit", systemImage: "clock").foregroundStyle(.secondary)
        }
    }
}
