import Foundation

/// Math evaluation for `math` mode lines: any line ending with `=` is evaluated.
/// Words/prose are stripped; numbers and operators are kept. Percentages handled.
/// Bare numbers with no explicit operator multiply by juxtaposition (`3 nights 120 =` → `360`).
enum MathEngine {
    struct Result {
        let line: Int
        /// Formatted value, or nil if the line wasn't a math line / didn't evaluate.
        let value: String?
    }

    /// Process the full note body. Comment lines (`//`) and the line-1 keyword are skipped.
    static func evaluate(_ text: String, skipFirstLine: Bool) -> [Result] {
        var results: [Result] = []
        let lines = text.components(separatedBy: "\n")
        for (index, raw) in lines.enumerated() {
            if skipFirstLine && index == 0 { continue }
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("//") { continue }
            guard line.hasSuffix("=") else { continue }

            let expr = String(line.dropLast()).trimmingCharacters(in: .whitespaces)
            if let value = evaluate(expression: expr) {
                results.append(Result(line: index, value: format(value)))
            }
        }
        return results
    }

    /// Sum every number found in the text (after stripping non-numerics).
    /// Used by sum/avg modes. Comments and line-1 keyword excluded.
    static func numbers(in text: String, skipFirstLine: Bool) -> [Double] {
        var out: [Double] = []
        let lines = text.components(separatedBy: "\n")
        for (index, raw) in lines.enumerated() {
            if skipFirstLine && index == 0 { continue }
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("//") { continue }
            out.append(contentsOf: extractNumbers(trimmed))
        }
        return out
    }

    // MARK: - Evaluation

    private static func evaluate(expression: String) -> Double? {
        guard !expression.isEmpty else { return nil }
        let cleaned = stripProse(expression)
        let pctHandled = handlePercentages(cleaned)
        let normalized = floatify(pctHandled)
        guard !normalized.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let ns = NSExpression(format: normalized)
        let value = ns.expressionValue(with: nil, context: nil)
        return (value as? NSNumber)?.doubleValue
    }

    /// Remove letters/words while preserving numbers, operators, parens, decimals.
    /// If there are 2+ numbers and zero operators left, inject `*` between them.
    private static func stripProse(_ s: String) -> String {
        // Normalize alt operators
        var t = s
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "x", with: "*")
            .replacingOccurrences(of: "X", with: "*")
            .replacingOccurrences(of: "÷", with: "/")

        // Replace any run of letters (now that `x`/`X` are gone) with a single space
        if let regex = try? NSRegularExpression(pattern: "[A-Za-z_]+") {
            let range = NSRange(t.startIndex..., in: t)
            t = regex.stringByReplacingMatches(in: t, range: range, withTemplate: " ")
        }

        // Strip stray colons, commas, semicolons, quotes etc — keep math chars
        let allowed = Set("0123456789.+-*/%()^ \t")
        t = String(t.filter { allowed.contains($0) })

        // Collapse spaces
        if let regex = try? NSRegularExpression(pattern: "\\s+") {
            let range = NSRange(t.startIndex..., in: t)
            t = regex.stringByReplacingMatches(in: t, range: range, withTemplate: " ")
        }
        t = t.trimmingCharacters(in: .whitespaces)

        // If there are multiple bare numbers with no operators between, multiply them.
        let numberPattern = #"\d+(?:\.\d+)?"#
        if let regex = try? NSRegularExpression(pattern: numberPattern) {
            let matches = regex.matches(in: t, range: NSRange(t.startIndex..., in: t))
            if matches.count >= 2 {
                let hasOperator = t.contains(where: { "+-*/^%".contains($0) })
                if !hasOperator {
                    let nums = matches.compactMap { Range($0.range, in: t).map { String(t[$0]) } }
                    return nums.joined(separator: " * ")
                }
            }
        }
        return t
    }

    /// "100 + 15%" → "(100 * (1 + 15/100))", etc.
    private static func handlePercentages(_ expression: String) -> String {
        var result = expression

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

        if let regex = try? NSRegularExpression(pattern: #"(\d+(?:\.\d+)?)\s*%"#) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "($1/100.0)")
        }
        return result
    }

    private static func floatify(_ expression: String) -> String {
        let pattern = #"(?<![\d.])(\d+)(?![\d.])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return expression }
        let range = NSRange(expression.startIndex..., in: expression)
        return regex.stringByReplacingMatches(in: expression, range: range, withTemplate: "$1.0")
    }

    private static func extractNumbers(_ s: String) -> [Double] {
        guard let regex = try? NSRegularExpression(pattern: #"-?\d+(?:\.\d+)?"#) else { return [] }
        let matches = regex.matches(in: s, range: NSRange(s.startIndex..., in: s))
        return matches.compactMap { match -> Double? in
            guard let r = Range(match.range, in: s) else { return nil }
            return Double(s[r])
        }
    }

    static func format(_ value: Double) -> String {
        if value.isNaN || value.isInfinite { return "—" }
        if value.rounded() == value && abs(value) < 1e15 {
            return String(Int64(value))
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 6
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
