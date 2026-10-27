//
//  ReceiveView.swift
//  prssd
//
//  Feature 3: open a bouquet someone sent, press it into your garden, and write
//  a letter back — all through self-contained links, no server.
//

import SwiftUI

/// Wrapper so a decoded bouquet can drive `navigationDestination(item:)`.
struct IncomingBouquet: Identifiable, Hashable {
    let id = UUID()
    let posy: Posy
}

struct ReceiveView: View {
    let posy: Posy
    @Environment(Garden.self) private var garden
    @State private var pressed = false
    @State private var goReply = false
    @State private var bloom: Double = 0        // unfold driver
    @State private var press: Double = 0        // flatten-under-glass driver
    @State private var revealCount = 0          // meaning lines shown so far

    private var isLetter: Bool { posy.blooms.isEmpty }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    if !isLetter {
                        PosyView(blooms: posy.bloomSpecs, greens: posy.greens,
                                 wrap: posy.wrapStyle, ribbon: posy.ribbonStyle,
                                 bloomProgress: bloom, pressProgress: press)
                            .frame(maxWidth: 420, minHeight: 230, maxHeight: 230)
                    }
                    EnvelopeReveal(paper: posy.paperColor, seal: cardSeal,
                                   startRevealed: garden.contains(posy)) { card }
                    if !isLetter { meaning }
                    actions
                }
                .padding(20)
            }
        }
        .flatNav(isLetter ? "a letter for you" : "a bouquet for you")
        .navigationDestination(isPresented: $goReply) {
            ReplyView(original: posy)
        }
        .onAppear(perform: open)
    }

    /// First impression: unfold the bouquet, pat in each bloom, then let the
    /// hidden meaning surface line by line. If it's already in the garden, show
    /// it at rest — pressed, bloomed, revealed.
    private func open() {
        Haptics.warmUp()
        if garden.contains(posy) {
            pressed = true; bloom = 1; press = 1; revealCount = uniqueMeanings.count
            return
        }
        withAnimation(.easeOut(duration: 1.5)) { bloom = 1 }
        let count = max(min(posy.blooms.count, 9), 1)
        for i in 0..<count {
            let t = 0.5 + Double(i) * (0.95 / Double(count))
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { Haptics.bloomIn() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.55) { revealMeaning() }
    }

    /// "this bouquet says…" — each flower's word rises in on its own beat.
    private func revealMeaning() {
        let n = uniqueMeanings.count
        guard n > 0 else { return }
        for i in 0..<n {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.38) {
                withAnimation(.easeOut(duration: 0.45)) { revealCount = i + 1 }
                Haptics.reveal()
            }
        }
    }

    /// The pressed bloom to tuck on the note: the bouquet's own first bloom, or
    /// for a letter, the keepsake the sender pressed back.
    private var cardSeal: FlowerSpec? { isLetter ? posy.sealSpec : posy.bloomSpecs.first }

    private var card: some View {
        Stationery(seal: cardSeal, paper: posy.paperColor) {
            VStack(alignment: .leading, spacing: 12) {
                Text("dear \(posy.to)").vt(26).foregroundStyle(posy.inkColor)
                Text(posy.body.isEmpty ? "(no note)" : posy.body)
                    .vt(22).foregroundStyle(posy.inkColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text("from \(posy.from)").vt(26).foregroundStyle(posy.inkColor.opacity(0.7))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var meaning: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("this bouquet says...").vt(24).foregroundStyle(Palette.text)
            ForEach(Array(uniqueMeanings.prefix(revealCount).enumerated()), id: \.offset) { _, m in
                HStack(alignment: .top, spacing: 8) {
                    Text(m.name).vt(18).foregroundStyle(Palette.text)
                        .frame(width: 110, alignment: .leading)
                    Text(m.meaning).vt(16).foregroundStyle(Palette.textSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card.opacity(0.6)))
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                guard !pressed else { return }
                Haptics.press()
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { press = 1 }
                garden.press(posy, received: true); pressed = true
            } label: {
                label(pressed ? "pressed in your garden ✓" : "press it into your garden",
                      filled: !pressed)
            }
            .disabled(pressed)

            if !isLetter {
                Button { Haptics.tap(); goReply = true } label: {
                    label("write \(posy.from) back", filled: true)
                }
            }
        }
    }

    private func label(_ text: String, filled: Bool) -> some View {
        Text(text)
            .vt(24)
            .foregroundStyle(filled ? Palette.buttonText : Palette.textSoft)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 14).fill(filled ? Palette.button : Palette.card))
    }

    private var uniqueMeanings: [(name: String, meaning: String)] {
        var seen = Set<String>()
        return posy.bloomSpecs.compactMap { spec in
            guard !seen.contains(spec.id) else { return nil }
            seen.insert(spec.id)
            return (spec.name, spec.meaning)
        }
    }
}

// MARK: - Reply

struct ReplyView: View {
    let original: Posy
    @Environment(Garden.self) private var garden
    @State private var letter = ""
    @State private var sent = false

    /// The reply is a plain letter back to whoever sent the bouquet.
    private var reply: Posy {
        Posy(blooms: [], to: original.from, body: letter, from: original.to,
             greens: false, seal: original.blooms.first)
    }
    private var link: URL { PosyCodec.link(for: reply) }
    private var canSend: Bool { !letter.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Text("write \(original.from) back")
                        .vt(28).foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Stationery(seal: original.bloomSpecs.first) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("dear \(original.from)").vt(24).foregroundStyle(Palette.ink)
                            ZStack(alignment: .topLeading) {
                                if letter.isEmpty {
                                    Text("your letter back...")
                                        .vt(22).foregroundStyle(Palette.ink.opacity(0.4))
                                        .padding(.top, 8).padding(.leading, 5)
                                }
                                TextEditor(text: $letter)
                                    .vt(22).foregroundStyle(Palette.ink)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 160)
                            }
                            Text("from \(original.to)").vt(24).foregroundStyle(Palette.ink.opacity(0.7))
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                }
                .padding(20)
            }
        }
        .flatNav("write back")
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Group {
                if canSend {
                    ShareLink(item: link) { sendLabel("send your letter back", filled: true) }
                        .simultaneousGesture(TapGesture().onEnded {
                            if !sent { Haptics.sent(); garden.press(reply, received: false); sent = true }
                        })
                } else {
                    sendLabel("write something first", filled: false)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(Palette.paper)
        }
    }

    private func sendLabel(_ text: String, filled: Bool) -> some View {
        Text(text)
            .vt(26)
            .foregroundStyle(filled ? Palette.buttonText : Palette.textSoft)
            .frame(maxWidth: .infinity).frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 14).fill(filled ? Palette.button : Palette.card))
    }
}

// MARK: - Paste a link

struct PasteSheet: View {
    var onOpen: (Posy) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var failed = false

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("open a bouquet")
                    .vt(30).foregroundStyle(Palette.text)
                Text("paste a prssd link someone sent you")
                    .vt(18).foregroundStyle(Palette.textSoft)
                    .multilineTextAlignment(.center)

                TextField("", text: $text, prompt: Text("https://graispect.com/prssd/#...")
                    .foregroundColor(Palette.textSoft.opacity(0.6)))
                    .vt(18).foregroundStyle(Palette.text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Palette.card))

                if failed {
                    Text("that link didn't open — check you copied all of it")
                        .vt(16).foregroundStyle(.red).multilineTextAlignment(.center)
                }

                Button {
                    if let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
                       let posy = PosyCodec.decode(from: url) {
                        onOpen(posy); dismiss()
                    } else { failed = true }
                } label: {
                    Text("open it")
                        .vt(24).foregroundStyle(Palette.buttonText)
                        .frame(maxWidth: .infinity).frame(height: 54)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.button))
                }
                Spacer()
            }
            .padding(24)
        }
    }
}
