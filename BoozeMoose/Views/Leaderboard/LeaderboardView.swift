import SwiftUI

struct LeaderboardView: View {
    @EnvironmentObject var gameVM: GameViewModel
    let isMidGame: Bool

    private var sorted: [Player] {
        gameVM.gameState.players.sorted { $0.drinksConsumed > $1.drinksConsumed }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0, blue: 0.2),
                                    Color(red: 0.15, green: 0, blue: 0.35)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                if isMidGame {
                    Text("Scoreboard")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .popIn(delay: 0)
                        .padding(.top, 60)
                }

                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, player in
                            LeaderboardRow(player: player, rank: idx + 1,
                                          isMe: player.id == gameVM.myPlayerID,
                                          title: gameVM.gameState.title(for: player.id.uuidString))
                                .staggerIn(index: idx)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                }

                if isMidGame {
                    ReadyGateView()
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                }
            }
        }
    }
}

// MARK: - Ready gate (shown on mid-game scoreboard)

private struct ReadyGateView: View {
    @EnvironmentObject var gameVM: GameViewModel

    private var gs: GameState { gameVM.gameState }
    private var iAmReady: Bool {
        gs.readyForNextIDs.contains(gameVM.myPlayerID.uuidString)
    }
    private var readyCount: Int { gs.readyForNextIDs.count }
    private var totalCount: Int { gs.players.count }

    var body: some View {
        VStack(spacing: 14) {
            // Who's ready indicators
            HStack(spacing: 10) {
                ForEach(gs.players) { player in
                    let isReady = gs.readyForNextIDs.contains(player.id.uuidString)
                    VStack(spacing: 4) {
                        player.profilePic.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 34, height: 34)
                            .clipShape(Circle())
                            .overlay(
                                Circle().stroke(
                                    isReady ? Color.green : Color.white.opacity(0.2),
                                    lineWidth: isReady ? 2.5 : 1
                                )
                            )
                            .opacity(isReady ? 1.0 : 0.45)
                        Image(systemName: isReady ? "checkmark.circle.fill" : "circle")
                            .font(.caption2)
                            .foregroundColor(isReady ? .green : .white.opacity(0.3))
                    }
                }
            }

            Text("\(readyCount) / \(totalCount) ready")
                .font(.caption)
                .foregroundColor(.white.opacity(0.5))

            Button {
                gameVM.submitReady()
            } label: {
                Label(
                    iAmReady ? "Waiting for others..." : "I'm Ready! 🍺",
                    systemImage: iAmReady ? "clock" : "checkmark.circle.fill"
                )
                .font(.title3.bold())
                .foregroundColor(iAmReady ? .white.opacity(0.5) : .black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    iAmReady
                        ? AnyShapeStyle(Color.white.opacity(0.12))
                        : AnyShapeStyle(LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                          ))
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: iAmReady ? .clear : .orange.opacity(0.5), radius: 8)
            }
            .disabled(iAmReady)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: iAmReady)
        }
        .padding(18)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Leaderboard Row

struct LeaderboardRow: View {
    let player: Player
    let rank: Int
    let isMe: Bool
    var title: PlayerTitle? = nil

    private var rankEmoji: String {
        switch rank {
        case 1: return "1st"
        case 2: return "2nd"
        case 3: return "3rd"
        default: return "\(rank)th"
        }
    }

    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return Color(red: 0.8, green: 0.8, blue: 0.8)
        case 3: return Color(red: 0.8, green: 0.5, blue: 0.2)
        default: return .white.opacity(0.6)
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                if rank == 1 {
                    Image(systemName: "crown.fill")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                        .offset(y: -22)
                        .pulseGlow(color: .yellow, radius: 8)
                }
                Text(rankEmoji)
                    .font(.caption.bold())
                    .foregroundColor(rankColor)
            }
            .frame(width: 32)

            player.profilePic.image
                .resizable()
                .scaledToFit()
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                .overlay(Circle().stroke(isMe ? Color.orange : Color.white.opacity(0.3), lineWidth: 2))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(player.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    if isMe {
                        Text("(You)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                if let title = title {
                    Text(title.rawValue)
                        .font(.caption.italic())
                        .foregroundColor(.purple)
                }
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "drop.fill")
                    .font(.caption)
                    .foregroundColor(.orange)
                Text("\(player.drinksConsumed)")
                    .font(.title3.bold())
                    .foregroundColor(.orange)
                    .monospacedDigit()
            }
        }
        .padding(14)
        .background(isMe ? Color.orange.opacity(0.12) : Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isMe ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }
}
