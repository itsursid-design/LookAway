import AVFoundation
import Foundation

final class TonePlayer {
    static let shared = TonePlayer()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var blinkBuffer: AVAudioPCMBuffer?

    private init() {
        let sampleRate: Double = 44_100
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        self.blinkBuffer = makeSoftBeepBuffer(frequency: 220.0, duration: 0.14, amplitude: 0.08, sampleRate: sampleRate)
    }

    func playBlinkBeep() {
        guard let buffer = blinkBuffer else { return }
        do {
            if !engine.isRunning {
                try engine.start()
            }
            if !player.isPlaying {
                player.play()
            }
            player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        } catch {
            // Silently ignore audio device errors
        }
    }

    func stop() {
        if player.isPlaying {
            player.stop()
        }
        if engine.isRunning {
            engine.stop()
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
            let envelope = Float(0.5 * (1.0 - cos(2.0 * .pi * progress)))
            let sample = Float(sin(2.0 * .pi * frequency * t)) * amplitude * envelope
            channelData[i] = sample
        }
        return buffer
    }
}
