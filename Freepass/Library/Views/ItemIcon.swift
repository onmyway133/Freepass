//
//  ItemIcon.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemIcon: View {
    let item: VaultItem
    var size: CGFloat = 36
    var showsKindBadge = true

    var body: some View {
        tile
            .frame(width: size, height: size)
            .overlay(alignment: .bottomTrailing) { kindBadge }
            .accessibilityHidden(true)
    }

    private var tile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(color.gradient)
            if let monogram {
                Text(monogram)
                    .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            } else {
                Image(systemSymbol: item.kind.symbol)
                    .font(.system(size: size * 0.46, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder
    private var kindBadge: some View {
        if showsKindBadge, monogram != nil {
            Image(systemSymbol: item.kind.symbol)
                .font(.system(size: size * 0.2, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size * 0.4, height: size * 0.4)
                .background(item.kind.color, in: .circle)
                .padding(1.5)
                .background(.background, in: .circle)
                .offset(x: size * 0.12, y: size * 0.12)
        }
    }

    private var monogram: String? {
        guard item.kind == .login || item.kind == .apiCredential,
              let letter = item.title.first(where: { $0.isLetter || $0.isNumber }) else { return nil }
        return String(letter).uppercased()
    }

    var color: Color {
        guard monogram != nil else { return item.kind.color }
        return Self.palette[Self.stableIndex(for: item.title.lowercased(), count: Self.palette.count)]
    }

    private static let palette: [Color] = [.blue, .indigo, .purple, .pink, .red, .orange, .green, .teal, .cyan, .brown]

    nonisolated static func stableIndex(for text: String, count: Int) -> Int {
        let sum = text.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7fff_ffff }
        return sum % count
    }
}
