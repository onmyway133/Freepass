//
//  InfoRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct InfoRow: View {
    let emoji: String
    let color: Color
    let title: String
    var detail: String?

    var body: some View {
        HStack(spacing: 12) {
            EmojiTile(emoji: emoji, color: color, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(.primary)
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
