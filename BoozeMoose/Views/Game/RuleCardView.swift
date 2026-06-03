import SwiftUI

struct RuleCardView: View {
    @EnvironmentObject var gameVM: GameViewModel

    @State private var cardScale: CGFloat = 0.6
    @State private var cardOpacity: Double = 0
    @State private var shimmer = false

    private var rule: String { gameVM.gameState.activeRule ?? "" }
    private var roundsLeft: Int { gameVM.gameState.activeRuleRoundsLeft }

    var body: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()

            // Background pulse ring
            Circle()
                .stroke(Color.purple.opacity(0.25), lineWidth: 60)
                .scaleEffect(shimmer ? 1.6 : 1.0)
                .opacity(shimmer ? 0 : 0.6)
                .animation(.easeOut(duration: 2.0).repeatForever(autoreverses: false), value: shimmer)
                .frame(width: 200, height: 200)

            VStack(spacing: 28) {
                // Icon + header
                VStack(spacing: 10) {
                    Text("🃏")
                        .font(.system(size: 64))

                    Text("NEW RULE!")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.purple, .pink],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                }

                // Rule card
                VStack(spacing: 16) {
                    Text(rule)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)

                    Divider()
                        .background(Color.white.opacity(0.2))

                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .font(.caption)
                            .foregroundColor(.purple.opacity(0.8))
                        Text("Active for \(roundsLeft) round\(roundsLeft == 1 ? "" : "s")")
                            .font(.caption.bold())
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.07))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(
                                    LinearGradient(colors: [.purple, .pink],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    lineWidth: 2
                                )
                        )
                )
                .padding(.horizontal, 30)

                Text("Breaking the rule = drink!")
                    .font(.footnote.bold())
                    .foregroundColor(.pink.opacity(0.8))
            }
            .scaleEffect(cardScale)
            .opacity(cardOpacity)
        }
        .onAppear {
            shimmer = true
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                cardScale = 1.0
                cardOpacity = 1.0
            }
            SoundManager.shared.hapticWarning()
        }
    }
}
