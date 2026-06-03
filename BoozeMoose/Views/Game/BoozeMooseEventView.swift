import SwiftUI

struct BoozeMooseEventView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var shaking = false
    @State private var glowing = false
    @State private var rainbowPhase: CGFloat = 0

    private var multiplier: Int { gameVM.gameState.gulpMultiplier }

    var body: some View {
        ZStack {
            // Pulsing rainbow background
            Color.black.ignoresSafeArea()
            RainbowPulseBackground(phase: rainbowPhase)
                .ignoresSafeArea()
                .opacity(0.6)

            VStack(spacing: 30) {
                Spacer()

                // Moose image with shake
                Image("boose_moose")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240)
                    .clipShape(Circle())
                    .overlay(
                        Circle().stroke(
                            LinearGradient(colors: [.yellow, .orange, .red, .purple, .cyan],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 6
                        )
                    )
                    .shadow(color: .orange.opacity(0.8), radius: glowing ? 40 : 10)
                    .offset(x: shaking ? 10 : -10)
                    .animation(.easeInOut(duration: 0.08).repeatForever(autoreverses: true),
                               value: shaking)

                // Event text
                VStack(spacing: 12) {
                    Text("OH NO!")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)

                    Text("THE BOOZE MOOSE\nHAS ARRIVED!")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange, .red],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .multilineTextAlignment(.center)

                    Text("ALL GULPS ARE NOW")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.9))

                    Text("\(multiplier)x !!")
                        .font(.system(size: 72, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .pulseGlow(color: .orange, radius: 25)
                        .floating(amplitude: 5, speed: 1.2)

                    if multiplier >= 4 {
                        Text(multiplier >= 8 ? "THIS IS GETTING OUT OF HAND!" : "IT'S GETTING WILD!")
                            .font(.headline.bold())
                            .foregroundColor(.red)
                    }
                }

                Spacer()
            }
        }
        .onAppear {
            shaking = true
            glowing = true
            withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                rainbowPhase = 1
            }
            SoundManager.shared.boozeMoose()
            SoundManager.shared.hapticBurst()
        }
    }
}

struct RainbowPulseBackground: View {
    let phase: CGFloat

    private let colors: [Color] = [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<8, id: \.self) { i in
                    rainbowCircle(index: i, size: geo.size.width * 0.8)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func rainbowCircle(index: Int, size: CGFloat) -> some View {
        let angle = Double(index) * .pi / 4 + Double(phase) * .pi * 2
        let xOffset = cos(angle) * 80
        let yOffset = sin(angle) * 80
        return Circle()
            .fill(colors[index].opacity(0.35))
            .frame(width: size, height: size)
            .offset(x: xOffset, y: yOffset)
            .blur(radius: 40)
    }
}
