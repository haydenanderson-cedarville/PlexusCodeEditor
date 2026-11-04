import Foundation

extension Program {
    func validName(_ text: String) -> Bool {
        text.range(of: "^[A-Za-z_][A-Za-z0-9_]{0,31}$", options: .regularExpression) != nil
    }

    func number(_ input: String, limit: Double = 1_000_000_000,
                range: ClosedRange<Double>? = nil) throws -> Double {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let result: Double
        if text.hasPrefix("$") {
            let reference = String(text.dropFirst())
            if reference == "counter" { result = Double(counter) }
            else {
                let parts = reference.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                guard parts.count == 1 || parts.count == 2 else {
                    throw ProgramError.invalid("Use $score or $enemy1.health for a variable reference.")
                }
                result = try variable(parts.last ?? "", owner: parts.count == 2 ? parts[0] : "global")
            }
        } else if let value = Double(text) { result = value }
        else { throw ProgramError.invalid("Enter a number or a variable reference such as $score.") }
        guard result.isFinite, abs(result) <= limit, range?.contains(result) ?? true else {
            throw ProgramError.invalid("Number is outside the allowed range\(range.map { " \($0.lowerBound)...\($0.upperBound)" } ?? "").")
        }
        return result
    }

    func integer(_ text: String, range: ClosedRange<Int>) throws -> Int {
        let value = try number(text, range: Double(range.lowerBound)...Double(range.upperBound))
        guard value.rounded() == value else { throw ProgramError.invalid("Enter a whole number.") }
        return Int(value)
    }

    func variable(_ name: String, owner: String) throws -> Double {
        guard validName(name) else { throw ProgramError.invalid("Variable names use letters, numbers, and underscores.") }
        let value: Double?
        if owner == "global" { value = variables[name] }
        else if owner == "player" { value = playerVariables[name] }
        else {
            guard let entity = entities.first(where: { $0.id == owner }) else {
                throw ProgramError.invalid("No entity named \(owner). Spawn it first.")
            }
            value = entity.variables[name]
        }
        guard let value else { throw ProgramError.invalid("Define \(owner).\(name) before using it.") }
        return value
    }

    mutating func setVariable(_ name: String, owner: String, value: Double) throws {
        guard validName(name), value.isFinite, abs(value) <= 1_000_000_000 else {
            throw ProgramError.invalid("Use a valid variable name and a number from −1000000000 to 1000000000.")
        }
        if owner == "global" { variables[name] = value }
        else if owner == "player" { playerVariables[name] = value }
        else {
            guard let index = entities.firstIndex(where: { $0.id == owner }) else {
                throw ProgramError.invalid("No entity named \(owner). Spawn it first.")
            }
            entities[index].variables[name] = value
        }
    }

    func parseVariables(_ text: String) throws -> [String: Double] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [:] }
        var result: [String: Double] = [:]
        for item in text.split(separator: ",", omittingEmptySubsequences: false) {
            let pair = item.split(separator: "=", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard pair.count == 2, validName(pair[0]), result[pair[0]] == nil, result.count < 32 else {
                throw ProgramError.invalid("Initial variables use name=value pairs, e.g. health=3,damage=1 (up to 32).")
            }
            result[pair[0]] = try number(pair[1])
        }
        return result
    }

    func compare(_ left: Double, _ right: Double, using operation: ComparisonOperator) -> Bool {
        switch operation {
        case .greaterThanOrEqual: left >= right
        case .equal: left == right
        case .lessThanOrEqual: left <= right
        case .greaterThan: left > right
        case .lessThan: left < right
        }
    }
}
