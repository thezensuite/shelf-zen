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
    private var gate = DragGate(generation: NSPasteboard(name: .drag).changeCount)
    private var manual = false
    private var waitForExit = false
    private var compact: Bool?
    private var lastCount = 0
    private var lastNames = true
    private var area: CGRect?
    private let product = "ShelfZen"

    init(context: ZenModuleContext) {
        self.context = context
        model = Model(defaults: context.defaults)
    }

    func start() {
        if !context.services.isPreview { SuiteAction.start() }
        panel.delegate = self
        panel.becomesKeyOnlyIfNeeded = true
        model.collapse = { [weak self] in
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
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            status = item
            ZenStatusMenu.configure(item, product: product, fallback: "tray.full.fill",
                                    target: self, action: #selector(clicked))
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isKeyWindow else { return event }
            if event.keyCode == 53 { self.dismiss(); return nil }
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

    @objc private func smokeTest() {
        present()
        precondition(panel.isVisible)
        settings()
        precondition(!panel.isVisible && window?.isVisible == true)
        window?.close()
        NSApp.terminate(nil)
    }

    func stop() async {
        SuiteAction.stop()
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

    func presentFeature() { present() }

    func settingsView() -> AnyView {
        context.settings(ProductSettings(model: model, services: context.services))
    }

    @objc func clicked() {
        guard let status else { return }
        if ZenStatusMenu.isSecondaryClick(NSApp.currentEvent) {
            dismiss()
            let menu = NSMenu()
            menu.addItem(withTitle: "Show Shelf", action: #selector(present), keyEquivalent: "").target = self
            ZenStatusMenu.append(to: menu, product: product, target: self, settings: #selector(settings))
            ZenStatusMenu.present(menu, on: status)
        } else if manual {
            dismiss()
        } else {
            present()
        }
    }

    @objc private func present() {
        manual = true
        waitForExit = false
        refresh()
        panel.makeKeyAndOrderFront(nil)
        status?.button?.highlight(true)
    }

    private func refresh() {
        let down = NSEvent.pressedMouseButtons & 1 != 0
        let board = NSPasteboard(name: .drag)
        let incoming = gate.accepts(down: down, generation: board.changeCount,
                                    file: board.types?.contains(.fileURL) == true)
        guard !model.exporting, model.preview == nil else { return }
        let point = NSEvent.mouseLocation
        let inside = panel.isVisible && panel.frame.contains(point)
        if !inside && panel.isVisible { waitForExit = false }
        let count = model.shelf.files.count
        if count == 0 && lastCount > 0 { manual = false }
        let presentation = Presentation.resolve(empty: count == 0, manual: manual, incoming: incoming,
                                                inside: inside, waitForExit: waitForExit)
        if presentation == .hidden {
            if panel.isVisible { dismiss() }
            lastCount = 0
            return
        }
        // Keep the drag source under the pointer until AppKit starts its session.
        if down && !incoming && !manual { return }
        if !incoming && panel.isKeyWindow && !manual { panel.resignKey() }
        let pointerScreen = NSScreen.screens.first { $0.frame.contains(point) }
        guard let screen = (incoming || !panel.isVisible ? pointerScreen : panel.screen)
            ?? pointerScreen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let small = presentation == .compact
        // The last transfer can hide the panel before the empty host is measured.
        if !panel.isVisible || compact != small || count != lastCount
            || lastNames != model.names || area != visible {
            let host = DropHost(rootView: PrimaryPanel(model: model, compact: small,
                                                       settings: { [weak self] in self?.settings() }))
            panel.contentView = host
            host.registerForDraggedTypes([.fileURL])
            panel.setFrame(Placement.panel(host.fittingSize, area: visible), display: true)
            compact = small
            lastCount = count
            lastNames = model.names
            area = visible
        }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func dismiss() {
        manual = false
        waitForExit = true
        model.preview = nil
        panel.orderOut(nil)
        status?.button?.highlight(false)
    }

    func windowDidResignKey(_ notification: Notification) {
        if manual && model.preview == nil && !model.exporting { dismiss() }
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
