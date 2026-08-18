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

struct Posy: Codable, Equatable, Hashable {
    var blooms: [String]        // flower ids, in arrangement order
    var to: String
    var body: String
    var from: String
    var greens: Bool            // greenery included in the arrangement?

    init(blooms: [String], to: String, body: String, from: String, greens: Bool = true) {
        self.blooms = blooms
        self.to = to
        self.body = body
        self.from = from
        self.greens = greens
    }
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

    /// The base64url payload — shared by links and CloudKit records.
    static func payload(for posy: Posy) -> String {
        guard let data = try? JSONEncoder().encode(posy) else { return "" }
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
        guard let data = Data(base64Encoded: b64),
              let posy = try? JSONDecoder().decode(Posy.self, from: data) else { return nil }
        return posy
    }

    /// A self-contained link. Everything is in the fragment (`#...`).
    static func link(for posy: Posy) -> URL {
        URL(string: "\(base)#\(payload(for: posy))") ?? URL(string: base)!
    }

    /// Decode a posy from a link we sent or received.
    static func decode(from url: URL) -> Posy? {
        guard let frag = url.fragment(percentEncoded: false), !frag.isEmpty else { return nil }
        return decode(payload: frag)
    }
}
