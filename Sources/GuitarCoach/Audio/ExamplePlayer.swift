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

    static func render(_ steps: [TimedStep], tempo: Double) -> [Float] {
        ExampleAudio.render(steps, tempo: tempo, sampleRate: sampleRate)
    }

    static func render(_ song: SingAlong, tempo: Double) -> [Float] {
        ExampleAudio.render(song, tempo: tempo, sampleRate: sampleRate)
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
