//
//  prssdTests.swift
//  prssdTests
//
//  A whole bouquet travels inside one link, with no server to fall back on.
//  If the link codec breaks, a bouquet someone already sent can never be
//  opened again. These tests pin that contract down: every field survives
//  the trip, old links keep opening, and broken links fail safely.
//

import Foundation
import Testing
@testable import prssd

// MARK: - fixtures

private let fullPosy = Posy(
    blooms: ["sunflower", "daisy", "forgetmenot", "eucalyptus"],
    to: "sandy",
    body: "thinking of you.\nalways.",
    from: "mk",
    greens: false,
    wrap: "lilac",
    ribbon: "gold",
    seal: "whiterose",
    paper: "blush",
    ink: "navy"
)

/// Encodes a posy the way builds before the compact format did:
/// the full Posy JSON, base64url, no padding.
private func legacyPayload(_ posy: Posy) throws -> String {
    let data = try JSONEncoder().encode(posy)
    return data.base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
}

// MARK: - round trips

@Suite("link codec: round trips")
struct RoundTripTests {

    @Test("every field survives encode → decode")
    func fullRoundTrip() throws {
        let payload = PosyCodec.payload(for: fullPosy)
        let decoded = try #require(PosyCodec.decode(payload: payload))
        #expect(decoded == fullPosy)
    }

    @Test("a minimal posy (one bloom, no card) round-trips")
    func minimalRoundTrip() throws {
        let posy = Posy(blooms: ["daisy"], to: "", body: "", from: "")
        let decoded = try #require(PosyCodec.decode(payload: PosyCodec.payload(for: posy)))
        #expect(decoded == posy)
    }

    @Test("arabic, emoji and line breaks survive the link",
          arguments: ["مها", "شكراً لك 🌷", "line one\nline two", "quotes \"and\" & ampersands"])
    func unicodeRoundTrip(text: String) throws {
        let posy = Posy(blooms: ["lily"], to: text, body: text, from: text)
        let decoded = try #require(PosyCodec.decode(payload: PosyCodec.payload(for: posy)))
        #expect(decoded.to == text)
        #expect(decoded.body == text)
        #expect(decoded.from == text)
    }

    @Test("a full bouquet of the maximum size round-trips in order")
    func maxBouquetKeepsOrder() throws {
        let ids = FlowerCatalog.blooms.map(\.id)
        let blooms = (0..<PosyLayout.maxBlooms).map { ids[$0 % ids.count] }
        let posy = Posy(blooms: blooms, to: "a", body: "b", from: "c")
        let decoded = try #require(PosyCodec.decode(payload: PosyCodec.payload(for: posy)))
        #expect(decoded.blooms == blooms)
    }

    @Test("ids without a short code still round-trip")
    func unknownIDsPassThrough() throws {
        let posy = Posy(blooms: ["a-flower-from-the-future"], to: "", body: "", from: "")
        let decoded = try #require(PosyCodec.decode(payload: PosyCodec.payload(for: posy)))
        #expect(decoded.blooms == ["a-flower-from-the-future"])
    }
}

// MARK: - defaults & compactness

@Suite("link codec: compact format")
struct CompactFormatTests {

    @Test("default styles are left out of the link and still resolve the same")
    func defaultsAreOmitted() throws {
        let posy = Posy(blooms: ["daisy"], to: "", body: "", from: "",
                        wrap: Wraps.sheer.id, ribbon: Ribbons.lilac.id,
                        paper: Papers.cream.id, ink: Inks.ink.id)
        let decoded = try #require(PosyCodec.decode(payload: PosyCodec.payload(for: posy)))
        #expect(decoded.wrap == nil)
        #expect(decoded.ribbon == nil)
        #expect(decoded.paper == nil)
        #expect(decoded.ink == nil)
        // …but the bouquet still looks exactly the same once opened.
        #expect(decoded.wrapStyle.id == Wraps.sheer.id)
        #expect(decoded.ribbonStyle.id == Ribbons.lilac.id)
    }

    @Test("payload is url-safe: no +, / or = padding")
    func payloadIsURLSafe() {
        let payload = PosyCodec.payload(for: fullPosy)
        #expect(!payload.isEmpty)
        #expect(!payload.contains("+"))
        #expect(!payload.contains("/"))
        #expect(!payload.contains("="))
    }

    @Test("the compact link is shorter than the old full-json link")
    func compactIsShorter() throws {
        let compact = PosyCodec.payload(for: fullPosy)
        let legacy = try legacyPayload(fullPosy)
        #expect(compact.count < legacy.count)
    }

    @Test("every flower in the catalog has a short code")
    func everyFlowerHasACode() {
        for spec in FlowerCatalog.all {
            #expect(PosyCodec.flowerCodes[spec.id] != nil, "\(spec.id) has no short code")
        }
    }

    @Test("short codes are unique and reversible")
    func codesAreReversible() {
        #expect(PosyCodec.codeToFlower.count == PosyCodec.flowerCodes.count)
        for (flower, code) in PosyCodec.flowerCodes {
            #expect(PosyCodec.codeToFlower[code] == flower)
        }
    }
}

// MARK: - links

@Suite("links")
struct LinkTests {

    @Test("links point at the web page and carry the bouquet in ?d=")
    func linkShape() throws {
        let url = PosyCodec.link(for: fullPosy)
        #expect(url.host() == PosyCodec.host)
        #expect(url.path() == PosyCodec.path)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(items.contains { $0.name == "d" && !($0.value ?? "").isEmpty })
    }

    @Test("a link we send opens back into the same bouquet")
    func linkRoundTrip() throws {
        let decoded = try #require(PosyCodec.decode(from: PosyCodec.link(for: fullPosy)))
        #expect(decoded == fullPosy)
    }
}

// MARK: - backwards compatibility

@Suite("old links keep opening")
struct BackwardsCompatibilityTests {

    @Test("old #fragment links still decode")
    func fragmentLinks() throws {
        let payload = PosyCodec.payload(for: fullPosy)
        let url = try #require(URL(string: PosyCodec.base + "#" + payload))
        let decoded = try #require(PosyCodec.decode(from: url))
        #expect(decoded == fullPosy)
    }

    @Test("old full-json payloads still decode")
    func legacyJSONPayloads() throws {
        let decoded = try #require(PosyCodec.decode(payload: try legacyPayload(fullPosy)))
        #expect(decoded == fullPosy)
    }
}

// MARK: - broken links fail safely

@Suite("broken links fail safely")
struct FailureTests {

    @Test("garbage payloads return nil instead of crashing",
          arguments: ["", "!!!", "not base64 at all", "e30", "WyJ"])
    func garbage(payload: String) {
        // "e30" is base64 for "{}": valid json, but not a bouquet.
        let decoded = PosyCodec.decode(payload: payload)
        if let decoded { #expect(decoded.blooms.isEmpty) } else { #expect(decoded == nil) }
    }

    @Test("a link with no bouquet in it decodes to nil")
    func emptyLink() throws {
        let url = try #require(URL(string: PosyCodec.base))
        #expect(PosyCodec.decode(from: url) == nil)
    }
}

// MARK: - layout

@Suite("bouquet layout")
struct LayoutTests {

    @Test("every bloom slot stays inside the frame, for every bouquet size")
    func slotsStayInFrame() {
        for count in PosyLayout.minBlooms...PosyLayout.maxBlooms {
            for i in 0..<count {
                let p = PosyLayout.slot(i, count: count)
                #expect((0...1).contains(p.x) && (0...1).contains(p.y),
                        "slot \(i) of \(count) is outside the frame: \(p)")
            }
        }
    }

    @Test("large bouquets never stack two blooms on the exact same spot")
    func noExactOverlaps() {
        for count in (PosyLayout.handSlots.count + 1)...PosyLayout.maxBlooms {
            let points = (0..<count).map { PosyLayout.slot($0, count: count) }
            let unique = Set(points.map { "\(($0.x * 1000).rounded()),\(($0.y * 1000).rounded())" })
            #expect(unique.count == count, "\(count) blooms share a slot")
        }
    }
}
