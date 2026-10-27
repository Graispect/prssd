//
//  Styles.swift
//  prssd
//
//  How a bouquet is dressed: the wrapping paper and the ribbon. These are the
//  cheap, expressive choices that make a posy feel like *yours* without needing
//  a single new flower drawn. Everything stays in the cool palette — gold is the
//  one warm pop, exactly like the sunflower.
//
//  Both encode as a short id on the Posy, so the look rides along in the link.
//

import SwiftUI

// MARK: - Wrap (the paper cone around the stems)

struct WrapStyle: Identifiable, Equatable {
    let id: String
    let name: String
    let top: Color
    let bottom: Color
    let hasPaper: Bool          // false = bare, gathered stems, no paper
}

enum Wraps {
    static let sheer  = WrapStyle(id: "sheer",  name: "sheer",
                                  top: Bloom.paleBlue, bottom: Bloom.skyBlue, hasPaper: true)
    static let tissue = WrapStyle(id: "tissue", name: "tissue",
                                  top: Bloom.white, bottom: Bloom.silver, hasPaper: true)
    static let lilac  = WrapStyle(id: "lilac",  name: "lilac",
                                  top: Bloom.lilac, bottom: Bloom.purple, hasPaper: true)
    static let slate  = WrapStyle(id: "slate",  name: "slate",
                                  top: Bloom.silver, bottom: Bloom.silverDeep, hasPaper: true)
    static let bare   = WrapStyle(id: "bare",   name: "bare",
                                  top: .clear, bottom: .clear, hasPaper: false)

    static let all = [sheer, tissue, lilac, slate, bare]
    static func byID(_ id: String?) -> WrapStyle { all.first { $0.id == id } ?? sheer }
}

// MARK: - Ribbon (the tie + knot)

struct RibbonStyle: Identifiable, Equatable {
    let id: String
    let name: String
    let band: Color
    let knot: Color
    let visible: Bool
}

enum Ribbons {
    static let lilac = RibbonStyle(id: "lilac", name: "lilac",
                                   band: Bloom.lilac, knot: Bloom.purple, visible: true)
    static let sky   = RibbonStyle(id: "sky",   name: "sky",
                                   band: Bloom.skyBlue, knot: Bloom.trueBlue, visible: true)
    static let gold  = RibbonStyle(id: "gold",  name: "gold",
                                   band: Bloom.sunGold, knot: Bloom.sunGoldDeep, visible: true)
    static let white = RibbonStyle(id: "white", name: "white",
                                   band: Bloom.white, knot: Bloom.whiteEdge, visible: true)
    static let slate = RibbonStyle(id: "slate", name: "slate",
                                   band: Bloom.silver, knot: Bloom.silverDeep, visible: true)
    static let none  = RibbonStyle(id: "none",  name: "none",
                                   band: .clear, knot: .clear, visible: false)

    static let all = [lilac, sky, gold, white, slate, none]
    static func byID(_ id: String?) -> RibbonStyle { all.first { $0.id == id } ?? lilac }
}

// MARK: - Card paper (the stationery colour)

struct CardPaper: Identifiable, Equatable {
    let id: String
    let name: String
    let fill: Color
}

enum Papers {
    static let cream  = CardPaper(id: "cream",  name: "cream",  fill: Bloom.cream)
    static let white  = CardPaper(id: "white",  name: "white",  fill: Bloom.white)
    static let blush  = CardPaper(id: "blush",  name: "blush",  fill: Bloom.blush)
    static let mist   = CardPaper(id: "mist",   name: "mist",   fill: Bloom.paleBlue)
    static let silver = CardPaper(id: "silver", name: "silver", fill: Bloom.silver)

    static let all = [cream, white, blush, mist, silver]
    static func byID(_ id: String?) -> CardPaper { all.first { $0.id == id } ?? cream }
}

// MARK: - Ink (the card's writing colour)

struct InkColor: Identifiable, Equatable {
    let id: String
    let name: String
    let color: Color
}

enum Inks {
    static let ink    = InkColor(id: "ink",    name: "ink",    color: Palette.ink)
    static let blue   = InkColor(id: "blue",   name: "blue",   color: Palette.text)
    static let purple = InkColor(id: "purple", name: "purple", color: Bloom.purpleDeep)
    static let navy   = InkColor(id: "navy",   name: "navy",   color: Bloom.trueDeep)
    static let rose   = InkColor(id: "rose",   name: "rose",   color: Bloom.pinkDeep)

    static let all = [ink, blue, purple, navy, rose]
    static func byID(_ id: String?) -> InkColor { all.first { $0.id == id } ?? ink }
}
