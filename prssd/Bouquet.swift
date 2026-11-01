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
    /// Hand-placed fan for small posies (1–9) — the looser, stems-visible look.
    static let handSlots: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.33),   // center
        CGPoint(x: 0.31, y: 0.35),   // left
        CGPoint(x: 0.69, y: 0.35),   // right
        CGPoint(x: 0.40, y: 0.26),   // upper-left
        CGPoint(x: 0.60, y: 0.26),   // upper-right
        CGPoint(x: 0.50, y: 0.21),   // crown
        CGPoint(x: 0.21, y: 0.44),   // far-left, low
        CGPoint(x: 0.79, y: 0.44),   // far-right, low
        CGPoint(x: 0.50, y: 0.46),   // center, low
    ]

    /// Where bloom `i` sits for a bouquet of `count`. Up to 9 uses the hand fan;
    /// above that, blooms pack into an organic dome (a golden-angle phyllotaxis
    /// spiral) so any number up to the max arranges evenly without crowding one
    /// spot. The dome sits high so stems still gather to the tie below.
    static func slot(_ i: Int, count: Int) -> CGPoint {
        if count <= handSlots.count { return handSlots[min(i, handSlots.count - 1)] }
        let golden = 2.399963           // 137.5° in radians
        let frac = (Double(i) + 0.5) / Double(count)
        let r = sqrt(frac)              // even area packing: dense core, sparse edge
        let a = Double(i) * golden
        return CGPoint(x: 0.5 + r * cos(a) * 0.30,
                       y: 0.33 + r * sin(a) * 0.185)
    }

    /// Greenery fans gently behind the blooms — tucked INSIDE the funnel mouth.
    static let greeneryFan: [(angle: Double, scale: CGFloat)] = [
        (-24, 0.96), (24, 0.96), (-11, 0.90), (11, 0.90), (0, 0.92),
    ]

    /// The gathered neck, where stems cinch and the ribbon ties — on the cone's
    /// lower taper, so a good length of stem shows through the sheer front.
    static let tie = CGPoint(x: 0.5, y: 0.68)
    static let maxBlooms = 31
    static let minBlooms = 1
}

/// A cone of wrapping paper: the mouth opens high and wide so the paper rises up
/// the SIDES of the bloom cluster (flowers sit inside it), then the sides curve
/// CONCAVELY in to a soft, narrow gathered point — paper cinched round the stems,
/// NOT a flared glass foot. Soft torn tips along the open rim.
private struct WrapPaper: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, cx = r.midX
        let rimY = h * 0.47, rimHalf = w * 0.16      // tight mouth — hugs the bundle
        let baseY = h * 0.72, baseHalf = w * 0.03    // short cone, gathered point
        var p = Path()
        // Rounded top-left shoulder (no sharp "ear" poking past the flowers).
        p.move(to: CGPoint(x: cx - rimHalf, y: rimY + h * 0.02))
        p.addQuadCurve(to: CGPoint(x: cx + rimHalf, y: rimY + h * 0.02),
                       control: CGPoint(x: cx, y: rimY - h * 0.03))
        // Right side curves concavely down to the narrow base (control pulled
        // inward so the silhouette tucks in like paper — no goblet waist).
        p.addQuadCurve(to: CGPoint(x: cx + baseHalf, y: baseY),
                       control: CGPoint(x: cx + rimHalf * 0.34, y: h * 0.60))
        // Rounded gathered bottom.
        p.addQuadCurve(to: CGPoint(x: cx - baseHalf, y: baseY),
                       control: CGPoint(x: cx, y: baseY + h * 0.012))
        // Left side back up to the rim.
        p.addQuadCurve(to: CGPoint(x: cx - rimHalf, y: rimY + h * 0.02),
                       control: CGPoint(x: cx - rimHalf * 0.34, y: h * 0.60))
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
                    wrapBackView(w: w, h: h)
                        .scaleEffect(wrapScale, anchor: UnitPoint(x: 0.5, y: 0.68))
                        .opacity(baseEntrance)
                }
                stemTails(w: w, h: h)       // cut stem ends gathered below the tie
                    .opacity(baseEntrance)
                stems(w: w, h: h)           // gathered stalks, over the back paper
                    .opacity(baseEntrance)
                bloomLayer(w: w, h: h)      // the blooms
                if showWrap && wrap.hasPaper {   // see-through front flap, over the stems
                    wrapFrontView(w: w, h: h)
                        .scaleEffect(wrapScale, anchor: UnitPoint(x: 0.5, y: 0.68))
                        .opacity(baseEntrance)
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


    /// The wrap paper is drawn a notch smaller than its layout box so it sits
    /// snug behind the blooms without crowding them.
    private var wrapScale: CGFloat { 0.90 }

    private var placed: [FlowerSpec] { Array(blooms.prefix(PosyLayout.maxBlooms)) }

    private func point(_ u: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
        CGPoint(x: u.x * w, y: u.y * h)
    }

    private func stems(w: CGFloat, h: CGFloat) -> some View {
        let tie = point(PosyLayout.tie, w, h)
        let count = placed.count
        return ForEach(Array(placed.enumerated()), id: \.offset) { idx, _ in
            let p = point(PosyLayout.slot(idx, count: count), w, h)
            // Gather the stalks tightly: pull the control point most of the way to
            // the tie so they bundle into a slim neck, like a fist round the stems.
            let ctrlX: CGFloat = tie.x + (p.x - tie.x) * 0.10 + (wobble(idx, 2) - 0.5) * 4
            let ctrlY: CGFloat = (p.y + tie.y) / 2
            let stem = Path { path in
                path.move(to: p)
                path.addQuadCurve(to: tie, control: CGPoint(x: ctrlX, y: ctrlY))
            }
            // Dark edge, green body, and a lit centre line — a rounded stem. Width
            // tracks the bloom size so stems stay proportional in a full bouquet.
            let sw = bloomSizeScale
            ZStack {
                stem.stroke(Bloom.leafDeep, style: StrokeStyle(lineWidth: 7 * sw, lineCap: .round))
                stem.stroke(Bloom.stemGreen, style: StrokeStyle(lineWidth: 4.8 * sw, lineCap: .round))
                stem.stroke(Bloom.leafGreen.opacity(0.6), style: StrokeStyle(lineWidth: 1.8 * sw, lineCap: .round))
            }
        }
    }

    /// The gathered cut stems continuing DOWN from the tie and out past the wrap's
    /// point — long stem ends, like a real wrapped bouquet. A tight bundle that
    /// fans out just slightly to the cut bottom.
    private func stemTails(w: CGFloat, h: CGFloat) -> some View {
        let tie = point(PosyLayout.tie, w, h)
        let endY = h * 0.88
        // A tight gathered bundle — the cut ends stay bunched, barely splaying.
        let offsets: [CGFloat] = [-0.016, -0.005, 0.005, 0.016]
        return ForEach(Array(offsets.enumerated()), id: \.offset) { _, dx in
            let end = CGPoint(x: tie.x + w * dx, y: endY + (wobble(Int(dx * 1000), 3) - 0.5) * h * 0.012)
            let stem = Path { p in
                p.move(to: CGPoint(x: tie.x + w * dx * 0.2, y: tie.y))
                p.addQuadCurve(to: end,
                               control: CGPoint(x: tie.x + w * dx * 0.4, y: (tie.y + endY) / 2))
            }
            // The bundle stays a touch chunkier than a single stalk (it's many
            // gathered) but still eases thinner as the blooms shrink.
            let sw = max(0.7, bloomSizeScale)
            ZStack {
                stem.stroke(Bloom.leafDeep, style: StrokeStyle(lineWidth: 7 * sw, lineCap: .round))
                stem.stroke(Bloom.stemGreen, style: StrokeStyle(lineWidth: 4.5 * sw, lineCap: .round))
                stem.stroke(Bloom.leafGreen.opacity(0.6), style: StrokeStyle(lineWidth: 1.6 * sw, lineCap: .round))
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

    /// Blooms shrink as the bouquet fills up, so a handful stays big and generous
    /// while a full nine still tucks inside the wrap instead of spilling over.
    private var bloomSizeScale: CGFloat {
        let n = CGFloat(placed.count)
        return min(1.18, max(0.36, 1.0 + 0.045 * (5 - n)))
    }

    private func bloomLayer(w: CGFloat, h: CGFloat) -> some View {
        ForEach(Array(placed.enumerated()), id: \.offset) { idx, spec in
            // Blooms sized to sit inside the funnel mouth, touching and overlapping
            // gently without spilling past the paper's rising sides. Scales down as
            // more blooms are added so the cluster always fits the wrap.
            let size: CGFloat = w * 0.25 * bloomSizeScale * (0.88 + wobble(idx, 1) * 0.20)
            let tilt: Double = (wobble(idx, 5) - 0.5) * 20
            let e = bloomEntrance(idx)
            PressedFlowerView(spec: spec, diameter: size)
                .environment(\.flowerInBouquet, true)
                .rotationEffect(.degrees(tilt))
                .scaleEffect(0.3 + 0.7 * e)
                .opacity(e)
                .position(point(PosyLayout.slot(idx, count: placed.count), w, h))
        }
    }

    /// A cone of wrapping paper around the gathered stems.
    /// The solid back sheet of the wrap, sitting behind the flowers so they're
    /// not backed by the bare dark ground — nearly opaque.
    private func wrapBackView(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            // Sheer, translucent paper — you see the dark ground softly through it,
            // so the exposed side "shoulders" read as see-through wrap, not a solid
            // blue panel. Still enough body to back the flowers.
            WrapPaper()
                .fill(LinearGradient(colors: [wrap.top.opacity(0.52), wrap.bottom.opacity(0.40)],
                                     startPoint: .top, endPoint: .bottom))
            // A soft sheen catching the light at the paper's open top.
            WrapPaper()
                .fill(LinearGradient(colors: [.white.opacity(0.10), .clear],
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
            // Fold creases fanning up from the gathered point — these sell "folded
            // paper" over "glass": a central crease plus angled pleats to the rim.
            Path { path in
                let gather = CGPoint(x: cx, y: h * 0.67)
                for dx in [-0.11, -0.05, 0.0, 0.05, 0.11] as [CGFloat] {
                    path.move(to: gather)
                    path.addLine(to: CGPoint(x: cx + w * dx, y: h * 0.52))
                }
            }
            .stroke(wrap.bottom.opacity(0.38), lineWidth: 0.9)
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
        .position(x: w * 0.5, y: h * 0.68)
    }
}
