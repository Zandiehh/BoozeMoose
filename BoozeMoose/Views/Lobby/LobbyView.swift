import SwiftUI

struct LobbyView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var appeared = false

    var body: some View {
        ZStack {
            AnimatedBackgroundView().ignoresSafeArea()

            VStack(spacing: 20) {
                lobbyHeader
                    .padding(.top, 46)
                    .padding(.horizontal, 22)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)

                // Player list
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(Array(gameVM.gameState.players.enumerated()), id: \.element.id) { idx, player in
                            PlayerRow(player: player, isMe: player.id == gameVM.myPlayerID, rank: idx + 1)
                                .staggerIn(index: idx, from: .bottom)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 4)
                }

                Spacer()

                // Actions
                if gameVM.isHost {
                    VStack(spacing: 12) {
                        if gameVM.gameState.players.count < 2 {
                            Text("Waiting for at least 2 players to join...")
                                .font(.footnote)
                                .foregroundColor(.white.opacity(0.5))
                                .multilineTextAlignment(.center)
                        }

                        Button {
                            gameVM.hostStartGame()
                        } label: {
                            Label("START GAME", systemImage: "play.fill")
                                .font(.title3.bold())
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    LinearGradient(colors: [.yellow, .orange],
                                                   startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(color: .orange.opacity(0.6), radius: 12)
                                .padding(.horizontal, 40)
                        }
                        .disabled(!gameVM.allPlayersReady)
                        .opacity(gameVM.allPlayersReady ? 1 : 0.4)
                    }
                } else {
                    VStack(spacing: 8) {
                        Text("Waiting for host to start...")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.5))

                        ProgressView()
                            .tint(.orange)
                    }
                }

                Button("Leave") { gameVM.leaveGame() }
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.bottom, 30)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) {
                appeared = true
            }
        }
    }

    private var lobbyHeader: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    Image("boose_moose")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 74, height: 74)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
                        .shadow(color: .orange.opacity(0.5), radius: 18, y: 8)

                    Circle()
                        .fill(gameVM.isHost ? Color.green : Color.cyan)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.black.opacity(0.65), lineWidth: 2))
                        .offset(x: 28, y: 28)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(gameVM.isHost ? "Your Party" : "Finding the Party")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)

                    Text(statusLine)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white.opacity(0.68))
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                SettingBadge(icon: "person.2.fill", label: "\(gameVM.gameState.players.count) joined")
                SettingBadge(icon: "arrow.counterclockwise", label: "\(gameVM.gameState.totalRounds) rounds")
                SettingBadge(icon: "drop.fill", label: "\(gameVM.gameState.baseGulps) gulps")
            }
        }
    }

    private var statusLine: String {
        if gameVM.isHost {
            return gameVM.allPlayersReady ? "Everyone is ready. Start when you want." : "Players appear here as they join."
        }
        return "Stay nearby and keep this screen open."
    }
}

struct PlayerRow: View {
    let player: Player
    let isMe: Bool
    let rank: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                player.profilePic.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: 56, height: 56)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(isMe ? Color.orange : Color.white.opacity(0.25), lineWidth: 2))
                    .shadow(color: isMe ? .orange.opacity(0.4) : .clear, radius: 8)

                Text("\(rank)")
                    .font(.caption2.bold())
                    .foregroundColor(.black)
                    .frame(width: 20, height: 20)
                    .background(Color.yellow)
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(player.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    if isMe {
                        Text("(You)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                Text(player.profilePic.displayName)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Image(systemName: player.isReady ? "checkmark.circle.fill" : "clock.fill")
                    .foregroundColor(player.isReady ? .green : .yellow)
                    .font(.title3)
                Text(player.isReady ? "Ready" : "Waiting")
                    .font(.caption2.bold())
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(isMe ? 0.16 : 0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isMe ? Color.orange.opacity(0.55) : Color.white.opacity(0.10), lineWidth: 1)
                )
        )
    }
}

struct SettingBadge: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
            Text(label)
                .font(.caption.bold())
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.15))
        .clipShape(Capsule())
    }
}
