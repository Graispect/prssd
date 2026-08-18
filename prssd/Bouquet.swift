//
//  Bouquet.swift
//  prssd
//
//  Turns a handful of chosen blooms into an arranged, hand-tied posy —
//  greenery fanned behind, blooms clustered in a rounded dome, stems
//  converging to a ribbon tie. All drawn from the code-based flowers.
//

import SwiftUI

/// A deterministic 0...1 wobble so a given slot always looks the same.
private func wobble(_ i: Int, _ salt: CGFloat) -> CGFloat {
    let x = sin(Double(i) * 91.7 + Double(salt) * 57.3) * 43758.5453
    return CGFloat(x - floor(x))
}

enum PosyLayout {
    /// Bloom slots in fill order (unit coords) — a tight overlapping dome so the
    /// blooms read as one gathered mass, not scattered dots.
    static let bloomSlots: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.42),
        CGPoint(x: 0.37, y: 0.37),
        CGPoint(x: 0.63, y: 0.37),
        CGPoint(x: 0.34, y: 0.49),
        CGPoint(x: 0.66, y: 0.49),
        CGPoint(x: 0.50, y: 0.30),
        CGPoint(x: 0.50, y: 0.53),
        CGPoint(x: 0.26, y: 0.43),
        CGPoint(x: 0.74, y: 0.43),
    ]

    /// Greenery fans wide behind the blooms, framing them.
    static let greenerySlots: [(pos: CGPoint, angle: Double, scale: CGFloat)] = [
        (CGPoint(x: 0.10, y: 0.44), -42, 1.15),
        (CGPoint(x: 0.90, y: 0.44),  42, 1.15),
        (CGPoint(x: 0.24, y: 0.22), -22, 1.00),
        (CGPoint(x: 0.76, y: 0.22),  22, 1.00),
        (CGPoint(x: 0.50, y: 0.15),   0, 1.05),
    ]

    static let tie = CGPoint(x: 0.5, y: 0.92)
    static let maxBlooms = 9
    static let minBlooms = 4
}

/// Renders an arranged posy from chosen blooms; greenery is added automatically.
struct PosyView: View {
    /// The blooms the user picked, in pick order.
    var blooms: [FlowerSpec]
    /// Whether to fan greenery behind the blooms.
    var greens: Bool = true
    var showWrap: Bool = true

    /// Greenery to fan behind, when enabled.
    private var greenery: [FlowerSpec] {
        greens ? [FlowerCatalog.eucalyptus, FlowerCatalog.eucalyptus, FlowerCatalog.eucalyptus,
                  FlowerCatalog.dustyMiller, FlowerCatalog.dustyMiller] : []
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                greeneryLayer(w: w, h: h)   // fanned behind
                stems(w: w, h: h)           // gathered stalks
                if showWrap { wrap(w: w, h: h) }   // paper covers stem bottoms
                if showWrap { ribbon(w: w, h: h) }
                bloomLayer(w: w, h: h)      // tight cluster in front
            }
        }
    }

    private var placed: [FlowerSpec] { Array(blooms.prefix(PosyLayout.maxBlooms)) }

    private func point(_ u: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
        CGPoint(x: u.x * w, y: u.y * h)
    }

    private func stems(w: CGFloat, h: CGFloat) -> some View {
        let tie = point(PosyLayout.tie, w, h)
        return ForEach(Array(placed.enumerated()), id: \.offset) { idx, _ in
            let p = point(PosyLayout.bloomSlots[idx], w, h)
            // Gather the stalks tightly: pull the control point most of the way to
            // the tie so they bundle into a slim neck, like a fist round the stems.
            let ctrlX: CGFloat = tie.x + (p.x - tie.x) * 0.10 + (wobble(idx, 2) - 0.5) * 4
            let ctrlY: CGFloat = (p.y + tie.y) / 2
            Path { path in
                path.move(to: p)
                path.addQuadCurve(to: tie, control: CGPoint(x: ctrlX, y: ctrlY))
            }
            .stroke(Bloom.stemGreen, style: StrokeStyle(lineWidth: 7, lineCap: .round))
        }
    }

    private func greeneryLayer(w: CGFloat, h: CGFloat) -> some View {
        ForEach(Array(greenery.enumerated()), id: \.offset) { idx, g in
            let slot = PosyLayout.greenerySlots[idx % PosyLayout.greenerySlots.count]
            PressedFlowerView(spec: g, diameter: w * 0.42 * slot.scale)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(slot.angle))
                .position(point(slot.pos, w, h))
        }
    }

    private func bloomLayer(w: CGFloat, h: CGFloat) -> some View {
        ForEach(Array(placed.enumerated()), id: \.offset) { idx, spec in
            // Bigger blooms that overlap into a full mass.
            let size: CGFloat = w * 0.42 * (0.86 + wobble(idx, 1) * 0.24)
            let tilt: Double = (wobble(idx, 5) - 0.5) * 20
            PressedFlowerView(spec: spec, diameter: size)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(tilt))
                .position(point(PosyLayout.bloomSlots[idx], w, h))
        }
    }

    /// A cone of wrapping paper around the gathered stems.
    private func wrap(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            // A faint sheet of wrapping paper, low and see-through, so the gathered
            // green stems read through it instead of the paper stealing the show.
            Path { path in
                path.move(to: CGPoint(x: w * 0.37, y: h * 0.72))
                path.addLine(to: CGPoint(x: w * 0.63, y: h * 0.72))
                path.addLine(to: CGPoint(x: w * 0.57, y: h * 0.97))
                path.addLine(to: CGPoint(x: w * 0.43, y: h * 0.97))
                path.closeSubpath()
            }
            .fill(LinearGradient(colors: [Bloom.paleBlue.opacity(0.30), Bloom.skyBlue.opacity(0.18)],
                                 startPoint: .top, endPoint: .bottom))
            // Paper fold lines.
            Path { path in
                path.move(to: CGPoint(x: w * 0.48, y: h * 0.74))
                path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.96))
                path.move(to: CGPoint(x: w * 0.55, y: h * 0.74))
                path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.96))
            }
            .stroke(Palette.ink.opacity(0.10), lineWidth: 0.8)
        }
    }

    private func ribbon(w: CGFloat, h: CGFloat) -> some View {
        let y = h * 0.73
        return ZStack {
            Capsule()
                .fill(Bloom.lilac.opacity(0.7))
                .frame(width: w * 0.26, height: 12)
                .overlay(Capsule().stroke(Palette.ink.opacity(0.14), lineWidth: 0.6))
            // Little knot.
            Circle().fill(Bloom.purple.opacity(0.7)).frame(width: 10, height: 10)
        }
        .rotationEffect(.degrees(-6))
        .position(x: w * 0.5, y: y)
    }
}
