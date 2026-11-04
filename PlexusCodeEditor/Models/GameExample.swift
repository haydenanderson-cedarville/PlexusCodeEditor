import Foundation

extension Program {
    static var gameExample: Program {
        func block(_ kind: BlockKind, _ value: String = "", _ arguments: [BlockParameter: String] = [:]) -> CodeBlock {
            var result = CodeBlock(kind: kind, value: value, x: 0, y: 0)
            for (key, value) in arguments { result.setArgument(key, to: value) }
            return result
        }
        var setup = [
            block(.start),
            block(.defineMap, "", [.width: "16", .height: "10", .scrolling: "true"]),
            block(.setPosition, "", [.target: "player", .x: "1", .y: "1"]),
            block(.spawnWall, "", [.name: "wall1", .x: "4", .y: "2", .width: "1", .height: "6"]),
            block(.spawnWall, "", [.name: "wall2", .x: "9", .y: "1", .width: "1", .height: "5"]),
            block(.spawnEnemy, "", [.name: "guard1", .x: "6", .y: "4", .velocityX: "1",
                                    .velocityY: "0", .contact: "lose", .variables: "health=3,damage=1"]),
            block(.spawnGoal, "", [.name: "exit1", .x: "14", .y: "8", .contact: "win", .variables: "points=10"]),
            block(.setVariable, "0", [.owner: "global", .variable: "score"]),
            block(.randomNumber, "", [.owner: "global", .variable: "luck", .minimum: "1", .maximum: "6"]),
            block(.repeatLoop, "2"),
            block(.addVariable, "1", [.owner: "global", .variable: "score"]),
            block(.wait, "0.1"),
            block(.message, "Reach the flag. Avoid the red guard. Hold arrows to move."),
            block(.end)
        ]
        for index in 0..<(setup.count - 1) { setup[index].next = setup[index + 1].id }
        setup[11].next = setup[9].id
        setup[9].otherwise = setup[12].id
        var blocks = setup
        for direction in InputDirection.allCases {
            var entry = block(direction.blockKind)
            let kind: BlockKind = direction == .up || direction == .down ? .moveVerticalWhileHeld : .moveHorizontalWhileHeld
            let negative = direction == .up || direction == .left
            let move = block(kind, negative ? "-3" : "3")
            entry.next = move.id
            blocks.append(contentsOf: [entry, move])
        }
        // Six rows per column keep a larger graph readable and fully editable.
        for index in blocks.indices {
            blocks[index].x = 130 + Double(index / 6) * 260
            blocks[index].y = 85 + Double(index % 6) * 145
        }
        var program = Program(blocks: blocks)
        program.reset()
        return program
    }
}
