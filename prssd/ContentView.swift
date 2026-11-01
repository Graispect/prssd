//
//  ContentView.swift
//  prssd
//
//  Home + garden. Make a bouquet, open one someone sent you, and watch your
//  garden of pressed exchanges grow.
//

import SwiftUI

struct ContentView: View {
    @State private var garden = Garden()
    @State private var incoming: IncomingBouquet?
    @State private var showPaste = false

    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                GeometryReader { geo in
                    ScrollView {
                        VStack(spacing: 18) {
                            Spacer(minLength: 24)
                            header
                            actions
                            if !garden.entries.isEmpty { gardenSection }
                            Spacer(minLength: 24)
                        }
                        .padding(.horizontal, 22)
                        .padding(.vertical, 28)
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                    }
                }
            }
            .navigationDestination(item: $incoming) { ReceiveView(posy: $0.posy) }
        }
        .tint(Palette.text)
        .buttonStyle(.plain)   // our buttons draw their own shape — no iOS 26 glass
        .environment(garden)
        .sheet(isPresented: $showPaste) {
            PasteSheet { posy in incoming = IncomingBouquet(posy: posy) }
                .environment(garden)
        }
        .onOpenURL { url in
            if let posy = PosyCodec.decode(from: url) { incoming = IncomingBouquet(posy: posy) }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("prssd").vt(52).foregroundStyle(Palette.text)
            // A hand-drawn neon scribble, straight from the app icon's line art.
            NeonScribble(height: 16).frame(width: 150)
            Text("a pressed bouquet, and a letter back")
                .vt(18).foregroundStyle(Palette.textSoft)
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
        .padding(.top, 10)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            NavigationLink(destination: BuilderView()) {
                bigButton("make a bouquet", filled: true)
            }
            Button { showPaste = true } label: {
                bigButton("open a bouquet", filled: false)
            }
            NavigationLink(destination: FlowerGalleryView()) {
                bigButton("see all flowers", filled: false)
            }
        }
    }

    private func bigButton(_ text: String, filled: Bool) -> some View {
        Text(text)
            .vt(26)
            .foregroundStyle(filled ? Palette.buttonText : Palette.text)
            .prssdButton(filled: filled)
    }

    private var gardenSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("YOUR GARDEN")
                .vt(20).foregroundStyle(Palette.textSoft)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)

            LazyVGrid(columns: cols, spacing: 12) {
                ForEach(garden.entries) { entry in
                    Button { incoming = IncomingBouquet(posy: entry.posy) } label: {
                        gardenCard(entry)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func gardenCard(_ entry: GardenEntry) -> some View {
        VStack(spacing: 6) {
            if entry.isLetter {
                Text("✉").font(.system(size: 54)).foregroundStyle(Palette.text).frame(height: 120)
            } else {
                // The bouquet's greenery fans ~14% past its own frame, so scale it in
                // and clip to the card — a tidy thumbnail, never spilling the square.
                PosyView(blooms: entry.posy.bloomSpecs, greens: entry.posy.greens, showWrap: false)
                    .frame(height: 120)
                    .scaleEffect(0.76)
                    .frame(height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            Text(entry.received ? "from \(entry.posy.from)" : "to \(entry.posy.to)")
                .vt(16).foregroundStyle(Palette.text).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card))
    }
}

#Preview {
    ContentView()
}
