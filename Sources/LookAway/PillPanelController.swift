import AppKit
import SwiftUI

final class PillPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PillPanelController {
    private var panels: [(panel: PillPanel, screen: NSScreen)] = []
    private var hideWorkItem: DispatchWorkItem?

    func show(manager: BreakManager) {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        teardownPanels()

        // Show simultaneously on every connected display (built-in + extended monitors)
        for screen in NSScreen.screens {
            let insetTop = notchTopInset(for: screen)
            let panel = createPanel(manager: manager, notchTopInset: insetTop)
            positionPanel(panel: panel, on: screen, style: manager.notificationStyle)
            panel.alphaValue = 1
            panel.orderFrontRegardless()
            panel.contentView?.layoutSubtreeIfNeeded()
            panels.append((panel: panel, screen: screen))
        }
    }

    func reposition(manager: BreakManager) {
        guard !panels.isEmpty else { return }
        for entry in panels {
            positionPanel(panel: entry.panel, on: entry.screen, style: manager.notificationStyle)
            entry.panel.contentView?.layoutSubtreeIfNeeded()
        }
    }

    func hide(immediately: Bool = false) {
        hideWorkItem?.cancel()
        hideWorkItem = nil

        if immediately {
            teardownPanels()
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            self?.teardownPanels()
        }
        hideWorkItem = workItem
        // Let SwiftUI's upward collapse animation finish cleanly before freeing all glass surfaces
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30, execute: workItem)
    }

    private func teardownPanels() {
        for entry in panels {
            entry.panel.orderOut(nil)
            entry.panel.contentView = nil
        }
        panels.removeAll()
    }

    private func createPanel(manager: BreakManager, notchTopInset: CGFloat) -> PillPanel {
        let size = panelSize(for: manager.notificationStyle)
        let contentRect = NSRect(origin: .zero, size: size)
        let panel = PillPanel(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false

        let hostingView = NSHostingView(rootView: PillBannerView(manager: manager, notchTopInset: notchTopInset))
        hostingView.frame = contentRect
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView = hostingView

        return panel
    }

    private func panelSize(for style: NotificationStyle) -> NSSize {
        switch style {
        case .compactPill:
            return NSSize(width: 380, height: 140)
        case .largePill:
            return NSSize(width: 440, height: 156)
        case .notch:
            return NSSize(width: 420, height: 170)
        }
    }

    private func positionPanel(panel: NSPanel, on screen: NSScreen, style: NotificationStyle) {
        let size = panelSize(for: style)
        let screenFrame = screen.frame
        let x = screenFrame.midX - (size.width / 2)

        let y: CGFloat
        switch style {
        case .compactPill, .largePill:
            let menuBarHeight = screenFrame.maxY - screen.visibleFrame.maxY
            let topOffset = max(menuBarHeight, 34) + 10 - 24
            y = screenFrame.maxY - topOffset - size.height

        case .notch:
            y = screenFrame.maxY - size.height
        }

        panel.setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true)
    }

    private func notchTopInset(for screen: NSScreen) -> CGFloat {
        if hasNotch(screen) {
            return max(screen.safeAreaInsets.top, 32)
        }
        return 10
    }

    private func hasNotch(_ screen: NSScreen) -> Bool {
        if #available(macOS 12.0, *) {
            return screen.auxiliaryTopLeftArea != nil && screen.auxiliaryTopRightArea != nil
        }
        return false
    }
}
