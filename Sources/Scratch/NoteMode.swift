import Foundation

/// Keyword on line 1 transforms the entire note's behavior.
enum NoteMode: Equatable {
    case plain
    case math(title: String?)
    case list(title: String?)
    case count(title: String?)
    case sum(title: String?)
    case avg(title: String?)
    case code(language: String?)

    /// Range (in the source text) of the keyword + optional `: title` portion of line 1.
    /// Used to color the keyword and to know what to exclude from per-line processing.
    struct LineSpan {
        let keywordRange: NSRange
        let titleRange: NSRange?   // includes the leading `:` and trailing text
    }

    static func detect(in text: String) -> (mode: NoteMode, span: LineSpan?) {
        let ns = text as NSString
        let firstLineEnd = ns.range(of: "\n").location
        let firstLine: String
        let firstLineNSRange: NSRange
        if firstLineEnd == NSNotFound {
            firstLine = text
            firstLineNSRange = NSRange(location: 0, length: ns.length)
        } else {
            firstLine = ns.substring(to: firstLineEnd)
            firstLineNSRange = NSRange(location: 0, length: firstLineEnd)
        }

        let trimmed = firstLine.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return (.plain, nil) }

        // Match: optional leading whitespace, keyword word, optional ":" + rest
        let pattern = #"^(\s*)([A-Za-z]+)(\s*:\s*(.*))?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: firstLine, range: NSRange(location: 0, length: firstLine.utf16.count)) else {
            return (.plain, nil)
        }

        let keyword = (firstLine as NSString).substring(with: m.range(at: 2)).lowercased()
        let title: String? = m.range(at: 4).location != NSNotFound
            ? (firstLine as NSString).substring(with: m.range(at: 4)).trimmingCharacters(in: .whitespaces)
            : nil

        let keywordRange = m.range(at: 2)
        let titleRange: NSRange? = m.range(at: 3).location != NSNotFound ? m.range(at: 3) : nil
        let span = LineSpan(keywordRange: keywordRange, titleRange: titleRange)
        // Clamp to firstLineNSRange just in case
        _ = firstLineNSRange

        let mode: NoteMode
        switch keyword {
        case "math", "calc": mode = .math(title: title)
        case "list", "todo", "tasks": mode = .list(title: title)
        case "count": mode = .count(title: title)
        case "sum": mode = .sum(title: title)
        case "avg", "average": mode = .avg(title: title)
        case "code": mode = .code(language: title)
        default: return (.plain, nil)
        }
        return (mode, span)
    }
}
