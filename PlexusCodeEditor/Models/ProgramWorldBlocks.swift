import Foundation
import CoreGraphics

extension Program {
    mutating func executeWorldBlock(_ block: CodeBlock) throws {
        switch block.kind {
        case .defineMap:
            let columns = try integer(block.argument(.width), range: 2...64)
            let rows = try integer(block.argument(.height), range: 2...64)
            guard let scrolling = Bool(block.argument(.scrolling)) else {
                throw ProgramError.invalid("Scrolling must be true or false.")
            }
            map = GameMap(columns: columns, rows: rows, scrollable: scrolling)
            entities = []
            characterX = 0
            characterY = 0
            stopMotion()
        case .spawnEnemy, .spawnGoal, .spawnWall:
            guard let map else { throw ProgramError.invalid("Run Define map before spawning entities.") }
            let name = block.argument(.name)
            guard validName(name), !["player", "global", "enemy", "goal", "wall", "counter"].contains(name) else {
                throw ProgramError.invalid("Use a unique entity name such as enemy1; player and kind names are reserved.")
            }
            guard entities.contains(where: { $0.id == name }) || entities.count < 128 else {
                throw ProgramError.invalid("A map supports up to 128 entities.")
            }
            let x = try number(block.argument(.x), range: 0...Double(map.columns - 1))
            let y = try number(block.argument(.y), range: 0...Double(map.rows - 1))
            let kind: EntityKind = block.kind == .spawnEnemy ? .enemy : block.kind == .spawnGoal ? .goal : .wall
            var entity = GameEntity(id: name, kind: kind, x: x, y: y)
            if kind == .wall {
                entity.width = Double(try integer(block.argument(.width), range: 1...64))
                entity.height = Double(try integer(block.argument(.height), range: 1...64))
                guard x.rounded() == x, y.rounded() == y,
                      x + entity.width <= Double(map.columns), y + entity.height <= Double(map.rows) else {
                    throw ProgramError.invalid("Wall origin and size must be whole tiles inside the map.")
                }
                guard !entity.collisionBounds.intersects(playerBounds),
                      !entities.contains(where: { $0.id != name && $0.collisionBounds.intersects(entity.collisionBounds) }) else {
                    throw ProgramError.invalid("Place walls in unoccupied tiles.")
                }
            } else {
                guard let contact = ContactEffect(rawValue: block.argument(.contact)) else {
                    throw ProgramError.invalid("Contact must be none, win, or lose.")
                }
                entity.contact = contact
                entity.variables = try parseVariables(block.argument(.variables))
                guard !wallCollision(entity.collisionBounds, excluding: name) else {
                    throw ProgramError.invalid("An entity cannot spawn inside a wall.")
                }
                if kind == .enemy {
                    entity.velocityX = try number(block.argument(.velocityX), limit: 20)
                    entity.velocityY = try number(block.argument(.velocityY), limit: 20)
                }
            }
            if let index = entities.firstIndex(where: { $0.id == name }) { entities[index] = entity }
            else { entities.append(entity) }
            checkContacts()
        case .setPosition, .moveEntity:
            let target = block.argument(.target)
            let x = try number(block.argument(.x), limit: 1000)
            let y = try number(block.argument(.y), limit: 1000)
            if block.kind == .setPosition {
                try place(target: target, x: x, y: y)
            } else if target == "player" {
                movePlayer(dx: x, dy: y)
            } else {
                guard let index = entities.firstIndex(where: { $0.id == target }), entities[index].kind != .wall else {
                    throw ProgramError.invalid("Choose an existing enemy or goal to move.")
                }
                moveEntity(at: index, dx: x, dy: y, bounce: false)
            }
            checkContacts()
        case .setEntityVelocity:
            guard let index = entities.firstIndex(where: { $0.id == block.argument(.target) }),
                  entities[index].kind == .enemy else {
                throw ProgramError.invalid("Choose an existing enemy for automatic movement.")
            }
            let vx = try number(block.argument(.velocityX), limit: 20)
            let vy = try number(block.argument(.velocityY), limit: 20)
            entities[index].velocityX = vx
            entities[index].velocityY = vy
        case .removeEntity:
            guard let index = entities.firstIndex(where: { $0.id == block.argument(.target) }) else {
                throw ProgramError.invalid("Choose an existing entity to remove.")
            }
            entities.remove(at: index)
        default: break
        }
    }
}
