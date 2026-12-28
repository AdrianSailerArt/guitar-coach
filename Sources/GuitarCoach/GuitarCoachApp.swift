import GuitarCore
import SwiftUI

@main
struct GuitarCoachApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("Gitarrenlehrer", id: "main") {
            ContentView()
                .environment(model)
                .preferredColorScheme(.dark)
                .tint(Color.success)
                .frame(minWidth: 1120, minHeight: 720)
                .task { model.startListening() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1320, height: 860)
    }
}

private struct ContentView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    ProgressLine(value: model.progress)
                    TopBar()
                    if model.microphone != .listening { MicrophoneProblem() }
                    stage.frame(maxWidth: .infinity, maxHeight: .infinity)
                    // Eigene Fläche, damit der Hals in jeder Ansicht sichtbar bleibt.
                    NeckStage().frame(height: max(236, proxy.size.height * 0.36))
                }
            }
            .disabled(model.isMenuOpen)
            .accessibilityHidden(model.isMenuOpen)
            if model.isMenuOpen { LessonMenu().transition(.opacity) }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: model.isMenuOpen)
        .background(Color.bg)
        .ignoresSafeArea()
    }

    @ViewBuilder private var stage: some View {
        if let lesson = model.lesson, !model.isTuning, model.mode == .play {
            PlayPanel(lesson: lesson)
        } else {
            HStack(alignment: .top, spacing: 24) {
                if model.isTuning {
                    if let lesson = model.lesson, model.isLessonFinished {
                        LessonFinished(lesson: lesson, skipped: 0).frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        TunerView()
                    }
                } else if let lesson = model.lesson, let session = model.session {
                    PracticeView(lesson: lesson, session: session)
                }
                CurrentGrip()
            }
            .padding(EdgeInsets(top: 12, leading: 36, bottom: 20, trailing: 28))
        }
    }
}
