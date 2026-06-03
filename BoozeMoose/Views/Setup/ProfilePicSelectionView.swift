import SwiftUI

struct ProfilePicSelectionView: View {
    @EnvironmentObject var gameVM: GameViewModel
    let isHost: Bool

    @State private var selectedPic: ProfilePic? = nil
    @State private var name: String = ""
    @FocusState private var nameFocused: Bool

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            AnimatedBackgroundView().ignoresSafeArea()

            VStack(spacing: 24) {
                Text("Choose Your Avatar")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .padding(.top, 60)

                // Name field (only shown for host entering here, clients use JoinPartyView)
                if isHost {
                    TextField("", text: $name, prompt: Text("Your name").foregroundColor(.white.opacity(0.4)))
                        .font(.title3)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(Color.white.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange.opacity(0.5), lineWidth: 1))
                        .padding(.horizontal, 40)
                        .focused($nameFocused)
                }

                // Avatar grid
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(ProfilePic.allCases) { pic in
                        let taken = gameVM.takenProfilePics.contains(pic)
                        let isSelected = selectedPic == pic

                        Button {
                            if !taken { selectedPic = pic }
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(isSelected ? Color.orange.opacity(0.3) : Color.white.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 3)
                                    )

                                VStack(spacing: 8) {
                                    pic.image
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 70, height: 70)
                                        .clipShape(Circle())
                                        .grayscale(taken ? 1 : 0)
                                        .opacity(taken ? 0.4 : 1)

                                    Text(pic.displayName)
                                        .font(.caption.bold())
                                        .foregroundColor(taken ? .gray : .white)

                                    if taken {
                                        Text("Taken")
                                            .font(.caption2)
                                            .foregroundColor(.gray)
                                    }
                                }
                                .padding(10)
                            }
                            .frame(height: 120)
                        }
                        .disabled(taken)
                    }
                }
                .padding(.horizontal, 24)

                Spacer()

                Button {
                    confirm()
                } label: {
                    Text(isHost ? "Host the Party" : "Join the Party")
                        .font(.title3.bold())
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .orange.opacity(0.5), radius: 10)
                        .padding(.horizontal, 40)
                }
                .disabled(!canConfirm)
                .opacity(canConfirm ? 1 : 0.4)

                Button("Back") {
                    gameVM.appPhase = isHost ? .hostSetup : .joinParty
                }
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.5))
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            if isHost { nameFocused = true }
            else { name = gameVM.pendingName }
        }
    }

    private var canConfirm: Bool {
        selectedPic != nil && (isHost ? !name.trimmingCharacters(in: .whitespaces).isEmpty : true)
    }

    private func confirm() {
        guard let pic = selectedPic else { return }
        let n = isHost ? name.trimmingCharacters(in: .whitespaces) : gameVM.pendingName
        if isHost {
            gameVM.startHosting(name: n, pic: pic)
        } else {
            gameVM.startJoining(name: n, pic: pic)
        }
    }
}
