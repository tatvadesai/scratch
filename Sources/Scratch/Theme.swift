import AppKit
import SwiftUI

/// Color palette for one appearance (light or dark).
struct Theme: Equatable {
    let background: NSColor
    let bar: NSColor          // bottom-bar background
    let text: NSColor
    let secondary: NSColor
    let keyword: NSColor      // line-1 keyword color
    let title: NSColor        // text after `keyword: ` on line 1
    let answer: NSColor       // math result inline
    let comment: NSColor      // // dimmed lines
    let link: NSColor
    let heading: NSColor
    let checkbox: NSColor
    let checked: NSColor
    let strike: NSColor

    static let lightPaper = Theme(
        background: .from(0xFAF7F2),
        bar:        .from(0xF1ECE3),
        text:       .from(0x2B2722),
        secondary:  .from(0x8A8478),
        keyword:    .from(0x4F7CAC),
        title:      .from(0x8A8478),
        answer:     .from(0x6E9B7E),
        comment:    .from(0xC4BDB0),
        link:       .from(0x6B8E4E),
        heading:    .from(0x2B2722),
        checkbox:   .from(0xC4BDB0),
        checked:    .from(0x6E9B7E),
        strike:     .from(0x8A8478)
    )

    static let darkPaper = Theme(
        background: .from(0x1F1C18),
        bar:        .from(0x141210),
        text:       .from(0xE7E1D3),
        secondary:  .from(0x8E887B),
        keyword:    .from(0x86A6CC),
        title:      .from(0x8E887B),
        answer:     .from(0xA7C8AE),
        comment:    .from(0x5C564D),
        link:       .from(0xB1CC91),
        heading:    .from(0xF0EBDD),
        checkbox:   .from(0x5C564D),
        checked:    .from(0xA7C8AE),
        strike:     .from(0x8E887B)
    )

    static func current() -> Theme {
        let appearance = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return appearance == .darkAqua ? .darkPaper : .lightPaper
    }
}

/// Observes system appearance changes and republishes the active theme.
final class ThemeManager: ObservableObject {
    @Published private(set) var current: Theme = .current()

    private var observer: NSKeyValueObservation?

    init() {
        observer = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.current = Theme.current()
            }
        }
    }
}

private extension NSColor {
    /// Build an NSColor from a packed 0xRRGGBB integer.
    static func from(_ rgb: Int) -> NSColor {
        let r = CGFloat((rgb >> 16) & 0xFF) / 255
        let g = CGFloat((rgb >> 8) & 0xFF) / 255
        let b = CGFloat(rgb & 0xFF) / 255
        return NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
    }
}

extension Color {
    init(_ ns: NSColor) {
        self.init(nsColor: ns)
    }
}
