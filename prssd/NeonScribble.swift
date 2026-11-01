//
//  NeonScribble.swift
//  prssd
//
//  A hand-drawn neon scribble, echoing the app icon's sketchy line art — a few
//  overlapping wobbly strokes in the icon's electric blue, purple, magenta and
//  green. Used as an accent (e.g. under the home title) so the app carries the
//  icon's energy without turning the whole UI scribbly.
//

import SwiftUI

struct NeonScribble: View {
    /// How tall the scribble band is; the wobble scales with it.
    var height: CGFloat = 16
    /// Overlapping passes, back to front.
    private let colors: [Color] = [
        Palette.neonBlue, Palette.neonViolet, Palette.neonPink, Palette.neonGreen,
    ]

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let segments = 26
            for (i, color) in colors.enumerated() {
                var path = Path()
                let yBase = h * 0.5 + CGFloat(i - 2) * (h * 0.09)
                for s in 0...segments {
                    let t = CGFloat(s) / CGFloat(segments)
                    // Ease the ends in so the stroke tapers like a real pen mark.
                    let edge = sin(Double(t) * .pi)
                    let wob = sin(Double(s) * 1.27 + Double(i) * 2.1) * Double(h) * 0.26 * edge
                    let x = t * w
                    let y = yBase + CGFloat(wob)
                    if s == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(path, with: .color(color.opacity(0.9)),
                           style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
    }
}

#Preview {
    ZStack {
        Palette.paper.ignoresSafeArea()
        NeonScribble().frame(width: 180)
    }
}
