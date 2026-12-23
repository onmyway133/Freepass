//
//  LibraryTile.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct LibraryTile: View {
    let entry: LibraryContents.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                FluentEmoji(entry.emoji, size: 44)
                Spacer()
                Text(entry.count, format: .number)
                    .font(.title2.bold())
                    .monospacedDigit()
            }
            Text(entry.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .background(entry.color.opacity(0.14), in: .rect(cornerRadius: 22, style: .continuous))
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

struct LibraryRow: View {
    let entry: LibraryContents.Entry

    var body: some View {
        HStack(spacing: 12) {
            EmojiTile(emoji: entry.emoji, color: entry.color)
            Text(entry.title)
                .fontWeight(.medium)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(entry.count, format: .number)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Image(systemSymbol: .chevronRight)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
