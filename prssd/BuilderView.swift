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
                Rectangle().fill(Palette.text.opacity(0.25)).frame(height: 1)
                picker
            }
        }
        .flatNav("build a bouquet")
        .safeAreaInset(edge: .bottom) { continueBar }
        .navigationDestination(isPresented: $goToCard) {
            CardView(blooms: picked, greens: includeGreens)
        }
    }

    // MARK: live preview

    private var preview: some View {
        VStack(spacing: 6) {
            PosyView(blooms: picked, greens: includeGreens)
                .frame(maxWidth: 420, minHeight: 300, maxHeight: 300)
                .padding(.top, 8)
                .animation(.spring(response: 0.4, dampingFraction: 0.75), value: picked.count)
                .animation(.easeInOut(duration: 0.25), value: includeGreens)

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

                Button { includeGreens.toggle() } label: {
                    Text(includeGreens ? "greens: on" : "greens: off")
                        .vt(18)
                        .foregroundStyle(includeGreens ? Palette.buttonText : Palette.text)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(includeGreens ? Palette.button : Palette.card))
                }
            }
        }
        .padding(.bottom, 8)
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
                .fill(count > 0 ? Palette.button.opacity(0.5) : Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(count > 0 ? Palette.text : .clear, lineWidth: 2))
        )
        .overlay(alignment: .topTrailing) {
            if count > 0 {
                Text("\(count)")
                    .vt(16)
                    .foregroundStyle(Palette.buttonText)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Palette.text))
                    .offset(x: 5, y: -5)
            }
        }
    }

    // MARK: continue bar

    private var continueBar: some View {
        HStack(spacing: 12) {
            if !picked.isEmpty {
                Button { picked.removeLast() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 54, height: 54)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.card))
                }
            }
            Button { goToCard = true } label: {
                Text(canContinue ? "tie it & write the card" : "pick \(max(0, PosyLayout.minBlooms - picked.count)) more")
                    .vt(26)
                    .foregroundStyle(canContinue ? Palette.buttonText : Palette.textSoft)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(RoundedRectangle(cornerRadius: 14)
                        .fill(canContinue ? Palette.button : Palette.card))
            }
            .disabled(!canContinue)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Palette.paper)
    }

    private func add(_ spec: FlowerSpec) {
        guard picked.count < PosyLayout.maxBlooms else { return }
        picked.append(spec)
    }
}

#Preview {
    NavigationStack { BuilderView() }
}
