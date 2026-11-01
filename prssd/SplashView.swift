//
//  SplashView.swift
//  prssd
//
//  The launch intro: the app-icon skater rolls in from the left holding the
//  bouquet and glides. The art is a single image, so the legs can't articulate —
//  instead neon speed streaks rush past and the figure rides a push-and-glide
//  bob, so it reads as skating. Then the title + scribble appear. Auto-advances
//  (or tap to skip). Plays once per cold launch.
//

import SwiftUI

struct SplashView: View {
    var onDone: () -> Void

    @State private var entered = false      // skater has rolled in
    @State private var glide = false        // push/glide bob + streaks running
    @State private var showTitle = false
    @State private var done = false

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()

            // Neon speed streaks rushing past, behind the skater — the sense of
            // motion that sells "skating" when the legs can't move.
            SpeedStreaks(running: glide)
                .frame(height: 300)
                .offset(y: 70)
                .opacity(entered ? 1 : 0)

            VStack(spacing: 14) {
                Image("Skater")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 320, height: 320)
                    // Rolls in from off-screen left, tilted; then a push-and-glide
                    // rhythm: dips forward (push) and rises (coast), over and over.
                    .rotationEffect(.degrees(entered ? (glide ? 1.5 : -2.5) : -12))
                    .offset(x: entered ? 0 : -520,
                            y: (entered ? 0 : 50) + (glide ? 5 : -5))

                VStack(spacing: 6) {
                    Text("prssd").vt(52).foregroundStyle(Palette.text)
                    NeonScribble(height: 16).frame(width: 150)
                }
                .opacity(showTitle ? 1 : 0)
                .offset(y: showTitle ? 0 : 12)
            }
            .padding(.bottom, 40)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear(perform: run)
    }

    private func run() {
        withAnimation(.interpolatingSpring(stiffness: 85, damping: 12)) { entered = true }
        // Push/glide cycle begins once he's rolled in.
        withAnimation(.easeInOut(duration: 0.5).delay(0.55).repeatForever(autoreverses: true)) {
            glide = true
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.9)) { showTitle = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { finish() }
    }

    private func finish() {
        guard !done else { return }
        done = true
        onDone()
    }
}

/// Horizontal neon streaks that rush right-to-left on a loop — motion lines.
private struct SpeedStreaks: View {
    var running: Bool

    private struct Streak: Identifiable {
        let id = UUID()
        let y: CGFloat          // 0...1 within the band
        let len: CGFloat
        let color: Color
        let dur: Double
        let delay: Double
    }

    private let streaks: [Streak] = [
        .init(y: 0.46, len: 80, color: Palette.neonBlue,   dur: 0.55, delay: 0.0),
        .init(y: 0.58, len: 54, color: Palette.neonPink,   dur: 0.42, delay: 0.1),
        .init(y: 0.66, len: 96, color: Palette.neonViolet, dur: 0.6,  delay: 0.25),
        .init(y: 0.52, len: 40, color: Palette.neonGreen,  dur: 0.38, delay: 0.35),
        .init(y: 0.72, len: 66, color: Palette.neonBlue,   dur: 0.5,  delay: 0.15),
        .init(y: 0.62, len: 34, color: Palette.neonYellow, dur: 0.33, delay: 0.45),
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ForEach(streaks) { s in
                Capsule()
                    .fill(s.color.opacity(0.75))
                    .frame(width: s.len, height: 2.5)
                    .position(x: running ? -s.len : w + s.len, y: h * s.y)
                    .animation(running
                        ? .linear(duration: s.dur).repeatForever(autoreverses: false).delay(s.delay)
                        : nil, value: running)
            }
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    SplashView(onDone: {})
}
