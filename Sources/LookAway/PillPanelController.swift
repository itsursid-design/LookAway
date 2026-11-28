import AppKit
import SwiftUI

final class PillPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PillPanelController {
    private var panel: PillPanel?
    // Generous transparent bounds on all 4 sides so the pill's shadow never clips
    private let panelWidth: CGFloat = 380
    private let panelHeight: CGFloat = 140

    private var hideWorkItem: DispatchWorkItem?

    func show(manager: BreakManager) {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        if panel == nil {
            createPanel(manager: manager)
        }
        guard let panel else { return }
        positionBelowNotch(panel: panel)
        panel.alphaValue = 1
        panel.orderFrontRegardless()
    }

    func hide() {
        hideWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.panel?.orderOut(nil)
            self?.panel?.contentView = nil
            self?.panel = nil
        }
        hideWorkItem = workItem
        // Let SwiftUI's upward collapse animation finish before releasing the panel & glass backing store
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36, execute: workItem)
    }

    private func createPanel(manager: BreakManager) {
        let contentRect = NSRect(x: 0, y: 0, width: panelWidth, height: panelHeight)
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
        panel.contentView = hostingView

        self.panel = panel
    }

    private func positionBelowNotch(panel: NSPanel) {
        let screen = NSScreen.screens.first(where: { hasNotch($0) }) ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }

        let screenFrame = screen.frame
        let x = screenFrame.midX - (panelWidth / 2)

        // Float cleanly right below the menu bar / notch (accounting for 24pt top shadow padding)
        let menuBarHeight = screenFrame.maxY - screen.visibleFrame.maxY
        let topOffset = max(menuBarHeight, 34) + 10 - 24
        let y = screenFrame.maxY - topOffset - panelHeight

        panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: panelHeight), display: true)
    }

    private func hasNotch(_ screen: NSScreen) -> Bool {
        if #available(macOS 12.0, *) {
            return screen.auxiliaryTopLeftArea != nil && screen.auxiliaryTopRightArea != nil
        }
        return false
    }
}
