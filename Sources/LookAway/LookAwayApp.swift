import SwiftUI

@main
struct LookAwayApp: App {
    @StateObject private var manager = BreakManager()

    var body: some Scene {
        MenuBarExtra {
            VStack(alignment: .leading, spacing: 4) {
                Text(manager.isPaused ? "Timer Paused" : "Next break in \(manager.detailedTimeString)")
                    .font(.headline)
                Text("Breaks today: \(manager.breaksCompletedToday)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)

            Divider()

            Button("Take Break Now") {
                manager.triggerBreakNow()
            }
            .keyboardShortcut("b")

            Button("Snooze 5 Minutes") {
                manager.snooze(minutes: 5)
            }

            Button(manager.isPaused ? "Resume Timer" : "Pause Timer") {
                manager.togglePause()
            }
            .keyboardShortcut("p")

            Button("Reset Timer") {
                manager.resetWorkTimer()
            }

            Divider()

            Menu("Work Interval") {
                Button("15 minutes" + (manager.workIntervalSeconds == 15 * 60 ? " ✓" : "")) {
                    manager.setWorkInterval(seconds: 15 * 60)
                }
                Button("20 minutes (Default)" + (manager.workIntervalSeconds == 20 * 60 ? " ✓" : "")) {
                    manager.setWorkInterval(seconds: 20 * 60)
                }
                Button("30 minutes" + (manager.workIntervalSeconds == 30 * 60 ? " ✓" : "")) {
                    manager.setWorkInterval(seconds: 30 * 60)
                }
                Divider()
                Button("10 seconds (Demo)" + (manager.workIntervalSeconds == 10 ? " ✓" : "")) {
                    manager.setWorkInterval(seconds: 10)
                }
            }

            Menu("Break Duration") {
                Button("20 seconds" + (manager.breakDurationSeconds == 20 ? " ✓" : "")) {
                    manager.setBreakDuration(seconds: 20)
                }
                Button("25 seconds (Default)" + (manager.breakDurationSeconds == 25 ? " ✓" : "")) {
                    manager.setBreakDuration(seconds: 25)
                }
                Button("30 seconds" + (manager.breakDurationSeconds == 30 ? " ✓" : "")) {
                    manager.setBreakDuration(seconds: 30)
                }
            }

            Menu("Menu Bar Icon") {
                ForEach(MenuBarIconStyle.allCases, id: \.self) { style in
                    Button(style.label + (manager.menuBarIconStyle == style ? " ✓" : "")) {
                        manager.menuBarIconStyle = style
                    }
                }
                Divider()
                Toggle("Show Countdown", isOn: $manager.showMenuBarCountdown)
            }

            Toggle("Blink Pacing Beeps (20×)", isOn: $manager.blinkBeepEnabled)
            Toggle("Start Chime", isOn: $manager.soundEnabled)
            Toggle("Launch at Login", isOn: $manager.launchAtLogin)

            Divider()

            Button("Quit LookAway") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            HStack(spacing: 4) {
                if manager.menuBarIconStyle != .none {
                    Image(systemName: manager.isPaused && manager.menuBarIconStyle == .eye ? "eye.slash" : manager.menuBarIconStyle.rawValue)
                }
                if manager.showMenuBarCountdown || manager.menuBarIconStyle == .none {
                    Text(manager.menuBarTimeString)
                        .monospacedDigit()
                }
            }
        }
    }
}
