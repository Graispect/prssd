//
//  Palette.swift
//  prssd
//
//  App chrome colours + type. mk's glitch-blue direction: a flat grey canvas,
//  pure-blue VT323 pixel type, periwinkle buttons. These are FIXED colours
//  (not theme-adaptive) — the look is deliberate in both light and dark.
//  Flower colours live separately in PressedFlower.swift (`Bloom`) and stay
//  botanically true regardless of the chrome.
//

import SwiftUI
import CoreText

/// Registers the bundled fonts in whatever process loads it — the app AND the
/// iMessage extension are separate processes, so each must register on its own.
enum AppFonts {
    private static var done = false
    static func register() {
        guard !done else { return }
        done = true
        for name in ["VT323-Regular", "MartianMono"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
}

private func hex(_ v: UInt) -> Color {
    Color(red: Double((v >> 16) & 0xFF) / 255,
          green: Double((v >> 8) & 0xFF) / 255,
          blue: Double(v & 0xFF) / 255)
}

extension Color {
    /// Adaptive colour used by the botanical flowers. Components are 0...1 sRGB.
    init(light: (Double, Double, Double), dark: (Double, Double, Double)) {
        self = Color(UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

enum Palette {
    /// App background — the app icon's exact near-black ground (neutral, not navy).
    static let paper      = hex(0x1B1A1E)
    /// Cards / boxes — a lifted neutral charcoal that reads above the ground.
    static let card       = hex(0x27262B)
    /// Hairline edge on cards/buttons so they read on the dark ground.
    static let edge       = hex(0x3C3A40)
    /// Primary type — the icon's electric cornflower blue, brightened so it pops
    /// on the near-black ground without any glow.
    static let text       = hex(0x4A6AF0)
    /// Muted type (captions, meanings) — a softer blue, still readable on dark.
    static let textSoft   = hex(0x7079C4)
    /// Buttons — a muted lavender (desaturated from the old periwinkle) so the
    /// blue label reads clearly on it.
    static let button     = hex(0xA6A8C6)
    static let buttonText = hex(0x4A6AF0)

    /// Dark linework for the botanical flowers (kept dark, not blue).
    static let ink        = hex(0x2A2F3A)

    /// Neon accents from the icon, used sparingly.
    static let accentPink = hex(0xFF5CA8)
    static let accentMint = hex(0x56E0A0)
    static let accentViolet = hex(0x9A6BFF)

    /// The app icon's exact scribble palette — the skater's electric blue &
    /// purple, the hot-magenta shoes/gloves, the neon-green leaves/wheels, the
    /// sunflower yellow. Used for the hand-drawn neon accents.
    static let neonBlue   = hex(0x3E6BFF)
    static let neonViolet = hex(0x7E5BE6)
    static let neonPink   = hex(0xF0247A)
    static let neonGreen  = hex(0x43C843)
    static let neonYellow = hex(0xE6CE1E)

    /// Warm accent used by sunflower etc.
    static let gold       = hex(0xE7B93F)
    static let goldDeep   = hex(0xBD9228)
}

extension Font {
    /// The house type: VT323 pixel font.
    static func vt(_ size: CGFloat) -> Font { .custom("VT323-Regular", size: size) }
}

/// The house type. VT323 renders chunky, and on a phone the whole UI read too
/// big — so text scales down on compact (iPhone) width and stays full on iPad.
private struct VTText: ViewModifier {
    @Environment(\.horizontalSizeClass) private var hClass
    let size: CGFloat
    func body(content: Content) -> some View {
        let scale: CGFloat = hClass == .compact ? 0.84 : 1.0
        content
            .font(.custom("VT323-Regular", size: size * scale))
            .fontWeight(.bold)
            .textCase(.lowercase)
    }
}

extension View {
    /// VT323, emphasised bold, lowercased — auto-scaled down on iPhone.
    func vt(_ size: CGFloat) -> some View { modifier(VTText(size: size)) }

    /// The house button shape: one clean rounded pill. Primary is a filled
    /// periwinkle; secondary is a quiet outline on the dark ground — no heavy
    /// grey fills.
    func prssdButton(filled: Bool, height: CGFloat = 56) -> some View {
        self
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(filled ? Palette.button : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Palette.edge, lineWidth: filled ? 0 : 1.3)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
