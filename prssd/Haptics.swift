//
//  Haptics.swift
//  prssd
//
//  prssd is about touch — gathering stems, tying a ribbon, pressing a flower
//  flat under glass. Every one of those moments should be felt, not just seen.
//  This is the whole app's sense of touch in one place.
//
//  Haptics are silent on the Simulator; they come alive on device.
//

import UIKit

enum Haptics {

    /// Call once early so the Taptic Engine is warm and the first tap isn't late.
    static func warmUp() {
        light.prepare(); soft.prepare(); rigid.prepare(); notify.prepare()
    }

    // A plain, light tap for moving between screens / confirming a choice.
    static func tap() { impact(light, 0.5) }

    // A single bloom dropped into the arrangement — a light, quick tick.
    static func addBloom() { impact(light, 0.55) }

    // Toggling greenery, flipping a small switch — the gentlest nudge.
    static func toggle() { selection.selectionChanged(); selection.prepare() }

    // Undo / remove a bloom — a soft, lower tap.
    static func remove() { impact(soft, 0.6) }

    // Tying the bouquet off before the card — a committed, medium thump.
    static func tie() { impact(rigid, 0.7) }

    // The signature moment: a flower pressed flat under glass. A firm press,
    // then a soft settle a beat later, like glass coming to rest.
    static func press() {
        impact(rigid, 1.0)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(130))
            impact(soft, 0.75)
            try? await Task.sleep(for: .milliseconds(90))
            notify.notificationOccurred(.success); notify.prepare()
        }
    }

    // A bouquet or letter sent on its way — a clean success chime.
    static func sent() { notify.notificationOccurred(.success); notify.prepare() }

    // Each bloom opening during the unfold — a whisper-light pat.
    static func bloomIn() { impact(light, 0.35) }

    // A line of the hidden meaning revealing itself.
    static func reveal() { impact(soft, 0.4) }

    // MARK: - Engines (reused so the Taptic Engine stays warm)

    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notify = UINotificationFeedbackGenerator()
    private static let selection = UISelectionFeedbackGenerator()

    private static func impact(_ gen: UIImpactFeedbackGenerator, _ intensity: CGFloat) {
        gen.impactOccurred(intensity: intensity)
        gen.prepare()
    }
}
