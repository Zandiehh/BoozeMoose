import Foundation

enum PlayerTitle: String {
    case onFire        = "On Fire"
    case partyAnimal   = "Party Animal"
    case bullseye      = "Bullseye"
    case triviaMonarch = "Trivia Monarch"
    case miniGameChamp = "Mini-Game Champ"
    case miniGameFlop  = "Mini-Game Flop"
    case lightweight   = "Lightweight"
    case survivor      = "Survivor"
}

extension GameState {
    /// Computes the title for a player based on current stats. Returns nil if no title applies.
    func title(for playerID: String) -> PlayerTitle? {
        // 1. On Fire — 3+ consecutive correct answers
        if (currentCorrectStreak[playerID] ?? 0) >= 3 {
            return .onFire
        }

        // 2. Party Animal — most drinks (strictly highest, >0)
        if let (topID, topDrinks) = strictlyHighest(among: players, keyPath: \.drinksConsumed),
           topDrinks > 0, topID == playerID {
            return .partyAnimal
        }

        // 3. Bullseye — most targeted by others (2+, strictly highest)
        if let (topID, topCount) = strictlyHighestDict(timesTargeted),
           topCount >= 2, topID == playerID {
            return .bullseye
        }

        // 4. Trivia Monarch — most correct answers (3+, strictly highest)
        if let (topID, topCount) = strictlyHighestDict(correctAnswers),
           topCount >= 3, topID == playerID {
            return .triviaMonarch
        }

        // 5. Mini-Game Champ — most mini-game wins (1+, strictly highest)
        if let (topID, topCount) = strictlyHighestDict(miniGameWins),
           topCount >= 1, topID == playerID {
            return .miniGameChamp
        }

        // 6. Mini-Game Flop — most mini-game losses (2+, strictly highest)
        if let (topID, topCount) = strictlyHighestDict(miniGameLosses),
           topCount >= 2, topID == playerID {
            return .miniGameFlop
        }

        // 7. Lightweight — fewest drinks (after round 3)
        if currentRound > 3,
           let (lowID, _) = strictlyLowest(among: players, keyPath: \.drinksConsumed),
           lowID == playerID {
            return .lightweight
        }

        // 8. Survivor — 0 drinks (after round 2)
        if currentRound > 2,
           let p = players.first(where: { $0.id.uuidString == playerID }),
           p.drinksConsumed == 0 {
            return .survivor
        }

        return nil
    }

    // MARK: - Helpers

    /// Returns (playerID, value) of the strictly highest player for a Player keyPath.
    private func strictlyHighest(among players: [Player], keyPath: KeyPath<Player, Int>) -> (String, Int)? {
        guard players.count >= 2 else { return nil }
        let sorted = players.sorted { $0[keyPath: keyPath] > $1[keyPath: keyPath] }
        let top = sorted[0]
        let second = sorted[1]
        guard top[keyPath: keyPath] > second[keyPath: keyPath] else { return nil }
        return (top.id.uuidString, top[keyPath: keyPath])
    }

    /// Returns (playerID, value) of the strictly lowest player for a Player keyPath.
    private func strictlyLowest(among players: [Player], keyPath: KeyPath<Player, Int>) -> (String, Int)? {
        guard players.count >= 2 else { return nil }
        let sorted = players.sorted { $0[keyPath: keyPath] < $1[keyPath: keyPath] }
        let low = sorted[0]
        let second = sorted[1]
        guard low[keyPath: keyPath] < second[keyPath: keyPath] else { return nil }
        return (low.id.uuidString, low[keyPath: keyPath])
    }

    /// Returns (key, value) of the strictly highest entry in a [String: Int] dictionary.
    private func strictlyHighestDict(_ dict: [String: Int]) -> (String, Int)? {
        let sorted = dict.sorted { $0.value > $1.value }
        guard sorted.count >= 2 else {
            return sorted.first.map { ($0.key, $0.value) }
        }
        guard sorted[0].value > sorted[1].value else { return nil }
        return (sorted[0].key, sorted[0].value)
    }
}
