//
//  prssdApp.swift
//  prssd
//

import SwiftUI
import CoreText

/// Registers bundled fonts at launch so we don't need Info.plist entries.
enum FontRegistry {
    static func register() {
        for name in ["MartianMono", "VT323-Regular"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }
}

@main
struct prssdApp: App {
    init() { FontRegistry.register(); Haptics.warmUp(); FlowerCache.prewarm() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
    }
}

/// Shows the skater intro on launch, then reveals the app beneath it.
private struct RootView: View {
    @State private var showSplash = true

    var body: some View {
        ZStack {
            ContentView()
            if showSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.45)) { showSplash = false }
                }
                .transition(.opacity)
            }
        }
    }
}
