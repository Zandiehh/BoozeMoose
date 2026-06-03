import SwiftUI

struct MiniGameResultView: View {
    @EnvironmentObject var gameVM: GameViewModel

    private var gs: GameState { gameVM.gameState }

    private struct ResultRow: Identifiable {
        let player: Player
        let score: Double?
        let gulps: Int?
        let rank: Int
        var id: UUID { player.id }
    }

    private var rows: [ResultRow] {
        let scores = gs.miniGameScores
        let assignments = gs.miniGameDrinkAssignments

        let sorted = gs.players.sorted { a, b in
            let sa = scores[a.id.uuidString] ?? -1
            let sb = scores[b.id.uuidString] ?? -1
            switch gs.activeMiniGame {
            case .reactionTest: return sa < sb  // lower ms = better
            case .speedTap, .tiltBalance, .none: return sa > sb // higher = better
            }
        }

        return sorted.enumerated().map { idx, player in
            ResultRow(player: player,
                      score: scores[player.id.uuidString],
                      gulps: assignments[player.id.uuidString],
                      rank: idx + 1)
        }
    }

    private func formatScore(_ score: Double, for game: MiniGameType) -> String {
        switch game {
        case .reactionTest:
            if score >= 99000 { return "Too early! Penalty" }
            if score >= 4999  { return "Timed out" }
            return "\(Int(score)) ms"
        case .speedTap:
            return "\(Int(score)) taps"
        case .tiltBalance:
            if score > 1.0 {
                let seconds = 1_000_000.0 / score
                return String(format: "Finished in %.1fs", seconds)
            } else {
                return "\(Int((score / 0.99) * 100))% complete"
            }
        }
    }

    private func rankLabel(_ rank: Int) -> String {
        switch rank {
        case 1: return "1st"
        case 2: return "2nd"
        case 3: return "3rd"
        default: return "\(rank)th"
        }
    }

    private func rankColor(_ rank: Int) -> Color {
        switch rank {
        case 1: return .yellow
        case 2: return Color(red: 0.8, green: 0.8, blue: 0.8)
        case 3: return Color(red: 0.8, green: 0.5, blue: 0.2)
        default: return .white.opacity(0.5)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.92),
                    (gs.activeMiniGame?.accent ?? .purple).opacity(0.28),
                    Color.black.opacity(0.88)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                if let mg = gs.activeMiniGame {
                    VStack(spacing: 8) {
                        Label("RESULTS", systemImage: "trophy.fill")
                            .font(.caption.bold())
                            .foregroundColor(mg.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(mg.accent.opacity(0.16))
                            .clipShape(Capsule())

                        Text(mg.displayName)
                            .font(.system(size: 32, weight: .heavy, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(colors: [mg.accent, .pink],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                    }
                }

                VStack(spacing: 10) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { idx, row in
                        HStack(spacing: 12) {
                            Text(rankLabel(row.rank))
                                .font(.caption.bold())
                                .foregroundColor(rankColor(row.rank))
                                .frame(width: 32, alignment: .leading)

                            row.player.profilePic.image
                                .resizable()
                                .scaledToFit()
                                .frame(width: 38, height: 38)
                                .clipShape(Circle())
                                .overlay(
                                    Circle().stroke(
                                        row.gulps != nil ? Color.orange : Color.green,
                                        lineWidth: 2
                                    )
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(row.player.name)
                                        .font(.subheadline.bold())
                                        .foregroundColor(.white)
                                    if row.player.id == gameVM.myPlayerID {
                                        Text("(You)")
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                    }
                                }
                                if let score = row.score, let mg = gs.activeMiniGame {
                                    Text(formatScore(score, for: mg))
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.55))
                                }
                            }

                            Spacer()

                            if let gulps = row.gulps {
                                HStack(spacing: 3) {
                                    Image(systemName: "drop.fill")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                    Text("\(gulps)")
                                        .font(.headline.bold())
                                        .foregroundColor(.orange)
                                }
                            } else if row.score != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(row.gulps != nil ? Color.orange.opacity(0.12) : Color.white.opacity(0.07))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(row.rank == 1 ? Color.yellow.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                                )
                        )
                        .staggerIn(index: idx)
                    }
                }
                .padding(.horizontal, 20)

                ProgressView().tint(gs.activeMiniGame?.accent ?? .purple)
                Text("Next round...")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
            }
            .padding(.vertical, 20)
        }
    }
}
