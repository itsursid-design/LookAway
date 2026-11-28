import AppKit
import Combine
import Foundation
import ServiceManagement

enum BreakPhase: Equatable {
    case working
    case onBreak
    case completed
}

enum MenuBarIconStyle: String, CaseIterable {
    case eye = "eye"
    case cloud = "cloud"
    case sparkles = "sparkles"
    case leaf = "leaf"
    case dot = "circle.fill"
    case none = "none"

    var label: String {
        switch self {
        case .eye: return "Eye"
        case .cloud: return "Cloud"
        case .sparkles: return "Sparkles"
        case .leaf: return "Leaf"
        case .dot: return "Minimal Dot"
        case .none: return "Timer Only (No Icon)"
        }
    }
}

@MainActor
final class BreakManager: ObservableObject {
    @Published var workIntervalSeconds: Int = 20 * 60
    @Published var breakDurationSeconds: Int = 25
    private(set) var secondsRemaining: Int = 20 * 60
    @Published var menuBarTimeString: String = "20m"
    @Published var breakSecondsRemaining: Int = 25
    @Published var phase: BreakPhase = .working
    @Published var isPaused: Bool = false
    @Published var soundEnabled: Bool = true
    @Published var blinkBeepEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(blinkBeepEnabled, forKey: blinkBeepKey)
        }
    }
    @Published var menuBarIconStyle: MenuBarIconStyle = .eye {
        didSet {
            UserDefaults.standard.set(menuBarIconStyle.rawValue, forKey: iconStyleKey)
        }
    }
    @Published var showMenuBarCountdown: Bool = true {
        didSet {
            UserDefaults.standard.set(showMenuBarCountdown, forKey: showCountdownKey)
        }
    }
    @Published var launchAtLogin: Bool = (SMAppService.mainApp.status == .enabled) {
        didSet {
            guard launchAtLogin != oldValue else { return }
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                launchAtLogin = (SMAppService.mainApp.status == .enabled)
            }
        }
    }
    @Published var breaksCompletedToday: Int = 0
    @Published var currentPrompt: String = "Blink 20 times"
    @Published var blinksCompleted: Int = 0
    @Published var isBreathingRoom: Bool = false
    @Published var breathPulse: Bool = false
    @Published var isBannerVisible: Bool = false
    @Published var isHoveringBanner: Bool = false

    let targetBlinks = 20
    let breathingRoomSeconds = 5

    private var timer: Timer?
    private var blinkTask: Task<Void, Never>?
    private let panelController = PillPanelController()

    private let countKey = "LookAwayPill.breaksCompletedToday"
    private let dateKey = "LookAwayPill.lastBreakDate"
    private let blinkBeepKey = "LookAwayPill.blinkBeepEnabled"
    private let iconStyleKey = "LookAway.menuBarIconStyle"
    private let showCountdownKey = "LookAway.showMenuBarCountdown"

    init() {
        if UserDefaults.standard.object(forKey: blinkBeepKey) != nil {
            blinkBeepEnabled = UserDefaults.standard.bool(forKey: blinkBeepKey)
        }
        if let savedStyle = UserDefaults.standard.string(forKey: iconStyleKey),
           let style = MenuBarIconStyle(rawValue: savedStyle) {
            menuBarIconStyle = style
        }
        if UserDefaults.standard.object(forKey: showCountdownKey) != nil {
            showMenuBarCountdown = UserDefaults.standard.bool(forKey: showCountdownKey)
        }
        loadTodayCount()
        secondsRemaining = workIntervalSeconds
        refreshMenuBarTimeString()
        observeSleepWake()
        startTimer()
    }

    private func observeSleepWake() {
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.blinkTask?.cancel()
                TonePlayer.shared.stop()
                if self?.phase != .working {
                    self?.isBannerVisible = false
                    self?.panelController.hide()
                    self?.phase = .working
                }
            }
        }
        nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.secondsRemaining = self.workIntervalSeconds
                self.refreshMenuBarTimeString()
            }
        }
    }

    private func refreshMenuBarTimeString() {
        let next: String
        if isPaused {
            next = "Paused"
        } else {
            switch phase {
            case .working:
                let mins = secondsRemaining / 60
                let secs = secondsRemaining % 60
                next = mins >= 1 ? "\(mins)m" : "\(secs)s"
            case .onBreak:
                next = "\(breakSecondsRemaining)s"
            case .completed:
                next = "Done"
            }
        }
        if menuBarTimeString != next {
            menuBarTimeString = next
        }
    }

    var detailedTimeString: String {
        let mins = secondsRemaining / 60
        let secs = secondsRemaining % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    var breakProgress: Double {
        guard breakDurationSeconds > 0 else { return 1.0 }
        return 1.0 - (Double(breakSecondsRemaining) / Double(breakDurationSeconds))
    }

    var breakSubtitle: String {
        if phase == .completed {
            return "Back to work"
        }
        if isBreathingRoom {
            return "Look away..."
        }
        return "Blink \(blinksCompleted) / \(targetBlinks)"
    }

    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        if let timer {
            timer.tolerance = 0.2
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func tick() {
        guard !isPaused else { return }

        switch phase {
        case .working:
            if secondsRemaining > 1 {
                secondsRemaining -= 1
                refreshMenuBarTimeString()
            } else {
                triggerBreakNow()
            }
        case .onBreak:
            if breakSecondsRemaining > 1 {
                breakSecondsRemaining -= 1
                refreshMenuBarTimeString()
            } else {
                completeBreak()
            }
        case .completed:
            break
        }
    }

    func triggerBreakNow() {
        blinkTask?.cancel()
        isPaused = false
        phase = .onBreak
        breakSecondsRemaining = breakDurationSeconds
        currentPrompt = "Blink 20 times"
        blinksCompleted = 0
        isBreathingRoom = true
        refreshMenuBarTimeString()

        if soundEnabled {
            NSSound(named: "Tink")?.play()
        }

        isBannerVisible = false
        isHoveringBanner = false
        panelController.show(manager: self)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in
            self?.isBannerVisible = true
        }

        startBlinkPacing()
    }

    private func startBlinkPacing() {
        blinkTask?.cancel()
        let totalDuration = breakDurationSeconds
        let breathSecs = min(breathingRoomSeconds, max(0, totalDuration - 5))
        let pacingWindow = Double(max(1, totalDuration - breathSecs))
        let interval = pacingWindow / Double(targetBlinks)

        blinkTask = Task { @MainActor [weak self] in
            if breathSecs > 0 {
                // Pulsate once per second (0.5s dim -> 0.5s bright) during the breathing room
                for _ in 0..<(breathSecs * 2) {
                    guard !Task.isCancelled, let self, self.phase == .onBreak else { return }
                    self.breathPulse.toggle()
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
            }
            guard !Task.isCancelled, let self, self.phase == .onBreak else { return }
            self.breathPulse = false
            self.isBreathingRoom = false

            for i in 1...self.targetBlinks {
                guard !Task.isCancelled, self.phase == .onBreak else { return }
                self.blinksCompleted = i
                if self.blinkBeepEnabled {
                    TonePlayer.shared.playBlinkBeep()
                }
                if i < self.targetBlinks {
                    let nanos = UInt64(interval * 1_000_000_000)
                    try? await Task.sleep(nanoseconds: nanos)
                }
            }
        }
    }

    func snooze(minutes: Int = 5) {
        blinkTask?.cancel()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = minutes * 60
        isBannerVisible = false
        panelController.hide()
        refreshMenuBarTimeString()
    }

    func skipBreak() {
        blinkTask?.cancel()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = workIntervalSeconds
        isBannerVisible = false
        panelController.hide()
        refreshMenuBarTimeString()
    }

    func togglePause() {
        isPaused.toggle()
        refreshMenuBarTimeString()
    }

    func resetWorkTimer() {
        blinkTask?.cancel()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = workIntervalSeconds
        isBannerVisible = false
        panelController.hide()
        refreshMenuBarTimeString()
    }

    func setWorkInterval(seconds: Int) {
        workIntervalSeconds = seconds
        if phase == .working {
            secondsRemaining = seconds
            refreshMenuBarTimeString()
        }
    }

    func setBreakDuration(seconds: Int) {
        breakDurationSeconds = seconds
        if phase == .onBreak {
            breakSecondsRemaining = seconds
            refreshMenuBarTimeString()
        }
    }

    private func completeBreak() {
        blinkTask?.cancel()
        TonePlayer.shared.stop()
        phase = .completed
        incrementTodayCount()
        refreshMenuBarTimeString()

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard self.phase == .completed else { return }
            self.isBannerVisible = false
            self.panelController.hide()
            self.phase = .working
            self.secondsRemaining = self.workIntervalSeconds
            self.refreshMenuBarTimeString()
        }
    }

    private func loadTodayCount() {
        let today = Self.todayString()
        let savedDate = UserDefaults.standard.string(forKey: dateKey)
        if savedDate == today {
            breaksCompletedToday = UserDefaults.standard.integer(forKey: countKey)
        } else {
            breaksCompletedToday = 0
            UserDefaults.standard.set(today, forKey: dateKey)
            UserDefaults.standard.set(0, forKey: countKey)
        }
    }

    private func incrementTodayCount() {
        loadTodayCount()
        breaksCompletedToday += 1
        UserDefaults.standard.set(breaksCompletedToday, forKey: countKey)
        UserDefaults.standard.set(Self.todayString(), forKey: dateKey)
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func todayString() -> String {
        dayFormatter.string(from: Date())
    }
}
