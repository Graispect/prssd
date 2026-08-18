//
//  MessageRootView.swift
//  prssdMessages
//

import SwiftUI

struct MessageRootView: View {
    let received: Posy?
    let compact: Bool
    let expand: () -> Void
    let send: (Posy) -> Void
    let openApp: (Posy) -> Void

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            if let posy = received {
                receivedView(posy)
            } else if compact {
                Button(action: expand) {
                    Text("＋ make a bouquet")
                        .vt(28).foregroundStyle(Palette.buttonText)
                        .frame(maxWidth: .infinity).frame(height: 60)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.button))
                        .padding(16)
                }
            } else {
                MessageBuilder(send: send)
            }
        }
    }

    private func receivedView(_ posy: Posy) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                PosyView(blooms: posy.bloomSpecs, greens: posy.greens).frame(height: 200)
                VStack(alignment: .leading, spacing: 8) {
                    Text("dear \(posy.to)").vt(24).foregroundStyle(Palette.text)
                    Text(posy.body.isEmpty ? "(no note)" : posy.body).vt(20).foregroundStyle(Palette.text)
                    Text("from \(posy.from)").vt(24).foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(16).background(RoundedRectangle(cornerRadius: 16).fill(Palette.card))
                Button { openApp(posy) } label: {
                    Text("press it & write back in prssd")
                        .vt(22).foregroundStyle(Palette.buttonText)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.button))
                }
            }
            .padding(16)
        }
    }
}

/// The in-Messages builder — same controls as the app: add, remove/undo,
/// greens on/off, count, quick card, send.
private struct MessageBuilder: View {
    let send: (Posy) -> Void
    @State private var picked: [FlowerSpec] = []
    @State private var includeGreens = true
    @State private var to = ""
    @State private var from = ""
    private let grid = [GridItem(.adaptive(minimum: 62), spacing: 8)]
    private var canSend: Bool { (4...9).contains(picked.count) && !to.isEmpty && !from.isEmpty }

    var body: some View {
        VStack(spacing: 8) {
            header
            PosyView(blooms: picked, greens: includeGreens)
                .frame(height: 140)
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: picked.count)

            controls

            HStack {
                TextField("to", text: $to).vt(20).foregroundStyle(Palette.text)
                TextField("from", text: $from).vt(20).foregroundStyle(Palette.text)
            }
            .textInputAutocapitalization(.never).autocorrectionDisabled()
            .padding(10).background(RoundedRectangle(cornerRadius: 10).fill(Palette.card))
            .padding(.horizontal, 8)

            picker
            sendBar
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            Text("prssd").vt(34).foregroundStyle(Palette.text)
            Text("a pressed bouquet").vt(18).foregroundStyle(Palette.textSoft)
        }
        .padding(.top, 6)
    }

    private var controls: some View {
        HStack(spacing: 8) {
            Text(picked.isEmpty ? "tap flowers to start" : "\(picked.count) blooms · pick 4–9")
                .vt(18)
                .foregroundStyle(picked.count > 9 ? Color.red : Palette.textSoft)
            Spacer()
            Button { includeGreens.toggle() } label: {
                Text(includeGreens ? "greens: on" : "greens: off")
                    .vt(16).foregroundStyle(includeGreens ? Palette.buttonText : Palette.text)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(includeGreens ? Palette.button : Palette.card))
            }
            if !picked.isEmpty {
                Button { picked.removeLast() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Palette.text)
                        .frame(width: 34, height: 30)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Palette.card))
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private var picker: some View {
        ScrollView {
            LazyVGrid(columns: grid, spacing: 8) {
                ForEach(FlowerCatalog.blooms) { spec in
                    let count = picked.filter { $0.id == spec.id }.count
                    Button { if picked.count < 9 { picked.append(spec) } } label: {
                        PressedFlowerView(spec: spec, diameter: 46, showStem: true)
                            .frame(height: 50)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .fill(count > 0 ? Palette.button.opacity(0.35) : Color.clear))
                            .overlay(alignment: .topTrailing) {
                                if count > 0 {
                                    Text("\(count)").vt(14).foregroundStyle(Palette.buttonText)
                                        .frame(width: 18, height: 18)
                                        .background(Circle().fill(Palette.text))
                                }
                            }
                    }.buttonStyle(.plain)
                }
            }.padding(8)
        }
    }

    private var sendBar: some View {
        Button {
            send(Posy(blooms: picked.map(\.id), to: to, body: "", from: from, greens: includeGreens))
        } label: {
            Text(canSend ? "send in message" : "pick 4–9 + names")
                .vt(24).foregroundStyle(canSend ? Palette.buttonText : Palette.textSoft)
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(RoundedRectangle(cornerRadius: 14).fill(canSend ? Palette.button : Palette.card))
        }
        .disabled(!canSend)
        .padding(.horizontal, 12).padding(.bottom, 10)
    }
}
