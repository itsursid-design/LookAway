import AppKit
import SwiftUI

@main
struct LookAwayApp: App {
    @StateObject private var manager = BreakManager()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView(manager: manager)
        } label: {
            HStack(spacing: 4) {
                if manager.menuBarIconStyle != .none {
                    Image(systemName: manager.menuBarIconStyle.rawValue)
                }
                if manager.showMenuBarCountdown || manager.menuBarIconStyle == .none {
                    Text(manager.menuBarTimeString)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MenuBarPopoverView: View {
    @ObservedObject var manager: BreakManager

    private let dropdownWidth: CGFloat = 86

    var body: some View {
        Group {
            if manager.isAdvancedExpanded {
                advancedPage
            } else {
                mainPage
            }
        }
        .padding(11)
        .frame(width: 276)
        .onDisappear {
            manager.hoveredMenuRow = nil
            manager.isAdvancedExpanded = false
        }
    }

    // MARK: - Main Popover Page
    private var mainPage: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Primary Action with native macOS hover highlight
            menuActionRow(id: "break", title: "Take Break Now", shortcut: "⌘B") {
                manager.hoveredMenuRow = nil
                NSApplication.shared.keyWindow?.orderOut(nil)
                manager.triggerBreakNow()
            }
            .keyboardShortcut("b")

            Divider()

            // Visual Notification Style Cards
            VStack(alignment: .leading, spacing: 6) {
                Text("Notification Style")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                HStack(spacing: 7) {
                    styleCard(style: .compactPill, title: "Compact")
                    styleCard(style: .largePill, title: "Large")
                    styleCard(style: .notch, title: "Notch")
                }
            }

            Divider()

            // Pixel-identical, flush-right dropdown menus
            VStack(spacing: 8) {
                dropdownRow(
                    title: "Work Interval",
                    currentValue: workIntervalShortLabel
                ) {
                    ForEach(BreakManager.workIntervalPresetsMinutes, id: \.self) { mins in
                        let label = mins == 60 ? "1 hour" : "\(mins) min"
                        Button(label + (manager.workIntervalSeconds == mins * 60 ? " ✓" : "")) {
                            manager.setWorkInterval(seconds: mins * 60)
                        }
                    }
                    Divider()
                    Button("10s Demo" + (manager.workIntervalSeconds == 10 ? " ✓" : "")) {
                        manager.setWorkInterval(seconds: 10)
                    }
                }

                dropdownRow(
                    title: "Break Duration",
                    currentValue: "\(manager.breakDurationSeconds) sec"
                ) {
                    ForEach([20, 25, 30], id: \.self) { secs in
                        Button("\(secs) sec" + (manager.breakDurationSeconds == secs ? " ✓" : "")) {
                            manager.setBreakDuration(seconds: secs)
                        }
                    }
                }

                dropdownRow(
                    title: "Menu Bar Icon",
                    currentValue: manager.menuBarIconStyle.label
                ) {
                    ForEach(MenuBarIconStyle.allCases, id: \.self) { style in
                        Button(style.label + (manager.menuBarIconStyle == style ? " ✓" : "")) {
                            manager.menuBarIconStyle = style
                        }
                    }
                }
            }

            Divider()

            // Apple Control Center style sub-page drill-in (zero popover resize glitch)
            let isAdvHovered = manager.hoveredMenuRow == "advanced"
            Button(action: {
                manager.hoveredMenuRow = nil
                manager.isAdvancedExpanded = true
            }) {
                HStack {
                    Text("Advanced")
                        .font(.system(size: 13))
                        .foregroundStyle(isAdvHovered ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(isAdvHovered ? AnyShapeStyle(Color.white.opacity(0.85)) : AnyShapeStyle(.tertiary))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isAdvHovered ? Color.accentColor : Color.clear)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                manager.hoveredMenuRow = hovering ? "advanced" : (manager.hoveredMenuRow == "advanced" ? nil : manager.hoveredMenuRow)
            }

            Divider()

            // Quit with native macOS hover highlight
            menuActionRow(id: "quit", title: "Quit LookAway", shortcut: "⌘Q") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    // MARK: - Advanced Sub-Page (Control Center Pattern)
    private var advancedPage: some View {
        VStack(alignment: .leading, spacing: 10) {
            let isBackHovered = manager.hoveredMenuRow == "back"
            Button(action: {
                manager.hoveredMenuRow = nil
                manager.isAdvancedExpanded = false
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(isBackHovered ? AnyShapeStyle(Color.white.opacity(0.9)) : AnyShapeStyle(.secondary))
                    Text("Advanced")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isBackHovered ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isBackHovered ? Color.accentColor : Color.clear)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                manager.hoveredMenuRow = hovering ? "back" : (manager.hoveredMenuRow == "back" ? nil : manager.hoveredMenuRow)
            }

            Divider()

            VStack(spacing: 10) {
                if manager.menuBarIconStyle != .none {
                    toggleRow("Show Countdown", isOn: $manager.showMenuBarCountdown)
                }
                toggleRow("Blink Pacing Beeps (20×)", isOn: $manager.blinkBeepEnabled)
                toggleRow("Start Chime", isOn: $manager.soundEnabled)
                toggleRow("Launch at Login", isOn: $manager.launchAtLogin)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
        }
    }

    private var workIntervalShortLabel: String {
        if manager.workIntervalSeconds == 10 { return "10s Demo" }
        let mins = manager.workIntervalSeconds / 60
        return mins == 60 ? "1 hour" : "\(mins) min"
    }

    @ViewBuilder
    private func dropdownRow<MenuContent: View>(
        title: String,
        currentValue: String,
        @ViewBuilder content: () -> MenuContent
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.primary)
            Spacer()
            Menu {
                content()
            } label: {
                HStack(spacing: 4) {
                    Text(currentValue)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8)
                .frame(width: dropdownWidth, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Color.primary.opacity(0.10), lineWidth: 0.5)
                )
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 6)
    }

    @ViewBuilder
    private func menuActionRow(id: String, title: String, shortcut: String, action: @escaping () -> Void) -> some View {
        let isHovered = manager.hoveredMenuRow == id
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(isHovered ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
                Spacer()
                Text(shortcut)
                    .font(.system(size: 11.5))
                    .foregroundStyle(isHovered ? AnyShapeStyle(Color.white.opacity(0.82)) : AnyShapeStyle(.tertiary))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovered ? Color.accentColor : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            manager.hoveredMenuRow = hovering ? id : (manager.hoveredMenuRow == id ? nil : manager.hoveredMenuRow)
        }
    }

    @ViewBuilder
    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12.5))
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
    }

    @ViewBuilder
    private func styleCard(style: NotificationStyle, title: String) -> some View {
        let isSelected = manager.notificationStyle == style

        Button(action: {
            withAnimation(.easeInOut(duration: 0.16)) {
                manager.notificationStyle = style
            }
        }) {
            VStack(spacing: 5) {
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.25, green: 0.31, blue: 0.48),
                                    Color(red: 0.44, green: 0.37, blue: 0.52)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    switch style {
                    case .compactPill:
                        VStack(spacing: 5) {
                            UnevenRoundedRectangle(
                                topLeadingRadius: 0,
                                bottomLeadingRadius: 3,
                                bottomTrailingRadius: 3,
                                topTrailingRadius: 0
                            )
                            .fill(Color.black)
                            .frame(width: 24, height: 5)

                            HStack(spacing: 3) {
                                Circle()
                                    .fill(Color.cyan)
                                    .frame(width: 6, height: 6)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.black.opacity(0.45))
                                    .frame(width: 18, height: 3.5)
                            }
                            .padding(.horizontal, 5)
                            .frame(width: 44, height: 12)
                            .background(Color.white.opacity(0.85))
                            .clipShape(Capsule())
                        }

                    case .largePill:
                        VStack(spacing: 5) {
                            UnevenRoundedRectangle(
                                topLeadingRadius: 0,
                                bottomLeadingRadius: 3,
                                bottomTrailingRadius: 3,
                                topTrailingRadius: 0
                            )
                            .fill(Color.black)
                            .frame(width: 24, height: 5)

                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.cyan)
                                    .frame(width: 8, height: 8)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.black.opacity(0.5))
                                    .frame(width: 24, height: 4.5)
                            }
                            .padding(.horizontal, 6)
                            .frame(width: 56, height: 16)
                            .background(Color.white.opacity(0.88))
                            .clipShape(Capsule())
                        }

                    case .notch:
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 8,
                            bottomTrailingRadius: 8,
                            topTrailingRadius: 0
                        )
                        .fill(Color.black.opacity(0.84))
                        .overlay(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 0,
                                bottomLeadingRadius: 8,
                                bottomTrailingRadius: 8,
                                topTrailingRadius: 0
                            )
                            .stroke(Color.white.opacity(0.24), lineWidth: 0.75)
                            .padding(.top, -1)
                        )
                        .overlay(alignment: .bottom) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.cyan)
                                    .frame(width: 7, height: 7)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white.opacity(0.75))
                                    .frame(width: 24, height: 3.5)
                            }
                            .padding(.bottom, 5)
                        }
                        .frame(width: 54, height: 22)
                    }
                }
                .frame(height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                Text(title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding(5)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(isSelected ? Color.accentColor : Color.primary.opacity(0.10), lineWidth: isSelected ? 1.5 : 0.75)
            )
        }
        .buttonStyle(.plain)
    }
}
