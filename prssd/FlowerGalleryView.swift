//
//  FlowerGalleryView.swift
//  prssd
//

import SwiftUI

struct FlowerGalleryView: View {
    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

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
        VStack(spacing: 10) {
            PressedFlowerView(spec: spec, diameter: 130, sways: true, showStem: true)
                .frame(height: 140)
            VStack(spacing: 3) {
                Text(spec.name)
                    .vt(24)
                    .foregroundStyle(Palette.text)
                    .multilineTextAlignment(.center)
                Text(spec.meaning)
                    .vt(16)
                    .foregroundStyle(Palette.textSoft)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.card))
    }
}
