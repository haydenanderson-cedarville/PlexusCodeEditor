/*
Purpose: Defines block kinds, individual blocks, and execution-log entries.
MVVM: Model data used by Program and EditorViewModel; no SwiftUI dependency.
Members:
- BlockKind.id supplies stable identity for the block library.
- inputDirection identifies arrow events; isEntryPoint marks Start and input blocks.
- regularKinds lists the non-directional shelf items; arrows use a separate WASD layout.
- title, detail, and defaultValue describe each kind and its initial input.
- CodeBlock stores an ID, value, canvas coordinates, and outgoing connection IDs.
- comparisonOperator gets the saved comparison or >= for older projects; its setter stores a choice.
- CodeBlock.title includes the selected comparison for IF blocks.
- ExecutionEntry stores one identifiable log message.
There are no explicit functions; Swift synthesizes initializers, equality, and Codable support.
*/

import Foundation

enum BlockKind: String, CaseIterable, Identifiable, Codable {
    case onUp, onDown, onLeft, onRight
    case start, message, setCounter, addCounter, condition, move, moveVertical, moveHorizontalWhileHeld, moveVerticalWhileHeld, color, end
    case wait, repeatLoop, setPosition, ifEdge, randomNumber
    case setVariable, addVariable, ifVariable
    case defineMap, spawnEnemy, spawnGoal, spawnWall, moveEntity, setEntityVelocity, removeEntity, ifTouching, win, lose
    var id: String { rawValue }

    var inputDirection: InputDirection? {
        switch self {
        case .onUp: .up
        case .onDown: .down
        case .onLeft: .left
        case .onRight: .right
        default: nil
        }
    }

    var isEntryPoint: Bool { self == .start || inputDirection != nil }
    static var regularKinds: [BlockKind] { allCases.filter { $0.inputDirection == nil } }

    var title: String {
        switch self {
        case .onUp: "When Up pressed"
        case .onDown: "When Down pressed"
        case .onLeft: "When Left pressed"
        case .onRight: "When Right pressed"
        case .start: "Start"
        case .message: "Show message"
        case .setCounter: "Set counter"
        case .addCounter: "Add to counter"
        case .condition: "If counter"
        case .move: "Move horizontally"
        case .moveVertical: "Move vertically"
        case .moveHorizontalWhileHeld: "Move X while held"
        case .moveVerticalWhileHeld: "Move Y while held"
        case .color: "Change color"
        case .end: "Finish"
        case .wait: "Wait"
        case .repeatLoop: "Repeat"
        case .setPosition: "Set position"
        case .ifEdge: "If at edge"
        case .randomNumber: "Random number"
        case .setVariable: "Set variable"
        case .addVariable: "Add to variable"
        case .ifVariable: "If variable"
        case .defineMap: "Define map"
        case .spawnEnemy: "Spawn enemy"
        case .spawnGoal: "Spawn goal"
        case .spawnWall: "Spawn wall"
        case .moveEntity: "Move entity"
        case .setEntityVelocity: "Entity velocity"
        case .removeEntity: "Remove entity"
        case .ifTouching: "If touching"
        case .win: "Win game"
        case .lose: "Lose game"
        }
    }
    var detail: String {
        switch self {
        case .onUp, .onDown, .onLeft, .onRight: "Starts from its arrow button"
        case .start: "The entry point"
        case .message: "Speak in the preview"
        case .setCounter: "Give counter a value"
        case .addCounter: "Increase or decrease"
        case .condition: "Choose between two paths"
        case .move: "Points: positive right, negative left"
        case .moveVertical: "Points: positive down, negative up"
        case .moveHorizontalWhileHeld: "Points/sec: right +, left −"
        case .moveVerticalWhileHeld: "Points/sec: down +, up −"
        case .color: "Choose blue, mint or pink"
        case .end: "End this path"
        case .wait: "Pause this path for 0...60 seconds"
        case .repeatLoop: "Body loops back here; Done exits"
        case .setPosition: "Place player or entity at X, Y"
        case .ifEdge: "Branch at a map boundary"
        case .randomNumber: "Store a random whole number"
        case .setVariable: "Assign a named number"
        case .addVariable: "Change a named number"
        case .ifVariable: "Compare a named number"
        case .defineMap: "Grid dimensions: 2...64 tiles"
        case .spawnEnemy: "Named enemy with optional patrol"
        case .spawnGoal: "A tile that can win or lose"
        case .spawnWall: "A solid rectangle of tiles"
        case .moveEntity: "Move a named entity by X, Y"
        case .setEntityVelocity: "Set automatic tile movement"
        case .removeEntity: "Remove a named entity"
        case .ifTouching: "Test contact with an entity or kind"
        case .win: "Win and stop the game"
        case .lose: "Lose and stop the game"
        }
    }
    var defaultValue: String {
        switch self {
        case .message: "Hello, world!"
        case .setCounter: "3"
        case .addCounter: "1"
        case .condition: "3"
        case .move, .moveVertical: "40"
        case .moveHorizontalWhileHeld, .moveVerticalWhileHeld: "60"
        case .color: "mint"
        case .wait: "1"
        case .repeatLoop: "3"
        case .setVariable, .addVariable, .ifVariable: "1"
        default: ""
        }
    }
}

struct CodeBlock: Identifiable, Equatable, Codable {
    var id = UUID()
    let kind: BlockKind
    var value: String
    var x: Double
    var y: Double
    var next: UUID?
    var otherwise: UUID?
    // Older projects have no comparison key and continue to use >=.
    var comparison: ComparisonOperator?
    // Optional dictionary keeps older projects decodable and allows new parameter fields.
    var arguments: [String: String]?

    func argument(_ parameter: BlockParameter) -> String {
        arguments?[parameter.rawValue] ?? kind.defaultArgument(parameter)
    }

    mutating func setArgument(_ parameter: BlockParameter, to value: String) {
        if arguments == nil { arguments = [:] }
        arguments?[parameter.rawValue] = value
    }

    var summary: String {
        switch kind {
        case .setVariable, .addVariable, .ifVariable:
            return "\(argument(.owner)).\(argument(.variable)): \(value)"
        case .setPosition, .moveEntity:
            return "\(argument(.target)): (\(argument(.x)), \(argument(.y)))"
        case .spawnEnemy, .spawnGoal, .spawnWall:
            return "\(argument(.name)): (\(argument(.x)), \(argument(.y)))"
        case .defineMap:
            return "\(argument(.width)) × \(argument(.height)) tiles"
        case .randomNumber:
            return "\(argument(.variable)): \(argument(.minimum))...\(argument(.maximum))"
        case .repeatLoop: return "\(value) repetitions"
        case .wait: return "\(value) seconds"
        default:
            if !value.isEmpty { return value }
            return kind.parameters.prefix(3).map { "\($0.label): \(argument($0))" }.joined(separator: " · ")
        }
    }

    var comparisonOperator: ComparisonOperator {
        get { comparison ?? .greaterThanOrEqual }
        set { comparison = newValue }
    }

    var title: String {
        kind == .condition ? "If counter \(comparisonOperator.rawValue)" : kind.title
    }
}

struct ExecutionEntry: Identifiable, Equatable {
    let id = UUID()
    let text: String
}
