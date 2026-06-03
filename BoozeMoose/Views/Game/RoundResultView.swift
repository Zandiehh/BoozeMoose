import SwiftUI

struct RoundResultView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var headerVisible = false
    @State private var shakeAmount: CGFloat = 0

    private var gs: GameState { gameVM.gameState }
    private var drinkingPlayers: [Player] {
        gs.players.filter { gs.lastDrinkingPlayerIDs.contains($0.id.uuidString) }
    }
    private var iAmDrinking: Bool {
        gs.lastDrinkingPlayerIDs.contains(gameVM.myPlayerID.uuidString)
    }
    private var iHaveConfirmed: Bool {
        gs.drinkConfirmedIDs.contains(gameVM.myPlayerID.uuidString)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()

            VStack(spacing: 20) {
                // Header slams in with shake
                VStack(spacing: 8) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                        .floating(amplitude: 4, speed: 1.5)

                    Text("DRINK UP!")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.orange, .red],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .pulseGlow(color: .orange, radius: 12)
                }
                .scaleEffect(headerVisible ? 1.0 : 0.4)
                .opacity(headerVisible ? 1.0 : 0)
                .offset(x: shakeAmount)

                // Staggered drinking player rows with confirm status
                VStack(spacing: 14) {
                    ForEach(Array(drinkingPlayers.enumerated()), id: \.element.id) { idx, player in
                        let confirmed = gs.drinkConfirmedIDs.contains(player.id.uuidString)
                        DrinkingPlayerRow(
                            player: player,
                            gulps: gs.lastDrinkAmount,
                            index: idx,
                            confirmed: confirmed
                        )
                    }
                }
                .padding(.horizontal, 30)

                if gs.gulpMultiplier > 1 {
                    Label("\(gs.gulpMultiplier)x BoozeMoose multiplier active!", systemImage: "flame.fill")
                        .font(.caption.bold())
                        .foregroundColor(.orange)
                        .padding(8)
                        .background(Color.orange.opacity(0.15))
                        .clipShape(Capsule())
                        .popIn(delay: 0.6)
                }

                Spacer()

                // Drink confirm gate
                DrinkConfirmGate(
                    iAmDrinking: iAmDrinking,
                    iHaveConfirmed: iHaveConfirmed,
                    confirmedCount: gs.drinkConfirmedIDs.count,
                    totalDrinkers: gs.lastDrinkingPlayerIDs.count,
                    onConfirm: { gameVM.submitDrinkConfirm() }
                )
                .padding(.horizontal, 30)
                .padding(.bottom, 24)
                .popIn(delay: 0.5)
            }
        }
        .onAppear {
            SoundManager.shared.hapticWarning()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
                headerVisible = true
            }
            screenShake()
        }
    }

    private func screenShake() {
        let steps: [CGFloat] = [12, -10, 8, -6, 4, -3, 1, 0]
        for (i, offset) in steps.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35 + Double(i) * 0.04) {
                withAnimation(.easeInOut(duration: 0.04)) { shakeAmount = offset }
            }
        }
    }
}

// MARK: - Drink Confirm Gate

private struct DrinkConfirmGate: View {
    let iAmDrinking: Bool
    let iHaveConfirmed: Bool
    let confirmedCount: Int
    let totalDrinkers: Int
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Progress dots
            HStack(spacing: 6) {
                ForEach(0..<totalDrinkers, id: \.self) { i in
                    Circle()
                        .fill(i < confirmedCount ? Color.green : Color.white.opacity(0.2))
                        .frame(width: 8, height: 8)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: confirmedCount)
                }
            }

            Text("\(confirmedCount) / \(totalDrinkers) finished drinking")
                .font(.caption)
                .foregroundColor(.white.opacity(0.5))

            if iAmDrinking {
                Button(action: onConfirm) {
                    Label(
                        iHaveConfirmed ? "Waiting for others..." : "Done Drinking!",
                        systemImage: iHaveConfirmed ? "clock" : "checkmark.circle.fill"
                    )
                    .font(.title3.bold())
                    .foregroundColor(iHaveConfirmed ? .white.opacity(0.5) : .black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        iHaveConfirmed
                            ? AnyShapeStyle(Color.white.opacity(0.12))
                            : AnyShapeStyle(LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .leading,
                                endPoint: .trailing
                              ))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: iHaveConfirmed ? .clear : .orange.opacity(0.5), radius: 8)
                }
                .disabled(iHaveConfirmed)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: iHaveConfirmed)
            } else {
                Text("Waiting for drinkers to finish...")
                    .font(.subheadline.italic())
                    .foregroundColor(.white.opacity(0.4))
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Staggered row

private struct DrinkingPlayerRow: View {
    let player: Player
    let gulps: Int
    let index: Int
    let confirmed: Bool

    @State private var visible = false
    @State private var gulpScale: CGFloat = 0.3

    var body: some View {
        HStack(spacing: 12) {
            player.profilePic.image
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)
                .clipShape(Circle())
                .overlay(Circle().stroke(confirmed ? Color.green : Color.orange, lineWidth: 3))

            VStack(alignment: .leading, spacing: 2) {
                Text(player.name)
                    .font(.title3.bold())
                    .foregroundColor(.white)
                Text(confirmed ? "done!" : "drinking...")
                    .font(.headline)
                    .foregroundColor(confirmed ? .green.opacity(0.8) : .orange.opacity(0.8))
            }

            Spacer()

            if confirmed {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.green)
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill")
                        .foregroundColor(.orange)
                    Text("\(gulps)")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundColor(.orange)
                        .scaleEffect(gulpScale)
                }
            }
        }
        .padding(16)
        .background(confirmed ? Color.green.opacity(0.1) : Color.orange.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .opacity(visible ? 1 : 0)
        .offset(x: visible ? 0 : 60)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: confirmed)
        .onAppear {
            let delay = 0.18 + Double(index) * 0.15
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7).delay(delay)) {
                visible = true
            }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.4).delay(delay + 0.12)) {
                gulpScale = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                SoundManager.shared.hapticLight()
            }
        }
    }
}
