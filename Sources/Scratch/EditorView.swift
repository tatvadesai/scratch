import AppKit
import SwiftUI

// MARK: - SwiftUI wrapper

struct EditorView: NSViewRepresentable {
    @Binding var text: String

    /// Mode for the current note (derived from line-1 keyword).
    let mode: NoteMode
    /// Span info for the keyword on line 1, when present.
    let modeSpan: NoteMode.LineSpan?
    /// Line index → formatted answer, used in math mode.
    let mathAnswers: [Int: String]
    /// Line indices that should render a checkbox glyph (list mode body lines).
    let checklistLines: Set<Int>
    /// Subset of `checklistLines` whose checkbox should be filled / line struck.
    let checkedLines: Set<Int>

    /// Called on a two-finger swipe left (towards older notes).
    var onSwipeOlder: () -> Void = {}
    /// Called on a two-finger swipe right (towards newer notes).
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
        tv.font = NSFont.monospacedSystemFont(ofSize: 14, weight: .regular)
        tv.textColor = NSColor.textColor
        tv.insertionPointColor = NSColor.textColor
        tv.backgroundColor = .clear
        tv.drawsBackground = false
        tv.textContainerInset = NSSize(width: 14, height: 16)
        tv.autoresizingMask = [.width]
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.textContainer?.widthTracksTextView = true

        scroll.documentView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let tv = scroll.documentView as? EditorTextView else { return }

        // Sync text only when it diverges (avoid clobbering cursor while typing).
        if tv.string != text {
            let selection = tv.selectedRanges
            tv.string = text
            // Restore selection if still valid; otherwise put cursor at end.
            let len = (tv.string as NSString).length
            let validRanges = selection.compactMap { val -> NSValue? in
                let r = val.rangeValue
                guard r.location <= len else { return nil }
                let length = min(r.length, len - r.location)
                return NSValue(range: NSRange(location: r.location, length: length))
            }
            tv.selectedRanges = validRanges.isEmpty ? [NSValue(range: NSRange(location: len, length: 0))] : validRanges
        }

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

// MARK: - Custom text view with overlay drawing

final class EditorTextView: NSTextView {
    var mode: NoteMode = .plain
    var modeSpan: NoteMode.LineSpan?
    var mathAnswers: [Int: String] = [:]
    var checklistLines: Set<Int> = []
    var checkedLines: Set<Int> = []
    var onSwipeOlder: (() -> Void)?
    var onSwipeNewer: (() -> Void)?

    override func swipe(with event: NSEvent) {
        let dx = event.deltaX
        if dx < -0.1 {
            // Fingers moved left → user wants previous (older) note.
            onSwipeOlder?()
        } else if dx > 0.1 {
            // Fingers moved right → newer.
            onSwipeNewer?()
        }
    }

    // MARK: Theme colors

    private var keywordColor: NSColor { NSColor.systemBlue }
    private var titleColor: NSColor { NSColor.secondaryLabelColor }
    private var answerColor: NSColor { NSColor.systemTeal }
    private var checkboxColor: NSColor { NSColor.tertiaryLabelColor }
    private var checkedColor: NSColor { NSColor.systemGreen }
    private var commentColor: NSColor { NSColor.tertiaryLabelColor }

    // MARK: Attributes

    /// Reapply foreground colors for keyword, title, comments, strikethrough on checked lines.
    func applyAttributes() {
        guard let storage = textStorage else { return }
        let nsText = string as NSString
        let full = NSRange(location: 0, length: nsText.length)
        guard full.length > 0 else { return }

        storage.beginEditing()
        // Reset color + strikethrough
        storage.removeAttribute(.foregroundColor, range: full)
        storage.addAttribute(.foregroundColor, value: NSColor.textColor, range: full)
        storage.removeAttribute(.strikethroughStyle, range: full)
        storage.removeAttribute(.strikethroughColor, range: full)

        // Keyword + title on line 1
        if let span = modeSpan {
            let kw = clamp(span.keywordRange, in: full)
            if kw.length > 0 {
                storage.addAttribute(.foregroundColor, value: keywordColor, range: kw)
            }
            if let titleRange = span.titleRange {
                let t = clamp(titleRange, in: full)
                if t.length > 0 {
                    storage.addAttribute(.foregroundColor, value: titleColor, range: t)
                }
            }
        }

        // Per-line: comments (dim) and checked items (strikethrough)
        var charOffset = 0
        let lines = string.components(separatedBy: "\n")
        for (i, raw) in lines.enumerated() {
            let lineLen = (raw as NSString).length
            let lineRange = NSRange(location: charOffset, length: lineLen)
            defer { charOffset += lineLen + 1 }

            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("//") {
                storage.addAttribute(.foregroundColor, value: commentColor, range: lineRange)
                continue
            }
            if checkedLines.contains(i) {
                storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: lineRange)
                storage.addAttribute(.strikethroughColor, value: NSColor.secondaryLabelColor, range: lineRange)
                storage.addAttribute(.foregroundColor, value: NSColor.secondaryLabelColor, range: lineRange)
            }
        }
        storage.endEditing()
    }

    private func clamp(_ r: NSRange, in bounds: NSRange) -> NSRange {
        let start = max(r.location, bounds.location)
        let end = min(r.location + r.length, bounds.location + bounds.length)
        guard end > start else { return NSRange(location: bounds.location, length: 0) }
        return NSRange(location: start, length: end - start)
    }

    // MARK: Overlays (math answers + checklist glyphs)

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawOverlays()
    }

    private func drawOverlays() {
        guard let lm = layoutManager, let tc = textContainer else { return }
        let nsText = string as NSString
        let inset = textContainerInset

        let answerAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .medium),
            .foregroundColor: answerColor
        ]
        let unchecked = "○"
        let checked = "●"
        let glyphAttrsUnchecked: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: checkboxColor
        ]
        let glyphAttrsChecked: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: checkedColor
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

            // For empty lines, glyph range will be empty; use the index to locate a fragment.
            let glyphRange: NSRange
            if lineLen == 0 {
                // Use the rect at the empty insertion point
                let r = lm.glyphRange(forCharacterRange: NSRange(location: charOffset, length: 0),
                                      actualCharacterRange: nil)
                glyphRange = r
            } else {
                glyphRange = lm.glyphRange(forCharacterRange: lineRange, actualCharacterRange: nil)
            }

            let baseRect: NSRect
            if glyphRange.length > 0 {
                baseRect = lm.boundingRect(forGlyphRange: glyphRange, in: tc)
            } else {
                // Fallback: locate the line fragment via line break tracking
                let r = lm.lineFragmentRect(forGlyphAt: max(0, min(glyphRange.location, lm.numberOfGlyphs - 1)),
                                            effectiveRange: nil)
                baseRect = r
            }

            // Draw checklist glyph in left inset region
            if isChecklistLine {
                let glyph = checkedLines.contains(i) ? checked : unchecked
                let attrs = checkedLines.contains(i) ? glyphAttrsChecked : glyphAttrsUnchecked
                let str = NSAttributedString(string: glyph, attributes: attrs)
                let size = str.size()
                let x = max(2, inset.width - size.width - 4)
                let y = baseRect.minY + inset.height + (baseRect.height - size.height) / 2
                str.draw(at: NSPoint(x: x, y: y))
            }

            // Draw math answer to the right of the `=`
            if let answer {
                let str = NSAttributedString(string: "  \(answer)", attributes: answerAttrs)
                let x = baseRect.maxX + inset.width
                let y = baseRect.minY + inset.height
                str.draw(at: NSPoint(x: x, y: y))
            }

            _ = nsText // silence warning if unused
        }
    }
}
