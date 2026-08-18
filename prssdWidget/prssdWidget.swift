//
//  prssdWidget.swift
//  prssdWidget
//
//  Home-screen widget shows the full-colour bouquet. Lock-screen (accessory)
//  widgets render in one tint colour, so a detailed bouquet turns to mush there —
//  those get a bold, simple daisy silhouette that reads clearly in monochrome.
//  Reads the shared App Group store via Garden.latestForWidget().
//

import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> BouquetEntry {
        BouquetEntry(date: .now, posy: BouquetEntry.sample)
    }
    func getSnapshot(in context: Context, completion: @escaping (BouquetEntry) -> Void) {
        completion(BouquetEntry(date: .now, posy: Garden.latestForWidget() ?? BouquetEntry.sample))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BouquetEntry>) -> Void) {
        let entry = BouquetEntry(date: .now, posy: Garden.latestForWidget() ?? BouquetEntry.sample)
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct BouquetEntry: TimelineEntry {
    let date: Date
    let posy: Posy?
    static let sample = Posy(blooms: ["sunflower", "cherryblossom", "aster", "lily"],
                             to: "you", body: "", from: "someone", greens: true)
}

/// A clean single-colour daisy that survives the lock screen's monochrome tint.
/// Petals are broad and overlap into a solid rosette so it reads as a filled
/// flower — not a thin-spoked asterisk.
struct AccessoryDaisy: View {
    var petals: Int = 10
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                ForEach(0..<petals, id: \.self) { i in
                    Ellipse()
                        .frame(width: s * 0.30, height: s * 0.40)
                        .offset(y: -s * 0.22)
                        .rotationEffect(.degrees(Double(i) / Double(petals) * 360))
                }
                Circle().frame(width: s * 0.34, height: s * 0.34)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

struct prssdWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: BouquetEntry

    private var isLetter: Bool { entry.posy?.blooms.isEmpty ?? false }

    /// The lock-screen bouquet: iOS renders accessory widgets in a single tint,
    /// so this shows the *actual* bouquet as a monochrome silhouette (not a
    /// generic stand-in). Falls back to an envelope for letters / a daisy when
    /// there's nothing yet.
    @ViewBuilder private var accessoryBouquet: some View {
        if isLetter {
            Image(systemName: "envelope.fill").resizable().scaledToFit()
        } else if let p = entry.posy, !p.blooms.isEmpty {
            PosyView(blooms: p.bloomSpecs, greens: false, showWrap: false)
                .environment(\.flowerPlain, true)
        } else {
            AccessoryDaisy()
        }
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            Label(inlineText, systemImage: "leaf")

        case .accessoryCircular:
            ZStack {
                AccessoryContainer()
                accessoryBouquet.padding(2)
            }
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            HStack(spacing: 8) {
                accessoryBouquet.frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("prssd").font(.headline)
                    Text(fromText).font(.caption2).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .containerBackground(.clear, for: .widget)

        default: // .systemSmall
            VStack(spacing: 2) {
                colourBouquet
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(fromText).vt(14).foregroundStyle(Palette.text).lineLimit(1)
            }
            .padding(10)
            .containerBackground(Palette.paper, for: .widget)
        }
    }

    @ViewBuilder private var colourBouquet: some View {
        if let p = entry.posy, !p.blooms.isEmpty {
            // No greenery, no wash glow — they turn to mush at widget size.
            PosyView(blooms: p.bloomSpecs, greens: false, showWrap: false)
                .environment(\.flowerPlain, true)
        } else if entry.posy != nil {
            Image(systemName: "envelope.fill").resizable().scaledToFit()
                .foregroundStyle(Palette.text).padding(18)
        } else {
            VStack(spacing: 4) {
                AccessoryDaisy().frame(width: 44, height: 44).foregroundStyle(Palette.textSoft)
                Text("no bouquets yet").vt(13).foregroundStyle(Palette.textSoft)
            }
        }
    }

    private var fromText: String {
        guard let p = entry.posy else { return "no bouquets yet" }
        return p.blooms.isEmpty ? "a letter from \(p.from)" : "from \(p.from)"
    }
    private var inlineText: String {
        guard let p = entry.posy else { return "prssd" }
        return p.blooms.isEmpty ? "letter from \(p.from)" : "bouquet from \(p.from)"
    }
}

/// A faint ring behind the circular accessory daisy.
private struct AccessoryContainer: View {
    var body: some View {
        AccessoryWidgetBackground()
    }
}

struct prssdWidget: Widget {
    let kind = "prssdWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            prssdWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("your latest bouquet")
        .description("the last bouquet someone pressed into your garden.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
