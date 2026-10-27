//
//  FlowerGalleryView.swift
//  prssd
//

import SwiftUI

struct FlowerGalleryView: View {
    // Adaptive so phones get 2–3 and iPads fill the width with many — never two
    // giant cards with a tiny flower stranded inside.
    private let cols = [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 12)]

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    section("blooms", FlowerCatalog.blooms)
                    section("greenery & fillers", FlowerCatalog.greenery)
                    Text("\(FlowerCatalog.all.count) flowers · all drawn in code")
                        .vt(20)
                        .foregroundStyle(Palette.textSoft)
                        .padding(.vertical, 24)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
            }
        }
        .flatNav("flowers")
    }

    private func section(_ title: String, _ flowers: [FlowerSpec]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .vt(20)
                .foregroundStyle(Palette.textSoft)
                .frame(maxWidth: .infinity, alignment: .leading)
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(flowers) { spec in FlowerCard(spec: spec) }
            }
        }
    }
}

private struct FlowerCard: View {
    let spec: FlowerSpec
    var body: some View {
        VStack(spacing: 6) {
            PressedFlowerView(spec: spec, diameter: 116, sways: false, showStem: true)
                .frame(width: 116, height: 120)
            VStack(spacing: 2) {
                Text(spec.name)
                    .vt(19)
                    .foregroundStyle(Palette.text)
                    .multilineTextAlignment(.center)
                Text(spec.meaning)
                    .vt(14)
                    .foregroundStyle(Palette.textSoft)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.card))
    }
}
