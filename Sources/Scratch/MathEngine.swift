import Foundation

/// Evaluates expressions on lines starting with `=` and tracks variable assignments
/// from lines of the form `name = expression` (no leading `=`).
enum MathEngine {
    struct Result {
        let line: Int
        let expression: String
        let value: String
    }

    static func evaluate(_ text: String) -> [Result] {
        var results: [Result] = []
        var vars: [String: Double] = [:]

        for (index, raw) in text.components(separatedBy: "\n").enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }

            if line.hasPrefix("=") {
                let expr = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                if !expr.isEmpty, let value = evaluate(expr, vars: vars) {
                    results.append(Result(line: index, expression: expr, value: format(value)))
                }
            } else if let (name, expr) = parseAssignment(line),
                      let value = evaluate(expr, vars: vars) {
                vars[name] = value
                results.append(Result(line: index, expression: "\(name) = \(expr)", value: format(value)))
            }
        }
        return results
    }

    // MARK: - Parsing

    /// Matches `name = expression` where name is a bare identifier and the line
    /// does not start with `=`. The RHS must contain an operator/number/identifier so
    /// plain prose like "thing = whatever" doesn't get mistaken for assignment.
    private static func parseAssignment(_ line: String) -> (String, String)? {
        let pattern = #"^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(line.startIndex..., in: line)
        guard let m = regex.firstMatch(in: line, range: range),
              let nameRange = Range(m.range(at: 1), in: line),
              let exprRange = Range(m.range(at: 2), in: line) else { return nil }
        let expr = String(line[exprRange])
        // Heuristic: RHS must look math-y (contain digits or a known identifier reference).
        guard expr.range(of: #"[0-9]"#, options: .regularExpression) != nil else { return nil }
        return (String(line[nameRange]), expr)
    }

    // MARK: - Evaluation

    private static func evaluate(_ expression: String, vars: [String: Double]) -> Double? {
        let withVars = substituteVars(expression, vars: vars)
        let withPercent = handlePercentages(withVars)
        let normalized = floatify(withPercent)
        let ns = NSExpression(format: normalized)
        let value = ns.expressionValue(with: nil, context: nil)
        return (value as? NSNumber)?.doubleValue
    }

    private static func substituteVars(_ expression: String, vars: [String: Double]) -> String {
        var result = expression
        // Replace whole-word identifier matches; longer names first to avoid prefix collisions.
        for name in vars.keys.sorted(by: { $0.count > $1.count }) {
            let pattern = "\\b\(NSRegularExpression.escapedPattern(for: name))\\b"
            let value = String(vars[name]!)
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(result.startIndex..., in: result)
                result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: value)
            }
        }
        return result
    }

    /// Rewrites colloquial percentages:
    ///   "100 + 15%"  → "100 * (1 + 15.0/100)"
    ///   "100 - 15%"  → "100 * (1 - 15.0/100)"
    ///   "100 * 15%"  → "100 * (15.0/100)"
    ///   "100 / 15%"  → "100 / (15.0/100)"
    ///   bare "15%"   → "(15.0/100)"
    private static func handlePercentages(_ expression: String) -> String {
        var result = expression

        // X op Y%
        let opPattern = #"(\d+(?:\.\d+)?)\s*([+\-*/])\s*(\d+(?:\.\d+)?)\s*%"#
        if let regex = try? NSRegularExpression(pattern: opPattern) {
            while let m = regex.firstMatch(in: result, range: NSRange(result.startIndex..., in: result)),
                  let full = Range(m.range, in: result),
                  let lhsR = Range(m.range(at: 1), in: result),
                  let opR = Range(m.range(at: 2), in: result),
                  let rhsR = Range(m.range(at: 3), in: result) {
                let lhs = result[lhsR]
                let op = result[opR]
                let rhs = result[rhsR]
                let replacement: String
                switch op {
                case "+": replacement = "(\(lhs) * (1 + \(rhs)/100.0))"
                case "-": replacement = "(\(lhs) * (1 - \(rhs)/100.0))"
                case "*": replacement = "(\(lhs) * (\(rhs)/100.0))"
                case "/": replacement = "(\(lhs) / (\(rhs)/100.0))"
                default: replacement = String(result[full])
                }
                result.replaceSubrange(full, with: replacement)
            }
        }

        // Bare Y%
        let barePattern = #"(\d+(?:\.\d+)?)\s*%"#
        if let regex = try? NSRegularExpression(pattern: barePattern) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "($1/100.0)")
        }

        return result
    }

    /// NSExpression treats `4/3` as integer division. Append `.0` to bare integers.
    private static func floatify(_ expression: String) -> String {
        let pattern = #"(?<![\d.])(\d+)(?![\d.])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return expression }
        let range = NSRange(expression.startIndex..., in: expression)
        return regex.stringByReplacingMatches(in: expression, range: range, withTemplate: "$1.0")
    }

    private static func format(_ value: Double) -> String {
        if value.rounded() == value && abs(value) < 1e15 {
            return String(Int64(value))
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 6
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
