/*
Program owns graph execution and game state. Block arguments are validated before
mutation; GameSimulation handles collision and elapsed-time movement.
*/
import Foundation
import CoreGraphics

struct Program {
    var blocks: [CodeBlock] = []
    var counter = 0
    var message = "Program output"
    var characterX = 0.0
    var characterY = 0.0
    var characterColor = "mint"
    var map: GameMap?
    var entities: [GameEntity] = []
    var variables: [String: Double] = [:]
    var playerVariables: [String: Double] = [:]
    var outcome: GameOutcome = .playing
    var runtimeError: String?
    var delayAfterStep: Double?
    var nextID: UUID?
    var activeID: UUID?
    var visited: [UUID] = []
    var log: [ExecutionEntry] = []
    var isFinished = false
    private var stepsInPath = 0
    private var repeatCounts: [UUID: Int] = [:]
    private var activeInput: InputDirection?
    private var heldInputs: Set<InputDirection> = []
    private var horizontalSpeeds: [InputDirection: Double] = [:]
    private var verticalSpeeds: [InputDirection: Double] = [:]

    var inputDirections: [InputDirection] {
        InputDirection.allCases.filter { direction in
            blocks.contains { $0.kind.inputDirection == direction }
        }
    }

    var hasContinuousMotion: Bool {
        horizontalSpeeds.values.contains { $0 != 0 } || verticalSpeeds.values.contains { $0 != 0 }
    }

    var hasSimulationMotion: Bool {
        hasContinuousMotion || entities.contains { $0.velocityX != 0 || $0.velocityY != 0 }
    }

    var sessionEnded: Bool { outcome != .playing || runtimeError != nil }

    mutating func setInputHeld(_ direction: InputDirection, held: Bool) {
        if held { heldInputs.insert(direction) }
        else {
            heldInputs.remove(direction)
            horizontalSpeeds[direction] = nil
            verticalSpeeds[direction] = nil
        }
    }

    mutating func stopMotion() {
        heldInputs = []
        horizontalSpeeds = [:]
        verticalSpeeds = [:]
        activeInput = nil
        for index in entities.indices {
            entities[index].velocityX = 0
            entities[index].velocityY = 0
        }
    }

    mutating func advanceMotion(seconds: Double) {
        guard !sessionEnded, seconds.isFinite, seconds > 0 else { return }
        // Subdivide time for moving enemies and player contact, even during a delayed frame.
        let duration = min(seconds, 0.1)
        let slices = max(1, Int(ceil(duration / 0.016)))
        for _ in 0..<slices {
            let dt = duration / Double(slices)
            movePlayer(dx: horizontalSpeeds.values.reduce(0, +) * dt,
                       dy: verticalSpeeds.values.reduce(0, +) * dt)
            guard !sessionEnded else { break }
            advanceEnemies(seconds: dt)
            checkContacts()
            if sessionEnded { break }
        }
    }

    @discardableResult
    mutating func beginInput(_ direction: InputDirection) -> Bool {
        guard !sessionEnded,
              let entry = blocks.first(where: { $0.kind.inputDirection == direction }) else { return false }
        activeInput = direction
        nextID = entry.id
        activeID = nil
        visited = []
        stepsInPath = 0
        repeatCounts = [:]
        isFinished = false
        return true
    }

    mutating func reset() {
        counter = 0
        message = "Program output"
        characterX = 0
        characterY = 0
        stopMotion()
        characterColor = "mint"
        map = nil
        entities = []
        variables = [:]
        playerVariables = [:]
        outcome = .playing
        runtimeError = nil
        delayAfterStep = nil
        nextID = blocks.first(where: { $0.kind == .start })?.id
        activeID = nil
        visited = []
        log = []
        repeatCounts = [:]
        stepsInPath = 0
        isFinished = nextID == nil && !inputDirections.isEmpty
    }

    mutating func step() {
        guard !isFinished, !sessionEnded else { return }
        delayAfterStep = nil
        guard stepsInPath < 10000 else {
            fail("Stopped after 10000 steps. Check your loop.")
            return
        }
        guard let id = nextID, let block = blocks.first(where: { $0.id == id }) else {
            fail("Connect a Start block and an outgoing path to continue.")
            return
        }
        activeID = id
        visited.append(id)
        if visited.count > 200 { visited.removeFirst() }
        stepsInPath += 1
        do {
            let destination = try execute(block)
            if sessionEnded || block.kind == .end { return }
            record("\(block.title) \(block.summary)")
            nextID = destination
            if destination == nil { finish("Path finished.") }
        } catch {
            fail(error.localizedDescription)
        }
    }

    private mutating func execute(_ block: CodeBlock) throws -> UUID? {
        var destination = block.next
        switch block.kind {
        case .start, .onUp, .onDown, .onLeft, .onRight: break
        case .message: message = block.value
        case .setCounter, .addCounter, .condition:
            let value = try integer(block.value, range: -100000...100000)
            switch block.kind {
            case .setCounter: counter = value
            case .addCounter:
                let result = counter.addingReportingOverflow(value)
                guard !result.overflow else { throw ProgramError.invalid("Counter overflow.") }
                counter = result.partialValue
            default: destination = block.comparisonOperator.evaluate(counter, value) ? block.next : block.otherwise
            }
        case .move, .moveVertical, .moveHorizontalWhileHeld, .moveVerticalWhileHeld:
            let isContinuous = block.kind == .moveHorizontalWhileHeld || block.kind == .moveVerticalWhileHeld
            let distance = try number(block.value, limit: isContinuous ? 1000 : 1_000_000_000)
            switch block.kind {
            case .move: movePlayer(dx: distance, dy: 0)
            case .moveVertical: movePlayer(dx: 0, dy: distance)
            default:
                guard let direction = activeInput else {
                    throw ProgramError.invalid("Connect a while-held movement block after an arrow input.")
                }
                if heldInputs.contains(direction) {
                    if block.kind == .moveHorizontalWhileHeld { horizontalSpeeds[direction] = distance }
                    else { verticalSpeeds[direction] = distance }
                }
            }
        case .color:
            guard ["mint", "blue", "pink"].contains(block.value.lowercased()) else {
                throw ProgramError.invalid("Color must be mint, blue or pink.")
            }
            characterColor = block.value.lowercased()
        case .end: finish("Path finished.")
        case .wait: delayAfterStep = try number(block.value, range: 0...60)
        case .repeatLoop:
            let count = try integer(block.value, range: 0...100)
            let completed = repeatCounts[block.id, default: 0]
            if completed < count {
                repeatCounts[block.id] = completed + 1
                destination = block.next
            } else {
                repeatCounts[block.id] = nil
                destination = block.otherwise
            }
        case .setVariable, .addVariable, .ifVariable:
            let owner = block.argument(.owner)
            let name = block.argument(.variable)
            let value = try number(block.value)
            if block.kind == .ifVariable {
                let current = try variable(name, owner: owner)
                destination = compare(current, value, using: block.comparisonOperator) ? block.next : block.otherwise
            } else {
                let result = block.kind == .addVariable ? try variable(name, owner: owner) + value : value
                try setVariable(name, owner: owner, value: result)
            }
        case .randomNumber:
            let minimum = try integer(block.argument(.minimum), range: -100000...100000)
            let maximum = try integer(block.argument(.maximum), range: -100000...100000)
            guard minimum <= maximum else { throw ProgramError.invalid("Random minimum must not exceed maximum.") }
            try setVariable(block.argument(.variable), owner: block.argument(.owner),
                            value: Double(Int.random(in: minimum...maximum)))
        case .ifEdge:
            let position = try position(of: block.argument(.target))
            let edge = block.argument(.edge)
            guard ["any", "left", "right", "top", "bottom"].contains(edge) else {
                throw ProgramError.invalid("Choose a valid edge.")
            }
            let left = map == nil ? -100.0 : 0
            let right = map.map { Double($0.columns - 1) } ?? 100
            let top = map == nil ? -100.0 : 0
            let bottom = map.map { Double($0.rows - 1) } ?? 100
            let checks = ["left": position.x <= left + 0.001, "right": position.x >= right - 0.001,
                          "top": position.y <= top + 0.001, "bottom": position.y >= bottom - 0.001]
            let atEdge = edge == "any" ? checks.values.contains(true) : checks[edge] == true
            destination = atEdge ? block.next : block.otherwise
        case .ifTouching:
            let contact = try isTouching(target: block.argument(.target), other: block.argument(.other))
            destination = contact ? block.next : block.otherwise
        case .win, .lose:
            endGame(block.kind == .win ? .won : .lost, message: block.value)
        case .defineMap, .spawnEnemy, .spawnGoal, .spawnWall, .setPosition, .moveEntity, .setEntityVelocity, .removeEntity:
            try executeWorldBlock(block)
        }
        return destination
    }

    mutating func finish(_ text: String) {
        record(text)
        nextID = nil
        isFinished = true
    }

    mutating func fail(_ text: String) {
        runtimeError = text
        stopMotion()
        finish(text)
    }

    mutating func endGame(_ result: GameOutcome, message text: String = "") {
        guard outcome == .playing else { return }
        outcome = result
        message = text.isEmpty ? result.title : text
        stopMotion()
        finish(message)
    }

    mutating func record(_ text: String) {
        log.append(ExecutionEntry(text: text))
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    static var example: Program {
        var start = CodeBlock(kind: .start, value: "", x: 360, y: 85)
        var counter = CodeBlock(kind: .setCounter, value: "3", x: 360, y: 225)
        var condition = CodeBlock(kind: .condition, value: "3", x: 360, y: 365)
        var yes = CodeBlock(kind: .message, value: "You made it happen!", x: 210, y: 525)
        var no = CodeBlock(kind: .message, value: "Try a bigger number.", x: 520, y: 525)
        let end = CodeBlock(kind: .end, value: "", x: 360, y: 695)
        start.next = counter.id
        counter.next = condition.id
        condition.next = yes.id
        condition.otherwise = no.id
        yes.next = end.id
        no.next = end.id
        var program = Program(blocks: [start, counter, condition, yes, no, end])
        program.reset()
        return program
    }
}
