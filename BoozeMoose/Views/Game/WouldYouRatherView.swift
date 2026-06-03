import SwiftUI

struct WouldYouRatherView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var timeLeft: Int = 30
    @State private var timer: Timer? = nil
    @State private var myVote: Int? = nil
    @State private var timerPulse = false

    private var gs: GameState { gameVM.gameState }
    private var question: CurrentQuestion? { gs.currentQuestion }

    private var totalVotes: Int { gs.wyrVotes.count }

    private var isUrgent: Bool { timeLeft <= 5 }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Round \(gs.currentRound) of \(gs.totalRounds)")
                        .font(.caption).foregroundColor(.white.opacity(0.6))
                    if gs.gulpMultiplier > 1 {
                        Text("🔥 \(gs.gulpMultiplier)× GULPS ACTIVE")
                            .font(.caption.bold()).foregroundColor(.orange)
                    }
                }
                Spacer()
                // Timer ring — pulses red when urgent
                ZStack {
                    Circle().stroke(Color.white.opacity(0.2), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: CGFloat(timeLeft) / 30)
                        .stroke(isUrgent ? Color.red : Color.green, lineWidth: 3)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: timeLeft)
                    Text("\(timeLeft)")
                        .font(.caption.bold())
                        .foregroundColor(isUrgent ? .red : .white)
                }
                .frame(width: 40, height: 40)
                .scaleEffect(isUrgent && timerPulse ? 1.12 : 1.0)
                .animation(
                    isUrgent ? .easeInOut(duration: 0.4).repeatForever(autoreverses: true) : .default,
                    value: timerPulse
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 12)

            Text("Would You Rather...")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.purple, .pink],
                                   startPoint: .leading, endPoint: .trailing)
                )
                .padding(.bottom, 8)

            Text("Minority side drinks \(gs.currentGulps) gulp\(gs.currentGulps == 1 ? "" : "s")!")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.55))
                .padding(.bottom, 20)

            // Two option cards
            if let q = question {
                HStack(spacing: 16) {
                    WYROptionCard(
                        label: "A",
                        text: q.options.indices.contains(0) ? q.options[0] : "",
                        isSelected: myVote == 0,
                        color: .blue
                    ) { vote(0) }
                    .disabled(myVote != nil)
                    .popIn(delay: 0.15)

                    WYROptionCard(
                        label: "B",
                        text: q.options.indices.contains(1) ? q.options[1] : "",
                        isSelected: myVote == 1,
                        color: .purple
                    ) { vote(1) }
                    .disabled(myVote != nil)
                    .popIn(delay: 0.30)
                }
                .padding(.horizontal, 20)
            }

            // Neutral vote counter — shows progress without revealing which side is winning
            HStack(spacing: 6) {
                ForEach(gs.players) { player in
                    let hasVoted = gs.wyrVotes[player.id.uuidString] != nil
                    Circle()
                        .fill(hasVoted ? Color.white : Color.white.opacity(0.2))
                        .frame(width: 8, height: 8)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: hasVoted)
                }
            }
            .padding(.top, 16)

            Text(myVote != nil ? "Voted! Waiting for others..." : "\(totalVotes) of \(gs.players.count) voted")
                .font(.footnote.italic())
                .foregroundColor(.white.opacity(0.5))
                .padding(.top, 4)

            Spacer()
        }
        .onAppear { startTimer() }
        .onDisappear { timer?.invalidate() }
        .onChange(of: gs.phase) { _, _ in timer?.invalidate() }
    }

    private func vote(_ index: Int) {
        guard myVote == nil else { return }
        myVote = index
        timer?.invalidate()
        SoundManager.shared.vote()
        SoundManager.shared.hapticMedium()
        gameVM.submitWYRVote(optionIndex: index)
    }

    private func startTimer() {
        myVote = nil
        timeLeft = 30
        timerPulse = false
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeLeft > 0 {
                timeLeft -= 1
                if timeLeft <= 5 {
                    if !timerPulse { timerPulse = true }
                    SoundManager.shared.countdownBeep(isFinal: timeLeft == 0)
                    SoundManager.shared.hapticLight()
                }
            } else {
                timer?.invalidate()
                if myVote == nil { vote(Int.random(in: 0...1)) }
            }
        }
    }
}

// MARK: - WYR Option Card

struct WYROptionCard: View {
    let label: String
    let text: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(isSelected ? color : color.opacity(0.3))
                        .frame(width: 44, height: 44)
                    Text(label)
                        .font(.title2.bold())
                        .foregroundColor(.white)
                }

                Text(text)
                    .font(.body.bold())
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 200)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? color.opacity(0.35) : Color.white.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(isSelected ? color : Color.clear, lineWidth: 3)
                    )
            )
        }
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: isSelected)
        .shadow(color: isSelected ? color.opacity(0.4) : .clear, radius: isSelected ? 12 : 0)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}
