import ManorCore
import SwiftUI

struct GameScreen: View {
    @StateObject private var controller: GameController
    @ObservedObject private var settings: AppSettings
    let onPlayAgain: () -> Void
    let onQuit: () -> Void

    init(settings: AppSettings, onPlayAgain: @escaping () -> Void, onQuit: @escaping () -> Void) {
        _controller = StateObject(wrappedValue: GameController(settings: settings))
        self.settings = settings
        self.onPlayAgain = onPlayAgain
        self.onQuit = onQuit
    }

    private var isActive: Bool { controller.phase == .playing || controller.phase == .intro }

    var body: some View {
        ZStack {
            GameSurface(controller: controller, isActive: isActive)
                .ignoresSafeArea()

            if settings.captions && !controller.caption.isEmpty && isActive {
                VStack {
                    Spacer()
                    Text(controller.caption)
                        .font(.callout.weight(.medium))
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(12)
                        .frame(maxWidth: 600)
                        .background(Color.black, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.25)))
                        .padding()
                        .accessibilityHidden(true) // already spoken
                }
                .allowsHitTesting(false)
            }

            if controller.phase == .intro {
                VStack {
                    HStack {
                        Spacer()
                        Button("Skip intro") { controller.handle(.interact) }
                            .buttonStyle(.bordered)
                            .padding()
                    }
                    Spacer()
                }
            }

            if controller.phase == .paused {
                PauseMenu(controller: controller, onQuit: quit)
            }

            if case let .ended(outcome) = controller.phase {
                EndView(outcome: outcome, onPlayAgain: {
                    controller.stop()
                    onPlayAgain()
                }, onQuit: quit)
            }
        }
        .background(Color.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { controller.start() }
        .onDisappear { controller.stop() }
    }

    private func quit() {
        controller.stop()
        onQuit()
    }
}

private struct PauseMenu: View {
    @ObservedObject var controller: GameController
    let onQuit: () -> Void
    @State private var showHelp = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Paused").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Button("Resume") { controller.resume() }
                .buttonStyle(.borderedProminent)
            Button("How to Play") { showHelp = true }
                .buttonStyle(.bordered)
            Button("Quit to Menu", role: .destructive, action: onQuit)
                .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .padding(32)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityAction(.escape) { controller.resume() }
        .sheet(isPresented: $showHelp) {
            NavigationStack {
                HowToPlayView()
                    .toolbar { Button("Done") { showHelp = false } }
            }
        }
    }
}

private struct EndView: View {
    let outcome: Outcome
    let onPlayAgain: () -> Void
    let onQuit: () -> Void

    private var title: String {
        switch outcome {
        case .rescued: return "You both got out"
        case .escaped: return "You escaped"
        case .caught: return "Caught"
        }
    }

    private var message: String {
        switch outcome {
        case .rescued:
            return "You and your friend walked out of Hollow Manor together, into the rain. Behind you, the Host is still calling."
        case .escaped:
            return "You made it out of Hollow Manor. But your friend is still locked in the attic. Next time, find the attic key upstairs."
        case .caught:
            return "You ran out of days. The Host is setting another place at the table."
        }
    }

    var body: some View {
        VStack(spacing: 18) {
            Text(title)
                .font(.system(.largeTitle, design: .serif).bold())
                .foregroundStyle(outcome == .caught ? Color.red : Color.white)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Play Again", action: onPlayAgain)
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.55, green: 0.1, blue: 0.12))
            Button("Main Menu", action: onQuit)
                .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .padding(32)
        .frame(maxWidth: 500)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding()
    }
}
