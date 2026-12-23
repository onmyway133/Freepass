//
//  EmojiTile.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct EmojiTile: View {
    let emoji: String
    let color: Color
    var size: CGFloat = 40

    var body: some View {
        FluentEmoji(emoji, size: size * 0.66)
            .frame(width: size, height: size)
            .background(color.opacity(0.18), in: .rect(cornerRadius: size * 0.3, style: .continuous))
    }
}
