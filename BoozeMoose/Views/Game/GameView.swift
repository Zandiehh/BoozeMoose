import SwiftUI

// MARK: - Custom transitions

private extension AnyTransition {
    static var dealUp: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .bottom).combined(with: .opacity),
            removal:   .move(edge: .top).combined(with: .opacity)
        )
    }
    static var slam: AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 1.2).combined(with: .opacity),
            removal:   .scale(scale: 0.85).combined(with: .opacity)
        )
    }
    static var zoomBurst: AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.05).combined(with: .opacity),
            removal:   .scale(scale: 1.5).combined(with: .opacity)
        )
    }
    static var slideRight: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal:   .move(edge: .leading).combined(with: .opacity)
        )
    }
}

struct GameView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @ObservedObject private var sound = SoundManager.shared
    @State private var previousPhase: GamePhase = .lobby

    private var phase: GamePhase { gameVM.gameState.phase }

    var body: some View {
        ZStack {
            // Persistent gradient background
            LinearGradient(colors: [Color(red: 0.05, green: 0.0, blue: 0.15),
                                    Color(red: 0.1,  green: 0.0, blue: 0.25)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            // Phase-driven content — each `if` lets SwiftUI track insertion/removal independently
            if phase == .turnIntro {
                TurnIntroView()
                    .transition(.zoomBurst)
            }

            if phase == .quiz {
                TurnView()
                    .transition(.dealUp)
            }

            if phase == .wyr {
                WouldYouRatherView()
                    .transition(.dealUp)
            }

            if phase == .wyrResult {
                RoundResultView()
                    .transition(.slam)
            }

            if phase == .awaitingDistribute {
                GulpDistributionView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if phase == .drinkResult {
                RoundResultView()
                    .transition(.slam)
            }

            if phase == .boozeMoose {
                BoozeMooseEventView()
                    .transition(.zoomBurst)
            }

            if phase == .miniGame {
                if let mg = gameVM.gameState.activeMiniGame {
                    MiniGameContainerView(type: mg)
                        .transition(.dealUp)
                }
            }

            if phase == .miniGameResult {
                MiniGameResultView()
                    .transition(.slam)
            }

            if phase == .roundComplete {
                LeaderboardView(isMidGame: true)
                    .transition(.slideRight)
            }

            if phase == .ruleCard {
                RuleCardView()
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }

            if phase == .gameOver {
                GameOverView()
                    .transition(.opacity)
            }

            // Active rule reminder banner
            if let rule = gameVM.gameState.activeRule,
               phase == .quiz || phase == .wyr || phase == .turnIntro {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.on.rectangle.angled")
                            .font(.caption2.bold())
                            .foregroundColor(.purple)
                        Text(rule)
                            .font(.caption2.bold())
                            .foregroundColor(.white.opacity(0.85))
                            .lineLimit(1)
                        Spacer()
                        Text("\(gameVM.gameState.activeRuleRoundsLeft)r left")
                            .font(.caption2)
                            .foregroundColor(.purple.opacity(0.8))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
                    .overlay(
                        Rectangle()
                            .frame(height: 1)
                            .foregroundColor(.purple.opacity(0.4)),
                        alignment: .top
                    )
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Mute button — bottom-left, subtle
            VStack {
                Spacer()
                HStack {
                    Button {
                        sound.isMuted.toggle()
                    } label: {
                        Image(systemName: sound.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.35))
                            .padding(9)
                            .background(Color.white.opacity(0.07))
                            .clipShape(Circle())
                    }
                    .padding(.leading, 16)
                    .padding(.bottom, 12)
                    Spacer()
                }
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.82), value: phase)
        .onChange(of: phase) { _, newPhase in
            playSound(for: newPhase, previous: previousPhase)
            previousPhase = newPhase
        }
    }

    private func playSound(for phase: GamePhase, previous: GamePhase) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            switch phase {
            case .turnIntro:
                SoundManager.shared.whoosh()
            case .quiz, .wyr:
                break // sound already played during turnIntro
            case .ruleCard:
                SoundManager.shared.partyFanfare()
            case .awaitingDistribute:
                SoundManager.shared.correct()
            case .drinkResult, .wyrResult:
                SoundManager.shared.drink()
            case .boozeMoose:
                break // BoozeMooseEventView triggers its own sound
            case .roundComplete:
                SoundManager.shared.partyFanfare()
            case .miniGame:
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    SoundManager.shared.miniGameStart()
                }
            case .gameOver:
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    SoundManager.shared.gameOver()
                }
            default:
                break
            }
        }
    }
}
