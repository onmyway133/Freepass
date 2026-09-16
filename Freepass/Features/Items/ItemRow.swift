//
//  ItemRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemRow: View {
    let item: VaultItem
    let folderName: String?

    var body: some View {
        HStack(spacing: 10) {
            IconBadge(symbol: item.kind.symbol, color: item.kind.color, size: 30)
            titles
            Spacer(minLength: 6)
            accessories
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.title.isEmpty ? "Untitled" : item.title)
                .font(.body.weight(.medium))
                .lineLimit(1)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private var subtitle: String {
        [item.subtitle, folderName].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private var accessories: some View {
        HStack(spacing: 6) {
            ExpiryBadge(status: item.expiryStatus())
            if item.allowsAgentAccess {
                Image(systemSymbol: .cpu)
                    .font(.caption)
                    .foregroundStyle(.purple)
                    .help("Agents can request this item")
                    .accessibilityLabel("Agent access")
            }
            if item.isFavorite {
                Image(systemSymbol: .starFill)
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .accessibilityLabel("Favorite")
            }
        }
    }
}
