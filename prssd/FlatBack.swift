//
//  FlatBack.swift
//  prssd
//
//  Replaces the whole navigation bar (and its glass back button) with a flat
//  custom header: a blue chevron + title on the plain grey background.
//

import SwiftUI

private struct FlatNav: ViewModifier {
    let title: String
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                ZStack {
                    Text(title)
                        .vt(24)
                        .foregroundStyle(Palette.text)
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(Palette.text)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                    .padding(.leading, 18)
                }
                .frame(height: 46)
                .frame(maxWidth: .infinity)
                .background(Palette.paper)
            }
    }
}

extension View {
    /// A flat custom header (blue chevron + title), no glass anywhere.
    func flatNav(_ title: String) -> some View { modifier(FlatNav(title: title)) }
}
