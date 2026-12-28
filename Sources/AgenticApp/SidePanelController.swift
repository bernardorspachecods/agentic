import AgenticCore
import AppKit
import Observation
import SwiftUI

@MainActor
final class SidePanelController {
    private let side: SidePanelModel
    private let tab = SidePanelTabWindow()
    private let panel = SidePanelWindow()
    private var panelFrame = NSRect.zero
    private let shortcuts: ShortcutSettingsModel
    private var hotKey: GlobalHotKey?
    private var hotKeyShortcut: ShortcutBinding?
    private var monitors: [Any] = []
    private var pointerHasEntered = false
    private var pointerWasInside = false
    private var hoverFocus: PriorFocus?
    private var menuOpen = false
    private var sidebarHidden: Bool

    init(side: SidePanelModel, shortcuts: ShortcutSettingsModel) {
        self.side = side
        self.shortcuts = shortcuts
        sidebarHidden = side.isSidebarHidden
        let host = NSHostingView(rootView: SidePanelView(side: side))
        host.sizingOptions = []
        panel.showPinnedRight(host, width: DesignSystem.sidePanelWidth)
        panel.onEscape = { [weak self] in self?.escape() }
        panel.onShortcut = { [weak self] event in self?.runShortcut(event) ?? false }
        panel.onMouseDown = { [weak self] in self?.raiseOnClick() }
    }

    func start() {
        observeSettings()
        observeWindows()
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screenChanged() }
        }
        applyEnabled()
    }

    func openWithFocus() {
        if panel.isVisible {
            raise(takesFocus: true)
        } else {
            open(takesFocus: true)
        }
    }

    func openPinnedForTest() {
        side.pinned = true
        open(takesFocus: false)
    }

    private func applyEnabled() {
        if side.isEnabled {
            enable()
        } else {
            disable()
        }
        updateHotKey()
    }

    private func enable() {
        guard monitors.isEmpty else { return }
        placeTab()
        updateTab()
        let global = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            MainActor.assumeIsolated { self?.pointerMoved() }
            return event
        }
        monitors = [global, local].compactMap { $0 }
    }

    private func disable() {
        closePanel()
        updateTab()
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
    }

    private func updateHotKey() {
        guard BuildChannel.current.takesForeground else { return }
        let wanted = side.isEnabled ? shortcuts.binding(for: .toggleSidePanel) : nil
        guard wanted != hotKeyShortcut else { return }
        hotKeyShortcut = wanted
        hotKey = nil
        side.hotKeyFailed = false
        guard let wanted else { return }
        guard let binding = GlobalHotKey.Binding(wanted) else {
            side.hotKeyFailed = true
            return
        }
        let key = GlobalHotKey(binding: binding) { [weak self] in self?.toggleFromHotKey() }
        do {
            try key.register()
            hotKey = key
        } catch {
            side.hotKeyFailed = true
        }
    }

    private func open(takesFocus: Bool) {
        guard !panel.isVisible, let screen = NSScreen.screens.first else { return }
        let target = panelFrame(on: screen)
        panelFrame = target
        pointerHasEntered = false
        panel.setFrame(target, display: false)
        side.resumeFolderWatch()
        applyPinned()
        raise(takesFocus: takesFocus)
        updateTab()
        reevaluate()
    }

    private func raise(takesFocus: Bool) {
        Foreground.showSidePanel(panel, takesFocus: takesFocus, pinned: side.pinned)
        if takesFocus {
            side.focusRequest += 1
        }
    }

    private func raiseOnClick() {
        if side.pinned {
            raise(takesFocus: false)
        }
    }

    private func applyPinned() {
        panel.showsInMissionControl(side.pinned)
        if side.pinned {
            hoverFocus = nil
            Foreground.demotePanel(panel)
        } else {
            Foreground.floatPanel(panel)
        }
    }

    private func updateTab() {
        if SidePanelRules.showsTab(isEnabled: side.isEnabled, isOpen: panel.isVisible, pinned: side.pinned) {
            Foreground.showSidePanel(tab, takesFocus: false)
        } else {
            Foreground.hide(tab)
        }
    }

    private func closePanel() {
        guard panel.isVisible else { return }
        side.flushAll()
        side.pauseFolderWatch()
        Foreground.hide(panel)
        updateTab()
        returnHoverFocus()
    }

    private func escape() {
        guard SidePanelRules.escapeCloses(facts) else { return }
        closePanel()
    }

    private static let panelShortcutActions: [ShortcutAction] = [.newNote, .bold, .heading1, .heading2, .heading3]

    private func runShortcut(_ event: NSEvent) -> Bool {
        guard let binding = ShortcutBinding.from(event),
              let action = shortcuts.settings.action(for: binding, among: Self.panelShortcutActions) else { return false }
        switch action {
        case .newNote:
            side.beginNewNote()
        case .bold:
            NotificationCenter.default.post(name: FormatRequest.sidePanelBold, object: nil)
        case .heading1, .heading2, .heading3:
            let level = (ShortcutAction.headings.firstIndex(of: action) ?? 0) + 1
            NotificationCenter.default.post(
                name: FormatRequest.sidePanelHeading, object: nil, userInfo: [FormatRequest.levelKey: level]
            )
        default:
            return false
        }
        return true
    }

    private func toggleFromHotKey() {
        switch SidePanelRules.hotKeyAction(facts) {
        case .open: open(takesFocus: true)
        case .raise: raise(takesFocus: true)
        case .close: closePanel()
        }
    }

    private func pointerMoved() {
        if !panel.isVisible, side.isEnabled, tab.frame.contains(NSEvent.mouseLocation) {
            open(takesFocus: false)
        }
        reevaluate()
    }

    private func reevaluate() {
        let inside = facts.pointerInside
        if inside {
            pointerHasEntered = true
        }
        if SidePanelHoverFocus.shouldTakeFocus(panelVisible: panel.isVisible, pinned: side.pinned, pointerInside: inside,
                                               wasInside: pointerWasInside, panelIsKey: panel.isKeyWindow) {
            takeHoverFocus()
        }
        if SidePanelHoverFocus.shouldReturnFocus(pointerInside: inside, wasInside: pointerWasInside,
                                                 tookFocusOnHover: hoverFocus != nil) {
            returnHoverFocus()
        }
        pointerWasInside = inside
        if SidePanelRules.shouldClose(facts) {
            closePanel()
        }
    }

    private func takeHoverFocus() {
        let app = NSWorkspace.shared.frontmostApplication
        let ownApp = app?.processIdentifier == ProcessInfo.processInfo.processIdentifier
        hoverFocus = PriorFocus(app: ownApp ? nil : app, window: NSApp.keyWindow)
        panel.makeKeyAndOrderFront(nil)
        side.focusRequest += 1
    }

    private func returnHoverFocus() {
        guard let prior = hoverFocus else { return }
        hoverFocus = nil
        guard panel.isKeyWindow || (!panel.isVisible && !(NSApp.keyWindow is NewTaskPanel)) else { return }
        if let window = prior.window, window.isVisible {
            window.makeKeyAndOrderFront(nil)
        } else {
            prior.app?.activate(options: [])
        }
    }

    private var facts: SidePanelFacts {
        SidePanelFacts(
            isOpen: panel.isVisible,
            pinned: side.pinned,
            pointerInside: panel.isVisible && panelFrame.contains(NSEvent.mouseLocation),
            hasKeyboardFocus: panel.isKeyWindow,
            menuOrSheetOpen: menuOpen || panel.attachedSheet != nil || NSApp.modalWindow != nil,
            pointerHasEntered: pointerHasEntered
        )
    }

    private func settingsChanged() {
        applyEnabled()
        applyPinned()
        updateTab()
        applySidebar()
        reevaluate()
    }

    private func applySidebar() {
        guard sidebarHidden != side.isSidebarHidden else { return }
        sidebarHidden = side.isSidebarHidden
        pointerHasEntered = false
        pointerWasInside = false
        reframe()
    }

    private func reframe() {
        guard panel.isVisible, let screen = NSScreen.screens.first else { return }
        panelFrame = panelFrame(on: screen)
        panel.setFrame(panelFrame, display: true)
    }

    private func screenChanged() {
        placeTab()
        reframe()
        reevaluate()
    }

    private func placeTab() {
        guard let area = Self.screenArea else { return }
        let width = DesignSystem.sidePanelTabWidth
        let height = DesignSystem.sidePanelTabHeight
        tab.setFrame(
            NSRect(x: area.maxX - width, y: area.midY - height / 2, width: width, height: height),
            display: true
        )
    }

    private static var screenArea: NSRect? {
        NSScreen.screens.first?.visibleFrame
    }

    private func panelFrame(on screen: NSScreen) -> NSRect {
        let width = DesignSystem.sidePanelWidth(sidebarHidden: side.isSidebarHidden)
        let placed = SidePanelGeometry.placement(
            width: Double(width), screenMinY: Double(screen.frame.minY),
            visibleMinY: Double(screen.visibleFrame.minY), visibleMaxX: Double(screen.visibleFrame.maxX),
            visibleHeight: Double(screen.visibleFrame.height)
        )
        return NSRect(x: placed.x, y: placed.y, width: width, height: placed.height)
    }

    private func observeSettings() {
        withObservationTracking {
            _ = side.isEnabled
            _ = side.pinned
            _ = side.isSidebarHidden
            _ = shortcuts.binding(for: .toggleSidePanel)
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.settingsChanged()
                self?.observeSettings()
            }
        }
    }

    private func observeWindows() {
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reevaluate() }
        }
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.side.flushAll()
                self?.reevaluate()
            }
        }
        center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.menuOpen = true
                self?.reevaluate()
            }
        }
        center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.menuOpen = false
                self?.reevaluate()
            }
        }
    }
}

private struct PriorFocus {
    let app: NSRunningApplication?
    let window: NSWindow?
}
