import SwiftUI

struct ReactionTestView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var phase: ReactionPhase = .waiting
    @State private var startTime: Date? = nil
    @State private var reactionTime: Double? = nil
    @State private var delayTask: Task<Void, Never>? = nil
    @State private var greenPulse = false
    @State private var submitted = false

    enum ReactionPhase {
        case waiting    // instructions
        case countdown  // "Get ready..."
        case red        // waiting for green
        case green      // tap now!
        case done       // result shown
        case early      // tapped too early
    }

    var body: some View {
        VStack(spacing: 30) {
            switch phase {
            case .waiting:
                waitingContent

            case .countdown:
                VStack(spacing: 14) {
                    Image(systemName: "timer")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(.green)
                    Text("Get ready...")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Tap only when the circle turns green.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.62))
                }
                .onAppear { startSequence() }

            case .red:
                Button(action: earlyTap) {
                    Circle()
                        .fill(
                            RadialGradient(colors: [.red, .red.opacity(0.55)],
                                           center: .topLeading,
                                           startRadius: 10,
                                           endRadius: 110)
                        )
                        .frame(width: 218, height: 218)
                        .overlay(
                            Text("Wait...")
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundColor(.white)
                        )
                        .shadow(color: Color.red.opacity(0.6), radius: 20)
                }
                .buttonStyle(.plain)

            case .green:
                Button(action: tapped) {
                    Circle()
                        .fill(
                            RadialGradient(colors: [.green, .mint.opacity(0.75)],
                                           center: .topLeading,
                                           startRadius: 8,
                                           endRadius: 115)
                        )
                        .frame(width: 226, height: 226)
                        .overlay(
                            Text("TAP!")
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundColor(.white)
                        )
                        .shadow(color: Color.green.opacity(0.6), radius: greenPulse ? 40 : 20)
                        .scaleEffect(greenPulse ? 1.06 : 1.0)
                }
                .buttonStyle(.plain)
                .onAppear {
                    SoundManager.shared.reactionGo()
                    SoundManager.shared.hapticSuccess()
                    withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                        greenPulse = true
                    }
                }

            case .early:
                VStack(spacing: 16) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.red)
                    Text("TOO EARLY!")
                        .font(.system(size: 32, weight: .heavy))
                        .foregroundColor(.red)
                    Text("You get the worst penalty.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                }
                .onAppear { submitScore(99999) }

            case .done:
                if let rt = reactionTime {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        Text("\(Int(rt))ms")
                            .font(.system(size: 52, weight: .heavy, design: .rounded))
                            .foregroundColor(.green)
                        Text("Reaction time")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .onAppear { submitScore(rt) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDisappear { delayTask?.cancel() }
    }

    private var waitingContent: some View {
        VStack(spacing: 20) {
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .pulseGlow(color: .green, radius: 18)

            Button {
                phase = .countdown
            } label: {
                Text("I'm Ready!")
                    .font(.title3.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)
                    .background(Color.green.opacity(0.8))
                    .clipShape(Capsule())
            }
        }
    }

    private func startSequence() {
        delayTask?.cancel()
        delayTask = Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            await MainActor.run { phase = .red }
            let delay = Double.random(in: 2...8)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            await MainActor.run {
                phase = .green
                startTime = Date()
            }
            // Auto-submit if no tap within 5s
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            await MainActor.run {
                if phase == .green {
                    reactionTime = 5000
                    phase = .done
                }
            }
        }
    }

    private func tapped() {
        guard phase == .green, let start = startTime else { return }
        let ms = Date().timeIntervalSince(start) * 1000
        reactionTime = ms
        greenPulse = false
        phase = .done
        delayTask?.cancel()
    }

    private func earlyTap() {
        guard phase == .red else { return }
        phase = .early
        delayTask?.cancel()
    }

    private func submitScore(_ score: Double) {
        guard !submitted else { return }
        submitted = true
        gameVM.submitMiniGameScore(score)
    }
}
