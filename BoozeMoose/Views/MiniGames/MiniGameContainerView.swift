import SwiftUI

struct MiniGameContainerView: View {
    @EnvironmentObject var gameVM: GameViewModel
    let type: MiniGameType
    @State private var appeared = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.00, blue: 0.10),
                    type.accent.opacity(0.22),
                    Color(red: 0.08, green: 0.00, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Mini-game header
                VStack(spacing: 10) {
                    Label("MINI GAME!", systemImage: "gamecontroller.fill")
                        .font(.caption.bold())
                        .foregroundColor(type.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(type.accent.opacity(0.18))
                        .clipShape(Capsule())

                    Text(type.displayName)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [type.accent, .pink],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)

                    Text(type.description)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .padding(.top, 50)
                .padding(.bottom, 20)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 18)

                // Game content
                switch type {
                case .reactionTest:
                    ReactionTestView()
                case .tiltBalance:
                    TiltBalanceView()
                case .speedTap:
                    SpeedTapView()
                }

                Spacer()
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }
}

extension MiniGameType {
    var accent: Color {
        switch self {
        case .reactionTest: return .green
        case .tiltBalance: return .cyan
        case .speedTap: return .pink
        }
    }

    var displayName: String {
        switch self {
        case .reactionTest: return "Reaction Test"
        case .tiltBalance: return "Tilt & Balance"
        case .speedTap: return "Speed Tap"
        }
    }

    var description: String {
        switch self {
        case .reactionTest: return "Tap when you see green! Slowest drinks the most."
        case .tiltBalance: return "Tilt to navigate the track! Fall off = drink. Finish last = drink most."
        case .speedTap: return "Tap as fast as you can for 5 seconds! Lowest count drinks."
        }
    }
}
