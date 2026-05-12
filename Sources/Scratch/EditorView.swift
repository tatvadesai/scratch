import AppKit
import SwiftUI

// MARK: - SwiftUI wrapper

struct EditorView: NSViewRepresentable {
    @Binding var text: String

    let theme: Theme
    let mode: NoteMode
    let modeSpan: NoteMode.LineSpan?
    let mathAnswers: [Int: String]
    let checklistLines: Set<Int>
    let checkedLines: Set<Int>

    var onSwipeOlder: () -> Void = {}
    var onSwipeNewer: () -> Void = {}

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false

        let tv = EditorTextView(usingTextLayoutManager: false)
        tv.delegate = context.coordinator
        tv.allowsUndo = true
        tv.isRichText = false
        tv.usesFindBar = false
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.backgroundColor = .clear
        tv.drawsBackground = false
        tv.textContainerInset = NSSize(width: 18, height: 12)
        tv.autoresizingMask = [.width]
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.textContainer?.widthTracksTextView = true

        scroll.documentView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let tv = scroll.documentView as? EditorTextView else { return }

        if tv.string != text {
            let selection = tv.selectedRanges
            tv.string = text
            let len = (tv.string as NSString).length
            let validRanges = selection.compactMap { val -> NSValue? in
                let r = val.rangeValue
                guard r.location <= len else { return nil }
                let length = min(r.length, len - r.location)
                return NSValue(range: NSRange(location: r.location, length: length))
            }
            tv.selectedRanges = validRanges.isEmpty ? [NSValue(range: NSRange(location: len, length: 0))] : validRanges
        }

        tv.theme = theme
        tv.font = theme.baseFont(for: mode)
        tv.textColor = theme.text
        tv.insertionPointColor = theme.text
        tv.mode = mode
        tv.modeSpan = modeSpan
        tv.mathAnswers = mathAnswers
        tv.checklistLines = checklistLines
        tv.checkedLines = checkedLines
        tv.onSwipeOlder = onSwipeOlder
        tv.onSwipeNewer = onSwipeNewer
        tv.applyAttributes()
        tv.needsDisplay = true
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        let parent: EditorView
        init(_ parent: EditorView) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? EditorTextView else { return }
            parent.text = tv.string
        }
    }
}

// MARK: - Theme helpers (fonts)

extension Theme {
    private static let bodySize: CGFloat = 14

    func baseFont(for mode: NoteMode) -> NSFont {
        switch mode {
        case .code:
            return .monospacedSystemFont(ofSize: Theme.bodySize, weight: .regular)
        default:
            return .systemFont(ofSize: Theme.bodySize, weight: .regular)
        }
    }

    func boldFont(size: CGFloat = bodySize) -> NSFont {
        .systemFont(ofSize: size, weight: .semibold)
    }

    func italicFont(size: CGFloat = bodySize) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: .regular)
        return NSFontManager.shared.convert(base, toHaveTrait: .italicFontMask)
    }

    func headingFont(level: Int) -> NSFont {
        let size: CGFloat
        switch level {
        case 1: size = 22
        case 2: size = 18
        default: size = 16
        }
        return .systemFont(ofSize: size, weight: .semibold)
    }
}

// MARK: - Custom text view

final class EditorTextView: NSTextView {
    var theme: Theme = .flexokiLight
    var mode: NoteMode = .plain
    var modeSpan: NoteMode.LineSpan?
    var mathAnswers: [Int: String] = [:]
    var checklistLines: Set<Int> = []
    var checkedLines: Set<Int> = []
    var onSwipeOlder: (() -> Void)?
    var onSwipeNewer: (() -> Void)?

    override func swipe(with event: NSEvent) {
        let dx = event.deltaX
        if dx < -0.1 { onSwipeOlder?() }
        else if dx > 0.1 { onSwipeNewer?() }
    }

    // MARK: Attributes

    func applyAttributes() {
        guard let storage = textStorage else { return }
        let nsText = string as NSString
        let full = NSRange(location: 0, length: nsText.length)
        guard full.length > 0 else { return }

        let baseFont = theme.baseFont(for: mode)
        storage.beginEditing()
        storage.removeAttribute(.foregroundColor, range: full)
        storage.removeAttribute(.strikethroughStyle, range: full)
        storage.removeAttribute(.strikethroughColor, range: full)
        storage.removeAttribute(.underlineStyle, range: full)
        storage.addAttribute(.foregroundColor, value: theme.text, range: full)
        storage.addAttribute(.font, value: baseFont, range: full)

        var charOffset = 0
        let lines = string.components(separatedBy: "\n")

        for (i, raw) in lines.enumerated() {
            let lineLen = (raw as NSString).length
            let lineRange = NSRange(location: charOffset, length: lineLen)
            defer { charOffset += lineLen + 1 }

            let trimmed = raw.trimmingCharacters(in: .whitespaces)

            // Line 1 keyword + title
            if i == 0, let span = modeSpan {
                let kw = clamp(span.keywordRange, in: full)
                if kw.length > 0 {
                    storage.addAttribute(.foregroundColor, value: theme.keyword, range: kw)
                    storage.addAttribute(.font, value: theme.boldFont(), range: kw)
                }
                if let titleRange = span.titleRange {
                    let t = clamp(titleRange, in: full)
                    if t.length > 0 {
                        storage.addAttribute(.foregroundColor, value: theme.title, range: t)
                    }
                }
                continue
            }

            // Comments (any mode)
            if trimmed.hasPrefix("//") {
                storage.addAttribute(.foregroundColor, value: theme.comment, range: lineRange)
                continue
            }

            // Headings
            if let level = headingLevel(of: raw) {
                let font = theme.headingFont(level: level)
                storage.addAttribute(.font, value: font, range: lineRange)
                storage.addAttribute(.foregroundColor, value: theme.heading, range: lineRange)
                // Dim the leading "# " marker
                if let markerEnd = raw.firstIndex(where: { $0 != "#" }),
                   let markerNSRange = nsRange(in: raw, upTo: markerEnd, lineStart: charOffset) {
                    storage.addAttribute(.foregroundColor, value: theme.secondary, range: markerNSRange)
                }
                continue
            }

            // Markdown emphasis within the line (bold, strike, underline)
            applyMarkdown(in: raw, lineStart: charOffset, storage: storage)

            // Checked-list line strikethrough + dim
            if checkedLines.contains(i) {
                storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: lineRange)
                storage.addAttribute(.strikethroughColor, value: theme.strike, range: lineRange)
                storage.addAttribute(.foregroundColor, value: theme.secondary, range: lineRange)
                // Hide the trailing /x trigger
                if let r = trailingTriggerRange(in: raw, lineStart: charOffset) {
                    storage.addAttribute(.font, value: NSFont.systemFont(ofSize: 0.01), range: r)
                    storage.addAttribute(.foregroundColor, value: NSColor.clear, range: r)
                    storage.addAttribute(.kern, value: -10.0, range: r)
                }
            }
        }
        storage.endEditing()
    }

    // MARK: Helpers

    private func clamp(_ r: NSRange, in bounds: NSRange) -> NSRange {
        let start = max(r.location, bounds.location)
        let end = min(r.location + r.length, bounds.location + bounds.length)
        guard end > start else { return NSRange(location: bounds.location, length: 0) }
        return NSRange(location: start, length: end - start)
    }

    private func headingLevel(of raw: String) -> Int? {
        let s = raw
        if s.hasPrefix("### ") { return 3 }
        if s.hasPrefix("## ")  { return 2 }
        if s.hasPrefix("# ")   { return 1 }
        return nil
    }

    private func nsRange(in line: String, upTo end: String.Index, lineStart: Int) -> NSRange? {
        let len = line.distance(from: line.startIndex, to: end)
        return NSRange(location: lineStart, length: len)
    }

    /// Find the trailing `/x` (case-insensitive) plus any leading whitespace before it.
    private func trailingTriggerRange(in raw: String, lineStart: Int) -> NSRange? {
        let ns = raw as NSString
        // Allow surrounding spaces, e.g. "buy milk  /x"
        let pattern = #"\s*/[xX]\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: raw, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return NSRange(location: lineStart + m.range.location, length: m.range.length)
    }

    private func applyMarkdown(in line: String, lineStart: Int, storage: NSTextStorage) {
        let ns = line as NSString
        let baseFont = theme.baseFont(for: mode)
        let lineRange = NSRange(location: 0, length: ns.length)

        // **bold**
        if let regex = try? NSRegularExpression(pattern: #"\*\*(.+?)\*\*"#) {
            for m in regex.matches(in: line, range: lineRange) {
                let inner = m.range(at: 1)
                let target = NSRange(location: lineStart + inner.location, length: inner.length)
                storage.addAttribute(.font, value: theme.boldFont(size: baseFont.pointSize), range: target)
                // Dim the markers
                for mr in [NSRange(location: lineStart + m.range.location, length: 2),
                           NSRange(location: lineStart + m.range.location + m.range.length - 2, length: 2)] {
                    storage.addAttribute(.foregroundColor, value: theme.secondary, range: mr)
                }
            }
        }

        // ~~strike~~
        if let regex = try? NSRegularExpression(pattern: #"~~(.+?)~~"#) {
            for m in regex.matches(in: line, range: lineRange) {
                let inner = m.range(at: 1)
                let target = NSRange(location: lineStart + inner.location, length: inner.length)
                storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: target)
                storage.addAttribute(.strikethroughColor, value: theme.strike, range: target)
                for mr in [NSRange(location: lineStart + m.range.location, length: 2),
                           NSRange(location: lineStart + m.range.location + m.range.length - 2, length: 2)] {
                    storage.addAttribute(.foregroundColor, value: theme.secondary, range: mr)
                }
            }
        }

        // __underline__
        if let regex = try? NSRegularExpression(pattern: #"__(.+?)__"#) {
            for m in regex.matches(in: line, range: lineRange) {
                let inner = m.range(at: 1)
                let target = NSRange(location: lineStart + inner.location, length: inner.length)
                storage.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: target)
                for mr in [NSRange(location: lineStart + m.range.location, length: 2),
                           NSRange(location: lineStart + m.range.location + m.range.length - 2, length: 2)] {
                    storage.addAttribute(.foregroundColor, value: theme.secondary, range: mr)
                }
            }
        }
    }

    // MARK: Overlay drawing (math answers + checkbox glyphs)

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawOverlays()
    }

    private func drawOverlays() {
        guard let lm = layoutManager, let tc = textContainer else { return }
        let inset = textContainerInset

        let answerAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .medium),
            .foregroundColor: theme.answer
        ]
        let glyphAttrsUnchecked: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: theme.checkbox
        ]
        let glyphAttrsChecked: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: theme.checked
        ]

        var charOffset = 0
        let lines = string.components(separatedBy: "\n")

        for (i, raw) in lines.enumerated() {
            let lineLen = (raw as NSString).length
            let lineRange = NSRange(location: charOffset, length: lineLen)
            defer { charOffset += lineLen + 1 }

            let isChecklistLine = checklistLines.contains(i)
            let answer = mathAnswers[i]
            guard isChecklistLine || answer != nil else { continue }

            let glyphRange: NSRange
            if lineLen == 0 {
                glyphRange = lm.glyphRange(forCharacterRange: NSRange(location: charOffset, length: 0),
                                          actualCharacterRange: nil)
            } else {
                glyphRange = lm.glyphRange(forCharacterRange: lineRange, actualCharacterRange: nil)
            }

            let baseRect: NSRect
            if glyphRange.length > 0 {
                baseRect = lm.boundingRect(forGlyphRange: glyphRange, in: tc)
            } else if lm.numberOfGlyphs > 0 {
                baseRect = lm.lineFragmentRect(forGlyphAt: max(0, min(glyphRange.location, lm.numberOfGlyphs - 1)),
                                              effectiveRange: nil)
            } else {
                baseRect = .zero
            }

            if isChecklistLine {
                let isChecked = checkedLines.contains(i)
                let glyph = isChecked ? "●" : "○"
                let attrs = isChecked ? glyphAttrsChecked : glyphAttrsUnchecked
                let str = NSAttributedString(string: glyph, attributes: attrs)
                let size = str.size()
                let x = max(2, inset.width - size.width - 4)
                let y = baseRect.minY + inset.height + (baseRect.height - size.height) / 2
                str.draw(at: NSPoint(x: x, y: y))
            }

            if let answer {
                let str = NSAttributedString(string: "  \(answer)", attributes: answerAttrs)
                let x = baseRect.maxX + inset.width
                let y = baseRect.minY + inset.height
                str.draw(at: NSPoint(x: x, y: y))
            }
        }
    }
}
