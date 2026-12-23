//
//  ExpiryRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ExpiryRow: View {
    let item: VaultItem

    var body: some View {
        if let expiresAt = item.expiresAt {
            HStack(spacing: 12) {
                EmojiTile(emoji: emoji, color: color)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .fontWeight(.medium)
                    Text(expiresAt, format: .dateTime.day().month(.wide).year())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var title: String {
        switch item.expiryStatus() {
        case .expired: "Expired"
        case .expiringSoon(let days): days == 0 ? "Expires today" : "Expires in \(days) day\(days == 1 ? "" : "s")"
        case .valid, .none: "Expires"
        }
    }

    private var emoji: String {
        switch item.expiryStatus() {
        case .expired: "warning"
        case .expiringSoon: "alarm_clock"
        case .valid, .none: "calendar"
        }
    }

    private var color: Color {
        switch item.expiryStatus() {
        case .expired: .red
        case .expiringSoon: .orange
        case .valid, .none: .green
        }
    }
}
