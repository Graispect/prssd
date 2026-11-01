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
    var wrapID: String = Wraps.sheer.id
    var ribbonID: String = Ribbons.lilac.id

    @Environment(Garden.self) private var garden
    @State private var to = ""
    @State private var body_ = ""
    @State private var from = ""
    @State private var paperID = Papers.cream.id
    @State private var inkID = Inks.ink.id
    @State private var sent = false

    private var ink: Color { Inks.byID(inkID).color }

    private var posy: Posy {
        Posy(blooms: blooms.map(\.id),
             to: to.trimmingCharacters(in: .whitespaces),
             body: body_,
             from: from.trimmingCharacters(in: .whitespaces),
             greens: greens, wrap: wrapID, ribbon: ribbonID,
             paper: paperID, ink: inkID)
    }

    private var link: URL { PosyCodec.link(for: posy) }
    private var canSend: Bool { !to.isEmpty && !from.isEmpty }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    // Equatable so typing the card never re-renders the bouquet —
                    // its inputs (blooms/wrap/ribbon) don't change while you write.
                    CardBouquetPreview(bloomIDs: blooms.map(\.id), greens: greens,
                                       wrapID: wrapID, ribbonID: ribbonID)
                        .equatable()

                    card
                    cardStyleBar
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
        Stationery(seal: blooms.first, paper: Papers.byID(paperID).fill) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Text("dear").vt(24).foregroundStyle(ink.opacity(0.7))
                    field($to, "their name")
                }
                ZStack(alignment: .topLeading) {
                    if body_.isEmpty {
                        Text("say what you can't fit on a card...")
                            .vt(20).foregroundStyle(ink.opacity(0.4))
                            .padding(.top, 8).padding(.leading, 5)
                    }
                    TextEditor(text: $body_)
                        .vt(22).foregroundStyle(ink)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 120)
                }
                HStack(spacing: 6) {
                    Text("from").vt(24).foregroundStyle(ink.opacity(0.7))
                    field($from, "your name")
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: paperID)
        .animation(.easeInOut(duration: 0.25), value: inkID)
    }

    private func field(_ text: Binding<String>, _ placeholder: String) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundColor(ink.opacity(0.4)))
            .vt(24).foregroundStyle(ink)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
    }

    // MARK: paper + ink pickers

    private var cardStyleBar: some View {
        VStack(spacing: 7) {
            swatchRow("paper", Papers.all.map { (id: $0.id, color: $0.fill) },
                      selected: paperID) { Haptics.toggle(); paperID = $0 }
            swatchRow("ink", Inks.all.map { (id: $0.id, color: $0.color) },
                      selected: inkID) { Haptics.toggle(); inkID = $0 }
        }
    }

    private func swatchRow(_ label: String,
                           _ swatches: [(id: String, color: Color)],
                           selected: String,
                           pick: @escaping (String) -> Void) -> some View {
        HStack(spacing: 10) {
            Text(label).vt(16).foregroundStyle(Palette.textSoft)
                .frame(width: 58, alignment: .leading)
            ForEach(swatches, id: \.id) { s in
                Button { pick(s.id) } label: {
                    Circle()
                        .fill(s.color)
                        .frame(width: 26, height: 26)
                        .overlay(Circle().stroke(Palette.ink.opacity(0.18), lineWidth: 0.6))
                        .overlay(Circle().stroke(Palette.text, lineWidth: selected == s.id ? 3 : 0)
                            .padding(-3))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    // MARK: send

    private var sendBar: some View {
        Group {
            if canSend {
                ShareLink(item: link) {
                    sendLabel(text: "send this bouquet", filled: true)
                }
                .buttonStyle(.plain)
                .simultaneousGesture(TapGesture().onEnded {
                    if !sent {
                        Haptics.sent()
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
            .prssdButton(filled: filled, height: 54)
    }
}

/// The bouquet preview on the card screen, made Equatable so SwiftUI skips
/// re-rendering it while the card text changes — the fix for typing lag.
private struct CardBouquetPreview: View, Equatable {
    let bloomIDs: [String]
    let greens: Bool
    let wrapID: String
    let ribbonID: String

    var body: some View {
        PosyView(blooms: bloomIDs.compactMap(FlowerCatalog.byID), greens: greens,
                 wrap: Wraps.byID(wrapID), ribbon: Ribbons.byID(ribbonID))
            .frame(maxWidth: 420, minHeight: 200, maxHeight: 200)
    }

    static func == (a: CardBouquetPreview, b: CardBouquetPreview) -> Bool {
        a.bloomIDs == b.bloomIDs && a.greens == b.greens
            && a.wrapID == b.wrapID && a.ribbonID == b.ribbonID
    }
}

#Preview {
    NavigationStack {
        CardView(blooms: [FlowerCatalog.sunflower, FlowerCatalog.daisy,
                          FlowerCatalog.lavender, FlowerCatalog.aster])
    }
    .environment(Garden())
}
