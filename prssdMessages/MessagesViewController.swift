//
//  MessagesViewController.swift
//  prssdMessages
//
//  Hosts the prssd bouquet UI inside a text thread. Build a bouquet and drop it
//  in as a bubble; tap a received bubble to see it and jump to the app to reply.
//

import UIKit
import SwiftUI
import Messages

final class MessagesViewController: MSMessagesAppViewController {

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        AppFonts.register()   // this is a separate process — register VT323 here too
        presentUI()
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        presentUI()
    }

    private func presentUI() {
        var received: Posy?
        if let url = activeConversation?.selectedMessage?.url {
            received = PosyCodec.decode(from: url)
        }

        let root = MessageRootView(
            received: received,
            compact: presentationStyle == .compact,
            expand: { [weak self] in self?.requestPresentationStyle(.expanded) },
            send:   { [weak self] posy in self?.insert(posy) },
            openApp: { [weak self] posy in
                self?.extensionContext?.open(PosyCodec.link(for: posy)) { _ in }
            }
        )

        children.forEach { $0.willMove(toParent: nil); $0.view.removeFromSuperview(); $0.removeFromParent() }
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    private func insert(_ posy: Posy) {
        guard let conversation = activeConversation else { return }
        let layout = MSMessageTemplateLayout()
        layout.caption = "a bouquet for you"
        layout.image = renderBouquet(posy)

        let message = MSMessage()
        message.url = PosyCodec.link(for: posy)
        message.layout = layout
        conversation.insert(message) { _ in }
        requestPresentationStyle(.compact)
    }

    @MainActor private func renderBouquet(_ posy: Posy) -> UIImage? {
        let card = ZStack {
            Palette.paper
            PosyView(blooms: posy.bloomSpecs, greens: posy.greens).padding(20)
        }
        .frame(width: 320, height: 320)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        return renderer.uiImage
    }
}
