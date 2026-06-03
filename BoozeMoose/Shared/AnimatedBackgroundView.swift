import SwiftUI

struct AnimatedBackgroundView: View {
    @State private var flecks: [PartyFleck] = []
    private let count = 34

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.00, blue: 0.08),
                    Color(red: 0.10, green: 0.00, blue: 0.18),
                    Color(red: 0.05, green: 0.00, blue: 0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            LinearGradient(
                colors: [.orange.opacity(0.22), .clear, .cyan.opacity(0.16)],
                startPoint: .bottomLeading,
                endPoint: .topTrailing
            )
            .blendMode(.screen)
            .ignoresSafeArea()

            ForEach(flecks) { fleck in
                Capsule()
                    .fill(fleck.color)
                    .frame(width: fleck.width, height: fleck.height)
                    .rotationEffect(.degrees(fleck.rotation))
                    .position(fleck.position)
                    .opacity(fleck.opacity)
                    .onAppear {
                        withAnimation(
                            .easeInOut(duration: fleck.speed)
                            .repeatForever(autoreverses: true)
                            .delay(Double(fleck.id) * 0.05)
                        ) {
                            flecks[fleck.id].position = randomPosition()
                        }
                    }
            }
        }
        .onAppear {
            flecks = (0..<count).map { i in
                PartyFleck(id: i,
                           color: partyColors.randomElement() ?? .orange,
                           position: randomPosition(),
                           width: CGFloat.random(in: 3...7),
                           height: CGFloat.random(in: 12...32),
                           rotation: Double.random(in: -28...28),
                           speed: Double.random(in: 5...11),
                           opacity: Double.random(in: 0.10...0.28))
            }
        }
    }

    private let partyColors: [Color] = [
        .orange, .yellow, .cyan, .pink, .green,
        Color(red: 1.0, green: 0.35, blue: 0.20)
    ]

    private func randomPosition() -> CGPoint {
        let screen = UIScreen.main.bounds
        return CGPoint(x: CGFloat.random(in: 0...screen.width),
                       y: CGFloat.random(in: 0...screen.height))
    }
}

struct PartyFleck: Identifiable {
    let id: Int
    var color: Color
    var position: CGPoint
    var width: CGFloat
    var height: CGFloat
    var rotation: Double
    var speed: Double
    var opacity: Double
}

// MARK: - Reusable motion modifiers

/// Gentle vertical floating bob
struct FloatingModifier: ViewModifier {
    @State private var floating = false
    let amplitude: CGFloat
    let speed: Double

    func body(content: Content) -> some View {
        content
            .offset(y: floating ? -amplitude : amplitude)
            .animation(
                .easeInOut(duration: speed).repeatForever(autoreverses: true),
                value: floating
            )
            .onAppear { floating = true }
    }
}

/// Pulsing glow shadow
struct PulseGlowModifier: ViewModifier {
    @State private var glowing = false
    let color: Color
    let radius: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(glowing ? 0.6 : 0.15),
                    radius: glowing ? radius : radius * 0.3)
            .animation(
                .easeInOut(duration: 1.4).repeatForever(autoreverses: true),
                value: glowing
            )
            .onAppear { glowing = true }
    }
}

/// Staggered entrance: slides in from a direction with delay based on index
struct StaggeredEntrance: ViewModifier {
    @State private var visible = false
    let index: Int
    let edge: Edge

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(x: edge == .trailing ? (visible ? 0 : 50) : 0,
                    y: edge == .bottom ? (visible ? 0 : 30) : 0)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)
                    .delay(0.08 + Double(index) * 0.10)) {
                    visible = true
                }
            }
    }
}

/// Entrance scale + fade from nothing
struct PopEntrance: ViewModifier {
    @State private var appeared = false
    let delay: Double

    func body(content: Content) -> some View {
        content
            .scaleEffect(appeared ? 1.0 : 0.4)
            .opacity(appeared ? 1.0 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.6).delay(delay)) {
                    appeared = true
                }
            }
    }
}

extension View {
    func floating(amplitude: CGFloat = 6, speed: Double = 2.2) -> some View {
        modifier(FloatingModifier(amplitude: amplitude, speed: speed))
    }

    func pulseGlow(color: Color = .orange, radius: CGFloat = 15) -> some View {
        modifier(PulseGlowModifier(color: color, radius: radius))
    }

    func staggerIn(index: Int, from edge: Edge = .trailing) -> some View {
        modifier(StaggeredEntrance(index: index, edge: edge))
    }

    func popIn(delay: Double = 0) -> some View {
        modifier(PopEntrance(delay: delay))
    }
}
