import SwiftUI

struct TurnView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var selectedIndex: Int? = nil
    @State private var submitted = false
    @State private var questionTimeLeft: Int = 25
    @State private var questionTimer: Timer? = nil
    @State private var questionVisible = false
    @State private var turnPulse = false

    private var gs: GameState { gameVM.gameState }
    private var question: CurrentQuestion? { gs.currentQuestion }
    private var currentPlayer: Player? { gs.currentPlayer }
    private var isMyTurn: Bool { gameVM.isMyTurn }

    var body: some View {
        VStack(spacing: 0) {
            // Header bar
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Round \(gs.currentRound) of \(gs.totalRounds)")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                    if gs.gulpMultiplier > 1 {
                        Text("🔥 \(gs.gulpMultiplier)× GULPS ACTIVE")
                            .font(.caption.bold())
                            .foregroundColor(.orange)
                    }
                }
                Spacer()
                HStack(spacing: 8) {
                    Text("\(gs.currentGulps) gulp\(gs.currentGulps == 1 ? "" : "s") on the line")
                        .font(.caption.bold())
                        .foregroundColor(.yellow)
                        .padding(6)
                        .background(Color.yellow.opacity(0.15))
                        .clipShape(Capsule())

                    // Countdown ring — only visible on your turn
                    if isMyTurn && !submitted {
                        QuestionTimerRing(timeLeft: questionTimeLeft, total: 25)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 16)

            // Current player indicator
            if let player = currentPlayer {
                HStack(spacing: 10) {
                    player.profilePic.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                        .overlay(
                            Circle().stroke(
                                isMyTurn ? Color.orange : Color.white.opacity(0.4),
                                lineWidth: isMyTurn ? 3 : 1.5
                            )
                            .scaleEffect(isMyTurn && turnPulse ? 1.22 : 1.0)
                            .animation(
                                isMyTurn ? .easeInOut(duration: 0.8).repeatForever(autoreverses: true) : .default,
                                value: turnPulse
                            )
                        )
                        .modifier(ConditionalFloat(active: isMyTurn))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(isMyTurn ? "Your Turn!" : "\(player.name)'s Turn")
                            .font(.headline.bold())
                            .foregroundColor(isMyTurn ? .orange : .white.opacity(0.8))

                        if let title = gs.title(for: player.id.uuidString) {
                            Text(title.rawValue)
                                .font(.caption.italic())
                                .foregroundColor(.purple)
                        }
                    }

                    if isMyTurn {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.caption)
                            .foregroundColor(.orange.opacity(0.6))
                            .pulseGlow(color: .orange, radius: 6)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }

            // Question content
            if let q = question {
                ScrollView {
                    VStack(spacing: 20) {
                        // Question label
                        if q.kind == .whoIsLikely {
                            Text("Who is most likely to...")
                                .font(.subheadline.italic())
                                .foregroundColor(.white.opacity(0.6))
                        } else if q.kind == .drinkingTrivia {
                            Label("Drinking Knowledge", systemImage: "cup.and.saucer.fill")
                                .font(.caption.bold())
                                .foregroundColor(.orange)
                        } else if q.kind == .crazyTrivia {
                            Label("Crazy Facts", systemImage: "brain.head.profile")
                                .font(.caption.bold())
                                .foregroundColor(.mint)
                        }

                        // Prompt slides in from top
                        Text(q.prompt)
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .offset(y: questionVisible ? 0 : -20)
                            .opacity(questionVisible ? 1 : 0)

                        // For who-is-likely: show player list
                        if q.kind == .whoIsLikely {
                            ForEach(Array(gs.players.enumerated()), id: \.element.id) { idx, player in
                                PlayerVoteButton(player: player, submitted: submitted) {
                                    guard !submitted, isMyTurn else { return }
                                    submitted = true
                                    questionTimer?.invalidate()
                                    selectedIndex = gs.players.firstIndex(where: { $0.id == player.id })
                                    SoundManager.shared.vote()
                                    gameVM.submitQuizAnswer(answerIndex: selectedIndex ?? 0)
                                }
                                .disabled(!isMyTurn || submitted)
                                .opacity(questionVisible ? 1 : 0)
                                .offset(x: questionVisible ? 0 : 40)
                                .animation(.spring(response: 0.45, dampingFraction: 0.75)
                                    .delay(0.08 + Double(idx) * 0.06), value: questionVisible)
                            }
                            .padding(.horizontal, 20)
                        } else {
                            // Multiple choice answers — staggered spring in
                            ForEach(q.options.indices, id: \.self) { i in
                                AnswerButton(
                                    text: q.options[i],
                                    index: i,
                                    selectedIndex: selectedIndex,
                                    correctIndex: submitted ? q.correctAnswerIndex : nil,
                                    submitted: submitted
                                ) {
                                    guard !submitted, isMyTurn else { return }
                                    submitted = true
                                    questionTimer?.invalidate()
                                    selectedIndex = i
                                    // Immediate audio feedback
                                    if i == q.correctAnswerIndex {
                                        SoundManager.shared.correct()
                                    } else {
                                        SoundManager.shared.wrong()
                                    }
                                    gameVM.submitQuizAnswer(answerIndex: i)
                                }
                                .disabled(!isMyTurn || submitted)
                                .opacity(questionVisible ? 1 : 0)
                                .offset(x: questionVisible ? 0 : 50)
                                .animation(.spring(response: 0.45, dampingFraction: 0.75)
                                    .delay(0.10 + Double(i) * 0.07), value: questionVisible)
                            }
                            .padding(.horizontal, 20)
                        }

                        if !isMyTurn {
                            Text("Watch and wait for your turn...")
                                .font(.footnote)
                                .foregroundColor(.white.opacity(0.4))
                                .italic()
                                .padding(.top, 8)
                        }
                    }
                    .padding(.vertical, 10)
                }
            }

            Spacer()
        }
        .onAppear {
            resetForNewQuestion()
            withAnimation(.easeOut(duration: 0.4).delay(0.05)) {
                questionVisible = true
            }
            if isMyTurn {
                turnPulse = true
                startQuestionTimer()
            }
        }
        .onDisappear {
            questionTimer?.invalidate()
        }
        .onChange(of: gs.currentRound) { _, _ in
            resetForNewQuestion()
            withAnimation(.easeOut(duration: 0.4).delay(0.05)) {
                questionVisible = true
            }
            if isMyTurn {
                turnPulse = true
                startQuestionTimer()
            }
        }
    }

    private func resetForNewQuestion() {
        submitted = false
        selectedIndex = nil
        questionVisible = false
        turnPulse = false
        questionTimer?.invalidate()
    }

    private func startQuestionTimer() {
        questionTimeLeft = 25
        questionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            guard questionTimeLeft > 0 else {
                questionTimer?.invalidate()
                guard !submitted else { return }
                submitted = true
                SoundManager.shared.wrong()
                gameVM.submitQuizAnswer(answerIndex: -1)
                return
            }
            questionTimeLeft -= 1
            if questionTimeLeft <= 5 {
                SoundManager.shared.countdownBeep(isFinal: questionTimeLeft == 0)
                if questionTimeLeft <= 3 {
                    SoundManager.shared.hapticLight()
                }
            }
        }
    }
}

// MARK: - Timer ring

struct QuestionTimerRing: View {
    let timeLeft: Int
    let total: Int

    private var fraction: CGFloat { CGFloat(timeLeft) / CGFloat(total) }
    private var isUrgent: Bool { timeLeft <= 8 }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: 3)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(isUrgent ? Color.red : Color.yellow, lineWidth: 3)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: timeLeft)
            Text("\(timeLeft)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(isUrgent ? .red : .white)
        }
        .frame(width: 36, height: 36)
    }
}

// MARK: - Answer button

struct AnswerButton: View {
    let text: String
    let index: Int
    let selectedIndex: Int?
    let correctIndex: Int?
    let submitted: Bool
    let action: () -> Void

    @State private var shakeOffset: CGFloat = 0

    private var isWrongSelected: Bool {
        guard submitted, let sel = selectedIndex, let cor = correctIndex else { return false }
        return index == sel && index != cor
    }

    private var isCorrectAnswer: Bool {
        guard submitted, let cor = correctIndex else { return false }
        return index == cor
    }

    private var bgColor: Color {
        guard submitted, let selected = selectedIndex else { return Color.white.opacity(0.12) }
        if let correct = correctIndex {
            if index == correct { return Color.green.opacity(0.4) }
            if index == selected { return Color.red.opacity(0.4) }
        }
        return Color.white.opacity(0.12)
    }

    private var borderColor: Color {
        guard submitted, let selected = selectedIndex else { return Color.clear }
        if let correct = correctIndex {
            if index == correct { return .green }
            if index == selected { return .red }
        }
        return Color.clear
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(text)
                    .font(.body)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
                Spacer()
                if submitted, let selected = selectedIndex {
                    if let correct = correctIndex {
                        if index == correct {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                        } else if index == selected {
                            Image(systemName: "xmark.circle.fill").foregroundColor(.red)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(bgColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(borderColor, lineWidth: 2))
            .shadow(color: isCorrectAnswer ? Color.green.opacity(0.45) : .clear,
                    radius: isCorrectAnswer ? 10 : 0)
        }
        .scaleEffect(isCorrectAnswer ? 1.04 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isCorrectAnswer)
        .offset(x: shakeOffset)
        .onChange(of: submitted) { _, isSubmitted in
            if isSubmitted && isWrongSelected { shake() }
        }
    }

    private func shake() {
        let steps: [CGFloat] = [10, -9, 7, -6, 4, -3, 1, 0]
        for (i, offset) in steps.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.055) {
                withAnimation(.easeInOut(duration: 0.055)) { shakeOffset = offset }
            }
        }
    }
}

// MARK: - Player vote button

/// Only applies floating effect when active (avoids animation on other players' turns)
private struct ConditionalFloat: ViewModifier {
    let active: Bool
    @State private var floating = false

    func body(content: Content) -> some View {
        content
            .offset(y: active && floating ? -4 : (active ? 4 : 0))
            .animation(
                active ? .easeInOut(duration: 1.8).repeatForever(autoreverses: true) : .default,
                value: floating
            )
            .onAppear { if active { floating = true } }
            .onChange(of: active) { _, isActive in floating = isActive }
    }
}

struct PlayerVoteButton: View {
    let player: Player
    let submitted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                player.profilePic.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())
                Text(player.name)
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(14)
            .background(Color.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
