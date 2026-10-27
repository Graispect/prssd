//
//  Stationery.swift
//  prssd
//
//  Written words in prssd sit on paper, not a grey chip — and a letter can carry
//  a flower pressed flat into its corner, a keepsake from the bouquet it answers.
//  This is the small, physical touch that makes the note feel handwritten.
//

import SwiftUI

struct Stationery<Content: View>: View {
    /// A bloom pressed into the corner (dried, faded), if any.
    var seal: FlowerSpec? = nil
    /// The paper colour. The ink colour is applied by the text inside.
    var paper: Color = Bloom.cream
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(paper)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Palette.ink.opacity(0.14), lineWidth: 1)
                    )
                    // A faint inner keyline, like a deckled edge.
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Palette.ink.opacity(0.06), lineWidth: 0.8)
                            .padding(6)
                    )
            )
            .overlay(alignment: .topTrailing) { sealView }
    }

    @ViewBuilder private var sealView: some View {
        if let seal {
            PressedFlowerView(spec: seal, diameter: 58)
                .saturation(0.5)                 // dried
                .opacity(0.9)
                .rotationEffect(.degrees(13))    // tucked in at a slant
                .offset(x: -6, y: 10)
                .allowsHitTesting(false)
        }
    }
}
