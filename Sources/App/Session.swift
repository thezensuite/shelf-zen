import ShelfZenCore
import ZenModule
import SwiftUI
import ZenUI
import ZenSystem

@MainActor
final class Controller: NSObject, ZenSession, NSWindowDelegate {
    private let model: Model
    private let context: ZenModuleContext
    private let panel = ZenPanel()
    private var status: NSStatusItem?
    private var window: NSWindow?
    private var monitor: Any?
    private var timer: Timer?
    private var finderDeparture: Date?
    private var returnFocusUntil = Date.distantPast
    private var gate = DragGate(generation: NSPasteboard(name: .drag).changeCount)
    private var manual = false
    private var trackingMenu = false
    private var undoUntil = Date.distantPast
    private var editPoint: CGPoint?
    private var showingUndo = false
    private var waitForExit = false
    private var compact: Bool?
    private var left = false
    private var dockRight = false
    private var nextDockCheck = Date.distantPast
    private var lastCount = 0
    private var lastNames = true
    private var area: CGRect?
    private let product = "ShelfZen"

    init(context: ZenModuleContext) {
        self.context = context
        model = Model(defaults: context.defaults, standalone: context.standalone)
    }

    func start() {
        panel.delegate = self
        panel.becomesKeyOnlyIfNeeded = true
        model.focus = { [weak self] in self?.focusShelf() }
        model.actions = { [weak self] in self?.showActions() }
        model.remove = { [weak self] in self?.remove($0) }
        model.undo = { [weak self] in self?.undoRemoval() }
        model.collapse = { [weak self] in
            self?.editPoint = nil
            self?.manual = false
            self?.status?.button?.highlight(false)
            self?.waitForExit = true
        }
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        if context.standalone {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(applicationLeft(_:)),
                name: NSWorkspace.didDeactivateApplicationNotification, object: nil)
            NSApp.servicesProvider = ShelfInbox.shared
            model.dockChanged = { [weak self] in self?.configureDock($0) }
            configureDock(model.showDock)
            ShelfInbox.shared.connect { [weak self] files in
                guard let self else { return }
                // Launch Services can activate us just before or after delivering files.
                self.returnFocusUntil = Date().addingTimeInterval(0.5)
                self.model.shelf.collect(files)
                self.model.collapse()
                self.refresh()
            }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            status = item
            ZenStatusMenu.configure(item, product: product, fallback: "tray.full.fill",
                                    target: self, action: #selector(clicked))
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isKeyWindow else { return event }
            guard !self.trackingMenu, !self.model.exporting else { return event }
            if self.handleKey(event) { return nil }
            if ZenStatusMenu.isSettingsShortcut(event) { self.settings(); return nil }
            return event
        }
        if context.standalone && CommandLine.arguments.contains("--smoke") {
            // Run only on a dedicated test desktop.
            // Let AppKit enter termination outside a main-queue callback so
            // the delegate's async shutdown can drain on the main actor.
            perform(#selector(smokeTest), with: nil, afterDelay: 0)
        }
    }

    @objc private func applicationLeft(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        finderDeparture = app?.bundleIdentifier == "com.apple.finder" ? Date() : nil
    }

    private func restoreFinderFocus() {
        guard Date() < returnFocusUntil, !manual, window?.isKeyWindow != true,
              let departure = finderDeparture, Date().timeIntervalSince(departure) < 1,
              NSApp.isActive, NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid(),
              let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first
        else { return }
        returnFocusUntil = .distantPast
        NSApp.yieldActivation(to: finder)
        finder.activate()
    }

    private func configureDock(_ visible: Bool) {
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
        syncBadge()
    }

    private func syncBadge() {
        let count = model.shelf.files.count
        NSApp.dockTile.badgeLabel = model.showDock && count > 0 ? String(count) : nil
    }

    private func focusShelf() {
        returnFocusUntil = .distantPast
        waitForExit = false
        panel.makeKey()
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        if event.keyCode == 53 {
            if model.preview != nil { model.preview = nil }
            else if !model.shelf.selected.isEmpty { model.shelf.deselect() }
            else { dismiss() }
            return true
        }
        guard model.preview == nil else { return false }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if flags == .command {
            switch event.charactersIgnoringModifiers?.lowercased() {
            case "a": selectFiles()
            case "z": undoRemoval()
            default: return false
            }
        } else if flags.isEmpty {
            switch event.keyCode {
            case 49: previewFile()
            case 51, 117: removeSelected()
            default: return false
            }
        } else { return false }
        return true
    }

    private func remove(_ urls: [URL]) {
        guard !urls.isEmpty, !model.exporting else { return }
        focusShelf()
        model.shelf.remove(urls)
        undoUntil = Date().addingTimeInterval(6)
        editPoint = NSEvent.mouseLocation
        if model.shelf.files.isEmpty { manual = false }
    }

    @objc private func undoRemoval() {
        guard !model.exporting, model.shelf.canUndo else { return }
        undoUntil = Date().addingTimeInterval(6)
        editPoint = NSEvent.mouseLocation
        model.shelf.undo()
        if panel.isVisible { focusShelf() }
        else { present() }
    }

    @objc private func selectFiles() { model.shelf.selectAll() }
    @objc private func removeSelected() { remove(model.shelf.selectedFiles) }
    @objc private func clearShelf() { remove(model.shelf.files) }
    @objc private func previewFile() { model.preview = model.shelf.batch.first }

    private func appendActions(to menu: NSMenu, expanded: Bool) {
        func add(_ title: String, _ action: Selector, _ enabled: Bool) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = enabled
        }
        menu.autoenablesItems = false
        if expanded {
            add("Quick Look", #selector(previewFile), !model.shelf.files.isEmpty)
            add("Select All", #selector(selectFiles), !model.shelf.files.isEmpty)
            add("Remove Selected", #selector(removeSelected), !model.shelf.selected.isEmpty)
            menu.addItem(.separator())
        }
        add("Clear Shelf", #selector(clearShelf), !model.shelf.files.isEmpty)
        add("Undo Removal", #selector(undoRemoval), model.shelf.canUndo)
        ZenStatusMenu.append(to: menu, product: product, target: self, settings: #selector(settings), includeQuit: context.standalone)
    }

    private func showActions() {
        guard !model.exporting else { return }
        focusShelf()
        let menu = NSMenu()
        appendActions(to: menu, expanded: true)
        trackingMenu = true
        defer { trackingMenu = false }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    @objc private func smokeTest() {
        present()
        precondition(panel.isVisible)
        settings()
        precondition(!panel.isVisible && window?.isVisible == true)
        window?.close()
        NSApp.terminate(nil)
    }

    func stop() async {
        if context.standalone {
            NSWorkspace.shared.notificationCenter.removeObserver(self)
            ShelfInbox.shared.disconnect()
            NSApp.servicesProvider = nil
            NSApp.dockTile.badgeLabel = nil
        }
        timer?.invalidate()
        timer = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        dismiss()
        panel.delegate = nil
        panel.contentView = nil
        window?.close()
        window = nil
        if let status { NSStatusBar.system.removeStatusItem(status) }
        status = nil
    }

    func presentFeature() {
        if manual && panel.isVisible { dismiss() }
        else { present() }
    }

    func settingsView() -> AnyView {
        context.settings(ProductSettings(model: model, services: context.services))
    }

    @objc func clicked() {
        guard let status else { return }
        if ZenStatusMenu.isSecondaryClick(NSApp.currentEvent) {
            dismiss()
            let menu = NSMenu()
            menu.addItem(withTitle: "Show Shelf", action: #selector(present), keyEquivalent: "").target = self
            appendActions(to: menu, expanded: false)
            trackingMenu = true
            defer { trackingMenu = false }
            ZenStatusMenu.present(menu, on: status)
        } else if manual {
            dismiss()
        } else {
            present()
        }
    }

    @objc private func present() {
        returnFocusUntil = .distantPast
        manual = true
        waitForExit = false
        refresh()
        panel.makeKeyAndOrderFront(nil)
        status?.button?.highlight(true)
    }

    private func refresh() {
        if context.standalone { restoreFinderFocus() }
        let down = NSEvent.pressedMouseButtons & 1 != 0
        let board = NSPasteboard(name: .drag)
        let incoming = gate.accepts(down: down, generation: board.changeCount,
                                    file: board.types?.contains(.fileURL) == true)
        guard !trackingMenu, !model.exporting, model.preview == nil else { return }
        let point = NSEvent.mouseLocation
        let inside = panel.isVisible && panel.frame.contains(point)
        if !inside && panel.isVisible { waitForExit = false }
        let count = model.shelf.files.count
        if context.standalone && lastCount != count { syncBadge() }
        if count == 0 && lastCount > 0 { manual = false }
        // Shrinking the panel can leave a stationary pointer outside it.
        // Keep keyboard undo available until the pointer moves or the notice expires.
        if incoming || point != editPoint || !panel.isKeyWindow { editPoint = nil }
        if incoming || (count > 0 && editPoint == nil) { undoUntil = .distantPast }
        let editing = Date() < undoUntil
        let offerUndo = count == 0 && editing
        if model.offeringUndo != offerUndo { model.offeringUndo = offerUndo }
        let presentation = Presentation.resolve(empty: count == 0, manual: manual || editing, incoming: incoming,
                                                inside: inside, waitForExit: waitForExit)
        if presentation == .hidden {
            if panel.isVisible { dismiss() }
            lastCount = 0
            return
        }
        // Keep the drag source under the pointer until AppKit starts its session.
        if down && !incoming && !manual { return }
        if !incoming && panel.isKeyWindow && !manual && !inside && !editing { panel.resignKey() }
        let pointerScreen = NSScreen.screens.first { $0.frame.contains(point) }
        guard let screen = (incoming || !panel.isVisible ? pointerScreen : panel.screen)
            ?? pointerScreen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        if Date() >= nextDockCheck {
            dockRight = UserDefaults.standard.persistentDomain(forName: "com.apple.dock")?["orientation"] as? String == "right"
            nextDockCheck = Date().addingTimeInterval(2)
        }
        let onLeft = visible.maxX < screen.frame.maxX - 2 || dockRight
        let small = presentation == .compact
        // The last transfer can hide the panel before the empty host is measured.
        if !panel.isVisible || showingUndo != offerUndo || compact != small || count != lastCount
            || lastNames != model.names || area != visible || onLeft != left {
            let host = DropHost(rootView: PrimaryPanel(model: model, compact: small,
                                                       settings: { [weak self] in self?.settings() }))
            panel.contentView = host
            host.registerForDraggedTypes([.fileURL])
            panel.setFrame(Placement.panel(host.fittingSize, area: visible, left: onLeft), display: true)
            left = onLeft
            showingUndo = offerUndo
            compact = small
            lastCount = count
            lastNames = model.names
            area = visible
        }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func dismiss() {
        manual = false
        undoUntil = .distantPast
        editPoint = nil
        waitForExit = true
        model.preview = nil
        panel.orderOut(nil)
        status?.button?.highlight(false)
    }

    func windowDidResignKey(_ notification: Notification) {
        if manual && !trackingMenu && model.preview == nil && !model.exporting { dismiss() }
    }

    @objc func settings() {
        dismiss()
        if let request = context.requestSettings { request(); return }
        window?.close()
        let next = ZenSettingsWindow.make(product: product) { settingsView() }
        window = next
        ZenSettingsWindow.show(next)
    }
}
