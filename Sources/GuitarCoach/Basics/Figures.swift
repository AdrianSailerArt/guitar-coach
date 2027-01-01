import GuitarCore
import SwiftUI

/// Die Teile der Gitarre, Hals nach rechts.
struct GuitarFigure: View {
    var leftHanded = false

    var body: some View {
        Canvas { context, bounds in
            let sketch = Sketch(context: context, bounds: bounds, size: CGSize(width: 560, height: 300), mirrored: leftHanded)
            sketch.blob([(20, 150), (40, 88), (95, 68), (145, 90), (185, 97), (228, 88), (258, 118), (262, 150),
                         (258, 182), (228, 212), (185, 203), (145, 210), (95, 232), (40, 212)], color: .stringWound)
            sketch.circle(190, 150, 31, color: .neckTop)
            // Hals, Sattel und Kopfplatte
            sketch.blob([(450, 138), (475, 128), (540, 126), (546, 150), (540, 174), (475, 172), (450, 162)], color: .neckFret)
            sketch.line((222, 150), (452, 150), width: 28, color: .neckTop)
            for fret in 0..<10 { sketch.line((250 + CGFloat(fret) * 20, 136), (250 + CGFloat(fret) * 20, 164), width: 2, color: .neckFret) }
            sketch.line((452, 135), (452, 165), width: 5, color: .neckNut)
            sketch.line((90, 128), (90, 172), width: 11, color: .neckTop)
            for string in 0..<6 {
                let y = 140 + CGFloat(string) * 4
                sketch.line((90, y), (452, y), width: 0.8 + CGFloat(5 - string) * 0.2, color: .stringPlain)
                let peg = (x: 482 + CGFloat(string % 3) * 22, top: string < 3)
                sketch.line((452, y), (peg.x, peg.top ? 138 : 162), width: 1, color: .stringPlain)
                sketch.line((peg.x, peg.top ? 138 : 162), (peg.x, peg.top ? 116 : 184), width: 4, color: .stringPlain)
                sketch.circle(peg.x, peg.top ? 113 : 187, 6, color: .stringPlain)
            }
            sketch.marker(1, at: (60, 30), pointingTo: (70, 95))
            sketch.marker(2, at: (190, 30), pointingTo: (190, 128))
            sketch.marker(3, at: (90, 270), pointingTo: (90, 168))
            sketch.marker(4, at: (300, 50), pointingTo: (300, 138))
            sketch.marker(5, at: (370, 250), pointingTo: (370, 160))
            sketch.marker(6, at: (452, 60), pointingTo: (452, 137))
            sketch.marker(7, at: (520, 50), pointingTo: (526, 110))
        }
        .aspectRatio(560 / 300, contentMode: .fit)
    }
}

/// Sitzende Haltung von vorn.
struct PostureFigure: View {
    var leftHanded = false

    var body: some View {
        Canvas { context, bounds in
            let sketch = Sketch(context: context, bounds: bounds, size: CGSize(width: 440, height: 430), mirrored: leftHanded)
            let (body, skin) = (Color.neckFret, Color.finger(0))
            // Hocker und Beine
            sketch.line((105, 322), (315, 322), width: 18, color: .stringWound)
            sketch.line((114, 330), (98, 424), width: 9, color: .stringWound)
            sketch.line((306, 330), (322, 424), width: 9, color: .stringWound)
            sketch.limb([(185, 298), (148, 318), (150, 400), (136, 410)], width: 34, color: .fgMuted)
            sketch.limb([(235, 298), (272, 318), (270, 400), (284, 410)], width: 34, color: .fgMuted)
            // Oberkörper und Kopf
            sketch.line((210, 85), (210, 125), width: 22, color: skin)
            sketch.blob([(162, 125), (210, 112), (258, 125), (256, 200), (246, 300), (174, 300), (164, 200)], color: body)
            sketch.circle(210, 62, 31, color: skin, outline: true)
            // Arm der Greifhand liegt hinter dem Hals
            sketch.limb([(254, 138), (306, 222), (330, 190)], width: 25, color: body)
            sketch.circle(333, 184, 14, color: skin, outline: true)
            // Gitarre, leicht ansteigend
            sketch.blob([(104, 262), (114, 222), (150, 208), (182, 216), (214, 200), (240, 212), (246, 236),
                         (232, 258), (200, 266), (182, 292), (142, 304), (112, 290)], color: .stringWound, outline: .bg)
            sketch.circle(198, 236, 15, color: .neckTop)
            sketch.line((222, 227), (368, 172), width: 15, color: .neckTop)
            sketch.line((366, 173), (398, 161), width: 22, color: .stringWound)
            for offset in [-3.0, 0, 3] as [CGFloat] { sketch.line((140, 259 + offset), (368, 172 + offset), width: 1, color: .stringPlain) }
            // Finger der Greifhand vor dem Hals
            for finger in 0..<3 {
                let x = 322 + CGFloat(finger) * 10
                sketch.line((x, 180 - CGFloat(finger) * 3), (x + 2, 196 - CGFloat(finger) * 3), width: 7, color: skin, dash: [0.1, 0])
            }
            // Schlagarm liegt auf dem Korpus
            sketch.limb([(166, 138), (108, 214), (176, 240)], width: 25, color: body)
            sketch.circle(186, 243, 14, color: skin, outline: true)
            sketch.marker(1, at: (60, 120), pointingTo: (168, 165))
            sketch.marker(2, at: (48, 300), pointingTo: (130, 288))
            sketch.marker(3, at: (48, 215), pointingTo: (106, 216))
            sketch.marker(4, at: (400, 110), pointingTo: (384, 158))
            sketch.marker(5, at: (385, 250), pointingTo: (336, 196))
        }
        .aspectRatio(440 / 430, contentMode: .fit)
    }
}

/// Plektrum zwischen Daumen und Zeigefinger, darunter die Saiten.
struct PickFigure: View {
    var leftHanded = false

    var body: some View {
        Canvas { context, bounds in
            let sketch = Sketch(context: context, bounds: bounds, size: CGSize(width: 440, height: 360), mirrored: leftHanded)
            let skin = Color.finger(0)
            for string in 0..<6 {
                sketch.line((20, 236 + CGFloat(string) * 20), (420, 236 + CGFloat(string) * 20), width: 3.6 - CGFloat(string) * 0.5, color: string < 3 ? .stringWound : .stringPlain)
            }
            // Übrige Finger locker eingerollt, dann Zeigefinger, Plektrum und Daumen
            sketch.limb([(480, 130), (340, 100), (290, 122), (286, 146)], width: 48, color: .neckFret, smooth: true)
            sketch.limb([(480, 100), (370, 72), (280, 64), (222, 90), (206, 150)], width: 46, color: skin, smooth: true)
            sketch.blob([(160, 142), (200, 130), (240, 142), (228, 184), (200, 226), (172, 184)], color: .finger(1), outline: .bg)
            sketch.limb([(480, 196), (380, 192), (300, 170), (222, 158)], width: 46, color: skin, smooth: true)
            sketch.blob([(204, 148), (222, 143), (232, 156), (222, 169), (204, 166)], color: .neckNut)
            // Abschlag
            sketch.line((92, 205), (92, 318), width: 4, color: .success)
            sketch.line((92, 320), (78, 300), width: 4, color: .success)
            sketch.line((92, 320), (106, 300), width: 4, color: .success)
            sketch.marker(1, at: (150, 40), pointingTo: (214, 92))
            sketch.marker(2, at: (345, 222), pointingTo: (300, 176))
            sketch.marker(3, at: (140, 205), pointingTo: (194, 212))
            sketch.marker(4, at: (48, 262), pointingTo: (88, 262))
        }
        .aspectRatio(440 / 360, contentMode: .fit)
        // Die Hand läuft absichtlich über den Rand hinaus.
        .clipped()
    }
}

/// Das Griffbild von C-Dur, groß und mit Ziffern.
struct DiagramFigure: View {
    var leftHanded = false

    var body: some View {
        let shape = Chords.shape("C")
        Canvas { context, bounds in
            let sketch = Sketch(context: context, bounds: bounds, size: CGSize(width: 400, height: 400), mirrored: leftHanded)
            let x = { (string: Int) in 100 + CGFloat(string) * 40 }
            for fret in 0...4 { sketch.line((99, 70 + CGFloat(fret) * 72), (301, 70 + CGFloat(fret) * 72), width: fret == 0 ? 8 : 2, color: fret == 0 ? .fg : .fgMuted) }
            for string in 0..<6 {
                sketch.line((x(string), 70), (x(string), 358), width: 4 - CGFloat(string) * 0.5, color: .fgMuted)
                switch shape.frets[string] {
                case nil:
                    sketch.line((x(string) - 8, 38), (x(string) + 8, 54), width: 3, color: .danger)
                    sketch.line((x(string) + 8, 38), (x(string) - 8, 54), width: 3, color: .danger)
                case 0:
                    sketch.circle(x(string), 46, 9, color: .fg)
                    sketch.circle(x(string), 46, 6.5, color: .bg)
                case let fret?:
                    sketch.dot(shape.fingers[string], at: (x(string), 34 + CGFloat(fret) * 72))
                }
            }
            sketch.marker(1, at: (100, 385), pointingTo: (100, 340))
            sketch.marker(2, at: (355, 70), pointingTo: (304, 70))
            sketch.marker(3, at: (355, 140), pointingTo: (275, 112))
            sketch.marker(4, at: (355, 25), pointingTo: (312, 44))
            sketch.marker(5, at: (45, 25), pointingTo: (88, 44))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Zeichnung zu einer Erklärseite.
struct BasicsFigure: View {
    let figure: Basics.Figure
    let leftHanded: Bool

    var body: some View {
        Group {
            switch figure {
            case .guitar: GuitarFigure(leftHanded: leftHanded)
            case .posture: PostureFigure(leftHanded: leftHanded)
            case .pick: PickFigure(leftHanded: leftHanded)
            case .diagram: DiagramFigure(leftHanded: leftHanded)
            }
        }
        // Alles Gezeigte steht daneben als Text.
        .accessibilityHidden(true)
    }
}
