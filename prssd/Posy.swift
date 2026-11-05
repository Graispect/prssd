//
//  Posy.swift
//  prssd
//
//  The sendable posy: which blooms, and the card. The whole thing encodes into
//  a shareable link — the payload lives in the URL *fragment* so it never hits a
//  server (no backend, more private). The same codec decodes a received link and,
//  later, a reply.
//

import Foundation
import SwiftUI

struct Posy: Codable, Equatable, Hashable {
    var blooms: [String]        // flower ids, in arrangement order
    var to: String
    var body: String
    var from: String
    var greens: Bool            // greenery included in the arrangement?
    var wrap: String?           // wrap style id; nil = default (older links)
    var ribbon: String?         // ribbon style id; nil = default (older links)
    var seal: String?           // a single bloom pressed onto a letter (the keepsake)
    var paper: String?          // card paper colour id; nil = default
    var ink: String?            // card ink colour id; nil = default

    init(blooms: [String], to: String, body: String, from: String,
         greens: Bool = true, wrap: String? = nil, ribbon: String? = nil,
         seal: String? = nil, paper: String? = nil, ink: String? = nil) {
        self.blooms = blooms
        self.to = to
        self.body = body
        self.from = from
        self.greens = greens
        self.wrap = wrap
        self.ribbon = ribbon
        self.seal = seal
        self.paper = paper
        self.ink = ink
    }

    /// Resolved styles (fall back to the originals for links without them).
    var wrapStyle: WrapStyle { Wraps.byID(wrap) }
    var ribbonStyle: RibbonStyle { Ribbons.byID(ribbon) }

    /// The pressed bloom kept on a letter, if any.
    var sealSpec: FlowerSpec? { seal.flatMap { FlowerCatalog.byID($0) } }

    /// Card colours (fall back to cream paper + dark ink for older links).
    var paperColor: Color { Papers.byID(paper).fill }
    var inkColor: Color { Inks.byID(ink).color }
}

extension Posy {
    /// The chosen blooms resolved to their specs (unknown ids dropped).
    var bloomSpecs: [FlowerSpec] { blooms.compactMap { FlowerCatalog.byID($0) } }

    /// "this posy says…" — floriography composed from the chosen blooms.
    var meaningLines: [(name: String, meaning: String)] {
        bloomSpecs.map { ($0.name, $0.meaning) }
    }
}

enum PosyCodec {
    static let host = "graispect.com"
    static let path = "/prssd/"
    static var base: String { "https://\(host)\(path)" }

    /// Short 2-letter codes for flower ids, so a link stays compact. Shared
    /// verbatim with the website so links round-trip between app and browser.
    static let flowerCodes: [String: String] = [
        "sunflower": "sf", "babysbreath": "bb", "daisy": "da", "lily": "li",
        "cherryblossom": "cb", "aster": "as", "forgetmenot": "fm", "hydrangea": "hy",
        "iris": "ir", "statice": "st", "whiterose": "wr", "anemone": "an",
        "crocus": "cr", "clematis": "cl", "eucalyptus": "eu", "dustymiller": "dm",
        "thistle": "th", "lavender": "lv", "wisteria": "ws", "bluebell": "bl",
        "delphinium": "de", "snowdrop": "sd",
    ]
    static let codeToFlower: [String: String] =
        Dictionary(uniqueKeysWithValues: flowerCodes.map { ($1, $0) })

    /// Compact base64url payload (short keys + flower codes + omitted defaults).
    /// Roughly half the length of the old spelled-out JSON. Older links (full
    /// keys) still decode — see `decode(payload:)`.
    static func payload(for posy: Posy) -> String {
        var d: [String: Any] = ["b": posy.blooms.map { flowerCodes[$0] ?? $0 }]
        if !posy.to.isEmpty   { d["t"] = posy.to }
        if !posy.body.isEmpty { d["d"] = posy.body }
        if !posy.from.isEmpty { d["f"] = posy.from }
        if !posy.greens       { d["g"] = 0 }                       // true is the default
        if let w = posy.wrap,   w != Wraps.sheer.id   { d["w"] = w }
        if let r = posy.ribbon, r != Ribbons.lilac.id { d["r"] = r }
        if let s = posy.seal    { d["s"] = flowerCodes[s] ?? s }
        if let p = posy.paper,  p != Papers.cream.id  { d["p"] = p }
        if let n = posy.ink,    n != Inks.ink.id      { d["n"] = n }
        guard let data = try? JSONSerialization.data(withJSONObject: d) else { return "" }
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func decode(payload: String) -> Posy? {
        var b64 = payload
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64) else { return nil }
        // New compact links are a short-key dictionary; older links are the
        // full Posy JSON. "blooms" present ⇒ old format.
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              obj["blooms"] == nil else {
            return try? JSONDecoder().decode(Posy.self, from: data)
        }
        let codes = obj["b"] as? [String] ?? []
        let seal = (obj["s"] as? String).map { codeToFlower[$0] ?? $0 }
        return Posy(blooms: codes.map { codeToFlower[$0] ?? $0 },
                    to: obj["t"] as? String ?? "",
                    body: obj["d"] as? String ?? "",
                    from: obj["f"] as? String ?? "",
                    greens: (obj["g"] as? Int ?? 1) != 0,
                    wrap: obj["w"] as? String, ribbon: obj["r"] as? String,
                    seal: seal, paper: obj["p"] as? String, ink: obj["n"] as? String)
    }

    /// A self-contained link. The bouquet rides in the `?d=` QUERY, not the
    /// `#` fragment: Messages (and other apps) drop everything after `#` when a
    /// link is TAPPED, which dumped recipients on the empty builder. The query
    /// survives the tap. Trade-off: the link is now visible to the web host,
    /// where the fragment never left the phone.
    static func link(for posy: Posy) -> URL {
        URL(string: "\(base)?d=\(payload(for: posy))") ?? URL(string: base)!
    }

    /// Decode a posy from a link we sent or received — new `?d=` links first,
    /// then the old `#` fragment links so nothing already sent breaks.
    static func decode(from url: URL) -> Posy? {
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
           let d = items.first(where: { $0.name == "d" })?.value, !d.isEmpty {
            return decode(payload: d)
        }
        if let frag = url.fragment(percentEncoded: false), !frag.isEmpty {
            return decode(payload: frag)
        }
        return nil
    }
}
