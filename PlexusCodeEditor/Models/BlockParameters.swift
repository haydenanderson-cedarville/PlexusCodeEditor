import Foundation

enum BlockCategory: String, CaseIterable, Identifiable {
    case all = "All", events = "Events", control = "Control", movement = "Movement"
    case variables = "Variables", map = "Map", entities = "Entities", output = "Output"
    var id: String { rawValue }
}

enum BlockParameter: String, Identifiable {
    case name, target, x, y, width, height, scrolling, owner, variable, minimum, maximum
    case velocityX, velocityY, variables, contact, edge, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .name: "Entity name"
        case .target: "Target"
        case .x: "X"
        case .y: "Y"
        case .width: "Width"
        case .height: "Height"
        case .scrolling: "Scrolling"
        case .owner: "Variable owner"
        case .variable: "Variable name"
        case .minimum: "Minimum"
        case .maximum: "Maximum"
        case .velocityX: "X speed"
        case .velocityY: "Y speed"
        case .variables: "Initial variables"
        case .contact: "On player contact"
        case .edge: "Edge"
        case .other: "Touching"
        }
    }

    var choices: [String] {
        switch self {
        case .scrolling: ["true", "false"]
        case .contact: ["none", "win", "lose"]
        case .edge: ["any", "left", "right", "top", "bottom"]
        default: []
        }
    }
}

extension BlockKind {
    var isBranch: Bool { [.condition, .ifVariable, .ifEdge, .ifTouching, .repeatLoop].contains(self) }
    var isTerminal: Bool { [.end, .win, .lose].contains(self) }
    var hasValue: Bool {
        [.message, .setCounter, .addCounter, .condition, .move, .moveVertical,
         .moveHorizontalWhileHeld, .moveVerticalWhileHeld, .color, .wait, .repeatLoop,
         .setVariable, .addVariable, .ifVariable, .win, .lose].contains(self)
    }
    var valueLabel: String {
        switch self {
        case .wait: "Seconds"
        case .repeatLoop: "Repetitions"
        case .message, .win, .lose: "Message"
        case .moveHorizontalWhileHeld, .moveVerticalWhileHeld: "Speed"
        default: "Value"
        }
    }

    var parameters: [BlockParameter] {
        switch self {
        case .setPosition, .moveEntity: [.target, .x, .y]
        case .ifEdge: [.target, .edge]
        case .randomNumber: [.owner, .variable, .minimum, .maximum]
        case .setVariable, .addVariable, .ifVariable: [.owner, .variable]
        case .defineMap: [.width, .height, .scrolling]
        case .spawnEnemy: [.name, .x, .y, .velocityX, .velocityY, .contact, .variables]
        case .spawnGoal: [.name, .x, .y, .contact, .variables]
        case .spawnWall: [.name, .x, .y, .width, .height]
        case .setEntityVelocity: [.target, .velocityX, .velocityY]
        case .removeEntity: [.target]
        case .ifTouching: [.target, .other]
        default: []
        }
    }

    func defaultArgument(_ field: BlockParameter) -> String {
        switch field {
        case .name: self == .spawnEnemy ? "enemy1" : self == .spawnGoal ? "goal1" : "wall1"
        case .target: self == .setPosition || self == .ifEdge || self == .ifTouching ? "player" : "enemy1"
        case .owner: "global"
        case .variable: "score"
        case .x, .y: self == .spawnEnemy || self == .spawnGoal || self == .spawnWall ? "3" : "0"
        case .width: self == .defineMap ? "20" : "1"
        case .height: self == .defineMap ? "12" : "1"
        case .scrolling: "true"
        case .minimum: "1"
        case .maximum: "6"
        case .velocityX, .velocityY: "0"
        case .variables: self == .spawnEnemy ? "health=3" : ""
        case .contact: self == .spawnEnemy ? "lose" : "win"
        case .edge: "any"
        case .other: "enemy"
        }
    }

    var category: BlockCategory {
        switch self {
        case .start, .onUp, .onDown, .onLeft, .onRight: .events
        case .wait, .repeatLoop, .end, .win, .lose: .control
        case .move, .moveVertical, .moveHorizontalWhileHeld, .moveVerticalWhileHeld, .setPosition, .ifEdge: .movement
        case .setCounter, .addCounter, .condition, .randomNumber, .setVariable, .addVariable, .ifVariable: .variables
        case .defineMap, .spawnWall: .map
        case .spawnEnemy, .spawnGoal, .moveEntity, .setEntityVelocity, .removeEntity, .ifTouching: .entities
        case .message, .color: .output
        }
    }

    var symbol: String {
        switch self {
        case .onUp: "arrow.up"
        case .onDown: "arrow.down"
        case .onLeft: "arrow.left"
        case .onRight: "arrow.right"
        case .start: "play.fill"
        case .message: "text.bubble"
        case .setCounter, .setVariable: "number"
        case .addCounter, .addVariable: "plus"
        case .condition, .ifVariable, .ifEdge, .ifTouching: "arrow.triangle.branch"
        case .move: "arrow.left.and.right"
        case .moveVertical: "arrow.up.and.down"
        case .moveHorizontalWhileHeld: "arrow.left.and.right.circle"
        case .moveVerticalWhileHeld: "arrow.up.and.down.circle"
        case .color: "paintpalette"
        case .end: "stop.fill"
        case .wait: "hourglass"
        case .repeatLoop: "repeat"
        case .setPosition: "location"
        case .randomNumber: "dice"
        case .defineMap: "square.grid.3x3"
        case .spawnWall: "square.fill"
        case .spawnEnemy: "bolt.shield"
        case .spawnGoal: "flag.checkered"
        case .moveEntity: "arrow.up.and.down.and.arrow.left.and.right"
        case .setEntityVelocity: "speedometer"
        case .removeEntity: "minus.circle"
        case .win: "trophy"
        case .lose: "xmark.octagon"
        }
    }
}
