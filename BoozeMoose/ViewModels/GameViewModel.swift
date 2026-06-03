import SwiftUI
import Combine
import MultipeerConnectivity

// MARK: - Connection Mode

enum ConnectionMode: String, CaseIterable {
    case wifi      = "booze-moose"
    case bluetooth = "booze-moose-b"

    var label: String {
        switch self {
        case .wifi:      return "WiFi"
        case .bluetooth: return "Bluetooth"
        }
    }
    var icon: String {
        switch self {
        case .wifi:      return "wifi"
        case .bluetooth: return "bluetooth"
        }
    }
    var description: String {
        switch self {
        case .wifi:      return "Everyone on the same network"
        case .bluetooth: return "No WiFi needed — stay close"
        }
    }
}

// MARK: - App Phase

enum AppPhase {
    case ageGate
    case mainMenu
    case hostSetup
    case joinParty
    case profilePicSelection(isHost: Bool)
    case lobby
    case game
}

// MARK: - GameViewModel

@MainActor
class GameViewModel: ObservableObject {

    // MARK: - Published state

    @Published var appPhase: AppPhase = .mainMenu
    @Published var gameState: GameState = .lobbyDefault()
    @Published var isHost: Bool = false
    @Published var disconnectedPlayerName: String? = nil

    // Pending setup info before entering lobby
    @Published var pendingName: String = ""
    @Published var pendingRounds: Int = 10
    @Published var pendingGulps: Int = 2
    @Published var pendingRuleCards: Bool = true
    @Published var pendingConnectionMode: ConnectionMode = .wifi

    // MARK: - Identity

    let myPlayerID: UUID

    var myPlayer: Player? {
        gameState.players.first { $0.id == myPlayerID }
    }

    var isMyTurn: Bool {
        guard let current = gameState.currentPlayer else { return false }
        return current.id == myPlayerID
    }

    // MARK: - Networking

    private var multipeerService: MultipeerService?
    private var engine = GameEngine()

    // Stored so we can re-send profileUpdate once a peer actually connects
    private var myPendingPic: ProfilePic = .bear

    // Maps MCPeerID.displayName → player UUID for reliable disconnect handling
    private var peerPlayerMap: [String: UUID] = [:]

    // Stashed player state for reconnection (playerID → Player snapshot)
    private var disconnectedPlayers: [UUID: Player] = [:]

    // Stored between advanceToNextRound and advanceFromRoundComplete
    private var showRuleCardAfterReady = false

    // Retries sending profileUpdate until host acknowledges us
    private var profileRetryTask: Task<Void, Never>?
    private var hasHostAcknowledgedProfile = false

    // MARK: - Init

    init() {
        // Stable player ID persisted across launches
        if let saved = UserDefaults.standard.string(forKey: "myPlayerID"),
           let uuid = UUID(uuidString: saved) {
            self.myPlayerID = uuid
        } else {
            let newID = UUID()
            UserDefaults.standard.set(newID.uuidString, forKey: "myPlayerID")
            self.myPlayerID = newID
        }

        // Check age acceptance
        if !UserDefaults.standard.bool(forKey: "ageAccepted") {
            appPhase = .ageGate
        }
    }

    // MARK: - Setup

    func acceptAge() {
        UserDefaults.standard.set(true, forKey: "ageAccepted")
        appPhase = .mainMenu
    }

    // MARK: - Host flow

    func beginHostSetup() {
        appPhase = .hostSetup
    }

    func confirmHostSetup(rounds: Int, gulps: Int, ruleCards: Bool, mode: ConnectionMode) {
        pendingRounds = rounds
        pendingGulps = gulps
        pendingRuleCards = ruleCards
        pendingConnectionMode = mode
        appPhase = .profilePicSelection(isHost: true)
    }

    func startHosting(name: String, pic: ProfilePic) {
        isHost = true
        gameState = .lobbyDefault()
        gameState.totalRounds = pendingRounds
        gameState.baseGulps = pendingGulps
        gameState.ruleCardsEnabled = pendingRuleCards

        let me = Player(id: myPlayerID, name: name, profilePic: pic, isReady: true)
        gameState.players.append(me)

        multipeerService = MultipeerService(displayName: name, serviceType: pendingConnectionMode.rawValue)
        multipeerService?.delegate = self
        multipeerService?.startHosting()

        appPhase = .lobby
    }

    // MARK: - Join flow

    func beginJoinParty() {
        appPhase = .joinParty
    }

    func confirmJoinParty(name: String, mode: ConnectionMode) {
        pendingName = name
        pendingConnectionMode = mode
        appPhase = .profilePicSelection(isHost: false)
    }

    func startJoining(name: String, pic: ProfilePic) {
        isHost = false
        gameState = .lobbyDefault()
        hasHostAcknowledgedProfile = false

        // Store locally so we can re-inject ourselves into host broadcasts
        // and send the profileUpdate once the connection is actually established
        pendingName = name
        myPendingPic = pic

        let me = Player(id: myPlayerID, name: name, profilePic: pic, isReady: true)
        gameState.players = [me]

        multipeerService = MultipeerService(displayName: name, serviceType: pendingConnectionMode.rawValue)
        multipeerService?.delegate = self
        multipeerService?.startBrowsing()

        appPhase = .lobby
        // NOTE: profileUpdate is sent in peerDidConnect, not here,
        // because connectedPeers is still empty at this point.
    }

    // MARK: - Lobby actions

    func toggleReady() {
        guard var me = myPlayer,
              let idx = gameState.players.firstIndex(where: { $0.id == myPlayerID }) else { return }
        me.isReady.toggle()
        gameState.players[idx] = me

        if isHost {
            broadcastGameState()
        } else {
            sendInput(PlayerInput(type: .readyToggle))
        }
    }

    func hostStartGame() {
        guard isHost else { return }
        sendInput(PlayerInput(type: .startGame))
        processInput(PlayerInput(type: .startGame), from: myPlayerID)
    }

    var allPlayersReady: Bool {
        gameState.players.count >= 2 && gameState.players.allSatisfy(\.isReady)
    }

    var takenProfilePics: [ProfilePic] {
        gameState.players.filter { $0.id != myPlayerID }.map { $0.profilePic }
    }

    // MARK: - Game actions (client sends to host)

    func submitQuizAnswer(answerIndex: Int) {
        let input = PlayerInput(type: .quizAnswer, answerIndex: answerIndex)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    func submitWYRVote(optionIndex: Int) {
        let input = PlayerInput(type: .wyrVote, answerIndex: optionIndex)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    func distributeGulps(to targetID: UUID) {
        let input = PlayerInput(type: .distributeGulps, targetPlayerID: targetID.uuidString)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    func submitDrinkConfirm() {
        SoundManager.shared.readyChime()
        SoundManager.shared.hapticMedium()
        let input = PlayerInput(type: .drinkConfirm)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    func submitReady() {
        SoundManager.shared.readyChime()
        let input = PlayerInput(type: .readyForNext)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    func submitMiniGameScore(_ score: Double) {
        let input = PlayerInput(type: .miniGameScore, score: score)
        if isHost {
            processInput(input, from: myPlayerID)
        } else {
            sendInput(input)
        }
    }

    // MARK: - Networking: send

    private func sendInput(_ input: PlayerInput) {
        let message = NetworkMessage(type: .playerInput, senderID: myPlayerID.uuidString, playerInput: input)
        guard let data = try? JSONEncoder().encode(message) else { return }
        multipeerService?.send(data: data)
    }

    func broadcastGameState() {
        guard isHost else { return }
        let message = NetworkMessage(type: .gameState, senderID: myPlayerID.uuidString, gameState: gameState)
        guard let data = try? JSONEncoder().encode(message) else { return }
        multipeerService?.send(data: data)
    }

    // MARK: - Networking: receive

    private func handle(message: NetworkMessage, fromPeerDisplayName: String) {
        switch message.type {
        case .gameState:
            // Clients receive authoritative state from host
            if !isHost, var state = message.gameState {
                let hostKnowsMe = state.players.contains { $0.id == myPlayerID }
                if hostKnowsMe {
                    // Host acknowledged us — stop retrying profileUpdate
                    hasHostAcknowledgedProfile = true
                    profileRetryTask?.cancel()
                }

                // If the host doesn't know about us yet (profileUpdate in flight),
                // inject our own player so we don't vanish from our own lobby screen.
                if !hostKnowsMe {
                    let me = Player(id: myPlayerID, name: pendingName, profilePic: myPendingPic, isReady: true)
                    state.players.append(me)
                }
                gameState = state
                if state.phase != .lobby {
                    appPhase = .game
                }
            }

        case .playerInput:
            // Only host processes inputs
            guard isHost, let input = message.playerInput,
                  let senderUUID = UUID(uuidString: message.senderID) else { return }
            // Record peer display name → player UUID mapping for disconnect handling
            peerPlayerMap[fromPeerDisplayName] = senderUUID
            processInput(input, from: senderUUID)
        }
    }

    // MARK: - Host game logic

    private func processInput(_ input: PlayerInput, from senderID: UUID) {
        guard isHost else { return }

        switch input.type {

        case .profileUpdate:
            // A new player announced themselves — or a disconnected one rejoined
            if let name = input.playerName, let pic = input.profilePic {
                if let idx = gameState.players.firstIndex(where: { $0.id == senderID }) {
                    gameState.players[idx].name = name
                    gameState.players[idx].profilePic = pic
                } else if let stashed = disconnectedPlayers.removeValue(forKey: senderID) {
                    // Rejoin — restore previous state (drinks, etc.)
                    var restored = stashed
                    restored.name = name
                    restored.profilePic = pic
                    restored.isReady = true
                    gameState.players.append(restored)
                } else {
                    gameState.players.append(Player(id: senderID, name: name, profilePic: pic))
                }
            }
            broadcastGameState()

        case .readyToggle:
            if let idx = gameState.players.firstIndex(where: { $0.id == senderID }) {
                gameState.players[idx].isReady.toggle()
            }
            broadcastGameState()

        case .startGame:
            guard gameState.players.count >= 2 else { return }
            startGame()

        case .quizAnswer:
            guard gameState.phase == .quiz,
                  gameState.currentPlayer?.id == senderID,
                  let answerIndex = input.answerIndex,
                  let question = gameState.currentQuestion else { return }
            resolveQuizAnswer(answerIndex: answerIndex, question: question)

        case .wyrVote:
            guard gameState.phase == .wyr,
                  let optionIndex = input.answerIndex else { return }
            gameState.wyrVotes[senderID.uuidString] = optionIndex
            if gameState.wyrVotes.count >= gameState.players.count {
                resolveWYR()
            } else {
                broadcastGameState()
            }

        case .distributeGulps:
            guard gameState.phase == .awaitingDistribute,
                  let targetIDString = input.targetPlayerID,
                  let targetIdx = gameState.players.firstIndex(where: { $0.id.uuidString == targetIDString }) else { return }
            gameState.timesTargeted[targetIDString, default: 0] += 1
            let gulps = gameState.currentGulps
            gameState.players[targetIdx].drinksConsumed += gulps
            gameState.lastDrinkingPlayerIDs = [targetIDString]
            gameState.lastDrinkAmount = gulps
            gameState.drinkConfirmedIDs = []
            gameState.phase = .drinkResult
            broadcastGameState()

        case .miniGameScore:
            guard gameState.phase == .miniGame, let score = input.score else { return }
            gameState.miniGameScores[senderID.uuidString] = score
            if gameState.miniGameScores.count >= gameState.players.count {
                resolveMiniGameScores()
            } else {
                broadcastGameState()
            }

        case .readyForNext:
            guard gameState.phase == .roundComplete else { return }
            let idStr = senderID.uuidString
            guard !gameState.readyForNextIDs.contains(idStr) else { return }
            gameState.readyForNextIDs.append(idStr)
            if gameState.readyForNextIDs.count >= gameState.players.count {
                advanceFromRoundComplete()
            } else {
                broadcastGameState()
            }

        case .drinkConfirm:
            guard gameState.phase == .drinkResult || gameState.phase == .wyrResult else { return }
            let idStr = senderID.uuidString
            // Only drinking players can confirm
            guard gameState.lastDrinkingPlayerIDs.contains(idStr),
                  !gameState.drinkConfirmedIDs.contains(idStr) else { return }
            gameState.drinkConfirmedIDs.append(idStr)
            if gameState.drinkConfirmedIDs.count >= gameState.lastDrinkingPlayerIDs.count {
                // All drinkers have confirmed — advance
                advanceRound()
            } else {
                broadcastGameState()
            }
        }
    }

    // MARK: - Game flow

    private func startGame() {
        engine.resetTracking()
        gameState.players.shuffle()
        gameState.currentRound = 1
        gameState.currentPlayerIndex = 0
        gameState.gulpMultiplier = 1
        gameState.boozeMooseCount = 0
        gameState.correctAnswers = [:]
        gameState.timesTargeted = [:]
        gameState.miniGameWins = [:]
        gameState.miniGameLosses = [:]
        gameState.currentCorrectStreak = [:]
        appPhase = .game

        let q = engine.nextQuestion()
        gameState.currentQuestion = q
        gameState.wyrVotes = [:]

        gameState.phase = .turnIntro
        broadcastGameState()
        scheduleAction(after: 2.0) {
            self.transitionToQuestionPhase(q)
        }
    }

    private func transitionToQuestionPhase(_ q: CurrentQuestion) {
        if q.kind == .wouldYouRather {
            gameState.phase = .wyr
        } else {
            gameState.phase = .quiz
        }
        broadcastGameState()
    }

    private func resolveQuizAnswer(answerIndex: Int, question: CurrentQuestion) {
        let currentID = gameState.currentPlayer?.id.uuidString
        if let correct = question.correctAnswerIndex, answerIndex == correct {
            // Track correct answer stats
            if let id = currentID {
                gameState.correctAnswers[id, default: 0] += 1
                gameState.currentCorrectStreak[id, default: 0] += 1
            }
            // Correct — current player picks who drinks
            gameState.phase = .awaitingDistribute
            broadcastGameState()
        } else if question.kind == .whoIsLikely, answerIndex >= 0, answerIndex < gameState.players.count {
            // Current player voted for someone — use answerIndex as player index
            let gulps = gameState.currentGulps
            gameState.players[answerIndex].drinksConsumed += gulps
            gameState.lastDrinkingPlayerIDs = [gameState.players[answerIndex].id.uuidString]
            gameState.lastDrinkAmount = gulps
            gameState.drinkConfirmedIDs = []
            gameState.phase = .drinkResult
            broadcastGameState()
        } else {
            // Reset streak on wrong answer
            if let id = currentID {
                gameState.currentCorrectStreak[id] = 0
            }
            // Wrong answer or timeout — current player drinks
            guard let current = gameState.currentPlayer,
                  let idx = gameState.players.firstIndex(where: { $0.id == current.id }) else { return }
            let gulps = gameState.currentGulps
            gameState.players[idx].drinksConsumed += gulps
            gameState.lastDrinkingPlayerIDs = [current.id.uuidString]
            gameState.lastDrinkAmount = gulps
            gameState.drinkConfirmedIDs = []
            gameState.phase = .drinkResult
            broadcastGameState()
        }
    }

    private func resolveWYR() {
        let votes = gameState.wyrVotes
        let optionAVoters = votes.filter { $0.value == 0 }.map { $0.key }
        let optionBVoters = votes.filter { $0.value == 1 }.map { $0.key }

        // Minority side drinks (if tie, everyone drinks)
        let drinkingIDs: [String]
        if optionAVoters.count < optionBVoters.count {
            drinkingIDs = optionAVoters
        } else if optionBVoters.count < optionAVoters.count {
            drinkingIDs = optionBVoters
        } else {
            drinkingIDs = votes.map { $0.key } // tie: everyone
        }

        let gulps = gameState.currentGulps
        for idString in drinkingIDs {
            if let idx = gameState.players.firstIndex(where: { $0.id.uuidString == idString }) {
                gameState.players[idx].drinksConsumed += gulps
            }
        }
        gameState.lastDrinkingPlayerIDs = drinkingIDs
        gameState.lastDrinkAmount = gulps
        gameState.drinkConfirmedIDs = []
        gameState.phase = .wyrResult
        broadcastGameState()
    }

    func advanceRound() {
        guard isHost else { return }
        if rollForBoozeMoose() { return }
        advanceToNextRound()
    }

    private func advanceToNextRound() {
        // Increment FIRST — prevents mini-game re-triggering on the same round number
        gameState.currentRound += 1

        // Tick down any active rule
        if gameState.activeRuleRoundsLeft > 0 {
            gameState.activeRuleRoundsLeft -= 1
            if gameState.activeRuleRoundsLeft == 0 {
                gameState.activeRule = nil
            }
        }

        if gameState.currentRound > gameState.totalRounds {
            gameState.phase = .gameOver
            broadcastGameState()
            return
        }

        // Mini-game on rounds 4, 8, 12…
        if gameState.currentRound % 4 == 0 {
            if let mg = rollForMiniGame() {
                startMiniGame(mg)
                return
            }
        }

        // Roll for rule card now; store result — we'll apply it after everyone is ready
        showRuleCardAfterReady = rollForRuleCard()

        gameState.currentPlayerIndex = (gameState.currentPlayerIndex + 1) % gameState.players.count
        gameState.readyForNextIDs = []
        gameState.phase = .roundComplete
        broadcastGameState()
        // Wait for all players to press "I'm Ready" — see .readyForNext in processInput
    }

    private func advanceFromRoundComplete() {
        let q = engine.nextQuestion()
        gameState.currentQuestion = q
        gameState.wyrVotes = [:]
        gameState.miniGameScores = [:]
        gameState.miniGameDrinkAssignments = [:]

        if showRuleCardAfterReady {
            gameState.phase = .ruleCard
            broadcastGameState()
            scheduleAction(after: 4.5) {
                self.gameState.phase = .turnIntro
                self.broadcastGameState()
                self.scheduleAction(after: 2.0) {
                    self.transitionToQuestionPhase(q)
                }
            }
        } else {
            gameState.phase = .turnIntro
            broadcastGameState()
            scheduleAction(after: 2.0) {
                self.transitionToQuestionPhase(q)
            }
        }
    }

    /// Returns true if a rule card was drawn (mutates gameState.activeRule).
    @discardableResult
    private func rollForRuleCard() -> Bool {
        guard gameState.ruleCardsEnabled,
              gameState.currentRound > 1,
              Double.random(in: 0...1) < 0.12 else { return false }
        gameState.activeRule = engine.randomRule()
        gameState.activeRuleRoundsLeft = 3
        return true
    }

    // MARK: - BoozeMoose

    /// Returns true if BoozeMoose was triggered (caller should return early)
    @discardableResult
    private func rollForBoozeMoose() -> Bool {
        guard Double.random(in: 0...1) < 0.12 else { return false }
        gameState.boozeMooseCount += 1
        gameState.gulpMultiplier = Int(pow(2.0, Double(gameState.boozeMooseCount)))
        gameState.phase = .boozeMoose
        broadcastGameState()
        // After Moose animation, continue without re-rolling BoozeMoose
        scheduleAction(after: 4.5) {
            self.advanceToNextRound()
        }
        return true
    }

    // MARK: - Mini-games

    private func rollForMiniGame() -> MiniGameType? {
        let roll = Double.random(in: 0...1)
        if roll < 0.35 { return .reactionTest }
        if roll < 0.65 { return .tiltBalance }
        if roll < 0.90 { return .speedTap }
        return nil
    }

    private func startMiniGame(_ type: MiniGameType) {
        gameState.activeMiniGame = type
        gameState.miniGameScores = [:]
        gameState.miniGameDrinkAssignments = [:]
        gameState.phase = .miniGame
        broadcastGameState()
    }

    private func resolveMiniGameScores() {
        guard let mg = gameState.activeMiniGame else { return }
        let scores = gameState.miniGameScores
        let sorted: [(key: String, value: Double)]

        switch mg {
        case .reactionTest:
            sorted = scores.sorted { $0.value < $1.value } // lower ms = better
        case .tiltBalance, .speedTap:
            sorted = scores.sorted { $0.value > $1.value } // higher = better
        }

        // Track mini-game winner (first) and loser (last)
        if let winnerID = sorted.first?.key {
            gameState.miniGameWins[winnerID, default: 0] += 1
        }
        if sorted.count >= 2, let loserID = sorted.last?.key {
            gameState.miniGameLosses[loserID, default: 0] += 1
        }

        // Bottom 3 drink: last = 3×base, 2nd-last = 2×base, 3rd-last = 1×base
        var assignments: [String: Int] = [:]
        let drinkPositions = [(sorted.count - 1, 3), (sorted.count - 2, 2), (sorted.count - 3, 1)]
        for (pos, multiplier) in drinkPositions {
            guard pos >= 0 else { continue }
            let playerID = sorted[pos].key
            assignments[playerID] = gameState.currentGulps * multiplier
        }

        // Apply drinks
        for (idString, gulps) in assignments {
            if let idx = gameState.players.firstIndex(where: { $0.id.uuidString == idString }) {
                gameState.players[idx].drinksConsumed += gulps
            }
        }

        gameState.miniGameDrinkAssignments = assignments
        gameState.phase = .miniGameResult
        broadcastGameState()
        scheduleAdvance(after: 4.0)
    }

    // MARK: - Helpers

    private func scheduleAdvance(after delay: Double) {
        scheduleAction(after: delay) { self.advanceRound() }
    }

    private func scheduleAction(after delay: Double, action: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: action)
    }

    // MARK: - Session teardown

    func leaveGame() {
        profileRetryTask?.cancel()
        multipeerService?.disconnect()
        multipeerService = nil
        gameState = .lobbyDefault()
        isHost = false
        hasHostAcknowledgedProfile = false
        disconnectedPlayers.removeAll()
        peerPlayerMap.removeAll()
        appPhase = .mainMenu
    }

    func restartGame() {
        guard isHost else { return }
        for i in gameState.players.indices {
            gameState.players[i].drinksConsumed = 0
            gameState.players[i].isReady = true
        }
        gameState.correctAnswers = [:]
        gameState.timesTargeted = [:]
        gameState.miniGameWins = [:]
        gameState.miniGameLosses = [:]
        gameState.currentCorrectStreak = [:]
        startGame()
    }
}

// MARK: - MultipeerServiceDelegate

extension GameViewModel: MultipeerServiceDelegate {
    nonisolated func receivedData(_ data: Data, from peerID: MCPeerID) {
        let displayName = peerID.displayName
        Task { @MainActor in
            guard let message = try? JSONDecoder().decode(NetworkMessage.self, from: data) else { return }
            self.handle(message: message, fromPeerDisplayName: displayName)
        }
    }

    nonisolated func peerDidConnect(_ peerID: MCPeerID) {
        Task { @MainActor in
            // MC's .connected callback can fire before the data channel is fully
            // operational — sending immediately often results in silent data loss,
            // especially over Bluetooth.  A short delay lets the transport settle.
            try? await Task.sleep(nanoseconds: 600_000_000) // 0.6 s

            if self.isHost {
                self.broadcastGameState()
            } else {
                // Retry profileUpdate until the host acknowledges us
                self.startProfileUpdateRetry()
            }
        }
    }

    /// Repeatedly sends profileUpdate until the host's game-state broadcast
    /// includes us (or we hit the retry limit).
    private func startProfileUpdateRetry() {
        profileRetryTask?.cancel()
        profileRetryTask = Task {
            for attempt in 0..<6 {
                guard !Task.isCancelled else { return }
                guard !self.hasHostAcknowledgedProfile else { return }

                // After the first send, wait before retrying
                if attempt > 0 {
                    try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 s
                    guard !Task.isCancelled else { return }
                    guard !self.hasHostAcknowledgedProfile else { return }
                }

                let input = PlayerInput(
                    type: .profileUpdate,
                    playerName: self.pendingName,
                    profilePic: self.myPendingPic
                )
                self.sendInput(input)
            }
        }
    }

    nonisolated func peerDidDisconnect(_ peerID: MCPeerID) {
        let displayName = peerID.displayName
        Task { @MainActor in
            self.disconnectedPlayerName = displayName
            if self.isHost {
                if let playerID = self.peerPlayerMap[displayName] {
                    // Stash player state so they can rejoin with their score intact
                    if let player = self.gameState.players.first(where: { $0.id == playerID }) {
                        self.disconnectedPlayers[playerID] = player
                    }
                    self.gameState.players.removeAll { $0.id == playerID }
                    self.peerPlayerMap.removeValue(forKey: displayName)
                } else {
                    // Fallback for peers that disconnected before sending any input
                    self.gameState.players.removeAll { $0.name == displayName }
                }
                self.broadcastGameState()
            }
        }
    }
}
