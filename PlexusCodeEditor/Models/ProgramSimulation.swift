import Foundation
import CoreGraphics

extension Program {
    var playerBounds: CGRect {
        CGRect(x: characterX - 0.3, y: characterY - 0.3, width: 0.6, height: 0.6)
    }

    func wallCollision(_ bounds: CGRect, excluding name: String? = nil) -> Bool {
        entities.contains { $0.kind == .wall && $0.id != name && $0.collisionBounds.intersects(bounds) }
    }

    func position(of target: String) throws -> CGPoint {
        if target == "player" { return CGPoint(x: characterX, y: characterY) }
        guard let entity = entities.first(where: { $0.id == target }) else {
            throw ProgramError.invalid("No entity named \(target). Spawn it first.")
        }
        return CGPoint(x: entity.x, y: entity.y)
    }

    func bounded(_ point: CGPoint) -> CGPoint {
        let minValue = map == nil ? -100.0 : 0
        let maxX = map.map { Double($0.columns - 1) } ?? 100
        let maxY = map.map { Double($0.rows - 1) } ?? 100
        return CGPoint(x: min(maxX, max(minValue, point.x)), y: min(maxY, max(minValue, point.y)))
    }

    mutating func place(target: String, x: Double, y: Double) throws {
        let candidate = CGPoint(x: x, y: y)
        guard bounded(candidate) == candidate else {
            throw ProgramError.invalid("Position must be inside the map or −100...100 without a map.")
        }
        let bounds = CGRect(x: x - 0.3, y: y - 0.3, width: 0.6, height: 0.6)
        guard !wallCollision(bounds, excluding: target) else {
            throw ProgramError.invalid("Position is inside a wall.")
        }
        if target == "player" {
            characterX = x
            characterY = y
        } else {
            guard let index = entities.firstIndex(where: { $0.id == target }), entities[index].kind != .wall else {
                throw ProgramError.invalid("Choose player, an enemy, or a goal to position.")
            }
            entities[index].x = x
            entities[index].y = y
        }
    }

    // Small collision steps prevent tunneling across a one-tile wall or trigger.
    // Sliding along the free axis remains possible when one axis is blocked.
    mutating func movePlayer(dx: Double, dy: Double) {
        guard !sessionEnded, dx.isFinite, dy.isFinite else { return }
        let endpoint = bounded(CGPoint(x: characterX + dx, y: characterY + dy))
        let travelX = endpoint.x - characterX
        let travelY = endpoint.y - characterY
        let slices = map == nil ? 1 : max(1, Int(ceil(max(abs(travelX), abs(travelY)) / 0.15)))
        for _ in 0..<slices {
            let candidate = bounded(CGPoint(x: characterX + travelX / Double(slices),
                                            y: characterY + travelY / Double(slices)))
            if !wallCollision(CGRect(x: candidate.x - 0.3, y: characterY - 0.3, width: 0.6, height: 0.6)) {
                characterX = candidate.x
            }
            if !wallCollision(CGRect(x: characterX - 0.3, y: candidate.y - 0.3, width: 0.6, height: 0.6)) {
                characterY = candidate.y
            }
            checkContacts()
            if sessionEnded { break }
        }
    }

    mutating func advanceEnemies(seconds: Double) {
        for index in entities.indices {
            guard !sessionEnded else { return }
            if entities[index].kind == .enemy {
                moveEntity(at: index, dx: entities[index].velocityX * seconds,
                           dy: entities[index].velocityY * seconds, bounce: true)
            }
        }
    }

    mutating func moveEntity(at index: Int, dx: Double, dy: Double, bounce: Bool) {
        guard entities.indices.contains(index), !sessionEnded else { return }
        let slices = max(1, Int(ceil(max(abs(dx), abs(dy)) / 0.15)))
        var blockedX = false
        var blockedY = false
        for _ in 0..<slices {
            let entity = entities[index]
            let desiredX = entity.x + (blockedX ? 0 : dx / Double(slices))
            let desiredY = entity.y + (blockedY ? 0 : dy / Double(slices))
            let candidate = bounded(CGPoint(x: desiredX, y: desiredY))
            if candidate.x != desiredX || wallCollision(CGRect(x: candidate.x - 0.3, y: entity.y - 0.3, width: 0.6, height: 0.6)) {
                blockedX = true
            } else { entities[index].x = candidate.x }
            if candidate.y != desiredY || wallCollision(CGRect(x: entities[index].x - 0.3, y: candidate.y - 0.3, width: 0.6, height: 0.6)) {
                blockedY = true
            } else { entities[index].y = candidate.y }
            checkContacts()
            if sessionEnded { return }
        }
        if bounce {
            if blockedX { entities[index].velocityX *= -1 }
            if blockedY { entities[index].velocityY *= -1 }
        }
    }

    mutating func checkContacts() {
        guard map != nil, !sessionEnded else { return }
        // A hazard wins precedence when a hazard and goal occupy the same location.
        let contacts = entities.filter { $0.kind != .wall && $0.collisionBounds.intersects(playerBounds) }
        if contacts.contains(where: { $0.contact == .lose }) { endGame(.lost) }
        else if contacts.contains(where: { $0.contact == .win }) { endGame(.won) }
    }

    func isTouching(target: String, other: String) throws -> Bool {
        let bounds: CGRect
        if target == "player" { bounds = playerBounds }
        else if let entity = entities.first(where: { $0.id == target }) { bounds = entity.collisionBounds }
        else { throw ProgramError.invalid("No entity named \(target).") }
        // A small tolerance recognizes a solid wall when motion stops just short of it.
        let contactBounds = bounds.insetBy(dx: -0.16, dy: -0.16)
        if other == "player" { return target != "player" && contactBounds.intersects(playerBounds) }
        if let kind = EntityKind(rawValue: other) {
            return entities.contains { $0.id != target && $0.kind == kind && contactBounds.intersects($0.collisionBounds) }
        }
        guard let entity = entities.first(where: { $0.id == other }) else {
            throw ProgramError.invalid("Touching must name an entity, player, enemy, goal, or wall.")
        }
        return entity.id != target && contactBounds.intersects(entity.collisionBounds)
    }
}
