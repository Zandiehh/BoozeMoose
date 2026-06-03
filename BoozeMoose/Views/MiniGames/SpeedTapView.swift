import SwiftUI

struct SpeedTapView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var phase: SpeedPhase = .waiting
    @State private var tapCount: Int = 0
    @State private var timeLeft: Double = 5.0
    @State private var timer: Timer? = nil
    @State private var startedAt: Date? = nil
    @State private var submitted = false
    @State private var tapScale: CGFloat = 1.0
    @State private var tapCountScale: CGFloat = 1.0

    enum SpeedPhase { case waiting, tapping, done }

    var body: some View {
        VStack(spacing: 24) {
            switch phase {
            case .waiting:
                Button {
                    startGame()
                } label: {
                    VStack(spacing: 12) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.pink)
                        Text("TAP TO START!")
                            .font(.title.bold())
                            .foregroundColor(.white)
                        Text("5 seconds")
                            .font(.caption.bold())
                            .foregroundColor(.white.opacity(0.58))
                    }
                    .frame(width: 230, height: 230)
                    .background(
                        Circle()
                            .fill(Color.pink.opacity(0.18))
                            .overlay(Circle().stroke(Color.pink.opacity(0.75), lineWidth: 3))
                    )
                    .shadow(color: .pink.opacity(0.5), radius: 15)
                    .pulseGlow(color: .pink, radius: 20)
                }

            case .tapping:
                VStack(spacing: 20) {
                    // Timer ring
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.2), lineWidth: 8)
                        Circle()
                            .trim(from: 0, to: timeLeft / 5.0)
                            .stroke(Color.pink, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.08), value: timeLeft)
                        Text(String(format: "%.1f", timeLeft))
                            .font(.system(size: 36, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .frame(width: 110, height: 110)

                    // Tap count bounces on each tap
                    Text("\(tapCount)")
                        .font(.system(size: 60, weight: .heavy, design: .rounded))
                        .foregroundColor(.pink)
                        .scaleEffect(tapCountScale)

                    // Giant tap button
                    Button {
                        handleTap()
                    } label: {
                        Circle()
                            .fill(
                                RadialGradient(colors: [.pink, .purple.opacity(0.78)],
                                               center: .topLeading,
                                               startRadius: 10,
                                               endRadius: 110)
                            )
                            .frame(width: 180, height: 180)
                            .overlay(
                                Text("TAP!")
                                    .font(.system(size: 36, weight: .heavy))
                                    .foregroundColor(.white)
                            )
                            .shadow(color: .pink.opacity(0.6), radius: 15)
                            .scaleEffect(tapScale)
                    }
                    .buttonStyle(.plain)
                }

            case .done:
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.pink)
                    Text("\(tapCount) taps!")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                        .foregroundColor(.pink)
                    Text("Score submitted")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
                .onAppear {
                    guard !submitted else { return }
                    submitted = true
                    gameVM.submitMiniGameScore(Double(tapCount))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .onDisappear { timer?.invalidate() }
    }

    private func handleTap() {
        tapCount += 1
        SoundManager.shared.tap()
        SoundManager.shared.hapticLight()

        // Button squish
        withAnimation(.spring(response: 0.08, dampingFraction: 0.4)) { tapScale = 0.88 }
        withAnimation(.spring(response: 0.18, dampingFraction: 0.4).delay(0.06)) { tapScale = 1.0 }

        // Count pop
        withAnimation(.spring(response: 0.1, dampingFraction: 0.4)) { tapCountScale = 1.25 }
        withAnimation(.spring(response: 0.2, dampingFraction: 0.5).delay(0.08)) { tapCountScale = 1.0 }
    }

    private func startGame() {
        tapCount = 0
        timeLeft = 5.0
        submitted = false
        phase = .tapping
        startedAt = Date()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { t in
            DispatchQueue.main.async {
                let elapsed = startedAt.map { Date().timeIntervalSince($0) } ?? 0
                timeLeft = max(0, 5.0 - elapsed)
                if elapsed >= 5.0 {
                    t.invalidate()
                    timeLeft = 0
                    phase = .done
                }
            }
        }
    }
}
