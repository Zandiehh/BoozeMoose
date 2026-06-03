import SwiftUI

struct RootView: View {
    @EnvironmentObject var gameVM: GameViewModel

    var body: some View {
        Group {
            switch gameVM.appPhase {
            case .ageGate:
                AgeDisclaimerView()
            case .mainMenu:
                MainMenuView()
            case .hostSetup:
                HostSetupView()
            case .joinParty:
                JoinPartyView()
            case .profilePicSelection(let isHost):
                ProfilePicSelectionView(isHost: isHost)
            case .lobby:
                LobbyView()
            case .game:
                GameView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: gameVM.appPhase.id)
        .alert("Player Disconnected", isPresented: .constant(gameVM.disconnectedPlayerName != nil)) {
            Button("OK") { gameVM.disconnectedPlayerName = nil }
        } message: {
            if let name = gameVM.disconnectedPlayerName {
                Text("\(name) has left the game.")
            }
        }
    }
}

// Make AppPhase Hashable for animation value
extension AppPhase {
    var id: String {
        switch self {
        case .ageGate: return "ageGate"
        case .mainMenu: return "mainMenu"
        case .hostSetup: return "hostSetup"
        case .joinParty: return "joinParty"
        case .profilePicSelection(let h): return "profilePic-\(h)"
        case .lobby: return "lobby"
        case .game: return "game"
        }
    }
}
