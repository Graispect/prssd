//
//  Envelope.swift
//  prssd
//
//  A received note arrives sealed. You tap the envelope, the flap lifts, and the
//  card rises out — a small ceremony before the words.
//

import SwiftUI

/// The triangular flap folded over the top of the envelope.
private struct FlapShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.midY + r.height * 0.06))
        p.closeSubpath()
        return p
    }
}

struct EnvelopeReveal<Card: View>: View {
    var paper: Color
    var seal: FlowerSpec?
    var startRevealed: Bool = false
    @ViewBuilder var card: () -> Card

    @State private var flapUp = false
    @State private var revealed = false

    var body: some View {
        ZStack {
            if revealed {
                card().transition(.move(edge: .top).combined(with: .opacity))
            } else {
                envelope
                    .onTapGesture(perform: open)
                    .transition(.opacity)
            }
        }
        .onAppear { if startRevealed { flapUp = true; revealed = true } }
    }

    private func open() {
        Haptics.press()
        withAnimation(.easeOut(duration: 0.4)) { flapUp = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.82)) { revealed = true }
        }
    }

    private var envelope: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // Body
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(paper)
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.ink.opacity(0.15), lineWidth: 1))
                // The folded pocket (two diagonals meeting low-centre).
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h))
                    p.addLine(to: CGPoint(x: w * 0.5, y: h * 0.54))
                    p.addLine(to: CGPoint(x: w, y: h))
                }
                .stroke(Palette.ink.opacity(0.10), lineWidth: 1)
                // The flap, lifting open on tap.
                FlapShape()
                    .fill(paper.opacity(0.97))
                    .overlay(FlapShape().stroke(Palette.ink.opacity(0.16), lineWidth: 1))
                    .rotation3DEffect(.degrees(flapUp ? -168 : 0),
                                      axis: (x: 1, y: 0, z: 0), anchor: .top)
                    .zIndex(flapUp ? 0 : 2)
                // Wax seal at the flap tip.
                sealBadge
                    .position(x: w * 0.5, y: h * 0.48)
                    .opacity(flapUp ? 0 : 1)
                    .zIndex(3)
                Text("tap to open")
                    .vt(16).foregroundStyle(Palette.ink.opacity(0.45))
                    .position(x: w * 0.5, y: h * 0.84)
                    .opacity(flapUp ? 0 : 1)
            }
        }
        .frame(height: 164)
    }

    @ViewBuilder private var sealBadge: some View {
        if let seal {
            PressedFlowerView(spec: seal, diameter: 50)
                .environment(\.flowerInBouquet, true)
                .saturation(0.6)
        } else {
            Circle().fill(Palette.button)
                .frame(width: 36, height: 36)
                .overlay(Circle().stroke(Palette.ink.opacity(0.2), lineWidth: 1))
        }
    }
}
