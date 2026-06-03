import SwiftUI

enum ProfilePic: String, CaseIterable, Identifiable, Codable {
    case bear, car, bird, dog, monkey, fox, ninjafox, goose

    var id: String { rawValue }

    var image: Image { Image(rawValue) }

    var displayName: String {
        switch self {
        case .ninjafox: return "Ninja Fox"
        default:        return rawValue.capitalized
        }
    }
}
