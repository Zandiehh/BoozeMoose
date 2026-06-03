import Foundation

// MARK: - Message type envelope

enum NetworkMessageType: String, Codable {
    case gameState    // Host → All peers: full authoritative game state
    case playerInput  // Any player → Host: an action taken by that player
}

struct NetworkMessage: Codable {
    let type: NetworkMessageType
    let senderID: String       // UUID string of the sending player
    var gameState: GameState?
    var playerInput: PlayerInput?
}

// MARK: - Player input (client → host)

struct PlayerInput: Codable {
    enum InputType: String, Codable {
        case readyToggle     // player toggled ready in lobby
        case profileUpdate   // player set name + profilePic
        case startGame       // host-only: start the game
        case quizAnswer      // answered quiz question (correctAnswerIndex or chosen index)
        case wyrVote         // voted in Would You Rather (option 0 or 1)
        case distributeGulps // chose who drinks after a correct answer
        case miniGameScore   // submitted mini-game score
        case readyForNext    // player pressed "I'm Ready" on the round-complete screen
        case drinkConfirm    // punished player confirms they've drunk their gulps
    }

    let type: InputType

    // Profile update
    var playerName: String?
    var profilePic: ProfilePic?

    // Quiz / WYR answer
    var answerIndex: Int?

    // Gulp distribution
    var targetPlayerID: String?

    // Mini-game
    var score: Double?
}
