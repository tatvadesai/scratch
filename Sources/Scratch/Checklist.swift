import Foundation

/// Parses `[ ]` / `[x]` lines and rewrites them when toggled.
enum Checklist {
    struct Item {
        let line: Int
        let checked: Bool
        let text: String
        /// The full original line text including the `[ ]`/`[x]` marker, for replacement.
        let originalLine: String
    }

    static func items(in text: String) -> [Item] {
        let pattern = #"^(\s*)\[([ xX])\]\s*(.*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var items: [Item] = []
        for (index, raw) in text.components(separatedBy: "\n").enumerated() {
            let range = NSRange(raw.startIndex..., in: raw)
            guard let m = regex.firstMatch(in: raw, range: range),
                  let markRange = Range(m.range(at: 2), in: raw),
                  let textRange = Range(m.range(at: 3), in: raw) else { continue }
            let mark = raw[markRange]
            items.append(Item(
                line: index,
                checked: mark == "x" || mark == "X",
                text: String(raw[textRange]),
                originalLine: raw
            ))
        }
        return items
    }

    /// Returns `text` with the checkbox on `line` flipped between `[ ]` and `[x]`.
    static func toggle(_ text: String, line: Int) -> String {
        var lines = text.components(separatedBy: "\n")
        guard lines.indices.contains(line) else { return text }
        let pattern = #"^(\s*)\[([ xX])\](.*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let raw = lines[line]
        let range = NSRange(raw.startIndex..., in: raw)
        guard let m = regex.firstMatch(in: raw, range: range),
              let leadRange = Range(m.range(at: 1), in: raw),
              let markRange = Range(m.range(at: 2), in: raw),
              let tailRange = Range(m.range(at: 3), in: raw) else { return text }
        let mark = raw[markRange]
        let flipped = (mark == "x" || mark == "X") ? " " : "x"
        lines[line] = "\(raw[leadRange])[\(flipped)]\(raw[tailRange])"
        return lines.joined(separator: "\n")
    }
}
