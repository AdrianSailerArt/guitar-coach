import Foundation

/// Rechnet Übungsschritte in Klang um, zum Vorspielen und für Tests.
public enum ExampleAudio {
    /// Im echten Rhythmus. Jeder Klang endet kurz nach dem nächsten Anschlag, gebundene Töne teilen sich einen.
    public static func render(_ steps: [TimedStep], tempo: Double, sampleRate: Double, tail: Double = 1.5) -> [Float] {
        guard let first = steps.first, let last = steps.last else { return [] }
        let seconds = 60 / tempo
        var audio = [Float](repeating: 0, count: Int(((last.start - first.start) * seconds + tail) * sampleRate))
        var index = 0
        while index < steps.count {
            if Task.isCancelled { return [] }
            var end = index + 1
            while end < steps.count, steps[end].step.technique?.isBound == true { end += 1 }
            let voice = Array(steps[index..<end])
            let start = voice[0].start
            let last = voice[voice.count - 1]
            let gap = end < steps.count ? (steps[end].start - start) * seconds : (last.start - start) * seconds + tail
            let length = min(gap + 0.03, (last.start - start) * seconds + max(last.beats * seconds, 0.2), 8)
            let begin = Int((start - first.start) * seconds * sampleRate)
            let fade = Int(0.03 * sampleRate)
            let sound = sound(voice, seconds: seconds, sampleRate: sampleRate, duration: length)
            for (offset, sample) in sound.enumerated() where begin + offset < audio.count {
                audio[begin + offset] += sample * min(1, Float(sound.count - offset) / Float(fade))
            }
            index = end
        }
        return audio
    }

    /// Die Melodie im Vordergrund, darunter die Akkorde.
    public static func render(_ song: SingAlong, tempo: Double, sampleRate: Double) -> [Float] {
        // Der Schlusston darf ausklingen.
        let melody = render(song.melody, tempo: tempo, sampleRate: sampleRate, tail: (song.melody.last?.beats ?? 0) * 60 / tempo + 0.5)
        let chords = render(song.score.steps, tempo: tempo, sampleRate: sampleRate)
        // Bei einem Auftakt setzen die Akkorde später ein.
        let offset = Int((song.score.steps.first?.start ?? 0) * 60 / tempo * sampleRate)
        var audio = melody + [Float](repeating: 0, count: max(0, chords.count + offset - melody.count))
        for (index, sample) in chords.enumerated() { audio[index + offset] += sample * 0.45 }
        return audio
    }

    private static func sound(_ voice: [TimedStep], seconds: Double, sampleRate: Double, duration: Double) -> [Float] {
        guard case .note(let note) = voice[0].step else {
            let midis = voice[0].step.positions.map(\.midi)
            let isUp = if case .strum(_, let strum) = voice[0].step { strum.direction == .up } else { false }
            return midis.count == 1 ? Synth.pluck(midi: midis[0], sampleRate: sampleRate, duration: duration).map { $0 * 0.7 }
                : Synth.strum(isUp ? midis.reversed() : midis, sampleRate: sampleRate, duration: duration)
        }
        if note.technique == .palmMute {
            return Synth.muted(midi: note.midi, sampleRate: sampleRate, duration: duration).map { $0 * 0.7 }
        }
        // Ein Bending ohne Vorgänger beginnt beim gegriffenen Ton.
        var glides = note.isBend ? [Synth.Glide(time: 0.3, semitones: note.midi - note.position.midi, duration: 0.2)] : []
        for item in voice.dropFirst() {
            guard case .note(let next) = item.step else { continue }
            let travel = next.isBend ? 0.2 : next.technique == .slide ? 0.1 : 0
            glides.append(Synth.Glide(time: (item.start - voice[0].start) * seconds - travel,
                                      semitones: next.midi - note.position.midi, duration: travel))
        }
        return Synth.pluck(midi: note.position.midi, glides: glides, sampleRate: sampleRate, duration: duration).map { $0 * 0.7 }
    }
}
