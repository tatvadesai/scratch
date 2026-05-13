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

    /// Walks the line as alternating numbers and prose-gaps. For each gap, infers
    /// an arithmetic operator from English keywords ("give away" → -, "plus" → +,
    /// "times" → *, "divided by" → /). When no keyword fits, defaults to multiply
    /// — preserves "Hotel 3 nights 120 =" → 3 * 120.
    private static func stripProse(_ s: String) -> String {
        let normalized = s
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")

        // Numbers including a trailing % so percentages survive into handlePercentages.
        let numberPattern = #"-?\d+(?:\.\d+)?%?"#
        guard let regex = try? NSRegularExpression(pattern: numberPattern) else { return normalized }
        let nsLine = normalized as NSString
        let matches = regex.matches(in: normalized, range: NSRange(location: 0, length: nsLine.length))
        guard !matches.isEmpty else { return "" }

        if matches.count == 1 {
            return nsLine.substring(with: matches[0].range)
        }

        var result = ""
        var prevEnd: Int? = nil
        for m in matches {
            let num = nsLine.substring(with: m.range)
            if let prev = prevEnd {
                let gapRange = NSRange(location: prev, length: m.range.location - prev)
                let gap = nsLine.substring(with: gapRange)
                let op = inferOperator(from: gap)
                result += " \(op) "
            }
            result += num
            prevEnd = m.range.location + m.range.length
        }
        return result
    }

    /// Inspects the prose between two numbers and returns a single arithmetic op.
    /// Priority: explicit operator chars > divide/multiply phrases (longer-first to
    /// avoid "by" matching inside "divided by") > subtract > add > default *.
    private static func inferOperator(from gap: String) -> String {
        // Explicit operator character wins (handles "100 + 15%", "(2 + 3) * 4" etc.)
        if let c = gap.first(where: { "+-*/^".contains($0) }) {
            return String(c)
        }

        let g = " \(gap.lowercased()) "
            .replacingOccurrences(of: ",", with: " ")

        let dividePhrases = [
            "divided by", "divide by", "split between", "split by",
            "per", "over"
        ]
        let multiplyPhrases = [
            "multiplied by", "multiply by", "times"
        ]
        let subtractPhrases = [
            "give away", "gave away", "giving away",
            "spent", "spend", "spending",
            "lost", "lose", "losing",
            "removed", "remove", "removing",
            "subtract", "subtracted",
            "minus", "less", "without",
            "left with", "remaining", "drop", "dropped"
        ]
        let addPhrases = [
            "plus", "add", "added", "added with", "more", "additional", "and another"
        ]

        func contains(_ phrases: [String]) -> Bool {
            phrases.contains { g.contains(" \($0) ") }
        }

        if contains(dividePhrases)  { return "/" }
        if contains(multiplyPhrases) { return "*" }
        if contains(subtractPhrases) { return "-" }
        if contains(addPhrases)     { return "+" }

        // No phrase matched — default to multiplication so "3 nights 120" still works.
        return "*"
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
