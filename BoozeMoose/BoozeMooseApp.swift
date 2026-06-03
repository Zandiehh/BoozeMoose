import SwiftUI

@main
struct BoozeMooseApp: App {
    @StateObject private var gameVM = GameViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(gameVM)
        }
    }
}
