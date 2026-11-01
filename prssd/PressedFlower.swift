//
//  PressedFlower.swift
//  prssd
//
//  The flower engine. Every bloom is DRAWN IN CODE — no image assets — so each
//  is crisp at any size, tiny to ship, and can gently sway. This pass pushes the
//  flowers toward botanical illustration: gradient-shaded petals, textured seed
//  discs, species-correct petal shapes, real stamens/beards.
//

import SwiftUI
import UIKit

private let base: CGFloat = 220

private func frac(_ i: Int, _ salt: CGFloat = 1) -> CGFloat {
    let x = sin(Double(i) * 127.1 + Double(salt) * 311.7) * 43758.5453
    return CGFloat(x - floor(x))
}

/// When true, blooms drop the watercolour wash + paper grain — cleaner for the
/// tiny widget, where the soft glow just turns to mush.
private struct FlowerPlainKey: EnvironmentKey { static let defaultValue = false }
/// When true, a flower is one bloom in a gathered bouquet, so it hides its own
/// stems/sprays — the bouquet draws the single gathered neck of stems instead.
private struct FlowerInBouquetKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var flowerPlain: Bool {
        get { self[FlowerPlainKey.self] }
        set { self[FlowerPlainKey.self] = newValue }
    }
    var flowerInBouquet: Bool {
        get { self[FlowerInBouquetKey.self] }
        set { self[FlowerInBouquetKey.self] = newValue }
    }
}

// MARK: - Petal shape

struct PetalShape: Shape {
    var pointiness: CGFloat = 0.3
    var notch: Bool = false          // bilobed tip (cherry blossom)
    var seed: CGFloat = 0            // hand-drawn wobble; 0 = perfectly smooth

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let w = rect.width
        let h = rect.height
        let inset = w * (0.06 + 0.20 * pointiness)

        // Small seeded offsets so each petal is a little uneven, like a drawing.
        let wob = seed == 0 ? 0 : w * 0.07
        let jx = CGFloat(sin(Double(seed))) * wob
        let jy = CGFloat(cos(Double(seed) * 1.7)) * h * 0.05

        if notch {
            let lt = CGPoint(x: cx - w * 0.24, y: rect.minY)
            let rt = CGPoint(x: cx + w * 0.24, y: rect.minY)
            let dip = CGPoint(x: cx, y: rect.minY + h * 0.15)
            p.move(to: CGPoint(x: cx, y: rect.maxY))
            p.addQuadCurve(to: lt, control: CGPoint(x: rect.minX, y: rect.maxY * 0.35))
            p.addQuadCurve(to: dip, control: CGPoint(x: cx - w * 0.16, y: rect.minY))
            p.addQuadCurve(to: rt, control: CGPoint(x: cx + w * 0.16, y: rect.minY))
            p.addQuadCurve(to: CGPoint(x: cx, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY * 0.35))
            p.closeSubpath()
            return p
        }

        let tip = CGPoint(x: cx + jx * 0.5, y: rect.minY + abs(jy) * 0.4)
        p.move(to: CGPoint(x: cx, y: rect.maxY))
        p.addCurve(to: tip,
                   control1: CGPoint(x: rect.minX + jx, y: rect.maxY * 0.52 + jy),
                   control2: CGPoint(x: rect.minX + inset + jx, y: rect.minY))
        p.addCurve(to: CGPoint(x: cx, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX - inset + jx, y: rect.minY),
                   control2: CGPoint(x: rect.maxX + jx, y: rect.maxY * 0.52 - jy))
        p.closeSubpath()
        return p
    }
}

/// A real petal's veins: a central midrib with side veins branching off it,
/// thinning as they reach toward the tip — the botanical-illustration signature.
private struct VeinShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let topY = rect.minY + rect.height * 0.16
        let baseY = rect.maxY - rect.height * 0.08
        // Midrib up the centre.
        p.move(to: CGPoint(x: cx, y: baseY))
        p.addLine(to: CGPoint(x: cx, y: topY))
        // Side veins fanning off it, shorter and shallower toward the tip.
        let branches = 3
        for i in 0..<branches {
            let t = CGFloat(i + 1) / CGFloat(branches + 1)
            let y = baseY - (baseY - topY) * t
            let reach = rect.width * (0.34 - 0.14 * t)
            let rise = rect.height * (0.12 - 0.03 * t)
            p.move(to: CGPoint(x: cx, y: y))
            p.addQuadCurve(to: CGPoint(x: cx - reach, y: y - rise),
                           control: CGPoint(x: cx - reach * 0.5, y: y - rise * 0.2))
            p.move(to: CGPoint(x: cx, y: y))
            p.addQuadCurve(to: CGPoint(x: cx + reach, y: y - rise),
                           control: CGPoint(x: cx + reach * 0.5, y: y - rise * 0.2))
        }
        return p
    }
}

/// A single petal, shaded base→tip with soft radiating veins.
private struct Petal: View {
    var length: CGFloat
    var width: CGFloat
    var base: Color        // darker, at the petal's base
    var tip: Color         // lighter, at the tip
    var pointiness: CGFloat
    var notch: Bool = false
    var vein: Bool = false
    var seed: CGFloat = 0

    var body: some View {
        let shape = PetalShape(pointiness: pointiness, notch: notch, seed: seed)
        shape
            // Deeper at the base, bright toward the tip, with a brighter band up
            // the middle — base shading + centre sheen baked into one gradient so
            // there's no extra offscreen pass.
            .fill(LinearGradient(
                stops: [.init(color: base, location: 0.0),
                        .init(color: base, location: 0.14),
                        .init(color: tip,  location: 0.74),
                        .init(color: tip,  location: 1.0)],
                startPoint: .bottom, endPoint: .top))
            // Loose ink outline (the digibouquet signature).
            .overlay(shape.stroke(Palette.ink.opacity(0.7), lineWidth: 1.1))
            .overlay {
                if vein {
                    VeinShape()
                        .stroke(Palette.ink.opacity(0.16),
                                style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
                        .clipShape(shape)
                }
            }
            .frame(width: width, height: length)
    }
}

/// A leaf's feathered veins: a midrib down the long axis with side veins angling
/// off it toward the edges.
private struct LeafVeins: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let midY = rect.midY
        let x0 = rect.minX + rect.width * 0.08
        let x1 = rect.maxX - rect.width * 0.08
        p.move(to: CGPoint(x: x0, y: midY))
        p.addLine(to: CGPoint(x: x1, y: midY))
        let n = 3
        for i in 0..<n {
            let t = CGFloat(i + 1) / CGFloat(n + 1)
            let x = x0 + (x1 - x0) * t
            let reach = rect.height * 0.32
            let lean = rect.width * 0.08
            p.move(to: CGPoint(x: x, y: midY))
            p.addLine(to: CGPoint(x: x + lean, y: midY - reach))
            p.move(to: CGPoint(x: x, y: midY))
            p.addLine(to: CGPoint(x: x + lean, y: midY + reach))
        }
        return p
    }
}

/// A stem that's a touch thinner near the bloom and thicker at the cut base.
private struct StalkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let topInset = rect.width * 0.18
        p.move(to: CGPoint(x: rect.minX + topInset, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - topInset, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// Fine watercolour-paper grain, drawn once per bloom and masked to it.
private struct GrainOverlay: View {
    var body: some View {
        Canvas { ctx, size in
            var i = 0
            while i < 200 {
                let x = frac(i, 1.3) * size.width
                let y = frac(i, 2.7) * size.height
                let r = 0.5 + frac(i, 3.1) * 1.0
                let op = 0.02 + frac(i, 4.9) * 0.06
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                         with: .color(.black.opacity(op)))
                i += 1
            }
        }
        .blendMode(.multiply)
        .allowsHitTesting(false)
    }
}

/// Formerly a coloured glow behind each bloom — it muddied the flowers on the
/// grey ground and read as a weird aura, so it's gone. Kept as a no-op so the
/// call sites don't need to change.
private struct Wash: View {
    var color: Color
    var diameter: CGFloat
    var body: some View { EmptyView() }
}

/// A textured floral disc (sunflower / daisy / aster centre) — a domed gradient
/// with stippled florets packed in a phyllotaxis spiral.
private struct DiscCenter: View {
    var radius: CGFloat
    var rim: Color
    var core: Color
    var dot: Color
    var dots: Int

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [rim, core],
                                         center: .init(x: 0.40, y: 0.36),
                                         startRadius: 0, endRadius: radius))
            // Florets packed in a phyllotaxis spiral — a touch bigger and darker
            // toward the rim, the way a real seed head fills out from the middle.
            ForEach(0..<dots, id: \.self) { i in
                let a = Double(i) * 2.399963
                let rr = sqrt(CGFloat(i) / CGFloat(dots))
                let r = rr * radius * 0.92
                let d = radius * (0.07 + rr * 0.07)
                Circle().fill(dot.opacity(0.5 + Double(rr) * 0.28))
                    .frame(width: d, height: d)
                    .offset(x: CGFloat(cos(a)) * r, y: CGFloat(sin(a)) * r)
            }
            // Rim shading domes the disc so it sits raised, not flat — a plain
            // radial gradient, no blur, no blend.
            Circle().fill(RadialGradient(colors: [.clear, .clear, core.opacity(0.5)],
                                         center: .center,
                                         startRadius: radius * 0.4, endRadius: radius))
        }
        .frame(width: radius * 2, height: radius * 2)
    }
}

private struct MiniBloom: View {
    var size: CGFloat
    var petals: Int
    var color: Color
    var colorDeep: Color
    var center: Color?

    var body: some View {
        ZStack {
            ForEach(0..<petals, id: \.self) { i in
                Ellipse()
                    .fill(LinearGradient(colors: [colorDeep, color], startPoint: .bottom, endPoint: .top))
                    .overlay(Ellipse().stroke(Palette.ink.opacity(0.45), lineWidth: 0.6))
                    .frame(width: size * 0.42, height: size * 0.62)
                    .offset(y: -size * 0.24)
                    .rotationEffect(.degrees(Double(i) / Double(petals) * 360))
            }
            if let center {
                Circle().fill(center).frame(width: size * 0.22, height: size * 0.22)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Form parameter sets

enum CenterStyle { case smooth; case disc(dots: Int) }

struct RadialParams {
    var petalCount: Int
    var petalLength: CGFloat
    var petalWidth: CGFloat
    var pointiness: CGFloat = 0.3
    var twoLayers: Bool = true
    var petal: Color          // tip colour
    var petalBack: Color      // base colour (darker)
    var centerRadius: CGFloat
    var center: Color
    var centerCore: Color
    var washColor: Color
    var centerStyle: CenterStyle = .smooth
    var notch: Bool = false
    var vein: Bool = false
    var hasStamens: Bool = false
    var stamen: Color = .clear
}

struct SpikeParams {
    var floret: Color
    var floretBack: Color
    var stem: Color
    var washColor: Color
    var count: Int = 15
    var floretScale: CGFloat = 1
    var droop: Bool = false
}

struct SprigParams {
    var leaf: Color
    var leafBack: Color
    var stem: Color
    var washColor: Color
    var pairs: Int = 6
    var leafRound: Bool = true
}

struct ClusterParams {
    var count: Int
    var areaW: CGFloat
    var areaH: CGFloat
    var floretSize: CGFloat
    var petals: Int
    var colors: [Color]
    var colorsDeep: [Color]
    var center: Color?
    var washColor: Color
    var stems: Int = 0        // airy sprays fanning up from a gathered base (baby's breath)
}

struct RoseParams {
    var petal: Color
    var petalBack: Color
    var washColor: Color
}

struct IrisParams {
    var fall: Color
    var fallBack: Color
    var standard: Color
    var standardBack: Color
    var beard: Color
    var washColor: Color
}

struct ThistleParams {
    var tuft: Color
    var tuftBack: Color
    var bulb: Color
    var bulbEdge: Color
    var washColor: Color
}

enum FlowerForm {
    case radial(RadialParams)
    case spike(SpikeParams)
    case sprig(SprigParams)
    case cluster(ClusterParams)
    case rose(RoseParams)
    case iris(IrisParams)
    case thistle(ThistleParams)
}

/// Loose seasons so a few blooms can feel "in season" without ever being locked
/// away — everything stays pickable; season just earns a quiet ✦.
enum Season: String {
    case spring, summer, autumn, winter
    static var current: Season {
        switch Calendar.current.component(.month, from: .now) {
        case 3, 4, 5:   return .spring
        case 6, 7, 8:   return .summer
        case 9, 10, 11: return .autumn
        default:        return .winter
        }
    }
}

struct FlowerSpec: Identifiable {
    let id: String
    let name: String
    let meaning: String
    let form: FlowerForm
    var isGreenery: Bool = false
    var season: Season? = nil
    var inSeason: Bool { season == .some(Season.current) }
}

// MARK: - Renderers

private struct RadialFlowerView: View {
    let p: RadialParams

    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.92)

            if p.twoLayers {
                layer(count: p.petalCount, length: p.petalLength * 0.92,
                      width: p.petalWidth * 0.92, angleOffset: 180.0 / Double(p.petalCount), dim: 0.86)
            }
            layer(count: p.petalCount, length: p.petalLength,
                  width: p.petalWidth, angleOffset: 0, dim: 1)

            if p.hasStamens { stamens }
            centre
        }
        .frame(width: base, height: base)
    }

    private func layer(count: Int, length: CGFloat, width: CGFloat,
                       angleOffset: Double, dim: Double) -> some View {
        ForEach(0..<count, id: \.self) { i in
            Petal(length: length, width: width,
                  base: p.petalBack.opacity(dim), tip: p.petal.opacity(dim),
                  pointiness: p.pointiness, notch: p.notch, vein: p.vein,
                  seed: CGFloat(i) * 12.9 + angleOffset + 1)
                .offset(y: -(length / 2) - p.centerRadius * 0.2)
                .rotationEffect(.degrees(Double(i) / Double(count) * 360 + angleOffset))
        }
    }

    @ViewBuilder private var centre: some View {
        switch p.centerStyle {
        case .disc(let dots):
            DiscCenter(radius: p.centerRadius, rim: p.center, core: p.centerCore,
                       dot: p.centerCore, dots: dots)
        case .smooth:
            Circle().fill(RadialGradient(colors: [p.center, p.centerCore],
                                         center: .center, startRadius: 0, endRadius: p.centerRadius))
                .frame(width: p.centerRadius * 2, height: p.centerRadius * 2)
        }
    }

    private var stamens: some View {
        ForEach(0..<7, id: \.self) { i in
            Capsule().fill(p.stamen)
                .frame(width: 2.2, height: p.centerRadius * 1.9)
                .overlay(Circle().fill(p.stamen).frame(width: 5, height: 5)
                    .offset(y: -p.centerRadius * 0.95))
                .offset(y: -p.centerRadius * 0.7)
                .rotationEffect(.degrees(Double(i) / 7 * 360))
        }
    }
}

private struct SpikeFlowerView: View {
    let p: SpikeParams
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.72)
            // Short stem that ends just under the florets (no bare pole below).
            Capsule().fill(p.stem).frame(width: 5, height: base * 0.42).offset(y: base * 0.08)
            ForEach(0..<p.count, id: \.self) { i in
                let t = CGFloat(i) / CGFloat(p.count - 1)
                let profile = p.droop ? (1 - t) : t
                let y = -base * 0.34 + t * base * 0.5
                // Tight single spike, not a wide "V".
                let spread = (2 + profile * 6) * p.floretScale
                let side: CGFloat = (i % 2 == 0) ? -1 : 1
                let w = (13 + profile * 6) * p.floretScale
                Ellipse()
                    .fill(LinearGradient(colors: [p.floretBack, p.floret], startPoint: .bottom, endPoint: .top))
                    .overlay(Ellipse().stroke(Palette.ink.opacity(0.4), lineWidth: 0.7))
                    .frame(width: w, height: w * 1.4)
                    .rotationEffect(.degrees(Double(side) * 14))
                    .offset(x: side * spread, y: y)
            }
        }
        .frame(width: base, height: base)
    }
}

private struct SprigView: View {
    let p: SprigParams
    private let cx = base * 0.5
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.8)
            Path { path in
                path.move(to: CGPoint(x: cx, y: base * 0.9))
                path.addQuadCurve(to: CGPoint(x: cx, y: base * 0.12),
                                  control: CGPoint(x: cx + base * 0.06, y: base * 0.5))
            }
            .stroke(p.stem, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            ForEach(0..<p.pairs, id: \.self) { i in
                let t = CGFloat(i) / CGFloat(p.pairs - 1)
                let y = base * 0.82 - t * base * 0.62
                let leafSize = 34 - t * 15
                let gap = leafSize * 0.62
                leaf(leafSize, p.leaf, p.leafBack, -38).position(x: cx - gap, y: y)
                leaf(leafSize, p.leafBack, p.leaf, 38).position(x: cx + gap, y: y)
            }
        }
        .frame(width: base, height: base)
    }
    private func leaf(_ size: CGFloat, _ a: Color, _ b: Color, _ tilt: Double) -> some View {
        Ellipse()
            .fill(LinearGradient(colors: [b, a], startPoint: .bottom, endPoint: .top))
            .overlay(Ellipse().stroke(Palette.ink.opacity(0.4), lineWidth: 0.8))
            .frame(width: size, height: size * (p.leafRound ? 1.25 : 1.9))
            .rotationEffect(.degrees(tilt))
    }
}

private struct ClusterView: View {
    @Environment(\.flowerInBouquet) private var inBouquet
    let p: ClusterParams
    private let cx = base * 0.5
    private let cy = base * 0.46
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: max(p.areaW, p.areaH) * 1.05)
            if p.stems > 0 && !inBouquet { sprays }
            ForEach(0..<p.count, id: \.self) { i in
                let a = Double(i) * 2.399963
                let r = sqrt(CGFloat(i) / CGFloat(p.count))
                let jx = (frac(i, 3) - 0.5) * p.floretSize
                let jy = (frac(i, 7) - 0.5) * p.floretSize
                let x = cx + CGFloat(cos(a)) * r * p.areaW * 0.5 + jx
                let y = cy + CGFloat(sin(a)) * r * p.areaH * 0.5 + jy
                let size = p.floretSize * (0.7 + frac(i, 11) * 0.6)
                let idx = i % p.colors.count
                MiniBloom(size: size, petals: max(p.petals, 4),
                          color: p.colors[idx], colorDeep: p.colorsDeep[idx], center: p.center)
                    .position(x: x, y: y)
            }
        }
        .frame(width: base, height: base)
    }

    /// Thin sprays that gather at a low point and branch up into the cluster,
    /// giving baby's breath its many-stemmed, airy look.
    private var sprays: some View {
        let root = CGPoint(x: cx, y: base * 0.98)
        return ForEach(0..<p.stems, id: \.self) { i in
            let t = p.stems == 1 ? 0.5 : CGFloat(i) / CGFloat(p.stems - 1)
            let tipX = cx + (t - 0.5) * p.areaW * 0.9
            let tipY = cy + (frac(i, 9) - 0.5) * p.areaH * 0.5
            Path { path in
                path.move(to: root)
                path.addQuadCurve(to: CGPoint(x: tipX, y: tipY),
                                  control: CGPoint(x: cx + (tipX - cx) * 0.35, y: (root.y + tipY) / 2))
            }
            .stroke(Bloom.stemGreen, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }
}

private struct RoseView: View {
    let p: RoseParams
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.82)
            ring(8, 58, 66, 42, back: true, off: 0)
            ring(7, 42, 54, 38, back: false, off: 25)
            ring(5, 24, 42, 32, back: true, off: 12)
            Circle().fill(RadialGradient(colors: [p.petal, p.petalBack],
                                         center: .center, startRadius: 0, endRadius: 16))
                .frame(width: 30, height: 30)
        }
        .frame(width: base, height: base)
    }
    private func ring(_ count: Int, _ radius: CGFloat, _ length: CGFloat, _ width: CGFloat,
                      back: Bool, off: Double) -> some View {
        ForEach(0..<count, id: \.self) { i in
            Petal(length: length, width: width,
                  base: back ? p.petalBack : p.petal.opacity(0.9),
                  tip: back ? p.petal : p.petalBack.opacity(0.9),
                  pointiness: 0.02)
                .offset(y: -radius * 0.5)
                .rotationEffect(.degrees(Double(i) / Double(count) * 360 + off))
        }
    }
}

/// A real iris: three drooping falls (with a gold beard) + three upright standards.
private struct IrisView: View {
    let p: IrisParams
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.9)
            // Three falls droop down/out (120° apart), each with a gold beard down
            // its throat — the iris's signature.
            ForEach([120.0, 180.0, 240.0], id: \.self) { ang in
                ZStack {
                    Petal(length: 96, width: 58, base: p.fallBack, tip: p.fall,
                          pointiness: 0.1, vein: true)
                    // Beard: a soft gold streak running up from the throat.
                    Capsule().fill(LinearGradient(colors: [p.beard, p.beard.opacity(0)],
                                                  startPoint: .bottom, endPoint: .top))
                        .frame(width: 12, height: 40).offset(y: 12)
                }
                .offset(y: -50)
                .rotationEffect(.degrees(ang))
            }
            // Three standards arch upright between the falls, a shade lighter.
            ForEach([0.0, 60.0, 300.0], id: \.self) { ang in
                Petal(length: 66, width: 44, base: p.standardBack, tip: p.standard,
                      pointiness: 0.35)
                    .offset(y: -34)
                    .rotationEffect(.degrees(ang))
            }
            // Small throat cap tying the three falls together.
            Circle().fill(RadialGradient(colors: [p.standard, p.standardBack],
                                         center: .center, startRadius: 0, endRadius: 12))
                .frame(width: 22, height: 22)
        }
        .frame(width: base, height: base)
    }
}

/// A real thistle: a spiky purple tuft crowning a cross-hatched green bulb.
private struct ThistleView: View {
    let p: ThistleParams
    var body: some View {
        ZStack {
            Wash(color: p.washColor, diameter: base * 0.72)
            // Dense filament crown — a fan of fine purple hairs sweeping up and out.
            ForEach(0..<40, id: \.self) { i in
                let spread = (frac(i, 2) - 0.5) * 150
                Capsule()
                    .fill(LinearGradient(colors: [p.tuftBack, p.tuft], startPoint: .bottom, endPoint: .top))
                    .frame(width: 2.0, height: 50 + frac(i, 5) * 22)
                    .offset(y: -22)
                    .rotationEffect(.degrees(spread))
            }
            .offset(y: 4)   // sit the crown right on the bulb — no gap
            // Egg-shaped spiny bulb with a diamond scale pattern + tiny spine tips.
            Ellipse()
                .fill(LinearGradient(colors: [p.bulb, p.bulbEdge], startPoint: .top, endPoint: .bottom))
                .frame(width: 70, height: 90)
                .overlay {
                    Canvas { ctx, size in
                        // Cross-hatched diamonds like an artichoke's overlapping scales.
                        for r in 0..<5 {
                            let y = size.height * 0.16 + CGFloat(r) * size.height * 0.17
                            var a = Path(); a.move(to: CGPoint(x: 2, y: y - 7)); a.addLine(to: CGPoint(x: size.width - 2, y: y + 7))
                            var b = Path(); b.move(to: CGPoint(x: 2, y: y + 7)); b.addLine(to: CGPoint(x: size.width - 2, y: y - 7))
                            ctx.stroke(a, with: .color(p.bulbEdge.opacity(0.7)), lineWidth: 1)
                            ctx.stroke(b, with: .color(p.bulbEdge.opacity(0.7)), lineWidth: 1)
                        }
                    }
                }
                .clipShape(Ellipse())
                .overlay(Ellipse().stroke(Palette.ink.opacity(0.35), lineWidth: 1))
                .offset(y: 40)
        }
        .frame(width: base, height: base)
    }
}

// MARK: - Public flower view

/// The pure vector flower at `base` size — the expensive part (dozens of
/// gradient/blend/stroke layers). `FlowerCache` renders this to a bitmap once;
/// the widget and the cache-miss fallback draw it live.
private struct FlowerBody: View {
    let spec: FlowerSpec
    var showStem: Bool
    var inBouquet: Bool

    private var hasOwnStem: Bool {
        switch spec.form {
        case .spike, .sprig: return true
        case .cluster(let p): return p.stems > 0   // baby's breath brings its own sprays
        default: return false
        }
    }

    var body: some View {
        content
            .frame(width: base, height: base)
            .saturation(spec.isGreenery ? 1.0 : 1.16)   // let the blooms sing
            .environment(\.flowerInBouquet, inBouquet)
    }

    @ViewBuilder private var content: some View {
        if showStem && !hasOwnStem {
            ZStack {
                // Tapered stalk that reaches UP behind the bloom so the head always
                // sits ON the stem — no floating gap. Top ends ~0.40, base at ~1.0.
                StalkShape()
                    // Across the width: dark edge → lit centre → dark edge, so the
                    // stalk reads like a round stem, not a flat strip.
                    .fill(LinearGradient(
                        colors: [Bloom.leafDeep, Bloom.stemGreen, Bloom.leafGreen,
                                 Bloom.stemGreen, Bloom.leafDeep],
                        startPoint: .leading, endPoint: .trailing))
                    .overlay(StalkShape().stroke(Palette.ink.opacity(0.4), lineWidth: 1))
                    .frame(width: 10, height: base * 0.52)
                    .position(x: base * 0.5, y: base * 0.74)
                leaf(tilt: 32).position(x: base * 0.5 + 13, y: base * 0.74)
                leaf(tilt: -32).position(x: base * 0.5 - 13, y: base * 0.82)
                // Head sits comfortably on the stalk with margin — never past the edge.
                renderer
                    .scaleEffect(0.70, anchor: .center)
                    .offset(y: -base * 0.10)
            }
            .frame(width: base, height: base)
        } else {
            renderer
        }
    }

    /// A leaf: shaded ellipse with an ink outline and a midrib vein.
    private func leaf(tilt: Double) -> some View {
        ZStack {
            Ellipse()
                .fill(LinearGradient(colors: [Bloom.leafGreen, Bloom.leafDeep],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Ellipse().stroke(Palette.ink.opacity(0.45), lineWidth: 1))
            LeafVeins().stroke(Palette.ink.opacity(0.22),
                               style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
                .padding(2)
        }
        .frame(width: 32, height: 14)
        .rotationEffect(.degrees(tilt))
    }

    @ViewBuilder private var renderer: some View {
        switch spec.form {
        case .radial(let p):  RadialFlowerView(p: p)
        case .spike(let p):   SpikeFlowerView(p: p)
        case .sprig(let p):   SprigView(p: p)
        case .cluster(let p): ClusterView(p: p)
        case .rose(let p):    RoseView(p: p)
        case .iris(let p):    IrisView(p: p)
        case .thistle(let p): ThistleView(p: p)
        }
    }
}

/// Renders each distinct flower to a UIImage ONCE and hands back the cached
/// bitmap. A gallery or picker of ~20 blooms used to re-draw every bloom's full
/// vector stack on every scroll frame — now it's 20 one-time renders, then pure
/// image blits. NSCache so it sheds under memory pressure.
@MainActor
enum FlowerCache {
    private static let store: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        // Hold every variant we draw (≈45) so nothing gets evicted and then
        // re-rasterised on the main thread mid-scroll.
        c.countLimit = 80
        return c
    }()

    static func image(for spec: FlowerSpec, showStem: Bool, inBouquet: Bool) -> UIImage? {
        let key = "\(spec.id)|\(showStem)|\(inBouquet)" as NSString
        if let img = store.object(forKey: key) { return img }
        let view = FlowerBody(spec: spec, showStem: showStem, inBouquet: inBouquet)
            .frame(width: base, height: base)
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: view)
        renderer.scale = min(UIScreen.main.scale, 2)   // plenty for the sizes we show
        guard let img = renderer.uiImage else { return nil }
        store.setObject(img, forKey: key)
        return img
    }

    /// Warm the common variants in the background so the first scroll is already
    /// instant. Deferred so it never competes with launch or the first frame,
    /// and yields between each so it never stalls the main thread for long.
    static func prewarm() {
        // Rendering a flower runs ImageRenderer on the MAIN thread, so prewarming
        // is a trickle, not a burst: a long initial wait so launch + the first
        // interactions finish first, then ONE flower per run-loop tick with a real
        // pause between. Low priority so user interaction always wins. Only the
        // gallery/picker variant is warmed here — bouquet variants fill on demand
        // (a bouquet shows a handful at a time, cheap enough live).
        Task(priority: .background) { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)   // 2s: let the app settle
            for spec in FlowerCatalog.blooms {
                _ = image(for: spec, showStem: true, inBouquet: false)
                try? await Task.sleep(nanoseconds: 60_000_000)  // ~60ms gap per flower
            }
        }
    }
}

struct PressedFlowerView: View {
    let spec: FlowerSpec
    var diameter: CGFloat = 160
    var sways: Bool = false
    /// Draw a stalk beneath the bloom (single-flower views). Spikes/sprigs already
    /// carry their own stems, so this is ignored for them.
    var showStem: Bool = false
    @Environment(\.flowerPlain) private var plain
    @Environment(\.flowerInBouquet) private var inBouquet
    @State private var sway = false

    var body: some View {
        rendered
            .frame(width: diameter, height: diameter)
            // NB: no runtime .shadow here. A drop shadow is a per-view offscreen
            // GPU pass, and a grid/bouquet shows ~20 flowers at once — that's ~20
            // offscreen passes every scroll frame, which janked the whole app.
            // The flowers' own ink outlines + internal shading carry the depth.
            .rotationEffect(.degrees(sways ? (sway ? 1.4 : -1.4) : 0), anchor: .bottom)
            .animation(sways ? .easeInOut(duration: 3).repeatForever(autoreverses: true) : nil, value: sway)
            .onAppear { if sways { sway = true } }
    }

    @ViewBuilder private var rendered: some View {
        if plain {
            // Widgets can't use ImageRenderer caching — draw live there.
            liveFlower
        } else if let img = FlowerCache.image(for: spec, showStem: showStem, inBouquet: inBouquet) {
            // .medium interpolation: visually identical at these sizes, cheaper to
            // resample per frame than .high when many flowers scroll at once.
            Image(uiImage: img).resizable().interpolation(.medium)
        } else {
            liveFlower
        }
    }

    private var liveFlower: some View {
        FlowerBody(spec: spec, showStem: showStem, inBouquet: inBouquet)
            .frame(width: base, height: base)
            .scaleEffect(diameter / base)
            .frame(width: diameter, height: diameter)
    }
}

// MARK: - Colours

enum Bloom {
    static let white     = Color(light: (0.980, 0.984, 0.992), dark: (0.965, 0.972, 0.984))
    static let whiteEdge = Color(light: (0.870, 0.890, 0.918), dark: (0.850, 0.875, 0.910))
    static let cream     = Color(light: (0.968, 0.949, 0.898), dark: (0.960, 0.941, 0.890))
    static let paleBlue  = Color(light: (0.780, 0.845, 0.925), dark: (0.760, 0.828, 0.914))
    static let skyBlue   = Color(light: (0.545, 0.690, 0.870), dark: (0.545, 0.690, 0.870))
    static let skyDeep   = Color(light: (0.396, 0.545, 0.769), dark: (0.396, 0.545, 0.769))
    static let trueBlue  = Color(light: (0.353, 0.482, 0.780), dark: (0.353, 0.482, 0.780))
    static let trueDeep  = Color(light: (0.243, 0.361, 0.655), dark: (0.243, 0.361, 0.655))
    static let lilac     = Color(light: (0.686, 0.631, 0.847), dark: (0.686, 0.631, 0.847))
    static let purple    = Color(light: (0.545, 0.463, 0.769), dark: (0.545, 0.463, 0.769))
    static let purpleDeep = Color(light: (0.427, 0.353, 0.647), dark: (0.427, 0.353, 0.647))
    static let blush     = Color(light: (0.945, 0.855, 0.878), dark: (0.945, 0.855, 0.878))
    static let pink      = Color(light: (0.898, 0.718, 0.776), dark: (0.898, 0.718, 0.776))
    static let pinkDeep  = Color(light: (0.831, 0.596, 0.678), dark: (0.831, 0.596, 0.678))
    static let leafGreen = Color(light: (0.541, 0.639, 0.588), dark: (0.541, 0.639, 0.588))
    static let leafDeep  = Color(light: (0.424, 0.522, 0.475), dark: (0.424, 0.522, 0.475))
    static let silver    = Color(light: (0.769, 0.792, 0.776), dark: (0.769, 0.792, 0.776))
    static let silverDeep = Color(light: (0.639, 0.671, 0.651), dark: (0.639, 0.671, 0.651))
    static let stemGreen = Color(light: (0.408, 0.478, 0.427), dark: (0.451, 0.522, 0.471))
    static let sunGold   = Color(light: (0.965, 0.792, 0.235), dark: (0.965, 0.792, 0.235))
    static let sunGoldDeep = Color(light: (0.851, 0.639, 0.157), dark: (0.851, 0.639, 0.157))
    static let sunDisc   = Color(light: (0.545, 0.396, 0.180), dark: (0.545, 0.396, 0.180))
    static let sunDiscDeep = Color(light: (0.361, 0.243, 0.106), dark: (0.361, 0.243, 0.106))
    static let yolk      = Color(light: (0.949, 0.812, 0.310), dark: (0.949, 0.812, 0.310))
    static let yolkDeep  = Color(light: (0.831, 0.667, 0.216), dark: (0.831, 0.667, 0.216))
    static let sage      = Color(light: (0.588, 0.639, 0.573), dark: (0.588, 0.639, 0.573))
}

// MARK: - Catalog

enum FlowerCatalog {

    // ---- Named favourites ----

    static let sunflower = FlowerSpec(
        id: "sunflower", name: "sunflower",
        meaning: "unbothered",
        form: .radial(RadialParams(
            petalCount: 24, petalLength: 84, petalWidth: 18, pointiness: 0.82,
            petal: Bloom.sunGold, petalBack: Bloom.sunGoldDeep,
            centerRadius: 36, center: Bloom.sunDisc, centerCore: Bloom.sunDiscDeep,
            washColor: Bloom.sunGold, centerStyle: .disc(dots: 64), vein: true)),
        season: .summer)

    static let babysBreath = FlowerSpec(
        id: "babysbreath", name: "baby's breath",
        meaning: "soft",
        form: .cluster(ClusterParams(
            count: 26, areaW: 150, areaH: 140, floretSize: 22, petals: 5,
            colors: [Bloom.white, Bloom.cream], colorsDeep: [Bloom.whiteEdge, Bloom.cream],
            center: Bloom.yolk, washColor: Bloom.paleBlue, stems: 6)))

    static let daisy = FlowerSpec(
        id: "daisy", name: "daisy",
        meaning: "honest",
        form: .radial(RadialParams(
            petalCount: 18, petalLength: 78, petalWidth: 20, pointiness: 0.28,
            petal: Bloom.white, petalBack: Bloom.whiteEdge,
            centerRadius: 24, center: Bloom.yolk, centerCore: Bloom.yolkDeep,
            washColor: Bloom.paleBlue, centerStyle: .disc(dots: 46))))

    static let lily = FlowerSpec(
        id: "lily", name: "lily",
        meaning: "quiet",
        form: .radial(RadialParams(
            petalCount: 6, petalLength: 92, petalWidth: 50, pointiness: 0.5,
            twoLayers: false, petal: Bloom.white, petalBack: Bloom.blush,
            centerRadius: 12, center: Bloom.cream, centerCore: Bloom.sage,
            washColor: Bloom.blush, vein: true, hasStamens: true, stamen: Bloom.sunGoldDeep)))

    static let lavender = FlowerSpec(
        id: "lavender", name: "lavender",
        meaning: "steady",
        form: .spike(SpikeParams(
            floret: Bloom.purple, floretBack: Bloom.purpleDeep, stem: Bloom.stemGreen,
            washColor: Bloom.lilac, count: 24)))

    static let cherryBlossom = FlowerSpec(
        id: "cherryblossom", name: "cherry blossom",
        meaning: "fleeting",
        form: .radial(RadialParams(
            petalCount: 5, petalLength: 64, petalWidth: 44, pointiness: 0.05,
            petal: Bloom.blush, petalBack: Bloom.pinkDeep,
            centerRadius: 8, center: Bloom.cream, centerCore: Bloom.pinkDeep,
            washColor: Bloom.pink, notch: true, hasStamens: true, stamen: Bloom.pinkDeep)),
        season: .spring)

    static let aster = FlowerSpec(
        id: "aster", name: "sky-blue aster",
        meaning: "longing",
        form: .radial(RadialParams(
            petalCount: 30, petalLength: 74, petalWidth: 9, pointiness: 0.72,
            petal: Bloom.skyBlue, petalBack: Bloom.skyDeep,
            centerRadius: 17, center: Bloom.yolk, centerCore: Bloom.yolkDeep,
            washColor: Bloom.skyBlue, centerStyle: .disc(dots: 34))),
        season: .autumn)

    // ---- Approved additions ----

    static let forgetMeNot = FlowerSpec(
        id: "forgetmenot", name: "forget-me-not",
        meaning: "stay",
        form: .cluster(ClusterParams(
            count: 12, areaW: 120, areaH: 120, floretSize: 36, petals: 5,
            colors: [Bloom.skyBlue, Bloom.trueBlue], colorsDeep: [Bloom.skyDeep, Bloom.trueDeep],
            center: Bloom.yolk, washColor: Bloom.skyBlue, stems: 5)))

    static let hydrangea = FlowerSpec(
        id: "hydrangea", name: "hydrangea",
        meaning: "layered",
        form: .cluster(ClusterParams(
            count: 34, areaW: 140, areaH: 130, floretSize: 32, petals: 4,
            colors: [Bloom.paleBlue, Bloom.lilac, Bloom.skyBlue],
            colorsDeep: [Bloom.skyBlue, Bloom.purple, Bloom.skyDeep],
            center: Bloom.white, washColor: Bloom.lilac, stems: 5)))

    static let iris = FlowerSpec(
        id: "iris", name: "iris",
        meaning: "knowing",
        form: .iris(IrisParams(
            fall: Bloom.purple, fallBack: Bloom.purpleDeep,
            standard: Bloom.lilac, standardBack: Bloom.purple,
            beard: Bloom.yolk, washColor: Bloom.purple)))

    static let wisteria = FlowerSpec(
        id: "wisteria", name: "wisteria",
        meaning: "reckless",
        form: .spike(SpikeParams(
            floret: Bloom.lilac, floretBack: Bloom.purple, stem: Bloom.stemGreen,
            washColor: Bloom.purple, count: 22, floretScale: 1.15, droop: true)))

    static let bluebell = FlowerSpec(
        id: "bluebell", name: "bluebell",
        meaning: "shy",
        form: .spike(SpikeParams(
            floret: Bloom.trueBlue, floretBack: Bloom.trueDeep, stem: Bloom.stemGreen,
            washColor: Bloom.skyBlue, count: 9, floretScale: 1.5, droop: true)))

    static let statice = FlowerSpec(
        id: "statice", name: "statice",
        meaning: "patient",
        form: .cluster(ClusterParams(
            count: 30, areaW: 145, areaH: 140, floretSize: 20, petals: 5,
            colors: [Bloom.purple, Bloom.lilac, Bloom.white],
            colorsDeep: [Bloom.purpleDeep, Bloom.purple, Bloom.whiteEdge],
            center: nil, washColor: Bloom.purple, stems: 5)))

    static let whiteRose = FlowerSpec(
        id: "whiterose", name: "white rose",
        meaning: "untouched",
        form: .rose(RoseParams(petal: Bloom.white, petalBack: Bloom.whiteEdge, washColor: Bloom.blush)))

    static let delphinium = FlowerSpec(
        id: "delphinium", name: "delphinium",
        meaning: "bold",
        form: .spike(SpikeParams(
            floret: Bloom.trueBlue, floretBack: Bloom.trueDeep, stem: Bloom.stemGreen,
            washColor: Bloom.trueBlue, count: 16, floretScale: 1.35)))

    // ---- Newer blooms ----

    static let anemone = FlowerSpec(
        id: "anemone", name: "anemone",
        meaning: "waiting",
        form: .radial(RadialParams(
            petalCount: 8, petalLength: 72, petalWidth: 36, pointiness: 0.12,
            petal: Bloom.white, petalBack: Bloom.paleBlue,
            centerRadius: 20, center: Bloom.purpleDeep, centerCore: Bloom.sunDiscDeep,
            washColor: Bloom.paleBlue, centerStyle: .disc(dots: 54))),
        season: .spring)

    static let crocus = FlowerSpec(
        id: "crocus", name: "crocus",
        meaning: "waking",
        form: .radial(RadialParams(
            petalCount: 6, petalLength: 70, petalWidth: 30, pointiness: 0.22,
            twoLayers: false, petal: Bloom.lilac, petalBack: Bloom.purple,
            centerRadius: 8, center: Bloom.sunGold, centerCore: Bloom.sunGoldDeep,
            washColor: Bloom.lilac, hasStamens: true, stamen: Bloom.sunGoldDeep)),
        season: .spring)

    static let snowdrop = FlowerSpec(
        id: "snowdrop", name: "snowdrop",
        meaning: "hoping",
        form: .spike(SpikeParams(
            floret: Bloom.white, floretBack: Bloom.whiteEdge, stem: Bloom.stemGreen,
            washColor: Bloom.paleBlue, count: 7, floretScale: 1.5, droop: true)),
        season: .winter)

    static let clematis = FlowerSpec(
        id: "clematis", name: "clematis",
        meaning: "unfolding",
        form: .radial(RadialParams(
            petalCount: 6, petalLength: 86, petalWidth: 34, pointiness: 0.5,
            twoLayers: false, petal: Bloom.purple, petalBack: Bloom.purpleDeep,
            centerRadius: 12, center: Bloom.cream, centerCore: Bloom.sunGoldDeep,
            washColor: Bloom.purple, centerStyle: .disc(dots: 24), vein: true)),
        season: .summer)

    // ---- Greenery / fillers ----

    static let eucalyptus = FlowerSpec(
        id: "eucalyptus", name: "eucalyptus",
        meaning: "home",
        form: .sprig(SprigParams(
            leaf: Bloom.leafGreen, leafBack: Bloom.leafDeep, stem: Bloom.stemGreen,
            washColor: Bloom.leafGreen, pairs: 6)),
        isGreenery: true)

    static let dustyMiller = FlowerSpec(
        id: "dustymiller", name: "dusty miller",
        meaning: "understated",
        form: .sprig(SprigParams(
            leaf: Bloom.silver, leafBack: Bloom.silverDeep, stem: Bloom.silverDeep,
            washColor: Bloom.silver, pairs: 7, leafRound: false)),
        isGreenery: true)

    static let thistle = FlowerSpec(
        id: "thistle", name: "thistle",
        meaning: "unbroken",
        form: .thistle(ThistleParams(
            tuft: Bloom.purple, tuftBack: Bloom.purpleDeep,
            bulb: Bloom.leafGreen, bulbEdge: Bloom.leafDeep, washColor: Bloom.lilac)),
        isGreenery: true)

    static let blooms: [FlowerSpec] = [
        sunflower, babysBreath, daisy, lily, lavender, cherryBlossom, aster,
        forgetMeNot, hydrangea, iris, wisteria, bluebell, statice, whiteRose, delphinium,
        anemone, crocus, snowdrop, clematis
    ]
    static let greenery: [FlowerSpec] = [eucalyptus, dustyMiller, thistle]
    static let all: [FlowerSpec] = blooms + greenery

    private static let index: [String: FlowerSpec] =
        Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    static func byID(_ id: String) -> FlowerSpec? { index[id] }
}
