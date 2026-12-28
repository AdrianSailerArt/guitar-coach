import AVFoundation
import GuitarCore

/// Spielt Übungsschritte mit synthetischem Saitenklang vor.
final class ExamplePlayer {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private static let sampleRate = 44_100.0

    init() {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1))
    }

    /// Im echten Rhythmus. Jeder Klang endet kurz nach dem nächsten Anschlag.
    static func render(_ steps: [TimedStep], tempo: Double) -> [Float] {
        guard let first = steps.first, let last = steps.last else { return [] }
        let seconds = 60 / tempo
        let tail = 1.5
        var audio = [Float](repeating: 0, count: Int(((last.start - first.start) * seconds + tail) * sampleRate))
        for (index, item) in steps.enumerated() {
            if Task.isCancelled { return [] }
            let gap = index + 1 < steps.count ? (steps[index + 1].start - item.start) * seconds : tail
            let length = min(gap + 0.03, max(item.beats * seconds, 0.2), 4)
            let midis = item.step.positions.map(\.midi)
            let sound = midis.count == 1 ? Synth.pluck(midi: midis[0], sampleRate: sampleRate, duration: length).map { $0 * 0.7 }
                : Synth.strum(midis, sampleRate: sampleRate, duration: length)
            let begin = Int((item.start - first.start) * seconds * sampleRate)
            let fade = Int(0.03 * sampleRate)
            for (offset, sample) in sound.enumerated() where begin + offset < audio.count {
                audio[begin + offset] += sample * min(1, Float(sound.count - offset) / Float(fade))
            }
        }
        return audio
    }

    /// Dauer in Sekunden, oder nil, wenn die Ausgabe nicht startet.
    func play(_ audio: [Float]) -> Double? {
        guard !audio.isEmpty, let format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(audio.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(audio.count)
        for (index, sample) in audio.enumerated() { channel[index] = max(-1, min(1, sample)) }

        do { try engine.start() } catch { return nil }
        node.stop()
        node.scheduleBuffer(buffer)
        node.play()
        return Double(audio.count) / Self.sampleRate
    }

    func stop() { node.stop() }
}
