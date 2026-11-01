//
//  SplashView.swift
//  prssd
//
//  The launch intro: the app-icon skater rolls in from the left holding the
//  bouquet, settles with a little bob, then the title + neon scribble appear.
//  Auto-advances to the app (or tap to skip). Plays once per cold launch.
//

import SwiftUI

struct SplashView: View {
    var onDone: () -> Void

    @State private var entered = false      // skater has rolled in
    @State private var bob = false          // gentle hover once settled
    @State private var showTitle = false
    @State private var done = false

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()

            VStack(spacing: 14) {
                Image("Skater")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 320, height: 320)
                    // Rolls in from off-screen left, tilted, then straightens; a
                    // small continuous bob afterward suggests the board rolling.
                    .rotationEffect(.degrees(entered ? 0 : -12))
                    .offset(x: entered ? 0 : -520,
                            y: (entered ? 0 : 50) + (bob ? -6 : 0))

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
        withAnimation(.easeInOut(duration: 1.6).delay(0.9).repeatForever(autoreverses: true)) {
            bob = true
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.7)) { showTitle = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { finish() }
    }

    private func finish() {
        guard !done else { return }
        done = true
        onDone()
    }
}

#Preview {
    SplashView(onDone: {})
}
