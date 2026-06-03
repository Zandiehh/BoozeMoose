import SwiftUI

struct MainMenuView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var logoScale: CGFloat = 0.8
    @State private var logoRotation: Double = -5
    @State private var contentVisible = false

    var body: some View {
        ZStack {
            AnimatedBackgroundView()
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer(minLength: 28)

                // Logo + Title
                VStack(spacing: 18) {
                    logoMark

                    Text("BOOZE MOOSE")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange, .pink],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .shadow(color: .orange.opacity(0.5), radius: 8)
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)

                    HStack(spacing: 10) {
                        MenuTag(icon: "person.2.fill", text: "Local party")
                        MenuTag(icon: "gamecontroller.fill", text: "Mini-games")
                    }
                }
                .opacity(contentVisible ? 1 : 0)
                .offset(y: contentVisible ? 0 : 20)

                Spacer()

                // Buttons
                VStack(spacing: 16) {
                    MenuButton(title: "Host a Party", icon: "party.popper.fill", color: .orange) {
                        gameVM.beginHostSetup()
                    }

                    MenuButton(title: "Join a Party", icon: "person.2.fill", color: .cyan) {
                        gameVM.beginJoinParty()
                    }
                }
                .padding(.horizontal, 40)
                .opacity(contentVisible ? 1 : 0)
                .offset(y: contentVisible ? 0 : 22)

                Spacer()
                    .frame(height: 30)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.5)) {
                logoScale = 1.0
                logoRotation = 0
            }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.1)) {
                contentVisible = true
            }
        }
    }

    private var logoMark: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(colors: [.yellow.opacity(0.22), .pink.opacity(0.18)],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                )
                .frame(width: 248, height: 248)
                .blur(radius: 2)

            Image("boose_moose")
                .resizable()
                .scaledToFill()
                .frame(width: 220, height: 220)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(
                        LinearGradient(colors: [.yellow, .orange, .red, .purple],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 4
                    )
                )
                .shadow(color: .orange.opacity(0.75), radius: 24, y: 10)
        }
        .scaleEffect(logoScale)
        .rotationEffect(.degrees(logoRotation))
        .floating(amplitude: 5, speed: 2.4)
    }
}

struct MenuTag: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption.bold())
            .foregroundColor(.white.opacity(0.82))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct MenuButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.title3.bold())
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(colors: [color, color.opacity(0.7)],
                               startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: color.opacity(0.5), radius: 10)
        }
    }
}
