import Foundation

// MARK: - Game Phase

enum GamePhase: String, Codable {
    case lobby
    case turnIntro          // ~2s "NEXT UP" interstitial before question
    case quiz               // current player answering a question
    case wyr                // all players vote on Would You Rather
    case wyrResult          // WYR result displayed
    case awaitingDistribute // correct answer → current player picks who drinks
    case drinkResult        // showing who drinks and how many
    case boozeMoose         // BoozeMoose event full-screen
    case miniGame           // mini-game active
    case miniGameResult     // mini-game scoring result
    case roundComplete      // scoreboard flash between rounds
    case ruleCard           // new house rule announced
    case gameOver
}

// MARK: - Question

struct CurrentQuestion: Codable, Equatable {
    enum Kind: String, Codable {
        case trivia
        case drinkingTrivia
        case crazyTrivia
        case wouldYouRather
        case whoIsLikely
    }

    let kind: Kind
    let prompt: String
    let options: [String]          // 4 for trivia, 2 for WYR, empty for whoIsLikely
    let correctAnswerIndex: Int?   // nil for WYR and whoIsLikely
}

// MARK: - Mini-game

enum MiniGameType: String, Codable {
    case reactionTest
    case tiltBalance
    case speedTap
}

// MARK: - Game State

struct GameState: Codable {
    // Lobby / Setup
    var players: [Player]
    var totalRounds: Int
    var baseGulps: Int

    // Game progression
    var phase: GamePhase
    var currentRound: Int           // 1-based question counter
    var currentPlayerIndex: Int     // whose turn for answering
    var gulpMultiplier: Int         // 1 to start; doubles each BoozeMoose appearance
    var boozeMooseCount: Int        // how many times Moose has appeared

    // Current question (nil during lobby / mini-games / result screens)
    var currentQuestion: CurrentQuestion?

    // Would You Rather votes — keyed by player UUID.uuidString → optionIndex (0 or 1)
    var wyrVotes: [String: Int]

    // Mini-game
    var activeMiniGame: MiniGameType?
    var miniGameScores: [String: Double]   // playerID → raw score
    var miniGameDrinkAssignments: [String: Int] // playerID → gulps to drink

    // Round result (who drinks, how much)
    var lastDrinkingPlayerIDs: [String]
    var lastDrinkAmount: Int

    // Rule Cards
    var ruleCardsEnabled: Bool
    var activeRule: String?
    var activeRuleRoundsLeft: Int

    // Ready gate — players who have pressed "I'm Ready" for the current round break
    var readyForNextIDs: [String]

    // Drink confirm gate — punished players who have confirmed they drank
    var drinkConfirmedIDs: [String]

    // Player stats for titles (keyed by player UUID string)
    var correctAnswers: [String: Int]
    var timesTargeted: [String: Int]
    var miniGameWins: [String: Int]
    var miniGameLosses: [String: Int]
    var currentCorrectStreak: [String: Int]

    // MARK: - Helpers

    var currentGulps: Int {
        baseGulps * gulpMultiplier
    }

    var currentPlayer: Player? {
        guard currentPlayerIndex < players.count else { return nil }
        return players[currentPlayerIndex]
    }

    // MARK: - Init

    static func lobbyDefault() -> GameState {
        GameState(
            players: [],
            totalRounds: 10,
            baseGulps: 2,
            phase: .lobby,
            currentRound: 1,
            currentPlayerIndex: 0,
            gulpMultiplier: 1,
            boozeMooseCount: 0,
            currentQuestion: nil,
            wyrVotes: [:],
            activeMiniGame: nil,
            miniGameScores: [:],
            miniGameDrinkAssignments: [:],
            lastDrinkingPlayerIDs: [],
            lastDrinkAmount: 0,
            ruleCardsEnabled: true,
            activeRule: nil,
            activeRuleRoundsLeft: 0,
            readyForNextIDs: [],
            drinkConfirmedIDs: [],
            correctAnswers: [:],
            timesTargeted: [:],
            miniGameWins: [:],
            miniGameLosses: [:],
            currentCorrectStreak: [:]
        )
    }
}
