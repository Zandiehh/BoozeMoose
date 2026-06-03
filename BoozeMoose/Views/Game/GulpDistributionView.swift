import SwiftUI

struct GulpDistributionView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var badgeAppeared = false

    private var gs: GameState { gameVM.gameState }
    private var otherPlayers: [Player] {
        gs.players.filter { $0.id != gs.currentPlayer?.id }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()

            VStack(spacing: 28) {
                // Animated correct badge
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 54))
                        .foregroundColor(.green)
                        .scaleEffect(badgeAppeared ? 1.0 : 0.2)
                        .rotationEffect(.degrees(badgeAppeared ? 0 : -90))
                        .pulseGlow(color: .green, radius: 20)

                    Text("Correct!")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundColor(.green)
                        .opacity(badgeAppeared ? 1 : 0)
                        .offset(y: badgeAppeared ? 0 : 10)
                }
                .animation(.spring(response: 0.5, dampingFraction: 0.55), value: badgeAppeared)

                VStack(spacing: 4) {
                    Text("Who drinks \(gs.currentGulps) gulp\(gs.currentGulps == 1 ? "" : "s")?")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                        .popIn(delay: 0.3)

                    if !gameVM.isMyTurn {
                        Text("Waiting for \(gs.currentPlayer?.name ?? "player") to choose...")
                            .font(.subheadline.italic())
                            .foregroundColor(.white.opacity(0.5))
                            .popIn(delay: 0.4)
                    }
                }

                if gameVM.isMyTurn {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(Array(otherPlayers.enumerated()), id: \.element.id) { idx, player in
                                Button {
                                    SoundManager.shared.hapticMedium()
                                    gameVM.distributeGulps(to: player.id)
                                } label: {
                                    HStack(spacing: 14) {
                                        player.profilePic.image
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 44, height: 44)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.orange.opacity(0.6), lineWidth: 2))

                                        Text(player.name)
                                            .font(.title3.bold())
                                            .foregroundColor(.white)

                                        Spacer()

                                        HStack(spacing: 4) {
                                            Image(systemName: "drop.fill")
                                                .foregroundColor(.orange)
                                            Text("\(gs.currentGulps)")
                                                .font(.headline)
                                                .foregroundColor(.orange)
                                        }
                                    }
                                    .padding(16)
                                    .background(Color.orange.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.orange.opacity(0.3), lineWidth: 1))
                                }
                                .staggerIn(index: idx)
                            }
                        }
                        .padding(.horizontal, 30)
                    }
                }
            }
        }
        .onAppear {
            SoundManager.shared.hapticSuccess()
            withAnimation { badgeAppeared = true }
        }
    }
}
