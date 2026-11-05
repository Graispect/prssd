//
//  CardView.swift
//  prssd
//
//  Feature 1 + 2: after tying the posy, write the card and send the whole thing
//  as a self-contained link.
//
//  Typing performance: the card text lives in an @Observable CardDraft, and the
//  editable fields + send bar are their OWN views that read it. CardView's body
//  never reads the draft, so a keystroke re-renders ONLY the small field subtree
//  — not the bouquet preview, the swatches, or the rest of the screen.
//

import SwiftUI
import UIKit

/// The card's text, isolated so only the views that read it re-render on a keystroke.
@Observable final class CardDraft {
    var to = ""
    var body = ""
    var from = ""
    var sent = false
}

struct CardView: View {
    let blooms: [FlowerSpec]
    var greens: Bool = true
    var wrapID: String = Wraps.sheer.id
    var ribbonID: String = Ribbons.lilac.id

    @Environment(Garden.self) private var garden
    @State private var draft = CardDraft()
    @State private var paperID = Papers.cream.id
    @State private var inkID = Inks.ink.id

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    // Equatable + no draft access here, so typing never touches it.
                    CardBouquetPreview(bloomIDs: blooms.map(\.id), greens: greens,
                                       wrapID: wrapID, ribbonID: ribbonID)
                        .equatable()

                    CardFields(draft: draft, paper: Papers.byID(paperID).fill,
                               ink: Inks.byID(inkID).color)
                        .animation(.easeInOut(duration: 0.25), value: paperID)
                        .animation(.easeInOut(duration: 0.25), value: inkID)

                    cardStyleBar
                }
                .padding(20)
            }
        }
        .flatNav("write the card")
        .safeAreaInset(edge: .bottom) {
            CardSendBar(draft: draft, bloomIDs: blooms.map(\.id), greens: greens,
                        wrapID: wrapID, ribbonID: ribbonID, paperID: paperID, inkID: inkID)
                .environment(garden)
        }
        .scrollDismissesKeyboard(.interactively)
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
}

// MARK: - Editable card (re-renders on keystroke; small subtree only)

private struct CardFields: View {
    let draft: CardDraft
    let paper: Color
    let ink: Color

    // Each row is its OWN view bound to a single property, so a keystroke in a
    // name re-renders only that one TextField — never the sibling TextEditor
    // (a wrapped UITextView, costly to rebuild) or the other name field.
    var body: some View {
        Stationery(seal: nil, paper: paper) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Text("dear").vt(24).foregroundStyle(ink.opacity(0.7))
                    NameField(text: Bindable(draft).to, placeholder: "their name", ink: ink)
                }
                BodyField(draft: draft, ink: ink)
                HStack(spacing: 6) {
                    Text("from").vt(24).foregroundStyle(ink.opacity(0.7))
                    NameField(text: Bindable(draft).from, placeholder: "your name", ink: ink)
                }
            }
        }
    }
}

/// A single name line — its own view so typing here touches nothing else.
private struct NameField: View {
    @Binding var text: String
    let placeholder: String
    let ink: Color

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundColor(ink.opacity(0.4)))
            .vt(24).foregroundStyle(ink)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
    }
}

/// The letter body — isolated so the TextEditor only rebuilds when `body` changes,
/// not when either name is typed.
private struct BodyField: View {
    @Bindable var draft: CardDraft
    let ink: Color

    var body: some View {
        ZStack(alignment: .topLeading) {
            if draft.body.isEmpty {
                Text("say what you can't fit on a card...")
                    .vt(20).foregroundStyle(ink.opacity(0.4))
                    .padding(.top, 8).padding(.leading, 5)
            }
            TextEditor(text: $draft.body)
                .vt(22).foregroundStyle(ink)
                .scrollContentBackground(.hidden)
                // FIXED height, not minHeight: a TextEditor is a UITextView (its
                // own scroll view). With a flexible height, nesting it in the
                // outer ScrollView makes UIKit re-measure its intrinsic size on
                // every layout pass — which the keyboard triggers constantly,
                // dragging down even the plain name fields. A fixed frame lets it
                // scroll internally and stops the re-measurement entirely.
                .frame(height: 150)
        }
    }
}

// MARK: - Send bar (reads the draft; its own small view)

private struct CardSendBar: View {
    @Bindable var draft: CardDraft
    let bloomIDs: [String]
    let greens: Bool
    let wrapID: String
    let ribbonID: String
    let paperID: String
    let inkID: String
    @Environment(Garden.self) private var garden

    /// The link to share, built ONLY when the user taps send. Setting it presents
    /// the share sheet. Nothing here reads draft.body, so typing the letter never
    /// re-renders this bar or re-encodes the link.
    @State private var share: ShareURL?

    // NOTE: this reads only to/from — NOT body — so a keystroke in the letter
    // leaves the send bar untouched.
    private var canSend: Bool {
        !draft.to.trimmingCharacters(in: .whitespaces).isEmpty
            && !draft.from.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        Group {
            if canSend {
                Button {
                    let posy = Posy(blooms: bloomIDs,
                                    to: draft.to.trimmingCharacters(in: .whitespaces),
                                    body: draft.body,
                                    from: draft.from.trimmingCharacters(in: .whitespaces),
                                    greens: greens, wrap: wrapID, ribbon: ribbonID,
                                    paper: paperID, ink: inkID)
                    if !draft.sent {
                        Haptics.sent()
                        garden.press(posy, received: false)
                        draft.sent = true
                    }
                    share = ShareURL(url: PosyCodec.link(for: posy))
                } label: {
                    sendLabel("send this bouquet", filled: true)
                }
                .buttonStyle(.plain)
            } else {
                sendLabel("add their name & yours", filled: false)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Palette.paper)
        // Share the link as TEXT (its string), NOT as a URL object: Messages,
        // WhatsApp, etc. build a link-preview card from a shared URL and that card
        // drops the "#..." fragment — where the whole bouquet lives — so the
        // recipient lands on the empty builder. As plain text the full link stays
        // in the message and opens the bouquet. (The website shares the same way.)
        .sheet(item: $share) { ActivityView(items: [$0.url.absoluteString]) }
    }

    private func sendLabel(_ text: String, filled: Bool) -> some View {
        Text(text)
            .vt(26)
            .foregroundStyle(filled ? Palette.buttonText : Palette.textSoft)
            .prssdButton(filled: filled, height: 54)
    }
}

/// Identifiable wrapper so a built link can drive `.sheet(item:)`.
private struct ShareURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

/// A plain UIActivityViewController, presented only after the link is built on tap.
private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// The bouquet preview on the card screen. The bouquet never changes while the
/// card is written, so it's rendered to a SINGLE flat bitmap once, on appear —
/// otherwise its vector stack (stems, greenery, a soft-light-blended wrap) would
/// re-rasterise on every frame of the keyboard slide, stalling the screen the
/// instant a field is tapped.
private struct CardBouquetPreview: View, Equatable {
    let bloomIDs: [String]
    let greens: Bool
    let wrapID: String
    let ribbonID: String

    @State private var snapshot: UIImage?
    private let height: CGFloat = 200

    private var live: PosyView {
        PosyView(blooms: bloomIDs.compactMap(FlowerCatalog.byID), greens: greens,
                 wrap: Wraps.byID(wrapID), ribbon: Ribbons.byID(ribbonID))
    }

    var body: some View {
        Group {
            if let snapshot {
                // .medium stays smooth but is far cheaper than .high to resample
                // during the keyboard slide.
                Image(uiImage: snapshot).resizable().interpolation(.medium)
                    .scaledToFit()
            } else {
                live   // first frame only, until the bitmap is ready
            }
        }
        .frame(maxWidth: 420, minHeight: height, maxHeight: height)
        .onAppear {
            // Defer the one synchronous ImageRenderer pass off the push
            // transition / first keyboard raise — it shows the live vector for a
            // frame, then swaps to the flat bitmap once it's ready.
            DispatchQueue.main.async { rasterize() }
        }
    }

    /// Flatten the whole arrangement to one image sized to how it's shown.
    private func rasterize() {
        guard snapshot == nil else { return }
        let w = min(UIScreen.main.bounds.width - 40, 420)
        let renderer = ImageRenderer(content:
            live.frame(width: w, height: height).environment(\.colorScheme, .dark))
        renderer.scale = min(UIScreen.main.scale, 2)
        snapshot = renderer.uiImage
    }

    static func == (a: CardBouquetPreview, b: CardBouquetPreview) -> Bool {
        a.bloomIDs == b.bloomIDs && a.greens == b.greens
            && a.wrapID == b.wrapID && a.ribbonID == b.ribbonID
    }
}

#Preview {
    NavigationStack {
        CardView(blooms: [FlowerCatalog.sunflower, FlowerCatalog.daisy,
                          FlowerCatalog.cherryBlossom, FlowerCatalog.aster])
    }
    .environment(Garden())
}
