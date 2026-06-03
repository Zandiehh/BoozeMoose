import SwiftUI

struct JoinPartyView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var name: String = ""
    @State private var connectionMode: ConnectionMode = .wifi
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            AnimatedBackgroundView().ignoresSafeArea()

            VStack(spacing: 30) {
                Text("Join a Party")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.cyan, .blue],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .padding(.top, 80)

                Image("boose_moose")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120)
                    .clipShape(Circle())
                    .shadow(color: .cyan.opacity(0.5), radius: 15)

                VStack(spacing: 16) {
                    Text("What's your name?")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))

                    TextField("", text: $name, prompt: Text("Enter your name").foregroundColor(.white.opacity(0.4)))
                        .font(.title3)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(Color.white.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cyan.opacity(0.5), lineWidth: 1))
                        .padding(.horizontal, 40)
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit { tryJoin() }
                }

                ConnectionModePicker(selected: $connectionMode)
                    .padding(.horizontal, 24)

                Spacer()

                Button {
                    tryJoin()
                } label: {
                    Label("Find a Party", systemImage: "magnifyingglass")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(colors: [.cyan, .blue],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .cyan.opacity(0.5), radius: 10)
                        .padding(.horizontal, 40)
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)

                Button("Back") { gameVM.appPhase = .mainMenu }
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.bottom, 30)
            }
        }
        .onAppear { focused = true }
    }

    private func tryJoin() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        gameVM.confirmJoinParty(name: trimmed, mode: connectionMode)
    }
}
