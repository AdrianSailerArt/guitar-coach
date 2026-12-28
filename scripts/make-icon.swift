// Zeichnet das App-Icon: swift scripts/make-icon.swift <Ziel.png>
import AppKit
import SwiftUI

func hex(_ value: UInt32) -> Color {
    Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
}

/// Plektrum mit weichen Ecken, Spitze unten.
struct Pick: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let at = { (x: CGFloat, y: CGFloat) in CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        p.move(to: at(0.5, 0))
        p.addCurve(to: at(0.93, 0.36), control1: at(0.86, 0), control2: at(1.06, 0.08))
        p.addCurve(to: at(0.5, 1), control1: at(0.82, 0.62), control2: at(0.63, 1))
        p.addCurve(to: at(0.07, 0.36), control1: at(0.37, 1), control2: at(0.18, 0.62))
        p.addCurve(to: at(0.5, 0), control1: at(-0.06, 0.08), control2: at(0.14, 0))
        return p
    }
}

/// Eine Saite, die in der Mitte schwingt.
struct Vibration: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            for step in 0...400 {
                let t = Double(step) / 400
                let swell = pow(sin(.pi * t), 4)
                let point = CGPoint(x: r.minX + t * r.width, y: r.midY + sin(t * .pi * 13) * swell * r.height / 2)
                step == 0 ? p.move(to: point) : p.addLine(to: point)
            }
        }
    }
}

struct Icon: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [hex(0x5A3622), hex(0x1C0F0A)], startPoint: .top, endPoint: .bottom)
            ZStack {
                ForEach([-1.0, 1.0], id: \.self) { side in
                    LinearGradient(colors: [hex(0xF1E8D8), hex(0x8F877C)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 16, height: 1300).offset(x: side * 300)
                }
                ForEach([-2, -1, 1, 2], id: \.self) { string in
                    LinearGradient(colors: [hex(0xFFE9BF), hex(0x9C7A45)], startPoint: .top, endPoint: .bottom)
                        .frame(width: 1400, height: 9 + CGFloat(string + 2) * 3)
                        .shadow(color: .black.opacity(0.6), radius: 5, y: 8)
                        .offset(y: CGFloat(string) * 145)
                }
            }
            .rotationEffect(.degrees(-14))
            Pick()
                .fill(LinearGradient(colors: [hex(0xFFC46B), hex(0xFF7E8A), hex(0xA66BFF)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay { Pick().stroke(.white.opacity(0.45), lineWidth: 6) }
                .frame(width: 470, height: 540)
                .shadow(color: .black.opacity(0.55), radius: 34, y: 24)
                .offset(y: 14)
            Vibration()
                .stroke(.white, style: StrokeStyle(lineWidth: 22, lineCap: .round, lineJoin: .round))
                .frame(width: 900, height: 210)
                .shadow(color: hex(0x4A1E5E).opacity(0.7), radius: 10, y: 6)
                .rotationEffect(.degrees(-14))
        }
        .frame(width: 824, height: 824)
        .clipShape(.rect(cornerRadius: 186, style: .continuous))
        .frame(width: 1024, height: 1024)
    }
}

MainActor.assumeIsolated {
    let renderer = ImageRenderer(content: Icon())
    renderer.scale = 1
    guard let image = renderer.cgImage,
          let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { fatalError("Icon nicht gezeichnet") }
    try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
