import AppKit
import Combine
import Foundation
import ServiceManagement

enum BreakPhase: Equatable {
    case working
    case onBreak
    case completed
}

enum NotificationStyle: String, CaseIterable {
    case compactPill = "compactPill"
    case largePill = "largePill"
    case notch = "notch"

    var label: String {
        switch self {
        case .compactPill: return "Compact Pill (Default)"
        case .largePill: return "Large Pill"
        case .notch: return "Notch"
        }
    }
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
        case .dot: return "Dot"
        case .none: return "None"
        }
    }
}

@MainActor
final class BreakManager: ObservableObject {
    static let workIntervalPresetsMinutes: [Int] = [10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60]

    @Published var workIntervalSeconds: Int = 20 * 60 {
        didSet {
            UserDefaults.standard.set(workIntervalSeconds, forKey: workIntervalKey)
        }
    }
    @Published var breakDurationSeconds: Int = 25 {
        didSet {
            UserDefaults.standard.set(breakDurationSeconds, forKey: breakDurationKey)
        }
    }
    private(set) var secondsRemaining: Int = 20 * 60
    @Published var menuBarTimeString: String = "20m"
    @Published var menuStatusString: String = "Next break in 20m"
    @Published var breakSecondsRemaining: Int = 25
    @Published var ringProgress: Double = 0.0
    @Published var phase: BreakPhase = .working
    @Published var isPaused: Bool = false
    @Published var soundEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: soundEnabledKey)
        }
    }
    @Published var blinkBeepEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(blinkBeepEnabled, forKey: blinkBeepKey)
        }
    }
    @Published var notificationStyle: NotificationStyle = .compactPill {
        didSet {
            UserDefaults.standard.set(notificationStyle.rawValue, forKey: notificationStyleKey)
            if phase != .working {
                panelController.reposition(manager: self)
            }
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
    @Published var hoveredMenuRow: String? = nil
    @Published var isAdvancedExpanded: Bool = false
    @Published var notchTopInset: CGFloat = 32

    let targetBlinks = 20
    let breathingRoomSeconds = 5

    private var timer: Timer?
    private var blinkTask: Task<Void, Never>?
    private var completionTask: Task<Void, Never>?
    private var showWorkItem: DispatchWorkItem?
    private let panelController = PillPanelController()
    private lazy var startChime: NSSound? = NSSound(named: "Tink")

    private let countKey = "LookAwayPill.breaksCompletedToday"
    private let dateKey = "LookAwayPill.lastBreakDate"
    private let blinkBeepKey = "LookAwayPill.blinkBeepEnabled"
    private let soundEnabledKey = "LookAway.soundEnabled"
    private let workIntervalKey = "LookAway.workIntervalSeconds"
    private let breakDurationKey = "LookAway.breakDurationSeconds"
    private let notificationStyleKey = "LookAway.notificationStyle"
    private let iconStyleKey = "LookAway.menuBarIconStyle"
    private let showCountdownKey = "LookAway.showMenuBarCountdown"
    private let defaultLoginConfiguredKey = "LookAway.hasConfiguredDefaultLaunchAtLogin"

    init() {
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: defaultLoginConfiguredKey) {
            defaults.set(true, forKey: defaultLoginConfiguredKey)
            if SMAppService.mainApp.status != .enabled {
                try? SMAppService.mainApp.register()
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
        if defaults.object(forKey: blinkBeepKey) != nil {
            blinkBeepEnabled = defaults.bool(forKey: blinkBeepKey)
        }
        if defaults.object(forKey: soundEnabledKey) != nil {
            soundEnabled = defaults.bool(forKey: soundEnabledKey)
        }
        let savedWork = defaults.integer(forKey: workIntervalKey)
        if savedWork >= 10 {
            workIntervalSeconds = savedWork
        }
        let savedBreak = defaults.integer(forKey: breakDurationKey)
        if savedBreak >= 10 {
            breakDurationSeconds = savedBreak
        }
        if let savedNotif = defaults.string(forKey: notificationStyleKey),
           let notifStyle = NotificationStyle(rawValue: savedNotif) {
            notificationStyle = notifStyle
        }
        if let savedIcon = defaults.string(forKey: iconStyleKey),
           let iconStyle = MenuBarIconStyle(rawValue: savedIcon) {
            menuBarIconStyle = iconStyle
        }
        if defaults.object(forKey: showCountdownKey) != nil {
            showMenuBarCountdown = defaults.bool(forKey: showCountdownKey)
        }

        loadTodayCount()
        secondsRemaining = workIntervalSeconds
        breakSecondsRemaining = breakDurationSeconds
        refreshTimeStrings()
        observeSleepWake()
        startTimer(highPrecision: false)
    }

    private func observeSleepWake() {
        let nc = NSWorkspace.shared.notificationCenter
        let handleSleep: @Sendable (Notification) -> Void = { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.cancelBreakTasks()
                TonePlayer.shared.stop()
                if self.phase != .working {
                    self.isBannerVisible = false
                    self.panelController.hide(immediately: true)
                    self.phase = .working
                    self.startTimer(highPrecision: false)
                }
            }
        }
        let handleWake: @Sendable (Notification) -> Void = { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.secondsRemaining = self.workIntervalSeconds
                self.refreshTimeStrings()
            }
        }

        nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main, using: handleSleep)
        nc.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main, using: handleSleep)
        nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: handleWake)
        nc.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main, using: handleWake)

        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main,
            using: handleWake
        )
    }

    private func cancelBreakTasks() {
        blinkTask?.cancel()
        blinkTask = nil
        completionTask?.cancel()
        completionTask = nil
        showWorkItem?.cancel()
        showWorkItem = nil
    }

    private func refreshTimeStrings() {
        let shortText: String
        let statusText: String

        if isPaused {
            shortText = "Paused"
            statusText = "Timer Paused"
        } else {
            switch phase {
            case .working:
                if secondsRemaining >= 60 {
                    let mins = (secondsRemaining + 59) / 60
                    shortText = "\(mins)m"
                    statusText = mins == 1 ? "Next break in 1 min" : "Next break in \(mins) min"
                } else {
                    shortText = "\(secondsRemaining)s"
                    statusText = "Next break in \(secondsRemaining)s"
                }
            case .onBreak:
                shortText = "\(breakSecondsRemaining)s"
                statusText = "On break (\(breakSecondsRemaining)s left)"
            case .completed:
                shortText = "Done"
                statusText = "Eyes refreshed!"
            }
        }

        if menuBarTimeString != shortText {
            menuBarTimeString = shortText
        }
        if menuStatusString != statusText {
            menuStatusString = statusText
        }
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

    private func startTimer(highPrecision: Bool) {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        // Coalesce wakeups while working for battery efficiency; exact 1.0s precision during breaks
        newTimer.tolerance = highPrecision ? 0.0 : 0.4
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func tick() {
        guard !isPaused else { return }

        switch phase {
        case .working:
            if secondsRemaining > 1 {
                secondsRemaining -= 1
                refreshTimeStrings()
            } else {
                triggerBreakNow()
            }
        case .onBreak:
            if breakSecondsRemaining > 1 {
                breakSecondsRemaining -= 1
                let elapsed = Double(breakDurationSeconds - breakSecondsRemaining)
                ringProgress = min(1.0, (elapsed + 1.0) / Double(max(1, breakDurationSeconds)))
                refreshTimeStrings()
            } else {
                completeBreak()
            }
        case .completed:
            break
        }
    }

    func triggerBreakNow() {
        cancelBreakTasks()
        isPaused = false
        phase = .onBreak
        breakSecondsRemaining = breakDurationSeconds
        currentPrompt = "Blink 20 times"
        blinksCompleted = 0
        isBreathingRoom = true
        breathPulse = false
        ringProgress = 0.0
        refreshTimeStrings()

        // High-precision timer during the 25s break so ring & blinks stay locked in sync
        startTimer(highPrecision: true)

        if soundEnabled {
            startChime?.stop()
            startChime?.play()
        }

        // Pre-warm audio engine asynchronously during the 5s breathing room (zero lag on Blink 1)
        if blinkBeepEnabled {
            TonePlayer.shared.prepare()
        }

        isBannerVisible = false
        isHoveringBanner = false
        panelController.show(manager: self)

        // Commit initial hidden layout, then launch spring animation cleanly on next display tick
        let workItem = DispatchWorkItem { [weak self] in
            guard let self, self.phase == .onBreak else { return }
            self.isBannerVisible = true
            // Sweep smoothly across the first second toward 1/duration
            self.ringProgress = 1.0 / Double(max(1, self.breakDurationSeconds))
        }
        showWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.016, execute: workItem)

        startBlinkPacing()
    }

    private func startBlinkPacing() {
        blinkTask?.cancel()
        let totalDuration = breakDurationSeconds
        let breathSecs = min(breathingRoomSeconds, max(0, totalDuration - 5))
        let pacingWindow = Double(max(1, totalDuration - breathSecs))
        let interval = pacingWindow / Double(targetBlinks)

        blinkTask = Task { @MainActor [weak self] in
            let clock = ContinuousClock()
            let breakStart = clock.now

            if breathSecs > 0 {
                // Pulsate cleanly once per second (0.5s dim -> 0.5s bright) anchored to monotonic clock
                for step in 0..<(breathSecs * 2) {
                    guard !Task.isCancelled, let self, self.phase == .onBreak else { return }
                    self.breathPulse = (step % 2 == 0)
                    let target = breakStart.advanced(by: .milliseconds(Int64((step + 1) * 500)))
                    try? await clock.sleep(until: target, tolerance: .milliseconds(10))
                }
            }

            guard !Task.isCancelled, let self, self.phase == .onBreak else { return }
            self.breathPulse = false
            self.isBreathingRoom = false

            // Drift-free blink schedule anchored to monotonic breakStart
            let pacingStart = breakStart.advanced(by: .seconds(breathSecs))
            for i in 1...self.targetBlinks {
                guard !Task.isCancelled, self.phase == .onBreak else { return }
                self.blinksCompleted = i
                if self.blinkBeepEnabled {
                    TonePlayer.shared.playBlinkBeep()
                }
                if i < self.targetBlinks {
                    let nextOffsetMs = Int64((Double(i) * interval * 1000.0).rounded())
                    let target = pacingStart.advanced(by: .milliseconds(nextOffsetMs))
                    try? await clock.sleep(until: target, tolerance: .milliseconds(10))
                }
            }
        }
    }

    func snooze(minutes: Int = 5) {
        cancelBreakTasks()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = minutes * 60
        isBannerVisible = false
        panelController.hide()
        startTimer(highPrecision: false)
        refreshTimeStrings()
    }

    func skipBreak() {
        cancelBreakTasks()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = workIntervalSeconds
        isBannerVisible = false
        panelController.hide()
        startTimer(highPrecision: false)
        refreshTimeStrings()
    }

    func togglePause() {
        isPaused.toggle()
        refreshTimeStrings()
    }

    func resetWorkTimer() {
        cancelBreakTasks()
        TonePlayer.shared.stop()
        phase = .working
        secondsRemaining = workIntervalSeconds
        isBannerVisible = false
        panelController.hide()
        startTimer(highPrecision: false)
        refreshTimeStrings()
    }

    func setWorkInterval(seconds: Int) {
        workIntervalSeconds = seconds
        if phase == .working {
            secondsRemaining = seconds
            refreshTimeStrings()
        }
    }

    func setBreakDuration(seconds: Int) {
        breakDurationSeconds = seconds
        if phase == .onBreak {
            breakSecondsRemaining = seconds
            refreshTimeStrings()
        }
    }

    private func completeBreak() {
        cancelBreakTasks()
        ringProgress = 1.0
        phase = .completed
        incrementTodayCount()
        refreshTimeStrings()
        startTimer(highPrecision: false)

        // Allow the final 140ms blink tone tail to finish cleanly before shutting down AVAudioEngine
        completionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            TonePlayer.shared.stop()
            try? await Task.sleep(nanoseconds: 1_550_000_000)
            guard !Task.isCancelled, let self, self.phase == .completed else { return }
            self.isBannerVisible = false
            self.panelController.hide()
            self.phase = .working
            self.secondsRemaining = self.workIntervalSeconds
            self.refreshTimeStrings()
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
