//
//  Chip.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct Chip: View {
    let text: String
    var symbol: SFSymbol?
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            if let symbol {
                Image(systemSymbol: symbol)
                    .font(.system(size: 8, weight: .bold))
            }
            Text(text)
                .lineLimit(1)
        }
        .fixedSize()
        .font(.caption2.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.14), in: .capsule)
    }

    private static let palette: [Color] = [.pink, .orange, .green, .teal, .blue, .cyan, .red, .brown]

    static func automaticColor(forTag tag: String) -> Color {
        palette[ItemIcon.stableIndex(for: tag.lowercased(), count: palette.count)]
    }
}

extension VaultStore {
    func color(forTag tag: String) -> Color {
        tint(forTag: tag)?.color ?? Chip.automaticColor(forTag: tag)
    }
}
