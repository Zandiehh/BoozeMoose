import SwiftUI

struct TurnIntroView: View {
    @EnvironmentObject var gameVM: GameViewModel

    @State private var showLabel = false
    @State private var showAvatar = false
    @State private var showName = false
    @State private var showSubtitle = false

    private var gs: GameState { gameVM.gameState }
    private var player: Player? { gs.currentPlayer }
    private var isMe: Bool { gameVM.isMyTurn }

    private var questionTypeLabel: String {
        guard let q = gs.currentQuestion else { return "" }
        switch q.kind {
        case .trivia:          return "Trivia"
        case .drinkingTrivia:  return "Drinking Trivia"
        case .crazyTrivia:     return "Crazy Trivia"
        case .wouldYouRather:  return "Would You Rather"
        case .whoIsLikely:     return "Who Is Most Likely"
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            // "NEXT UP" label
            Text("NEXT UP")
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .tracking(6)
                .foregroundColor(.white.opacity(0.5))
                .scaleEffect(showLabel ? 1 : 0.5)
                .opacity(showLabel ? 1 : 0)

            if let player = player {
                // Avatar with glow
                player.profilePic.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(isMe ? Color.orange : Color.purple, lineWidth: 3)
                    )
                    .shadow(color: (isMe ? Color.orange : Color.purple).opacity(0.6), radius: 20)
                    .scaleEffect(showAvatar ? 1 : 0.3)
                    .opacity(showAvatar ? 1 : 0)
                    .floating()

                // Player name
                VStack(spacing: 6) {
                    Text(isMe ? "Your Turn!" : player.name)
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(isMe ? .orange : .white)
                        .scaleEffect(showName ? 1 : 0.7)
                        .opacity(showName ? 1 : 0)

                    // Player title
                    if let title = gs.title(for: player.id.uuidString) {
                        Text(title.rawValue)
                            .font(.subheadline.italic())
                            .foregroundColor(.purple)
                            .scaleEffect(showName ? 1 : 0.7)
                            .opacity(showName ? 1 : 0)
                    }
                }

                // Question type subtitle
                Text(questionTypeLabel)
                    .font(.caption.bold())
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.4))
                    .scaleEffect(showSubtitle ? 1 : 0.5)
                    .opacity(showSubtitle ? 1 : 0)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                showLabel = true
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.15)) {
                showAvatar = true
            }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7).delay(0.3)) {
                showName = true
            }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.5)) {
                showSubtitle = true
            }
        }
    }
}
