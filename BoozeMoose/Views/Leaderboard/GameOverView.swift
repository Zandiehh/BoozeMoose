import SwiftUI

struct GameOverView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var showConfetti = true
    @State private var animateIn = false

    private var sorted: [Player] {
        gameVM.gameState.players.sorted { $0.drinksConsumed > $1.drinksConsumed }
    }

    private var biggestDrinker: Player? { sorted.first }
    private var lightweightChamp: Player? { sorted.last }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.black, Color(red: 0.1, green: 0, blue: 0.25)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            if showConfetti {
                ConfettiView().ignoresSafeArea()
            }

            VStack(spacing: 20) {
                // Game over header
                VStack(spacing: 8) {
                    Text("GAME OVER!")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange, .red],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .shadow(color: .orange.opacity(0.5), radius: 10)
                        .scaleEffect(animateIn ? 1 : 0.5)
                        .opacity(animateIn ? 1 : 0)

                    if let moose = biggestDrinker {
                        Text("\(moose.name) is the party's biggest drinker!")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .opacity(animateIn ? 1 : 0)
                    }
                }
                .padding(.top, 50)

                // Final leaderboard
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(sorted.indices, id: \.self) { i in
                            LeaderboardRow(player: sorted[i], rank: i + 1,
                                          isMe: sorted[i].id == gameVM.myPlayerID,
                                          title: gameVM.gameState.title(for: sorted[i].id.uuidString))
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                }

                // Moose multiplier summary
                if gameVM.gameState.boozeMooseCount > 0 {
                    HStack(spacing: 8) {
                        Image("boose_moose")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32)
                            .clipShape(Circle())
                        Text("The BoozeMoose visited \(gameVM.gameState.boozeMooseCount)× — final multiplier: \(gameVM.gameState.gulpMultiplier)×")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal, 24)
                }

                // Actions
                HStack(spacing: 16) {
                    if gameVM.isHost {
                        Button {
                            gameVM.restartGame()
                        } label: {
                            Label("Play Again", systemImage: "arrow.counterclockwise")
                                .font(.headline)
                                .foregroundColor(.black)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                                .background(
                                    LinearGradient(colors: [.yellow, .orange],
                                                   startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(Capsule())
                        }
                    }

                    Button {
                        gameVM.leaveGame()
                    } label: {
                        Label("Main Menu", systemImage: "house.fill")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 14)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.65)) {
                animateIn = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                showConfetti = false
            }
        }
    }
}
