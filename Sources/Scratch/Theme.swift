import AppKit
import SwiftUI

/// Color palette for one appearance. Values are drawn from Steph Ango's Flexoki
/// (https://stephango.com/flexoki) — a warm, ink-on-paper palette designed for prose.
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

    /// Flexoki Light — paper #FFFCF0 with ink #100F0F text.
    static let flexokiLight = Theme(
        background: .flexoki(.paper),
        bar:        .flexoki(.base50),
        text:       .flexoki(.black),
        secondary:  .flexoki(.base500),
        keyword:    .flexoki(.blue600),
        title:      .flexoki(.base600),
        answer:     .flexoki(.green600),
        comment:    .flexoki(.base300),
        link:       .flexoki(.cyan600),
        heading:    .flexoki(.black),
        checkbox:   .flexoki(.base300),
        checked:    .flexoki(.green600),
        strike:     .flexoki(.base500)
    )

    /// Flexoki Dark — ink #100F0F with paper #FFFCF0 text.
    static let flexokiDark = Theme(
        background: .flexoki(.black),
        bar:        .flexoki(.base950),
        text:       .flexoki(.paper),
        secondary:  .flexoki(.base500),
        keyword:    .flexoki(.blue400),
        title:      .flexoki(.base500),
        answer:     .flexoki(.green400),
        comment:    .flexoki(.base700),
        link:       .flexoki(.cyan400),
        heading:    .flexoki(.paper),
        checkbox:   .flexoki(.base700),
        checked:    .flexoki(.green400),
        strike:     .flexoki(.base500)
    )

    static func current() -> Theme {
        let appearance = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return appearance == .darkAqua ? .flexokiDark : .flexokiLight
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

// MARK: - Flexoki swatches

private enum FlexokiSwatch {
    case paper, black
    case base50, base100, base150, base200, base300, base500, base600, base700, base800, base850, base900, base950
    case red600, red400
    case orange600, orange400
    case yellow600, yellow400
    case green600, green400
    case cyan600, cyan400
    case blue600, blue400
    case purple600, purple400
    case magenta600, magenta400

    var rgb: Int {
        switch self {
        case .paper:      return 0xFFFCF0
        case .black:      return 0x100F0F
        case .base50:     return 0xF2F0E5
        case .base100:    return 0xE6E4D9
        case .base150:    return 0xDAD8CE
        case .base200:    return 0xCECDC3
        case .base300:    return 0xB7B5AC
        case .base500:    return 0x878580
        case .base600:    return 0x6F6E69
        case .base700:    return 0x575653
        case .base800:    return 0x403E3C
        case .base850:    return 0x343331
        case .base900:    return 0x282726
        case .base950:    return 0x1C1B1A
        case .red600:     return 0xAF3029
        case .red400:     return 0xD14D41
        case .orange600:  return 0xBC5215
        case .orange400:  return 0xDA702C
        case .yellow600:  return 0xAD8301
        case .yellow400:  return 0xD0A215
        case .green600:   return 0x66800B
        case .green400:   return 0x879A39
        case .cyan600:    return 0x24837B
        case .cyan400:    return 0x3AA99F
        case .blue600:    return 0x205EA6
        case .blue400:    return 0x4385BE
        case .purple600:  return 0x5E409D
        case .purple400:  return 0x8B7EC8
        case .magenta600: return 0xA02F6F
        case .magenta400: return 0xCE5D97
        }
    }
}

private extension NSColor {
    static func flexoki(_ swatch: FlexokiSwatch) -> NSColor {
        let rgb = swatch.rgb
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
