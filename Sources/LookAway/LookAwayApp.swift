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

    private let pickerWidth: CGFloat = 88

    var body: some View {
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

            // Uniform-Width Right-Aligned Pop-Up Pickers
            VStack(spacing: 7) {
                HStack {
                    Text("Work Interval")
                        .font(.system(size: 12.5))
                    Spacer()
                    Picker("", selection: Binding(
                        get: { manager.workIntervalSeconds },
                        set: { manager.setWorkInterval(seconds: $0) }
                    )) {
                        ForEach(BreakManager.workIntervalPresetsMinutes, id: \.self) { mins in
                            Text(mins == 60 ? "1 hour" : "\(mins) min").tag(mins * 60)
                        }
                        Divider()
                        Text("10s Demo").tag(10)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    .frame(width: pickerWidth)
                }
                .padding(.horizontal, 4)

                HStack {
                    Text("Break Duration")
                        .font(.system(size: 12.5))
                    Spacer()
                    Picker("", selection: Binding(
                        get: { manager.breakDurationSeconds },
                        set: { manager.setBreakDuration(seconds: $0) }
                    )) {
                        Text("20 sec").tag(20)
                        Text("25 sec").tag(25)
                        Text("30 sec").tag(30)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    .frame(width: pickerWidth)
                }
                .padding(.horizontal, 4)

                HStack {
                    Text("Menu Bar Icon")
                        .font(.system(size: 12.5))
                    Spacer()
                    Picker("", selection: $manager.menuBarIconStyle) {
                        ForEach(MenuBarIconStyle.allCases, id: \.self) { style in
                            Text(style.label).tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    .frame(width: pickerWidth)
                }
                .padding(.horizontal, 4)
            }

            Divider()

            // Collapsible Advanced Section
            VStack(alignment: .leading, spacing: 8) {
                let isHovered = manager.hoveredMenuRow == "advanced"
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        manager.isAdvancedExpanded.toggle()
                    }
                }) {
                    HStack {
                        Text("Advanced")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(isHovered ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(isHovered ? AnyShapeStyle(Color.white.opacity(0.85)) : AnyShapeStyle(.secondary))
                            .rotationEffect(.degrees(manager.isAdvancedExpanded ? 90 : 0))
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
                    manager.hoveredMenuRow = hovering ? "advanced" : (manager.hoveredMenuRow == "advanced" ? nil : manager.hoveredMenuRow)
                }

                if manager.isAdvancedExpanded {
                    VStack(spacing: 8) {
                        if manager.menuBarIconStyle != .none {
                            toggleRow("Show Countdown", isOn: $manager.showMenuBarCountdown)
                        }
                        toggleRow("Blink Pacing Beeps (20×)", isOn: $manager.blinkBeepEnabled)
                        toggleRow("Start Chime", isOn: $manager.soundEnabled)
                        toggleRow("Launch at Login", isOn: $manager.launchAtLogin)
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            }

            Divider()

            // Quit with native macOS hover highlight
            menuActionRow(id: "quit", title: "Quit LookAway", shortcut: "⌘Q") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(11)
        .frame(width: 276)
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
