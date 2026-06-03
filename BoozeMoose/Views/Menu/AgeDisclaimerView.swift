import SwiftUI

struct AgeDisclaimerView: View {
    @EnvironmentObject var gameVM: GameViewModel

    var body: some View {
        ZStack {
            LinearGradient(colors: [.black, Color(red: 0.1, green: 0.05, blue: 0.2)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Image("boose_moose")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220)
                    .clipShape(Circle())
                    .shadow(color: .purple.opacity(0.8), radius: 20)

                VStack(spacing: 12) {
                    Text("BoozeMoose")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange, .red],
                                           startPoint: .leading, endPoint: .trailing)
                        )

                    Text("This app contains alcohol-related content.")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)

                    Text("Drink responsibly. Never drink and drive.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 30)

                Button {
                    gameVM.acceptAge()
                } label: {
                    Text("I am 18+ and drink responsibly")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(Capsule())
                        .shadow(color: .orange.opacity(0.5), radius: 10)
                }

                Text("By continuing you confirm you are of legal drinking age in your country.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
    }
}
