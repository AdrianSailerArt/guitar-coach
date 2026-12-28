import AVFoundation
import GuitarCore

/// Spielt Übungsschritte mit synthetischem Saitenklang vor.
final class ExamplePlayer {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let sampleRate = 44_100.0

    init() {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1))
    }

    /// Dauer in Sekunden, oder nil, wenn die Ausgabe nicht startet.
    func play(_ steps: [PracticeStep]) -> Double? {
        var audio: [Float] = []
        for step in steps {
            switch step {
            case .note(let note):
                audio += Synth.pluck(midi: note.position.midi, sampleRate: sampleRate, duration: steps.count == 1 ? 1.5 : 0.5).map { $0 * 0.7 }
            case .chord(let shape):
                audio += Synth.strum(shape.midis, sampleRate: sampleRate, duration: 1.4)
            }
        }
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(audio.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(audio.count)
        for (index, sample) in audio.enumerated() { channel[index] = max(-1, min(1, sample)) }

        do { try engine.start() } catch { return nil }
        node.stop()
        node.scheduleBuffer(buffer)
        node.play()
        return Double(audio.count) / sampleRate
    }

    func stop() { node.stop() }
}
