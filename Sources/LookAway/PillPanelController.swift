import AppKit
import SwiftUI

final class PillPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PillPanelController {
    private var panel: PillPanel?
    private var hideWorkItem: DispatchWorkItem?

    func show(manager: BreakManager) {
        hideWorkItem?.cancel()
        hideWorkItem = nil

        if panel == nil {
            createPanel(manager: manager)
        }
        guard let panel else { return }

        positionPanel(panel: panel, manager: manager)
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func reposition(manager: BreakManager) {
        guard let panel else { return }
        positionPanel(panel: panel, manager: manager)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func hide(immediately: Bool = false) {
        hideWorkItem?.cancel()
        hideWorkItem = nil

        if immediately {
            teardownPanel()
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            self?.teardownPanel()
        }
        hideWorkItem = workItem
        // Let SwiftUI's upward collapse animation finish cleanly before freeing the glass surface
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30, execute: workItem)
    }

    private func teardownPanel() {
        panel?.orderOut(nil)
        panel?.contentView = nil
        panel = nil
    }

    private func createPanel(manager: BreakManager) {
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

        let hostingView = NSHostingView(rootView: PillBannerView(manager: manager))
        hostingView.frame = contentRect
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView = hostingView

        self.panel = panel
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

    private func positionPanel(panel: NSPanel, manager: BreakManager) {
        let screen = targetScreen(for: manager.notificationStyle)
        guard let screen else { return }

        let size = panelSize(for: manager.notificationStyle)
        let screenFrame = screen.frame
        let x = screenFrame.midX - (size.width / 2)

        let y: CGFloat
        switch manager.notificationStyle {
        case .compactPill, .largePill:
            // Float cleanly right below the menu bar / notch (accounting for 24pt top shadow padding)
            let menuBarHeight = screenFrame.maxY - screen.visibleFrame.maxY
            let topOffset = max(menuBarHeight, 34) + 10 - 24
            y = screenFrame.maxY - topOffset - size.height

        case .notch:
            // Detect exact physical notch height on MacBook displays; use compact padding on non-notch displays
            let insetTop: CGFloat
            if hasNotch(screen) {
                insetTop = max(screen.safeAreaInsets.top, 32)
            } else {
                insetTop = 10
            }
            if manager.notchTopInset != insetTop {
                manager.notchTopInset = insetTop
            }
            // Anchor flush to the very top edge of the screen so it expands seamlessly from the notch
            y = screenFrame.maxY - size.height
        }

        panel.setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true)
    }

    private func targetScreen(for style: NotificationStyle) -> NSScreen? {
        // For Notch style, prefer the MacBook's notched display if present; otherwise follow the active cursor screen
        if style == .notch, let notched = NSScreen.screens.first(where: { hasNotch($0) }) {
            return notched
        }
        let mouseLocation = NSEvent.mouseLocation
        if let active = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
            return active
        }
        return NSScreen.screens.first(where: { hasNotch($0) }) ?? NSScreen.main ?? NSScreen.screens.first
    }

    private func hasNotch(_ screen: NSScreen) -> Bool {
        if #available(macOS 12.0, *) {
            return screen.auxiliaryTopLeftArea != nil && screen.auxiliaryTopRightArea != nil
        }
        return false
    }
}
