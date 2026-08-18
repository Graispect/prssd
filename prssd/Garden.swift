//
//  Garden.swift
//  prssd
//
//  The on-device garden: every bouquet you send or receive is pressed here,
//  stored locally (no server). Written to a shared App Group container so the
//  home-screen widget can read the same data — with a fallback to standard
//  storage until the App Group capability is added.
//

import SwiftUI
import Observation
import WidgetKit

/// Shared identifiers for the app + widget. Add this App Group to both targets'
/// capabilities in Xcode to light up the widget; until then the fallback keeps
/// the app working.
enum AppGroup {
    static let id = "group.com.graispect.prssd"
    static var defaults: UserDefaults { UserDefaults(suiteName: id) ?? .standard }
    static let gardenKey = "prssd.garden.v1"
}

struct GardenEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var posy: Posy
    var received: Bool          // true = someone sent it to you; false = you sent it
    var date: Date = Date()

    /// A bouquet with no blooms is a written letter.
    var isLetter: Bool { posy.blooms.isEmpty }
}

@Observable
final class Garden {
    var entries: [GardenEntry] = []

    init() { entries = Garden.read() }

    func press(_ posy: Posy, received: Bool) {
        entries.insert(GardenEntry(posy: posy, received: received), at: 0)
        save()
    }

    /// Have we already pressed this exact bouquet?
    func contains(_ posy: Posy) -> Bool {
        entries.contains { $0.posy == posy }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            AppGroup.defaults.set(data, forKey: AppGroup.gardenKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: shared reads (also used by the widget)

    static func read() -> [GardenEntry] {
        guard let data = AppGroup.defaults.data(forKey: AppGroup.gardenKey),
              let list = try? JSONDecoder().decode([GardenEntry].self, from: data) else { return [] }
        return list
    }

    /// The bouquet the widget should show: newest received, else newest at all.
    static func latestForWidget() -> Posy? {
        let list = read()
        return (list.first { $0.received } ?? list.first)?.posy
    }
}
