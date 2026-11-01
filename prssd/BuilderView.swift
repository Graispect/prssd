//
//  BuilderView.swift
//  prssd
//
//  The bouquet builder: tap blooms to add them (4–9), watch the posy arrange
//  itself live, greenery baked in.
//

import SwiftUI

struct BuilderView: View {
    @State private var picked: [FlowerSpec] = []
    @State private var includeGreens = true
    @State private var wrapID = Wraps.sheer.id
    @State private var ribbonID = Ribbons.lilac.id
    @State private var goToCard = false

    private let grid = [GridItem(.adaptive(minimum: 84), spacing: 10)]

    private var canContinue: Bool {
        picked.count >= PosyLayout.minBlooms && picked.count <= PosyLayout.maxBlooms
    }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            VStack(spacing: 0) {
                preview
                // A faint neon gradient line, a nod to the icon's scribble colors.
                Rectangle()
                    .fill(LinearGradient(
                        colors: [Palette.neonBlue, Palette.neonViolet,
                                 Palette.neonPink, Palette.neonGreen],
                        startPoint: .leading, endPoint: .trailing).opacity(0.5))
                    .frame(height: 1.5)
                picker
            }
        }
        .flatNav("build a bouquet")
        .safeAreaInset(edge: .bottom) { continueBar }
        .navigationDestination(isPresented: $goToCard) {
            CardView(blooms: picked, greens: includeGreens, wrapID: wrapID, ribbonID: ribbonID)
        }
    }

    // MARK: live preview

    private var preview: some View {
        VStack(spacing: 6) {
            PosyView(blooms: picked, greens: includeGreens,
                     wrap: Wraps.byID(wrapID), ribbon: Ribbons.byID(ribbonID))
                .frame(maxWidth: 420, minHeight: 300, maxHeight: 300)
                .padding(.top, 8)
                .animation(.spring(response: 0.4, dampingFraction: 0.75), value: picked.count)
                .animation(.easeInOut(duration: 0.25), value: includeGreens)
                .animation(.easeInOut(duration: 0.25), value: wrapID)
                .animation(.easeInOut(duration: 0.25), value: ribbonID)

            HStack(spacing: 10) {
                if picked.isEmpty {
                    Text("tap flowers below to start")
                        .vt(24)
                        .foregroundStyle(Palette.textSoft)
                } else {
                    Text("\(picked.count) blooms · pick \(PosyLayout.minBlooms)–\(PosyLayout.maxBlooms)")
                        .vt(24)
                        .foregroundStyle(picked.count > PosyLayout.maxBlooms ? Color.red : Palette.textSoft)
                }

                Button { Haptics.toggle(); includeGreens.toggle() } label: {
                    Text(includeGreens ? "greens: on" : "greens: off")
                        .vt(18)
                        .foregroundStyle(includeGreens ? Palette.buttonText : Palette.text)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(includeGreens ? Palette.button : Palette.card))
                }
            }

            styleBar
        }
        .padding(.bottom, 8)
    }

    // MARK: wrap + ribbon pickers

    private var styleBar: some View {
        VStack(spacing: 7) {
            swatchRow("wrap",
                      Wraps.all.map { (id: $0.id, color: $0.top, empty: !$0.hasPaper) },
                      selected: wrapID) { wrapID = $0 }
            swatchRow("ribbon",
                      Ribbons.all.map { (id: $0.id, color: $0.band, empty: !$0.visible) },
                      selected: ribbonID) { ribbonID = $0 }
        }
        .padding(.horizontal, 8)
    }

    private func swatchRow(_ label: String,
                           _ swatches: [(id: String, color: Color, empty: Bool)],
                           selected: String,
                           pick: @escaping (String) -> Void) -> some View {
        HStack(spacing: 10) {
            Text(label).vt(16).foregroundStyle(Palette.textSoft)
                .frame(width: 58, alignment: .leading)
            ForEach(swatches, id: \.id) { s in
                Button { Haptics.toggle(); pick(s.id) } label: {
                    Circle()
                        .fill(s.empty ? Palette.card : s.color)
                        .frame(width: 26, height: 26)
                        .overlay {
                            if s.empty {
                                Image(systemName: "line.diagonal")
                                    .font(.system(size: 18, weight: .light))
                                    .foregroundStyle(Palette.textSoft)
                            }
                        }
                        .overlay(Circle().stroke(Palette.ink.opacity(0.18), lineWidth: 0.6))
                        .overlay(Circle().stroke(Palette.text, lineWidth: selected == s.id ? 3 : 0)
                            .padding(-3))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: picker

    private var picker: some View {
        ScrollView {
            LazyVGrid(columns: grid, spacing: 10) {
                ForEach(FlowerCatalog.blooms) { spec in
                    Button { add(spec) } label: { pickCell(spec) }
                        .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
    }

    private func pickCell(_ spec: FlowerSpec) -> some View {
        let count = picked.filter { $0.id == spec.id }.count
        return VStack(spacing: 4) {
            PressedFlowerView(spec: spec, diameter: 62, showStem: true)
                .frame(height: 66)
            Text(spec.name)
                .vt(15)
                .foregroundStyle(Palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                // Keep the flower crisp when picked — a faint tint + a bright blue
                // ring, not a washed-out fill that dulls the bloom.
                .fill(count > 0 ? Palette.text.opacity(0.12) : Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(count > 0 ? Palette.text : .clear, lineWidth: 2.5))
        )
        .overlay(alignment: .topTrailing) {
            if count > 0 {
                // Dark number on the blue dot so the count actually reads.
                Text("\(count)")
                    .vt(17)
                    .foregroundStyle(Palette.paper)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Palette.text))
                    .overlay(Circle().strokeBorder(Palette.paper.opacity(0.5), lineWidth: 1.5))
                    .offset(x: 6, y: -6)
            }
        }
        .overlay(alignment: .topLeading) {
            if spec.inSeason {
                Text("✦ in season")
                    .vt(12)
                    .foregroundStyle(Palette.paper)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Palette.neonGreen))
                    .offset(x: 6, y: 6)
            }
        }
    }

    // MARK: continue bar

    private var continueBar: some View {
        HStack(spacing: 12) {
            if !picked.isEmpty {
                Button { Haptics.remove(); picked.removeLast() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 54, height: 54)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.card))
                }
            }
            Button { Haptics.tie(); goToCard = true } label: {
                Text(canContinue ? "tie it & write the card" : "pick \(max(0, PosyLayout.minBlooms - picked.count)) more")
                    .vt(26)
                    .foregroundStyle(canContinue ? Palette.buttonText : Palette.textSoft)
                    .prssdButton(filled: canContinue, height: 54)
            }
            .buttonStyle(.plain)
            .disabled(!canContinue)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Palette.paper)
    }

    private func add(_ spec: FlowerSpec) {
        guard picked.count < PosyLayout.maxBlooms else { Haptics.remove(); return }
        Haptics.addBloom()
        picked.append(spec)
    }
}

#Preview {
    NavigationStack { BuilderView() }
}
