import Foundation
import CoreGraphics

enum GameOutcome: String, CaseIterable, Identifiable, Codable {
    case playing, won, lost
    var id: String { rawValue }
    var title: String {
        switch self {
        case .playing: "Playing"
        case .won: "You win!"
        case .lost: "Game over"
        }
    }
}

enum ContactEffect: String, CaseIterable, Identifiable, Codable {
    case none, win, lose
    var id: String { rawValue }
}

enum EntityKind: String, Codable {
    case enemy, goal, wall
}

struct GameMap: Equatable {
    let columns: Int
    let rows: Int
    let scrollable: Bool
}

struct GameEntity: Identifiable, Equatable {
    // A name is unique within one game; re-instantiating a name updates that entity.
    var id: String
    var kind: EntityKind
    var x: Double
    var y: Double
    var width = 1.0
    var height = 1.0
    var velocityX = 0.0
    var velocityY = 0.0
    var variables: [String: Double] = [:]
    var contact: ContactEffect = .none

    var collisionBounds: CGRect {
        if kind == .wall {
            return CGRect(x: x - 0.5, y: y - 0.5, width: width, height: height)
        }
        return CGRect(x: x - 0.3, y: y - 0.3, width: 0.6, height: 0.6)
    }
}

enum ProgramError: LocalizedError {
    case invalid(String)
    var errorDescription: String? {
        switch self {
        case .invalid(let message): message
        }
    }
}
