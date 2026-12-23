//
//  ItemTile.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemTile: View {
    let item: VaultItem
    var size: CGFloat = 44

    var body: some View {
        if let letter {
            Text(letter)
                .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(ItemIcon(item: item).color.gradient, in: .rect(cornerRadius: size * 0.3, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    FluentEmoji(item.kind.emoji, size: size * 0.46)
                        .offset(x: size * 0.14, y: size * 0.12)
                }
                .accessibilityHidden(true)
        } else {
            EmojiTile(emoji: item.kind.emoji, color: item.kind.color, size: size)
        }
    }

    private var letter: String? {
        guard item.kind == .login || item.kind == .apiCredential else { return nil }
        return item.title.first { $0.isLetter || $0.isNumber }.map { String($0).uppercased() }
    }
}
