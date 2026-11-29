import AVFoundation
import Foundation

final class TonePlayer {
    static let shared = TonePlayer()

    private let queue = DispatchQueue(label: "com.siddharthkumar.LookAway.audio", qos: .userInteractive)
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var blinkBuffer: AVAudioPCMBuffer?
    private var isConfigured = false

    private init() {
        let sampleRate: Double = 44_100
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        self.blinkBuffer = makeSoftBeepBuffer(frequency: 220.0, duration: 0.14, amplitude: 0.08, sampleRate: sampleRate)

        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: nil
        ) { [weak self] _ in
            self?.queue.async {
                self?.isConfigured = false
            }
        }
    }

    /// Pre-warms CoreAudio off the main thread (e.g. during the 5s breathing room)
    /// so Blink 1 fires with zero UI hitch or audio startup latency.
    func prepare() {
        queue.async { [weak self] in
            self?.ensureRunningLocked()
        }
    }

    func playBlinkBeep() {
        queue.async { [weak self] in
            guard let self, let buffer = self.blinkBuffer else { return }
            guard self.ensureRunningLocked() else { return }
            self.player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.player.isPlaying {
                self.player.stop()
            }
            if self.engine.isRunning {
                self.engine.stop()
            }
        }
    }

    @discardableResult
    private func ensureRunningLocked() -> Bool {
        if !isConfigured {
            engine.stop()
            if player.engine == nil {
                engine.attach(player)
            }
            engine.connect(player, to: engine.mainMixerNode, format: format)
            engine.prepare()
            isConfigured = true
        }
        do {
            if !engine.isRunning {
                try engine.start()
            }
            if !player.isPlaying {
                player.play()
            }
            return true
        } catch {
            isConfigured = false
            return false
        }
    }

    private func makeSoftBeepBuffer(frequency: Double, duration: Double, amplitude: Float, sampleRate: Double) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }
        buffer.frameLength = frameCount
        guard let channelData = buffer.floatChannelData?[0] else {
            return nil
        }

        let total = Int(frameCount)
        for i in 0..<total {
            let t = Double(i) / sampleRate
            let progress = Double(i) / Double(total)
            // Smooth Hann window eliminates start/end clicks
            let envelope = Float(0.5 * (1.0 - cos(2.0 * .pi * progress)))
            channelData[i] = Float(sin(2.0 * .pi * frequency * t)) * amplitude * envelope
        }
        return buffer
    }
}
