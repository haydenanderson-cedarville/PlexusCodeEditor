/*
Purpose: Identifies the four user-input events.
MVVM: Model enum used by event blocks and Program. EditorViewModel translates
these directions into symbols and executes the corresponding connected paths.
Properties:
- id and title provide stable identity and a readable direction name.
- blockKind maps each direction to its event entry block.
There are no explicit functions; Codable preserves direction values if needed.
*/
import Foundation

enum InputDirection: String, CaseIterable, Identifiable, Codable {
    case up, left, down, right

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var blockKind: BlockKind {
        switch self {
        case .up: .onUp
        case .left: .onLeft
        case .down: .onDown
        case .right: .onRight
        }
    }
}
