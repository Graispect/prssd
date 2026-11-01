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
    /// Bloom slots in fill order (unit coords) — a gathered cluster sized and
    /// placed to nest INSIDE the funnel of paper, not float above a small cone.
    /// Kept to the x 0.28–0.72 band so the paper's rising sides frame the blooms.
    static let bloomSlots: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.42),   // center
        CGPoint(x: 0.35, y: 0.40),   // upper-left
        CGPoint(x: 0.65, y: 0.40),   // upper-right
        CGPoint(x: 0.42, y: 0.55),   // lower-left
        CGPoint(x: 0.58, y: 0.55),   // lower-right
        CGPoint(x: 0.50, y: 0.30),   // crown
        CGPoint(x: 0.30, y: 0.51),   // left
        CGPoint(x: 0.70, y: 0.51),   // right
        CGPoint(x: 0.50, y: 0.61),   // bottom
    ]

    /// Greenery fans gently behind the blooms — tucked INSIDE the funnel mouth.
    static let greeneryFan: [(angle: Double, scale: CGFloat)] = [
        (-24, 0.96), (24, 0.96), (-11, 0.90), (11, 0.90), (0, 0.92),
    ]

    /// The gathered neck, where stems cinch and the ribbon ties — high up, at the
    /// funnel's throat, so a good length of stem shows through the sheer front.
    static let tie = CGPoint(x: 0.5, y: 0.84)
    static let maxBlooms = 9
    static let minBlooms = 1
}

/// A wide funnel of wrapping paper: the mouth opens high and nearly full-width so
/// the paper rises up the SIDES of the bloom cluster (flowers sit inside it), then
/// sweeps in to a cinched throat and a small cut base. Soft pointed tips at the rim.
private struct WrapPaper: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, cx = r.midX
        let rimY = h * 0.30, rimHalf = w * 0.45      // wide, high mouth
        let neckY = h * 0.82, neckHalf = w * 0.05    // cinched throat
        let baseY = h * 0.985, baseHalf = w * 0.12   // small cut base
        var p = Path()
        p.move(to: CGPoint(x: cx - rimHalf, y: rimY))
        // Soft zigzag tips along the open rim.
        let tips = 4
        for i in 1...(tips * 2) {
            let t = CGFloat(i) / CGFloat(tips * 2)
            let x = (cx - rimHalf) + 2 * rimHalf * t
            let y = rimY - (i % 2 == 1 ? h * 0.025 : 0)
            p.addLine(to: CGPoint(x: x, y: y))
        }
        // Right side: rim corner sweeps down and in to the throat, then to base.
        p.addQuadCurve(to: CGPoint(x: cx + neckHalf, y: neckY),
                       control: CGPoint(x: cx + rimHalf * 0.74, y: (rimY + neckY) / 2))
        p.addQuadCurve(to: CGPoint(x: cx + baseHalf, y: baseY),
                       control: CGPoint(x: cx + neckHalf * 0.9, y: (neckY + baseY) / 2))
        p.addLine(to: CGPoint(x: cx - baseHalf, y: baseY))
        p.addQuadCurve(to: CGPoint(x: cx - neckHalf, y: neckY),
                       control: CGPoint(x: cx - neckHalf * 0.9, y: (neckY + baseY) / 2))
        p.addQuadCurve(to: CGPoint(x: cx - rimHalf, y: rimY),
                       control: CGPoint(x: cx - rimHalf * 0.74, y: (rimY + neckY) / 2))
        p.closeSubpath()
        return p
    }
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
                if showWrap && wrap.hasPaper {   // solid back sheet, behind the flowers
                    wrapBackView(w: w, h: h).opacity(baseEntrance)
                }
                stems(w: w, h: h)           // gathered stalks, over the back paper
                    .opacity(baseEntrance)
                bloomLayer(w: w, h: h)      // the blooms
                if showWrap && wrap.hasPaper {   // see-through front flap, over the stems
                    wrapFrontView(w: w, h: h).opacity(baseEntrance)
                }
                if showWrap && ribbon.visible {
                    ribbonTie(w: w, h: h).opacity(baseEntrance)
                }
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
        let gy = h * 0.72
        return ForEach(Array(greenery.enumerated()), id: \.offset) { idx, g in
            let fan = PosyLayout.greeneryFan[idx % PosyLayout.greeneryFan.count]
            let d = w * 0.38 * fan.scale
            PressedFlowerView(spec: g, diameter: d)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(fan.angle), anchor: UnitPoint(x: 0.5, y: 0.9))
                .position(x: gx, y: gy - 0.4 * d)
        }
    }

    private func bloomLayer(w: CGFloat, h: CGFloat) -> some View {
        ForEach(Array(placed.enumerated()), id: \.offset) { idx, spec in
            // Blooms sized to sit inside the funnel mouth, touching and overlapping
            // gently without spilling past the paper's rising sides.
            let size: CGFloat = w * 0.31 * (0.88 + wobble(idx, 1) * 0.20)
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
    /// The solid back sheet of the wrap, sitting behind the flowers so they're
    /// not backed by the bare dark ground — nearly opaque.
    private func wrapBackView(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            WrapPaper()
                .fill(LinearGradient(colors: [wrap.top.opacity(0.92), wrap.bottom.opacity(0.80)],
                                     startPoint: .top, endPoint: .bottom))
            // A soft sheen catching the light at the paper's open top.
            WrapPaper()
                .fill(LinearGradient(colors: [.white.opacity(0.14), .clear],
                                     startPoint: .top, endPoint: .center))
                .blendMode(.softLight)
        }
    }

    /// The see-through front face of the wrap, laid over the lower blooms and
    /// stems so the flowers read through it — sheer at front, solid at back.
    private func wrapFrontView(w: CGFloat, h: CGFloat) -> some View {
        let cx = w * 0.5
        return ZStack {
            // Sheer front: the veil is confined to the LOWER cone (clear at the
            // blooms, faint over the stems/throat) so the flowers read clearly and
            // only the paper that folds in front of the stems shows.
            WrapPaper()
                .fill(LinearGradient(colors: [.clear, .clear, wrap.bottom.opacity(0.18)],
                                     startPoint: .top, endPoint: .bottom))
            // Pleat creases fanning up from the throat.
            Path { path in
                let neck = CGPoint(x: cx, y: h * 0.80)
                for dx in [-0.16, -0.06, 0.06, 0.16] as [CGFloat] {
                    path.move(to: neck)
                    path.addLine(to: CGPoint(x: cx + w * dx, y: h * 0.52))
                }
            }
            .stroke(wrap.bottom.opacity(0.30), lineWidth: 0.8)
        }
    }

    /// A slim ribbon tie at the neck: a thin band, a tiny knot, two thin tails.
    private func ribbonTie(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            // Two thin tails trailing down from the knot.
            ForEach([-1.0, 1.0], id: \.self) { s in
                Capsule().fill(ribbon.band.opacity(0.85))
                    .frame(width: 3.5, height: h * 0.085)
                    .rotationEffect(.degrees(9 * s))
                    .offset(x: CGFloat(s) * 5, y: h * 0.055)
            }
            // The slim band wrapping the neck.
            Capsule().fill(ribbon.band)
                .frame(width: w * 0.11, height: 6)
            // A tiny knot.
            Capsule().fill(ribbon.knot)
                .frame(width: 6, height: 8)
        }
        .position(x: w * 0.5, y: h * 0.82)
    }
}
