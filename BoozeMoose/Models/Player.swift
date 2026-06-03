import Foundation

struct Player: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var profilePic: ProfilePic
    var isReady: Bool
    var drinksConsumed: Int

    init(
        id: UUID = UUID(),
        name: String,
        profilePic: ProfilePic = .bear,
        isReady: Bool = false,
        drinksConsumed: Int = 0
    ) {
        self.id = id
        self.name = name
        self.profilePic = profilePic
        self.isReady = isReady
        self.drinksConsumed = drinksConsumed
    }
}
