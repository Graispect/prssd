//
//  CardView.swift
//  prssd
//
//  Feature 1 + 2: after tying the posy, write the card, see what the flowers
//  *mean*, and send the whole thing as a self-contained link.
//

import SwiftUI

struct CardView: View {
    let blooms: [FlowerSpec]
    var greens: Bool = true

    @Environment(Garden.self) private var garden
    @State private var to = ""
    @State private var body_ = ""
    @State private var from = ""
    @State private var sent = false

    private var posy: Posy {
        Posy(blooms: blooms.map(\.id),
             to: to.trimmingCharacters(in: .whitespaces),
             body: body_,
             from: from.trimmingCharacters(in: .whitespaces),
             greens: greens)
    }

    private var link: URL { PosyCodec.link(for: posy) }
    private var canSend: Bool { !to.isEmpty && !from.isEmpty }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    PosyView(blooms: blooms, greens: greens)
                        .frame(maxWidth: 420, minHeight: 200, maxHeight: 200)

                    card
                    meaning
                }
                .padding(20)
            }
        }
        .flatNav("write the card")
        .safeAreaInset(edge: .bottom) { sendBar }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: card

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text("dear").vt(24).foregroundStyle(Palette.textSoft)
                field($to, "their name")
            }
            ZStack(alignment: .topLeading) {
                if body_.isEmpty {
                    Text("say what you can't fit on a card...")
                        .vt(20).foregroundStyle(Palette.textSoft.opacity(0.6))
                        .padding(.top, 8).padding(.leading, 5)
                }
                TextEditor(text: $body_)
                    .vt(22).foregroundStyle(Palette.text)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120)
            }
            HStack(spacing: 6) {
                Text("from").vt(24).foregroundStyle(Palette.textSoft)
                field($from, "your name")
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card))
    }

    private func field(_ text: Binding<String>, _ placeholder: String) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundColor(Palette.textSoft.opacity(0.6)))
            .vt(24).foregroundStyle(Palette.text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
    }

    // MARK: meaning reveal

    private var meaning: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("this bouquet says...")
                .vt(24).foregroundStyle(Palette.text)
            ForEach(Array(uniqueMeanings.enumerated()), id: \.offset) { _, m in
                HStack(alignment: .top, spacing: 8) {
                    Text(m.name).vt(18).foregroundStyle(Palette.text)
                        .frame(width: 110, alignment: .leading)
                    Text(m.meaning).vt(16).foregroundStyle(Palette.textSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card.opacity(0.6)))
    }

    /// Each distinct bloom once, in order.
    private var uniqueMeanings: [(name: String, meaning: String)] {
        var seen = Set<String>()
        return blooms.compactMap { spec in
            guard !seen.contains(spec.id) else { return nil }
            seen.insert(spec.id)
            return (spec.name, spec.meaning)
        }
    }

    // MARK: send

    private var sendBar: some View {
        Group {
            if canSend {
                ShareLink(item: link) {
                    sendLabel(text: "send this bouquet", filled: true)
                }
                .simultaneousGesture(TapGesture().onEnded {
                    if !sent {
                        garden.press(posy, received: false)
                        sent = true
                    }
                })
            } else {
                sendLabel(text: "add their name & yours", filled: false)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Palette.paper)
    }

    private func sendLabel(text: String, filled: Bool) -> some View {
        Text(text)
            .vt(26)
            .foregroundStyle(filled ? Palette.buttonText : Palette.textSoft)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 14).fill(filled ? Palette.button : Palette.card))
    }
}

#Preview {
    NavigationStack {
        CardView(blooms: [FlowerCatalog.sunflower, FlowerCatalog.daisy,
                          FlowerCatalog.lavender, FlowerCatalog.aster])
    }
    .environment(Garden())
}
