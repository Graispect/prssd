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
    /// Bloom slots in fill order (unit coords) — an open, rounded dome. Blooms
    /// touch and overlap a little, but each one reads as its own flower rather
    /// than crumpling into a single mass.
    static let bloomSlots: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.40),   // center
        CGPoint(x: 0.31, y: 0.37),   // upper-left
        CGPoint(x: 0.69, y: 0.37),   // upper-right
        CGPoint(x: 0.39, y: 0.55),   // lower-left
        CGPoint(x: 0.61, y: 0.55),   // lower-right
        CGPoint(x: 0.50, y: 0.23),   // crown
        CGPoint(x: 0.20, y: 0.49),   // far left
        CGPoint(x: 0.80, y: 0.49),   // far right
        CGPoint(x: 0.50, y: 0.60),   // bottom
    ]

    /// Greenery rises from the tie and fans out behind the blooms, so every stem
    /// gathers at the same point — a bunch held in one hand, not scattered sprigs.
    static let greeneryFan: [(angle: Double, scale: CGFloat)] = [
        (-44, 1.30), (44, 1.30), (-20, 1.16), (20, 1.16), (0, 1.18),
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
    /// How the posy is dressed. Defaults match the original look.
    var wrap: WrapStyle = Wraps.sheer
    var ribbon: RibbonStyle = Ribbons.lilac
    /// 0 = nothing, 1 = fully bloomed. Drives the staggered unfold when a
    /// bouquet is opened. Defaults to 1 so the builder and widgets are unaffected.
    var bloomProgress: Double = 1
    /// 0 = fresh, 1 = pressed flat under glass. The keepsake moment.
    var pressProgress: Double = 0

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
                    .opacity(baseEntrance).offset(y: (1 - baseEntrance) * 10)
                stems(w: w, h: h)           // gathered stalks
                    .opacity(baseEntrance)
                if showWrap && wrap.hasPaper {   // paper covers stem bottoms
                    wrapCone(w: w, h: h).opacity(baseEntrance)
                }
                if showWrap && ribbon.visible {
                    ribbonTie(w: w, h: h).opacity(baseEntrance)
                }
                bloomLayer(w: w, h: h)      // tight cluster in front
            }
            // Pressed & preserved: settles a touch and dries slightly, but keeps
            // its colour — a kept flower, not a drained one.
            .scaleEffect(1 - 0.05 * pressProgress, anchor: .center)
            .saturation(1 - 0.18 * pressProgress)
            .opacity(1 - 0.05 * pressProgress)
        }
    }

    /// Stems, greenery and wrap arrive first (first third of the unfold).
    private var baseEntrance: Double {
        guard bloomProgress < 1 else { return 1 }
        return min(bloomProgress / 0.35, 1)
    }

    /// Per-bloom eased progress so blooms pop in one after another.
    private func bloomEntrance(_ idx: Int) -> Double {
        guard bloomProgress < 1 else { return 1 }
        let count = max(placed.count, 1)
        let stagger = 0.5 / Double(count)        // last bloom starts halfway through
        let local = (bloomProgress - 0.3 - Double(idx) * stagger) / 0.5
        let c = min(max(local, 0), 1)
        return 1 - pow(1 - c, 3)                  // easeOutCubic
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
            let stem = Path { path in
                path.move(to: p)
                path.addQuadCurve(to: tie, control: CGPoint(x: ctrlX, y: ctrlY))
            }
            // Dark edge, green body, and a lit centre line — a rounded stem.
            ZStack {
                stem.stroke(Bloom.leafDeep, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                stem.stroke(Bloom.stemGreen, style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                stem.stroke(Bloom.leafGreen.opacity(0.6), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
    }

    private func greeneryLayer(w: CGFloat, h: CGFloat) -> some View {
        // All sprigs pivot from their own stem base (0.5, 0.9 of the frame) sitting
        // at one gather point just above the tie, fanning out at their angles.
        let gx = w * 0.5
        let gy = h * 0.78
        return ForEach(Array(greenery.enumerated()), id: \.offset) { idx, g in
            let fan = PosyLayout.greeneryFan[idx % PosyLayout.greeneryFan.count]
            let d = w * 0.42 * fan.scale
            PressedFlowerView(spec: g, diameter: d)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(fan.angle), anchor: UnitPoint(x: 0.5, y: 0.9))
                .position(x: gx, y: gy - 0.4 * d)
        }
    }

    private func bloomLayer(w: CGFloat, h: CGFloat) -> some View {
        ForEach(Array(placed.enumerated()), id: \.offset) { idx, spec in
            // Blooms sized to touch and overlap gently, not pile up.
            let size: CGFloat = w * 0.37 * (0.88 + wobble(idx, 1) * 0.20)
            let tilt: Double = (wobble(idx, 5) - 0.5) * 20
            let e = bloomEntrance(idx)
            PressedFlowerView(spec: spec, diameter: size)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(tilt))
                .scaleEffect(0.3 + 0.7 * e)
                .opacity(e)
                .position(point(PosyLayout.bloomSlots[idx], w, h))
        }
    }

    /// A cone of wrapping paper around the gathered stems.
    private func wrapCone(w: CGFloat, h: CGFloat) -> some View {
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
            .fill(LinearGradient(colors: [wrap.top.opacity(0.30), wrap.bottom.opacity(0.18)],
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

    private func ribbonTie(w: CGFloat, h: CGFloat) -> some View {
        let y = h * 0.73
        return ZStack {
            Capsule()
                .fill(ribbon.band.opacity(0.75))
                .frame(width: w * 0.26, height: 12)
                .overlay(Capsule().stroke(Palette.ink.opacity(0.14), lineWidth: 0.6))
            // Little knot.
            Circle().fill(ribbon.knot.opacity(0.8)).frame(width: 10, height: 10)
        }
        .rotationEffect(.degrees(-6))
        .position(x: w * 0.5, y: y)
    }
}
